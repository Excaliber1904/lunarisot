package api

// LunarisOT (Astra review 04, A-05): a login's work ends with its request (a client that leaves), not only at the
// 10-second deadline; before, both handlers ran on their own background context.

import (
	"context"
	"encoding/json"
	"errors"
	"net"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"testing"
	"time"

	"github.com/DATA-DOG/go-sqlmock"
	"github.com/opentibiabr/login-server/src/api/limiter"
	"github.com/opentibiabr/login-server/src/api/models"
	"github.com/opentibiabr/login-server/src/grpc/login_proto_messages"
	"github.com/opentibiabr/login-server/src/logger"
	"github.com/opentibiabr/login-server/src/serviceerrors"
	"github.com/sirupsen/logrus"
	"github.com/stretchr/testify/assert"
	"google.golang.org/grpc"
	"google.golang.org/grpc/test/bufconn"
)

func TestALeavingClientEndsItsLogin(t *testing.T) {
	svc := &gatedLoginService{gate: make(chan struct{})} // never opened: the password check waits for its context
	defer close(svc.gate)
	api := &Api{GrpcConnection: newGatedClient(t, svc), Failures: limiter.NewFailureLimiter()}
	router := newTestRouter(api)

	ctx, cancel := context.WithCancel(context.Background())
	request := httptest.NewRequest(http.MethodPost, "/login", strings.NewReader(loginBody("hero@example.com", "guess"))).WithContext(ctx)
	request.RemoteAddr = "203.0.113.7:5000"
	time.AfterFunc(200*time.Millisecond, cancel) // the client leaves
	done := make(chan struct{})
	go func() {
		router.ServeHTTP(httptest.NewRecorder(), request)
		close(done)
	}()
	select {
	case <-done:
	case <-time.After(3 * time.Second):
		t.Fatal("the login still ran 3 seconds after its client left (it waited for the 10-second deadline)")
	}
	assert.Equal(t, int32(1), svc.reached.Load(), "it had reached the password check")
	wait, _ := api.Failures.Blocked("203.0.113.7", "hero@example.com")
	assert.Zero(t, wait, "a login its client left is not a failed login")
}

// Astra 04 round 3 (our X-06): a player who closes the client during a password login is no error (L17). The gRPC call
// ended with the request, and its error was written as LOGIN_SERVICE_UNAVAILABLE; on launch night such lines would bury
// the real ones. Nobody is answered, and the log stays quiet
func TestALeavingClientLogsNoError(t *testing.T) {
	logPath := filepath.Join(t.TempDir(), "login-server.txt")
	logger.Init(logrus.InfoLevel, logPath)
	t.Cleanup(func() { logger.Init(logrus.InfoLevel) })
	svc := &gatedLoginService{gate: make(chan struct{})}
	defer close(svc.gate)
	api := &Api{GrpcConnection: newGatedClient(t, svc), Failures: limiter.NewFailureLimiter()}

	ctx, cancel := context.WithCancel(context.Background())
	request := httptest.NewRequest(http.MethodPost, "/login", strings.NewReader(loginBody("hero@example.com", "guess"))).WithContext(ctx)
	request.RemoteAddr = "203.0.113.7:5000"
	time.AfterFunc(200*time.Millisecond, cancel) // the client leaves
	recorder := httptest.NewRecorder()
	newTestRouter(api).ServeHTTP(recorder, request)

	assert.Equal(t, int32(1), svc.reached.Load(), "it had reached the password check")
	assert.Empty(t, recorder.Body.String(), "nobody to answer")
	written, _ := os.ReadFile(logPath)
	assert.NotContains(t, string(written), "ERRO", "no error line: %s", written)
}

// logToFile: the login server's log goes to a file of the test's own (put back at its end)
func logToFile(t *testing.T) string {
	t.Helper()
	logPath := filepath.Join(t.TempDir(), "login-server.txt")
	logger.Init(logrus.InfoLevel, logPath)
	t.Cleanup(func() { logger.Init(logrus.InfoLevel) })
	return logPath
}

// X-06's review: the quiet return is for a client that left, never for a broken login service: a player still waiting
// is answered LOGIN_SERVICE_UNAVAILABLE, and the error line is written
func TestABrokenLoginServiceIsAnsweredAndLogged(t *testing.T) {
	logPath := logToFile(t)
	listener := bufconn.Listen(1024)
	_ = listener.Close() // (no login service behind it)
	conn, err := grpc.Dial("bufnet", grpc.WithContextDialer(func(context.Context, string) (net.Conn, error) { return listener.Dial() }), grpc.WithInsecure())
	assert.NoError(t, err)
	defer conn.Close()

	out := post(newTestRouter(&Api{GrpcConnection: conn, Failures: limiter.NewFailureLimiter()}), loginBody("hero@example.com", "guess"), "203.0.113.7:5000")
	assert.Equal(t, float64(serviceerrors.CodeLoginServiceUnavailable), out["errorCode"], "the player is answered")
	written, _ := os.ReadFile(logPath)
	assert.Contains(t, string(written), "ERRO", "the error line is written")
	assert.Contains(t, string(written), "LOGIN_SERVICE_UNAVAILABLE")
}

// X-06's review: after a password login's answer, the Lunaris Client's block and a new device read the database with the
// login's context. A client that leaves during those reads writes no error line; a database that fails while the client
// is still there does
func TestTheLoginsLaterReadsLogNothingForAClientThatLeft(t *testing.T) {
	session := regexp.QuoteMeta("SELECT `account_id` FROM `account_sessions` WHERE `id` = ?")
	for _, tc := range []struct {
		name     string
		lunaris  bool
		remember bool
		before   func(mock sqlmock.Sqlmock)
		read     string
		line     string
	}{
		{"the Lunaris Client's block, its session's account", true, false, nil, session, "account block was left out (session not found)"},
		{"the Lunaris Client's block, the VIP days", true, false, func(mock sqlmock.Sqlmock) {
			mock.ExpectQuery(session).WillReturnRows(sqlmock.NewRows([]string{"account_id"}).AddRow(uint32(7)))
		}, regexp.QuoteMeta("SELECT `vip_until` FROM `accounts` WHERE `id` = ?"), "account block was left out:"},
		{"a new device, its session's account", false, true, nil, session, "remember token not made (session not found)"},
		{"a new device, its account's lock", false, true, func(mock sqlmock.Sqlmock) {
			mock.ExpectQuery(session).WillReturnRows(sqlmock.NewRows([]string{"account_id"}).AddRow(uint32(7)))
			mock.ExpectBegin()
		}, regexp.QuoteMeta("SELECT `password` FROM `accounts` WHERE `id` = ? FOR UPDATE"), "remember token not made:"},
	} {
		for _, left := range []bool{true, false} {
			name := tc.name + ", the client left"
			if !left {
				name = tc.name + ", the database failed"
			}
			t.Run(name, func(t *testing.T) {
				logPath := logToFile(t)
				db, mock, err := sqlmock.New()
				assert.NoError(t, err)
				defer db.Close()
				if tc.before != nil {
					tc.before(mock)
				}
				if left {
					mock.ExpectQuery(tc.read).WillDelayFor(3 * time.Second).WillReturnRows(sqlmock.NewRows([]string{"x"}))
				} else {
					mock.ExpectQuery(tc.read).WillReturnError(errors.New("the database broke"))
				}
				mock.ExpectRollback()
				svc := &countingLoginService{byEmail: map[string]*login_proto_messages.LoginResponse{"hero@example.com": okResponse("session-key-1")}}
				api := &Api{GrpcConnection: newCountingClient(t, svc), DB: db, LuaConfigManager: luaConfig(t, "authType = \"session\"\n")}
				client := ""
				if tc.lunaris {
					client = "lunaris"
				}
				body, _ := json.Marshal(models.RequestPayload{Type: "login", Email: "hero@example.com", Password: "right-password", Remember: tc.remember, Client: client})
				ctx, cancel := context.WithCancel(context.Background())
				defer cancel()
				request := httptest.NewRequest(http.MethodPost, "/login", strings.NewReader(string(body))).WithContext(ctx)
				request.RemoteAddr = "203.0.113.7:5000"
				if left {
					time.AfterFunc(200*time.Millisecond, cancel) // the client leaves during the read
				}
				newTestRouter(api).ServeHTTP(httptest.NewRecorder(), request)

				written, _ := os.ReadFile(logPath)
				if left {
					assert.NotContains(t, string(written), "ERRO", "no error line: %s", written)
				} else {
					assert.Contains(t, string(written), tc.line, "the database's failure is written: %s", written)
				}
			})
		}
	}
}
