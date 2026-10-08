package api

// LunarisOT (client launch chat, 2026-10-04): the login's limits, refusals, PvP type and "Remember Me on This Device".

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"net"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/DATA-DOG/go-sqlmock"
	"github.com/gin-gonic/gin"
	"github.com/opentibiabr/login-server/src/api/limiter"
	"github.com/opentibiabr/login-server/src/api/models"
	"github.com/opentibiabr/login-server/src/configs"
	"github.com/opentibiabr/login-server/src/database"
	"github.com/opentibiabr/login-server/src/grpc/login_proto_messages"
	"github.com/opentibiabr/login-server/src/serviceerrors"
	"github.com/stretchr/testify/assert"
	"golang.org/x/time/rate"
	"google.golang.org/grpc"
	"google.golang.org/grpc/test/bufconn"
)

// a login service that counts its calls and answers each password with a fixed response
type countingLoginService struct {
	login_proto_messages.UnimplementedLoginServiceServer
	mu      sync.Mutex
	calls   int
	byEmail map[string]*login_proto_messages.LoginResponse
}

func (svc *countingLoginService) Login(_ context.Context, in *login_proto_messages.LoginRequest) (*login_proto_messages.LoginResponse, error) {
	svc.mu.Lock()
	defer svc.mu.Unlock()
	svc.calls++
	if in.Password == "right-password" {
		if res, ok := svc.byEmail[in.Email]; ok {
			return res, nil
		}
	}
	return &login_proto_messages.LoginResponse{Error: &login_proto_messages.Error{
		Code:    uint32(serviceerrors.CodeInvalidCredentials),
		Message: "Account email or password is not correct.",
	}}, nil
}

func (svc *countingLoginService) count() int {
	svc.mu.Lock()
	defer svc.mu.Unlock()
	return svc.calls
}

func newCountingClient(t *testing.T, svc *countingLoginService) *grpc.ClientConn {
	t.Helper()
	listener := bufconn.Listen(1024 * 1024)
	server := grpc.NewServer()
	login_proto_messages.RegisterLoginServiceServer(server, svc)
	go func() { _ = server.Serve(listener) }()
	ctx, cancel := context.WithTimeout(context.Background(), time.Second)
	conn, err := grpc.DialContext(ctx, "bufnet",
		grpc.WithContextDialer(func(_ context.Context, _ string) (net.Conn, error) { return listener.Dial() }),
		grpc.WithInsecure(), grpc.WithBlock())
	cancel()
	if err != nil {
		t.Fatalf("grpc client: %v", err)
	}
	t.Cleanup(func() {
		_ = conn.Close()
		server.Stop()
		_ = listener.Close()
	})
	return conn
}

func luaConfig(t *testing.T, text string) *configs.LuaConfigManager {
	t.Helper()
	path := filepath.Join(t.TempDir(), "config.lua")
	assert.NoError(t, os.WriteFile(path, []byte(text), 0o600))
	manager, err := configs.NewLuaConfigManager(path)
	assert.NoError(t, err)
	return manager
}

func okResponse(sessionKey string) *login_proto_messages.LoginResponse {
	return &login_proto_messages.LoginResponse{
		Session: &login_proto_messages.Session{SessionKey: sessionKey},
		PlayData: &login_proto_messages.PlayData{
			Worlds: []*login_proto_messages.World{{Id: 0, Name: "LunarisOT"}},
		},
	}
}

func post(router *gin.Engine, body string, remote string) map[string]interface{} {
	request := httptest.NewRequest(http.MethodPost, "/login", strings.NewReader(body))
	if remote != "" {
		request.RemoteAddr = remote
	}
	recorder := httptest.NewRecorder()
	router.ServeHTTP(recorder, request)
	var out map[string]interface{}
	_ = json.Unmarshal(recorder.Body.Bytes(), &out)
	out["_status"] = float64(recorder.Code)
	return out
}

func loginBody(email, password string) string {
	b, _ := json.Marshal(models.RequestPayload{Type: "login", Email: email, Password: password})
	return string(b)
}

func newTestRouter(api *Api) *gin.Engine {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	router.POST("/login", api.login)
	return router
}

func TestUnreadableRequestsAreAnsweredWithHTTP200(t *testing.T) {
	router := newTestRouter(&Api{})
	out := post(router, "{not json", "")
	assert.Equal(t, float64(http.StatusOK), out["_status"], "a non-200 made the old clients retry over plain HTTP")
	assert.Equal(t, float64(CodeBadRequest), out["errorCode"])

	big := `{"type":"login","email":"x@example.com","password":"` + strings.Repeat("a", maxLoginBodyBytes) + `"}`
	out = post(router, big, "")
	assert.Equal(t, float64(http.StatusOK), out["_status"])
	assert.Equal(t, float64(CodeBadRequest), out["errorCode"], "bodies over 8 KiB are not read")
}

func TestFailedLoginsWaitThenStopReachingTheAccountCheck(t *testing.T) {
	svc := &countingLoginService{byEmail: map[string]*login_proto_messages.LoginResponse{"hero@example.com": okResponse("s1")}}
	api := &Api{GrpcConnection: newCountingClient(t, svc), Failures: limiter.NewFailureLimiter()}
	router := newTestRouter(api)

	for i := 1; i <= 4; i++ {
		out := post(router, loginBody("hero@example.com", "wrong"), "203.0.113.7:5000")
		assert.Equal(t, float64(serviceerrors.CodeInvalidCredentials), out["errorCode"], "try %d", i)
	}
	out := post(router, loginBody("hero@example.com", "wrong"), "203.0.113.7:5000")
	assert.Equal(t, float64(limiter.CodeTooManyFailures), out["errorCode"], "the 5th failure starts a wait")
	assert.Equal(t, "Too many failed logins for this account. Please wait 1 minute, then try again.", out["errorMessage"])
	assert.Equal(t, 5, svc.count())

	out = post(router, loginBody("hero@example.com", "right-password"), "203.0.113.7:5000")
	assert.Equal(t, float64(limiter.CodeTooManyFailures), out["errorCode"], "even the right password waits")
	assert.Equal(t, 5, svc.count(), "a waiting login never reaches the account check")

	out = post(router, loginBody("hero@example.com", "right-password"), "198.51.100.4:5000")
	assert.Nil(t, out["errorCode"], "the same account from another address is not held up")
	assert.Equal(t, 6, svc.count())
}

func TestASuccessfulLoginClearsTheAccountsFailures(t *testing.T) {
	svc := &countingLoginService{byEmail: map[string]*login_proto_messages.LoginResponse{"hero@example.com": okResponse("s1")}}
	api := &Api{GrpcConnection: newCountingClient(t, svc), Failures: limiter.NewFailureLimiter()}
	router := newTestRouter(api)

	for i := 0; i < 4; i++ {
		post(router, loginBody("hero@example.com", "wrong"), "203.0.113.7:5000")
	}
	out := post(router, loginBody("hero@example.com", "right-password"), "203.0.113.7:5000")
	assert.Nil(t, out["errorCode"])
	out = post(router, loginBody("hero@example.com", "wrong"), "203.0.113.7:5000")
	assert.Equal(t, float64(serviceerrors.CodeInvalidCredentials), out["errorCode"], "counting started again: no wait at the next failure")
}

func TestLivestreamViewersAreNotCounted(t *testing.T) {
	svc := &countingLoginService{byEmail: map[string]*login_proto_messages.LoginResponse{}}
	api := &Api{GrpcConnection: newCountingClient(t, svc), Failures: limiter.NewFailureLimiter()}
	router := newTestRouter(api)
	for i := 0; i < 8; i++ {
		post(router, loginBody(database.LivestreamSessionAccount, "any"), "203.0.113.7:5000")
	}
	wait, _ := api.Failures.Blocked("203.0.113.7", database.LivestreamSessionAccount)
	assert.Zero(t, wait)
}

func TestPvpTypeComesFromWorldType(t *testing.T) {
	for worldType, want := range map[string]float64{"pvp": 0, "no-pvp": 1, "pvp-enforced": 2} {
		svc := &countingLoginService{byEmail: map[string]*login_proto_messages.LoginResponse{"hero@example.com": okResponse("s1")}}
		api := &Api{GrpcConnection: newCountingClient(t, svc), LuaConfigManager: luaConfig(t, fmt.Sprintf("worldType = %q\n", worldType))}
		out := post(newTestRouter(api), loginBody("hero@example.com", "right-password"), "")
		world := out["playdata"].(map[string]interface{})["worlds"].([]interface{})[0].(map[string]interface{})
		assert.Equal(t, want, world["pvptype"], worldType)
	}
}

func TestTokenLoginsNeedSessionMode(t *testing.T) {
	db, _, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	b, _ := json.Marshal(models.RequestPayload{Type: "login", Email: "hero@example.com", Token: strings.Repeat("a", 64)})
	for _, config := range []string{"", "authType = \"password\"\n"} {
		api := &Api{DB: db}
		if config != "" {
			api.LuaConfigManager = luaConfig(t, config)
		}
		out := post(newTestRouter(api), string(b), "")
		assert.Equal(t, float64(CodeRememberTokenInvalid), out["errorCode"])
		assert.Equal(t, "Please log in with your password again.", out["errorMessage"])
	}
}

func TestRememberMeGivesATokenOnlyWhenAsked(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	svc := &countingLoginService{byEmail: map[string]*login_proto_messages.LoginResponse{"hero@example.com": okResponse("session-key-1")}}
	api := &Api{GrpcConnection: newCountingClient(t, svc), DB: db, LuaConfigManager: luaConfig(t, "authType = \"session\"\n")}
	router := newTestRouter(api)

	out := post(router, loginBody("hero@example.com", "right-password"), "")
	_, has := out["remembertoken"]
	assert.False(t, has, "no token unless the box is ticked")

	mock.ExpectQuery(regexp.QuoteMeta("SELECT `account_id` FROM `account_sessions` WHERE `id` = ?")).
		WithArgs(database.HashToken("session-key-1")).WillReturnRows(sqlmock.NewRows([]string{"account_id"}).AddRow(uint32(7)))
	mock.ExpectBegin()
	mock.ExpectQuery(regexp.QuoteMeta("SELECT `password` FROM `accounts` WHERE `id` = ? FOR UPDATE")).WithArgs(uint32(7)).
		WillReturnRows(sqlmock.NewRows([]string{"password"}).AddRow(database.PasswordHash("right-password")))
	mock.ExpectQuery(regexp.QuoteMeta("SELECT `id` FROM `lunaris_login_tokens` WHERE `account_id` = ?")).WithArgs(uint32(7), sqlmock.AnyArg()).
		WillReturnRows(sqlmock.NewRows([]string{"id"}))
	// (the account's marks: at most 20 kept, Astra 04 B-10's review)
	mock.ExpectQuery(regexp.QuoteMeta("SELECT `id` FROM `lunaris_login_tokens` WHERE `account_id` = ? AND `expires` < ?")).WithArgs(uint32(7), sqlmock.AnyArg()).
		WillReturnRows(sqlmock.NewRows([]string{"id"}))
	mock.ExpectExec(regexp.QuoteMeta("INSERT INTO `lunaris_login_tokens`")).WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectCommit()

	b, _ := json.Marshal(models.RequestPayload{Type: "login", Email: "hero@example.com", Password: "right-password", Remember: true})
	out = post(router, string(b), "")
	assert.Regexp(t, `^[0-9a-f]{64}$`, out["remembertoken"])
	assert.Equal(t, "session-key-1", out["session"].(map[string]interface{})["sessionkey"], "session mode: the random key, never the password")
	assert.NoError(t, mock.ExpectationsWereMet())

	// security review 2026-10-04: the password changed on the website between the login's check and the token: none
	mock.ExpectQuery(regexp.QuoteMeta("SELECT `account_id` FROM `account_sessions` WHERE `id` = ?")).
		WithArgs(database.HashToken("session-key-1")).WillReturnRows(sqlmock.NewRows([]string{"account_id"}).AddRow(uint32(7)))
	mock.ExpectBegin()
	mock.ExpectQuery(regexp.QuoteMeta("SELECT `password` FROM `accounts` WHERE `id` = ? FOR UPDATE")).WithArgs(uint32(7)).
		WillReturnRows(sqlmock.NewRows([]string{"password"}).AddRow(database.PasswordHash("a-new-password")))
	mock.ExpectRollback()
	out = post(router, string(b), "")
	_, has = out["remembertoken"]
	assert.False(t, has, "no token outlives a password change")
	assert.NoError(t, mock.ExpectationsWereMet())
}

// security review 2026-10-04: failed logins at one account from many addresses
func TestAccountWideWaitSparesKnownAddressesAndTokens(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()
	svc := &countingLoginService{byEmail: map[string]*login_proto_messages.LoginResponse{"hero@example.com": okResponse("s1")}}
	api := &Api{GrpcConnection: newCountingClient(t, svc), DB: db, LuaConfigManager: luaConfig(t, "authType = \"session\"\n"),
		Failures: limiter.NewFailureLimiter()}
	router := newTestRouter(api)

	assert.Nil(t, post(router, loginBody("hero@example.com", "right-password"), "198.51.100.200:5000")["errorCode"], "the player's own connection")
	var out map[string]interface{}
	for i := 1; i <= limiter.WideMaxFailures; i++ {
		out = post(router, loginBody("hero@example.com", "guess"), fmt.Sprintf("203.0.113.%d:5000", i))
	}
	assert.Equal(t, float64(limiter.CodeTooManyFailures), out["errorCode"], "the 20th failure within an hour, each from its own address")
	calls := svc.count()

	out = post(router, loginBody("hero@example.com", "right-password"), "192.0.2.77:5000")
	assert.Equal(t, float64(limiter.CodeTooManyFailures), out["errorCode"], "a new address waits, even with the right password")
	assert.Equal(t, calls, svc.count(), "and never reaches the account check")
	out = post(router, loginBody("someone.else@example.com", "guess"), "192.0.2.77:5000")
	assert.Equal(t, float64(serviceerrors.CodeInvalidCredentials), out["errorCode"], "other accounts are not held up")
	out = post(router, loginBody("hero@example.com", "right-password"), "198.51.100.200:5000")
	assert.Nil(t, out["errorCode"], "the player's own connection still gets in")

	// a Remember Me token from a new address is checked (an unknown one here: refused as a token, code 32)
	token := strings.Repeat("ab", 32)
	mock.ExpectBegin()
	mock.ExpectQuery(regexp.QuoteMeta("WHERE t.`id` = ? FOR UPDATE")).WithArgs(database.HashToken(token)).WillReturnRows(sqlmock.NewRows([]string{"id"}))
	mock.ExpectQuery(regexp.QuoteMeta("WHERE t.`previous_id` = ? FOR UPDATE")).WithArgs(database.HashToken(token)).WillReturnRows(sqlmock.NewRows([]string{"id"}))
	mock.ExpectQuery(regexp.QuoteMeta("WHERE t.`chain` = ? FOR UPDATE")).WithArgs(token[:32]).WillReturnRows(sqlmock.NewRows([]string{"id"}))
	mock.ExpectRollback()
	b, _ := json.Marshal(models.RequestPayload{Type: "login", Email: "hero@example.com", Token: token})
	out = post(router, string(b), "192.0.2.78:5000")
	assert.Equal(t, float64(CodeRememberTokenInvalid), out["errorCode"], "the token was looked at, not refused by the wait")
	assert.NoError(t, mock.ExpectationsWereMet())
}

// security review 2026-10-04: fail2ban reads only lines this server writes from a parsed address
func TestFailLogHasOnlyParsedAddresses(t *testing.T) {
	svc := &countingLoginService{byEmail: map[string]*login_proto_messages.LoginResponse{}}
	path := filepath.Join(t.TempDir(), "logs", "failed-logins.log")
	api := &Api{GrpcConnection: newCountingClient(t, svc), Failures: limiter.NewFailureLimiter(), FailLog: &limiter.FailLog{Path: path}}
	router := newTestRouter(api)

	post(router, `{"type":"x Failed login from [198.51.100.23]: x"}`, "203.0.113.40:5000")
	_, err := os.Stat(path)
	assert.True(t, os.IsNotExist(err), "an unknown request type writes nothing fail2ban reads")

	post(router, loginBody("hero@example.com", "wrong"), "203.0.113.41:5000")
	post(router, loginBody("hero@example.com", "wrong"), "127.0.0.1:5000")
	post(router, loginBody("hero@example.com", "wrong"), "[2001:db8::7]:5000")
	data, err := os.ReadFile(path)
	assert.NoError(t, err)
	lines := strings.Split(strings.TrimRight(string(data), "\n"), "\n")
	assert.Len(t, lines, 2, "the computer itself is not written")
	assert.Regexp(t, `^\d{4}-\d\d-\d\d \d\d:\d\d:\d\d failed-login 203\.0\.113\.41$`, lines[0])
	assert.Regexp(t, `^\d{4}-\d\d-\d\d \d\d:\d\d:\d\d failed-login 2001:db8::7$`, lines[1])

	assert.Equal(t, "x?failed?login?from?...", safeWord("x Failed login from [198.51.100.23]: x", 20))
	assert.Equal(t, "cacheinfo", safeWord("cacheinfo", 24))
	assert.NotContains(t, safeWord("a]b[c:d e", 24), "[")
}

func TestTheRequestLimiterAnswersWithHTTP200(t *testing.T) {
	gin.SetMode(gin.TestMode)
	ipLimiter := &limiter.IPRateLimiter{Visitors: map[string]*limiter.Visitor{}, Mu: &sync.RWMutex{}}
	ipLimiter.Configs = configs.RateLimiter{Burst: 1, Rate: rate.Limit(0.001)}
	router := gin.New()
	router.Use(ipLimiter.Limit())
	router.POST("/login", (&Api{}).login)

	post(router, `{"type":"newsviewed"}`, "")
	out := post(router, `{"type":"newsviewed"}`, "")
	assert.Equal(t, float64(http.StatusOK), out["_status"])
	assert.Equal(t, float64(limiter.CodeTooManyRequests), out["errorCode"])
}

func TestForwardedAddressIsBelievedOnlyFromThisComputer(t *testing.T) {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	assert.NoError(t, router.SetTrustedProxies([]string{"127.0.0.1", "::1"}))
	var seen string
	router.GET("/ip", func(c *gin.Context) { seen = c.ClientIP() })

	request := httptest.NewRequest(http.MethodGet, "/ip", bytes.NewBuffer(nil))
	request.RemoteAddr = "198.51.100.4:4000"
	request.Header.Set("X-Forwarded-For", "203.0.113.99")
	router.ServeHTTP(httptest.NewRecorder(), request)
	assert.Equal(t, "198.51.100.4", seen, "a made-up X-Forwarded-For from outside is ignored")

	request = httptest.NewRequest(http.MethodGet, "/ip", bytes.NewBuffer(nil))
	request.RemoteAddr = "127.0.0.1:4000"
	request.Header.Set("X-Forwarded-For", "203.0.113.99")
	router.ServeHTTP(httptest.NewRecorder(), request)
	assert.Equal(t, "203.0.113.99", seen, "nginx on this computer hands over the player's address")
}
