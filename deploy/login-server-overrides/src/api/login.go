package api

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
	"net/http"
	"strings"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/opentibiabr/login-server/src/api/limiter"
	"github.com/opentibiabr/login-server/src/api/models"
	"github.com/opentibiabr/login-server/src/database"
	grpc_login_server "github.com/opentibiabr/login-server/src/grpc"
	"github.com/opentibiabr/login-server/src/grpc/login_proto_messages"
	"github.com/opentibiabr/login-server/src/logger"
	"github.com/opentibiabr/login-server/src/serviceerrors"
)

const temporaryErrorCode = 2
const temporaryErrorMessage = "Internal error. Please try again later or contact customer support if the problem persists."

// LunarisOT (client launch chat, 2026-10-04; brief Security 11-12). Every refusal is HTTP 200 in the login error format
// (another status made the clients' C++ login retry over plain HTTP); codes 30-33 are ours.
const (
	CodeRememberTokenInvalid = 32
	CodeBadRequest           = 33
	maxLoginBodyBytes        = 8 << 10
	loginTimeout             = 10 * time.Second
)

// errLoginRefused: a Remember Me login's preparation (the world's name, the characters) failed; its answer is the refusal
var errLoginRefused = errors.New("the login was refused before its game session")

const rememberTokenInvalidMessage = "Please log in with your password again."
// (an old token used again is a copy, or a reply that never arrived: the words fit both, calm, with what to do)
const rememberTokenCopiedMessage = "For your safety, your saved login on this computer was ended. Please log in with your password. If you think someone else used your account, change your password on the website."
const badRequestMessage = "The login request could not be read. Please try again."

// safeWord: text from a request fit for a log line: lower-case letters, digits, '-' and '_' (anything else a '?'),
// cut after max letters
func safeWord(s string, max int) string {
	var b strings.Builder
	for i, r := range strings.ToLower(s) {
		if i >= max {
			b.WriteString("...")
			break
		}
		if (r >= 'a' && r <= 'z') || (r >= '0' && r <= '9') || r == '-' || r == '_' {
			b.WriteRune(r)
		} else {
			b.WriteByte('?')
		}
	}
	return b.String()
}

func (_api *Api) login(c *gin.Context) {
	if c.Request.Body != nil {
		c.Request.Body = http.MaxBytesReader(c.Writer, c.Request.Body, maxLoginBodyBytes)
	}
	var payload models.RequestPayload
	if err := c.ShouldBindJSON(&payload); err != nil {
		c.JSON(http.StatusOK, models.LoginErrorPayload{ErrorCode: CodeBadRequest, ErrorMessage: badRequestMessage})
		return
	}

	switch payload.Type {
	// TibiaOT: the login screen's online numbers and Compendium (upstream answered them with an error)
	case "cacheinfo":
		database.HandleCacheInfo(c, _api.DB)
	case "news":
		database.HandleNews(c, _api.DB)
	case "newsviewed":
		c.JSON(http.StatusOK, gin.H{})
	case "eventschedule":
		database.HandleEventSchedule(c, _api.eventSchedulePath())
	case "boostedcreature":
		database.HandleBoostedCreature(c, _api.DB, &_api.BoostedCreatureID, &_api.BoostedBossID)
	case "login":
		_api.loginAccount(c, payload)
	case "forgettoken":
		// the Lunaris Client's "Forget This Device": that device's tokens end (always answered the same way)
		if _api.DB != nil && payload.Token != "" {
			ctx, cancel := context.WithTimeout(context.Background(), loginTimeout)
			// (the clock, read once the device is locked: Astra 04 A-12)
			if err := database.ForgetRememberToken(ctx, _api.DB, payload.Token, time.Now); err != nil {
				logger.Error(fmt.Errorf("forgetting a remember token failed: %w", err))
			}
			cancel()
		}
		c.JSON(http.StatusOK, gin.H{})
	default:
		// (the type as a safe word only: request text never reaches the log as it is; security review, 2026-10-04)
		writePublicError(c, serviceerrors.LoginService(
			serviceerrors.CodeUnsupportedRequestType,
			"UNSUPPORTED_REQUEST_TYPE",
			fmt.Errorf("unsupported login request type %q", safeWord(payload.Type, 24)),
		))
	}
}

// loginAccount: an e-mail with its password (both clients), or with a Lunaris Client remember token
func (_api *Api) loginAccount(c *gin.Context, payload models.RequestPayload) {
	ip := c.ClientIP()
	email := strings.TrimSpace(payload.Email)
	livestream := database.IsLivestreamLogin(email)

	// (a Remember Me token still logs in while the account waits for failed logins from elsewhere: a token can't be
	// guessed, and it is the player's own device)
	token := payload.Token != "" && !livestream
	// (Astra review 04, A-03) an attempt holds room in the failure budgets it could use until its outcome is counted
	// (End right after it; the deferred End only covers the other ways out), so attempts that overlap can't all pass this
	// check before the first failure is counted; livestream viewers are never counted, so they only wait
	var wait time.Duration
	var scope limiter.Scope
	var attempt *limiter.Attempt
	if livestream {
		wait, scope = _api.Failures.Blocked(ip, email)
	} else {
		attempt, wait, scope = _api.Failures.Begin(ip, email, token)
		defer _api.Failures.End(attempt)
	}
	if scope == limiter.ScopeBusy {
		logger.Warn(fmt.Sprintf("Login refused from [%s]: as many attempts are running as the failure budgets have room for (account key %s)", ip, accountKey(email)))
		c.JSON(http.StatusOK, models.LoginErrorPayload{ErrorCode: limiter.CodeTooManyRequests, ErrorMessage: limiter.BusyMessage})
		return
	}
	if wait > 0 && !(scope == limiter.ScopeAccountWide && token) {
		logger.Warn(fmt.Sprintf("Login refused from [%s]: still waiting %s after failed logins (%s, account key %s)", ip, wait.Round(time.Second), scopeName(scope), accountKey(email)))
		c.JSON(http.StatusOK, models.LoginErrorPayload{ErrorCode: limiter.CodeTooManyFailures, ErrorMessage: limiter.WaitMessage(wait, scope)})
		return
	}

	// (Astra review 04, X-02) e-mails and account names are plain ASCII (the website's Validator takes nothing else), but
	// MariaDB matches accounts ignoring accents ("héro@..." is "hero@..." to utf8mb3_general_ci) while the limits count
	// the e-mail as typed: each variant was a new account to them and the same account to the password check. Anything
	// else (and an empty one) is refused before any database read, as a wrong e-mail or password, and counted; one
	// longer than any account's (255) is not counted, so the limits never keep a key that long
	if !isLoginName(email) {
		if len(email) <= maxLoginNameLength {
			if wait, scope := _api.loginFailed(ip, email, "an e-mail or account name no account can have"); wait > 0 {
				c.JSON(http.StatusOK, models.LoginErrorPayload{ErrorCode: limiter.CodeTooManyFailures, ErrorMessage: limiter.WaitMessage(wait, scope)})
				return
			}
		}
		c.JSON(http.StatusOK, buildErrorPayloadFromPublicError(serviceerrors.InvalidCredentials()))
		return
	}

	if token {
		_api.loginWithToken(c, payload, ip, email, attempt)
		return
	}

	if _api.GrpcConnection == nil {
		writePublicError(c, serviceerrors.LoginService(
			serviceerrors.CodeLoginServiceUnavailable,
			"LOGIN_SERVICE_UNAVAILABLE",
			fmt.Errorf("grpc connection is nil"),
		))
		return
	}

	grpcClient := login_proto_messages.NewLoginServiceClient(_api.GrpcConnection)

	// (the request's context: a client that leaves stops the work too, not only the deadline; Astra 04 A-05)
	ctx, cancel := context.WithTimeout(c.Request.Context(), loginTimeout)
	defer cancel()
	// (the e-mail the limits count, trimmed: the database matches the same one, Astra 04 X-02)
	res, err := grpcClient.Login(ctx, &login_proto_messages.LoginRequest{Email: email, Password: payload.Password})

	if err != nil {
		if serviceerrors.ClientLeft(c.Request.Context()) {
			// (the player closed the client, or its connection dropped: nobody to answer, and no error, L17; Astra 04
			// round 3, our X-06)
			return
		}
		writePublicError(c, serviceerrors.LoginService(
			serviceerrors.CodeLoginServiceUnavailable,
			"LOGIN_SERVICE_UNAVAILABLE",
			err,
		))
		return
	}

	if res.GetError() != nil {
		if !livestream && res.GetError().GetCode() == uint32(serviceerrors.CodeInvalidCredentials) {
			wait, scope := _api.loginFailed(ip, email, "wrong e-mail or password")
			_api.Failures.End(attempt) // (counted: the room goes back)
			if wait > 0 {
				c.JSON(http.StatusOK, models.LoginErrorPayload{ErrorCode: limiter.CodeTooManyFailures, ErrorMessage: limiter.WaitMessage(wait, scope)})
				return
			}
		}
		c.JSON(http.StatusOK, buildErrorPayloadFromMessage(res))
		return
	}

	if !livestream {
		_api.Failures.Succeeded(ip, email)
		_api.Failures.End(attempt) // (the session and token below need no room)
	}
	response := buildPayloadFromMessage(res, payload)
	response.Session.SessionKey = buildSessionKey(response.Session.SessionKey, _api.authTypeIsPassword(), email, payload.Password)
	_api.setPvpType(&response)
	if payload.Remember && !livestream {
		response.RememberToken = _api.newRememberToken(ctx, res.GetSession().GetSessionKey(), ip, database.PasswordHash(payload.Password))
	}
	if payload.Client == "lunaris" && !livestream && _api.DB != nil {
		if accountID, err := database.AccountIDBySession(ctx, _api.DB, res.GetSession().GetSessionKey()); err == nil {
			_api.setLunarisInfo(ctx, &response, accountID)
		} else if !serviceerrors.ClientLeft(ctx) {
			logger.Error(fmt.Errorf("the Lunaris Client's account block was left out (session not found): %w", err))
		}
	}
	c.JSON(http.StatusOK, response)
}

// setLunarisInfo fills the Lunaris Client's own block (it asks with "client":"lunaris"; the Standard Client never does,
// so its answer stays CipSoft's). Left out when anything fails: the client then simply shows no VIP line or markers.
func (_api *Api) setLunarisInfo(ctx context.Context, response *models.ResponsePayload, accountID uint32) {
	if _api.DB == nil {
		return
	}
	saveTime := "06:00:00"
	if _api.LuaConfigManager != nil {
		if v := _api.LuaConfigManager.GetString("globalServerSaveTime"); v != "" {
			saveTime = v
		}
	}
	dayStart := database.ScheduledServerSave(saveTime, time.Now())
	vipUntil, ready, err := database.LunarisAccountInfo(ctx, _api.DB, accountID, dayStart)
	if err != nil {
		if !serviceerrors.ClientLeft(ctx) { // (a client that left is no error: Astra 04 round 3, X-06)
			logger.Error(fmt.Errorf("the Lunaris Client's account block was left out: %w", err))
		}
		return
	}
	response.Lunaris = &models.LunarisInfo{VipUntil: vipUntil, DailyRewardReady: ready}
}

// loginWithToken: "Remember Me on This Device" (session mode only: the game session is the only key the game sees).
// attempt: the room Begin held for it, given back once the token's check is over (Astra 04 A-03)
func (_api *Api) loginWithToken(c *gin.Context, payload models.RequestPayload, ip, email string, attempt *limiter.Attempt) {
	// (code 32 makes the Lunaris Client forget the device's token; the words say why)
	message := rememberTokenInvalidMessage
	refuse := func() {
		c.JSON(http.StatusOK, models.LoginErrorPayload{ErrorCode: CodeRememberTokenInvalid, ErrorMessage: message})
	}
	if _api.DB == nil || !_api.authTypeIsSession() {
		refuse()
		return
	}

	// (the request's context: a client that leaves before the new token is committed keeps its token as it is)
	ctx, cancel := context.WithTimeout(c.Request.Context(), loginTimeout)
	defer cancel()
	// (Astra 04) the world's name and the characters before the new token is written: a failure there leaves the device
	// the token it has (after the replacement, the client kept its old token and was taken for a copy at its next try).
	// The world's name first, outside the token's transaction (no admin hint: the account isn't known yet)
	if refused := grpc_login_server.CheckGameWorld(nil); refused != nil {
		_api.Failures.End(attempt) // (nothing is counted)
		c.JSON(http.StatusOK, buildErrorPayloadFromMessage(refused))
		return
	}
	var characters []*login_proto_messages.Character
	var refused *login_proto_messages.LoginResponse
	// (the clock, not a time read here: the token's transaction reads it once the device is locked, Astra 04 A-12)
	acc, next, sessionKey, err := database.UseRememberToken(ctx, _api.DB, email, payload.Token, ip, time.Now, func(tx *sql.Tx, acc *database.Account) error {
		characters, refused = grpc_login_server.LoadAccountCharacters(ctx, tx, acc)
		if refused != nil {
			return errLoginRefused
		}
		return nil
	})
	if refused != nil {
		_api.Failures.End(attempt) // (a good token; nothing is counted)
		if serviceerrors.ClientLeft(c.Request.Context()) {
			// (the player closed the client during the character read: nobody to answer, and its refusal was built
			// without an error line; Astra 04 round 3, B-11)
			return
		}
		c.JSON(http.StatusOK, buildErrorPayloadFromMessage(refused))
		return
	}
	if err != nil && c.Request.Context().Err() != nil && !errors.Is(err, database.ErrRememberTokenInvalid) &&
		!errors.Is(err, database.ErrRememberTokenReused) {
		// (the client went away during the token's transaction, which rolled back: nobody to answer, and a player who
		// closes the client is no error, L17; the review of Astra 04's A-11)
		return
	}
	if publicErr, ok := serviceerrors.FromError(err); ok {
		// (Astra 04 A-11) a good token whose game session could not be stored: rolled back with its new token, so the
		// device keeps on the server the token it has (the Lunaris Client still forgets it after this answer: tracker);
		// nothing is counted
		if acc.IsAdmin() {
			publicErr = serviceerrors.WithHint(publicErr, serviceerrors.AdminHint(publicErr.Name))
		}
		writePublicError(c, publicErr)
		return
	}
	if err != nil {
		reason := "unknown or ended remember token"
		if errors.Is(err, database.ErrRememberTokenReused) {
			reason = "a remember token used again after it was replaced: that device's tokens and the account's game sessions end"
			if acc != nil {
				reason += fmt.Sprintf(" (account id %d)", acc.ID)
			}
			message = rememberTokenCopiedMessage
		} else if !errors.Is(err, database.ErrRememberTokenInvalid) {
			writePublicError(c, serviceerrors.LoginService(
				serviceerrors.CodeAccountDataUnavailable,
				"ACCOUNT_DATA_UNAVAILABLE",
				fmt.Errorf("remember token check failed: %w", err),
			))
			return
		}
		// (the account-wide wait is for passwords: a token that failed is answered as a token, so the client forgets it)
		wait, scope := _api.loginFailed(ip, email, reason)
		_api.Failures.End(attempt) // (counted: the room goes back)
		if wait > 0 && scope != limiter.ScopeAccountWide {
			c.JSON(http.StatusOK, models.LoginErrorPayload{ErrorCode: limiter.CodeTooManyFailures, ErrorMessage: limiter.WaitMessage(wait, scope)})
			return
		}
		refuse()
		return
	}
	_api.Failures.End(attempt) // (a good token: the rest of the login needs no room)

	// (Astra 04 A-11) the game session was stored in the token's transaction, with the new token
	res := grpc_login_server.AccountLoginAnswer(acc, characters, sessionKey)
	_api.Failures.Succeeded(ip, email)
	response := buildPayloadFromMessage(res, payload)
	_api.setPvpType(&response)
	response.RememberToken = next
	if payload.Client == "lunaris" {
		_api.setLunarisInfo(ctx, &response, acc.ID)
	}
	c.JSON(http.StatusOK, response)
}

// newRememberToken makes a device token for the account a login just made a game session for ("" when it can't).
// authHash: the hash of the password this login was checked with (no token if the account's password changed since).
func (_api *Api) newRememberToken(ctx context.Context, sessionKey, ip, authHash string) string {
	if _api.DB == nil {
		return ""
	}
	if !_api.authTypeIsSession() {
		logger.Warn("Remember Me on This Device needs authType = \"session\" in config.lua: no token made")
		return ""
	}
	accountID, err := database.AccountIDBySession(ctx, _api.DB, sessionKey)
	if err != nil {
		if !serviceerrors.ClientLeft(ctx) { // (a client that left is no error: Astra 04 round 3, X-06)
			logger.Error(fmt.Errorf("remember token not made (session not found): %w", err))
		}
		return ""
	}
	token, err := database.CreateRememberToken(ctx, _api.DB, accountID, ip, time.Now, authHash)
	if err != nil {
		if !serviceerrors.ClientLeft(ctx) {
			logger.Error(fmt.Errorf("remember token not made: %w", err))
		}
		return ""
	}
	return token
}

// loginFailed counts a failed login and logs one line: the address, the reason and a short key of the e-mail (never the
// e-mail, a password or a token); fail2ban's jail reads its own file (FailLog), written from the address alone
func (_api *Api) loginFailed(ip, email, reason string) (time.Duration, limiter.Scope) {
	wait, scope := _api.Failures.Failed(ip, email)
	line := fmt.Sprintf("Failed login from [%s]: %s (account key %s)", ip, reason, accountKey(email))
	if wait > 0 {
		line += fmt.Sprintf("; now waits %s (%s)", wait.Round(time.Second), scopeName(scope))
	}
	logger.Warn(line)
	if err := _api.FailLog.Record(ip, time.Now()); err != nil {
		logger.Error(err)
	}
	return wait, scope
}

// maxLoginNameLength: accounts.email is VARCHAR(255) (account names are 32 at most)
const maxLoginNameLength = 255

// isLoginName: an e-mail or account name as the website makes them, printable ASCII without spaces, not empty and no
// longer than the database keeps (Astra 04 X-02)
func isLoginName(s string) bool {
	if s == "" || len(s) > maxLoginNameLength {
		return false
	}
	for i := 0; i < len(s); i++ {
		if s[i] < 0x21 || s[i] > 0x7e {
			return false
		}
	}
	return true
}

// accountKey: the first 8 hex digits of the SHA-256 of the e-mail as typed (lower case), enough to match repeated tries
func accountKey(email string) string {
	return database.HashToken(strings.ToLower(strings.TrimSpace(email)))[:8]
}

func scopeName(scope limiter.Scope) string {
	switch scope {
	case limiter.ScopeAddress:
		return "the address"
	case limiter.ScopeAccountWide:
		return "this account from addresses that never logged in to it"
	}
	return "this account from this address"
}

func (api *Api) authTypeIsPassword() bool {
	if api == nil || api.LuaConfigManager == nil {
		return false
	}
	return api.LuaConfigManager.GetString("authType") == "password"
}

func (api *Api) authTypeIsSession() bool {
	if api == nil || api.LuaConfigManager == nil {
		return false
	}
	return api.LuaConfigManager.GetString("authType") == "session"
}

// setPvpType: the world's PvP type for the clients' character list, from config.lua's worldType (the 15.x login's
// pvptype: 0 Open PvP, 1 Optional PvP, 2 Hardcore PvP; it was always 0, so our Optional PvP world showed "Open PvP")
func (api *Api) setPvpType(response *models.ResponsePayload) {
	var pvp uint32
	if api != nil && api.LuaConfigManager != nil {
		switch strings.ToLower(api.LuaConfigManager.GetString("worldType")) {
		case "no-pvp":
			pvp = 1
		case "pvp-enforced":
			pvp = 2
		}
	}
	for i := range response.PlayData.Worlds {
		response.PlayData.Worlds[i].PvpType = pvp
	}
}

func buildSessionKey(defaultSessionKey string, authTypeIsPassword bool, email, password string) string {
	if !authTypeIsPassword {
		return defaultSessionKey
	}

	return fmt.Sprintf("%s\n%s", email, password)
}

func buildPayloadFromMessage(msg *login_proto_messages.LoginResponse, request models.RequestPayload) models.ResponsePayload {
	return models.ResponsePayload{
		DeviceCookie: request.DeviceCookie,
		LoginEmail:   request.Email,
		PlayData: models.PlayData{
			Worlds:     models.LoadWorldsFromMessage(msg.PlayData.Worlds),
			Characters: models.LoadCharactersFromMessage(msg.PlayData.Characters),
		},
		Session: models.LoadSessionFromMessage(msg.GetSession()),
	}
}

func buildErrorPayloadFromMessage(msg *login_proto_messages.LoginResponse) models.LoginErrorPayload {
	return models.LoginErrorPayload{
		ErrorCode:    int(msg.Error.Code),
		ErrorMessage: msg.Error.Message,
	}
}

func buildTemporaryErrorPayload() models.LoginErrorPayload {
	return models.LoginErrorPayload{
		ErrorCode:    temporaryErrorCode,
		ErrorMessage: temporaryErrorMessage,
	}
}

func buildErrorPayloadFromPublicError(err *serviceerrors.PublicError) models.LoginErrorPayload {
	return models.LoginErrorPayload{
		ErrorCode:    err.Code,
		ErrorMessage: serviceerrors.MessageWithHint(err),
	}
}

func writePublicError(c *gin.Context, err *serviceerrors.PublicError) {
	if err.Cause != nil {
		logger.Error(err)
	}
	c.JSON(http.StatusOK, buildErrorPayloadFromPublicError(err))
}
