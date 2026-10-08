package grpc_login_server

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
	"time"

	"github.com/opentibiabr/login-server/src/api/models"
	"github.com/opentibiabr/login-server/src/configs"
	"github.com/opentibiabr/login-server/src/database"
	"github.com/opentibiabr/login-server/src/grpc/login_proto_messages"
	"github.com/opentibiabr/login-server/src/logger"
	"github.com/opentibiabr/login-server/src/serviceerrors"
	"github.com/sirupsen/logrus"
)

const DefaultLoginErrorCode = 3
const configurationErrorMessage = "Game world configuration error. Please contact support. Error: %s (LS-%d)."
const livestreamUnavailableMessage = "No active livestream casters found, or livestream login is disabled."

func (ls *GrpcServer) Login(ctx context.Context, in *login_proto_messages.LoginRequest) (*login_proto_messages.LoginResponse, error) {
	if database.IsLivestreamLogin(in.Email) {
		return ls.loginLivestream(ctx, in.Password)
	}

	// LunarisOT (Astra 04 A-05): the login's context, its deadline from the HTTP side
	acc, err := database.LoadAccount(ctx, in.Email, in.Password, ls.DB)
	if err != nil {
		return loginErrorResponse(ctx, err, false), nil
	}

	return BuildAccountLogin(ctx, ls.DB, acc), nil
}

// BuildAccountLogin answers the login of an account checked by its password (Login): the world, its characters and a new
// game session. LunarisOT (Astra 04): the HTTP API's "Remember Me on This Device" login runs the same steps around its
// token's transaction: CheckGameWorld before it, LoadAccountCharacters inside it, and AccountLoginAnswer after it (its
// game session is stored in that transaction, A-11).
func BuildAccountLogin(ctx context.Context, db *sql.DB, acc *database.Account) *login_proto_messages.LoginResponse {
	if refused := CheckGameWorld(acc); refused != nil {
		return refused
	}
	characters, refused := LoadAccountCharacters(ctx, db, acc)
	if refused != nil {
		return refused
	}
	return FinishAccountLogin(ctx, db, acc, characters)
}

// CheckGameWorld: the login server's SERVER_NAME is Canary's serverName (an answer to send back when it isn't; the admin
// hint for an admin's account only, none for a nil one). LunarisOT (Astra 04): a Remember Me login checks it before its
// token's transaction, so reading config.lua never holds the token's and the account's row locks.
func CheckGameWorld(acc *database.Account) *login_proto_messages.LoginResponse {
	if err := configs.ValidateGameServerName(configs.GetGameServerConfigs()); err != nil {
		logger.Error(err)
		configErr := toConfigurationError(err)
		return buildConfigurationErrorResponse(configErr, acc.IsAdmin())
	}
	return nil
}

// LoadAccountCharacters: the account's characters (an answer to send back when they can't be read). LunarisOT (Astra 04):
// a Remember Me login reads them inside its token's transaction (q), before its new token is committed, so a failure
// here leaves the device the token it has; it used to come after the commit, and the client, which never got the new
// token, was taken for a copy at its next try.
func LoadAccountCharacters(ctx context.Context, q database.Queryer, acc *database.Account) ([]*login_proto_messages.Character, *login_proto_messages.LoginResponse) {
	characters, err := database.LoadPlayers(ctx, q, acc) // LunarisOT (Astra 04 A-05): with the login's context
	if err != nil {
		return nil, loginErrorResponse(ctx, err, acc.IsAdmin())
	}
	return characters, nil
}

// FinishAccountLogin: the login's game session and its answer, once CheckGameWorld and LoadAccountCharacters have worked
func FinishAccountLogin(ctx context.Context, db *sql.DB, acc *database.Account, characters []*login_proto_messages.Character) *login_proto_messages.LoginResponse {
	sessionKey, err := acc.CreateSession(ctx, db)
	if err != nil {
		return loginErrorResponse(ctx, err, acc.IsAdmin())
	}
	return AccountLoginAnswer(acc, characters, sessionKey)
}

// AccountLoginAnswer: the answer of a login whose game session is stored (LunarisOT: split from FinishAccountLogin for
// the Remember Me login, which stores its session with its new token, Astra 04 A-11)
func AccountLoginAnswer(acc *database.Account, characters []*login_proto_messages.Character, sessionKey string) *login_proto_messages.LoginResponse {
	session := acc.GetGrpcSession(sessionKey)
	if configs.IsFreePremium() {
		database.ApplyFreePremium(session, time.Now())
	}

	res := login_proto_messages.LoginResponse{
		PlayData: &login_proto_messages.PlayData{
			Characters: characters,
			Worlds:     models.BuildWorldsMessage(configs.GetGameServerConfigs()),
		},
		Session: session,
	}

	logger.WithFields(logrus.Fields{
		"0": "gRPC",
		"1": "login",
	}).Debug("processed")

	return &res
}

func buildLoginErrorResponse(err error, includeAdminHint bool) *login_proto_messages.LoginResponse {
	return loginErrorResponse(context.TODO(), err, includeAdminHint)
}

// loginErrorResponse: buildLoginErrorResponse with the login's context (LunarisOT, Astra 04 round 3, B-11): a login whose
// client left writes no error line (its cancelled read is no error: L17; serviceerrors.ClientLeft); every other cause
// still does
func loginErrorResponse(ctx context.Context, err error, includeAdminHint bool) *login_proto_messages.LoginResponse {
	publicErr, ok := serviceerrors.FromError(err)
	if !ok {
		publicErr = serviceerrors.LoginService(
			serviceerrors.CodeLoginServiceUnavailable,
			"LOGIN_SERVICE_UNAVAILABLE",
			err,
		)
	}

	if publicErr.Cause != nil && !serviceerrors.ClientLeft(ctx) {
		logger.Error(publicErr)
	}
	if includeAdminHint {
		publicErr = serviceerrors.WithHint(publicErr, serviceerrors.AdminHint(publicErr.Name))
	}

	return &login_proto_messages.LoginResponse{
		Error: &login_proto_messages.Error{
			Code:    uint32(publicErr.Code),
			Message: serviceerrors.MessageWithHint(publicErr),
		},
	}
}

func buildConfigurationErrorResponse(configErr *configs.ConfigurationError, includeAdminHint bool) *login_proto_messages.LoginResponse {
	publicErr := &serviceerrors.PublicError{
		Code:    configErr.Code,
		Name:    configErr.Name,
		Message: fmt.Sprintf(configurationErrorMessage, configErr.Name, configErr.Code),
	}
	if includeAdminHint {
		publicErr = serviceerrors.WithHint(publicErr, serviceerrors.AdminHint(configErr.Name))
	}

	return &login_proto_messages.LoginResponse{
		Error: &login_proto_messages.Error{
			Code:    uint32(configErr.Code),
			Message: serviceerrors.MessageWithHint(publicErr),
		},
	}
}

func toConfigurationError(err error) *configs.ConfigurationError {
	var configErr *configs.ConfigurationError
	if errors.As(err, &configErr) {
		return configErr
	}

	return &configs.ConfigurationError{
		Code:    configs.ConfigErrorCodeUnknown,
		Name:    configs.ConfigErrorUnknown,
		Message: err.Error(),
		Cause:   err,
	}
}

func (ls *GrpcServer) loginLivestream(ctx context.Context, password string) (*login_proto_messages.LoginResponse, error) {
	characters, err := database.LoadLivestreamCasters(ctx, ls.DB)
	if err != nil {
		if !serviceerrors.ClientLeft(ctx) { // LunarisOT (Astra 04 round 3, X-06's sweep): a client that left is no error
			logger.Error(err)
		}
		if errors.Is(err, database.ErrLivestreamCastersUnavailable) {
			return buildLivestreamUnavailableResponse(), nil
		}
		return nil, err
	}

	if len(characters) == 0 {
		return buildLivestreamUnavailableResponse(), nil
	}

	return &login_proto_messages.LoginResponse{
		PlayData: &login_proto_messages.PlayData{
			Characters: characters,
			Worlds:     models.BuildWorldsMessage(configs.GetGameServerConfigs()),
		},
		Session: buildLivestreamSession(password),
	}, nil
}

func buildLivestreamUnavailableResponse() *login_proto_messages.LoginResponse {
	return &login_proto_messages.LoginResponse{
		Error: &login_proto_messages.Error{
			Code:    DefaultLoginErrorCode,
			Message: livestreamUnavailableMessage,
		},
	}
}

func buildLivestreamSession(password string) *login_proto_messages.Session {
	return &login_proto_messages.Session{
		IsPremium:    false,
		PremiumUntil: 0,
		SessionKey:   database.LivestreamSessionAccount + "\n" + password,
		LastLogin:    0,
	}
}
