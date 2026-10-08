package grpc_login_server

// LunarisOT (Astra review 04, A-05): the login's deadline bounds its database reads. A stalled database used to hold the
// password check and the character list for as long as it stalled, past the login's 10 seconds.

import (
	"context"
	"database/sql"
	"net"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"github.com/DATA-DOG/go-sqlmock"
	"github.com/opentibiabr/login-server/src/configs"
	"github.com/opentibiabr/login-server/src/database"
	"github.com/opentibiabr/login-server/src/grpc/login_proto_messages"
	"github.com/opentibiabr/login-server/src/logger"
	"github.com/opentibiabr/login-server/src/serviceerrors"
	"github.com/sirupsen/logrus"
	"github.com/stretchr/testify/assert"
	"google.golang.org/grpc"
	"google.golang.org/grpc/test/bufconn"
)

// within: runs f and says whether it returned within d (timers only: another test package patches time.Now)
func within(d time.Duration, f func()) bool {
	done := make(chan struct{})
	go func() {
		f()
		close(done)
	}()
	select {
	case <-done:
		return true
	case <-time.After(d):
		return false
	}
}

func TestThePasswordCheckStopsAtTheLoginsDeadline(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()
	mock.ExpectQuery("SELECT id, type, premdays, lastday FROM accounts").
		WillDelayFor(3 * time.Second).WillReturnRows(sqlmock.NewRows([]string{"id", "type", "premdays", "lastday"}))

	ctx, cancel := context.WithTimeout(context.Background(), 200*time.Millisecond)
	defer cancel()
	var res *login_proto_messages.LoginResponse
	ok := within(1500*time.Millisecond, func() {
		res, _ = (&GrpcServer{DB: db}).Login(ctx, &login_proto_messages.LoginRequest{Email: "hero@example.com", Password: "x"})
	})
	assert.True(t, ok, "a 3-second stall must end at the login's 0.2-second deadline")
	if ok {
		// (the real driver ends such a read with the context's error, DATABASE_UNAVAILABLE 2001; sqlmock with its own,
		// ACCOUNT_DATA_UNAVAILABLE 2002: either way the database's trouble)
		code := res.GetError().GetCode()
		assert.NotEqual(t, uint32(serviceerrors.CodeInvalidCredentials), code, "never a wrong password (code 3, which the limits count)")
		assert.True(t, code == serviceerrors.CodeDatabaseUnavailable || code == serviceerrors.CodeAccountDataUnavailable, "code %d", code)
		assert.NoError(t, mock.ExpectationsWereMet(), "it stopped at the password check's read")
	}
}

func TestTheCharacterListStopsAtTheLoginsDeadline(t *testing.T) {
	t.Setenv(configs.EnvServerPathKey, "") // (no config.lua check before the list)
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()
	mock.ExpectQuery("SELECT name, level, sex, vocation").
		WillDelayFor(3 * time.Second).WillReturnRows(sqlmock.NewRows([]string{"name"}))

	ctx, cancel := context.WithTimeout(context.Background(), 200*time.Millisecond)
	defer cancel()
	var res *login_proto_messages.LoginResponse
	ok := within(1500*time.Millisecond, func() {
		res = BuildAccountLogin(ctx, db, &database.Account{ID: 7, Email: "hero@example.com"})
	})
	assert.True(t, ok, "a 3-second stall must end at the login's 0.2-second deadline")
	if ok {
		assert.Equal(t, uint32(serviceerrors.CodeCharacterListLoadFailed), res.GetError().GetCode())
		assert.NoError(t, mock.ExpectationsWereMet(), "it stopped at the character list's read")
	}
}

// logTo: the login server's log goes to a file of the test's own (put back at its end)
func logTo(t *testing.T) string {
	t.Helper()
	logPath := filepath.Join(t.TempDir(), "login-server.txt")
	logger.Init(logrus.InfoLevel, logPath)
	t.Cleanup(func() { logger.Init(logrus.InfoLevel) })
	return logPath
}

// Astra 04 round 3 (B-11, and our X-06): a player who closes the client during a login is no error (L17). Its cancelled
// read (the password check, the character list) was written as an error line, which on launch night would bury the real
// ones; the refusal is still built, but the log stays quiet. A read that stalls past the login's deadline is the
// database's trouble, and still writes its line (here a context of its own; through gRPC the deadline mostly arrives as
// a cancel: TestAStallPastTheDeadlineIsWrittenOnTheGrpcSide)
func TestALoginWhoseClientLeftLogsNoError(t *testing.T) {
	t.Setenv(configs.EnvServerPathKey, "") // (no config.lua check before the list)
	for _, tc := range []struct {
		name  string
		login func(ctx context.Context, db *sql.DB) *login_proto_messages.LoginResponse
		query string
	}{
		{"the password check", func(ctx context.Context, db *sql.DB) *login_proto_messages.LoginResponse {
			res, _ := (&GrpcServer{DB: db}).Login(ctx, &login_proto_messages.LoginRequest{Email: "hero@example.com", Password: "x"})
			return res
		}, "SELECT id, type, premdays, lastday FROM accounts"},
		{"the character list", func(ctx context.Context, db *sql.DB) *login_proto_messages.LoginResponse {
			return BuildAccountLogin(ctx, db, &database.Account{ID: 7, Email: "hero@example.com"})
		}, "SELECT name, level, sex, vocation"},
	} {
		for _, left := range []bool{true, false} {
			name := tc.name + ", the client left"
			if !left {
				name = tc.name + ", past the deadline"
			}
			t.Run(name, func(t *testing.T) {
				logPath := logTo(t)
				db, mock, err := sqlmock.New()
				assert.NoError(t, err)
				defer db.Close()
				mock.ExpectQuery(tc.query).WillDelayFor(3 * time.Second).WillReturnRows(sqlmock.NewRows([]string{"id"}))

				var ctx context.Context
				var cancel context.CancelFunc
				if left {
					ctx, cancel = context.WithCancel(context.Background())
					time.AfterFunc(200*time.Millisecond, cancel)
				} else {
					ctx, cancel = context.WithTimeout(context.Background(), 200*time.Millisecond)
				}
				defer cancel()
				var res *login_proto_messages.LoginResponse
				assert.True(t, within(1500*time.Millisecond, func() { res = tc.login(ctx, db) }), "it ends with its context")
				assert.NotNil(t, res.GetError(), "a refusal is still built")
				written, _ := os.ReadFile(logPath)
				if left {
					assert.NotContains(t, string(written), "ERRO", "no error line: %s", written)
				} else {
					assert.Contains(t, string(written), "ERRO", "the stall is written")
				}
			})
		}
	}
}

// X-06's review: through gRPC, the HTTP side's deadline reaches the login service as a cancel (the client ends a call past
// its deadline with one), most often before the service's own timer (27 of 40 calls on this in-memory connection). Taken
// for a client that left, a stall past the deadline lost the service's line naming the stalled step; a cancel within the
// deadline's last second counts as the deadline now, so every stalled call writes it
func TestAStallPastTheDeadlineIsWrittenOnTheGrpcSide(t *testing.T) {
	logPath := logTo(t)
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()
	listener := bufconn.Listen(1024 * 1024)
	server := grpc.NewServer()
	login_proto_messages.RegisterLoginServiceServer(server, &GrpcServer{DB: db})
	go func() { _ = server.Serve(listener) }()
	defer server.Stop()
	conn, err := grpc.Dial("bufnet", grpc.WithContextDialer(func(context.Context, string) (net.Conn, error) { return listener.Dial() }), grpc.WithInsecure())
	assert.NoError(t, err)
	defer conn.Close()
	client := login_proto_messages.NewLoginServiceClient(conn)

	for run := 1; run <= 10; run++ {
		mock.ExpectQuery("SELECT id, type, premdays, lastday FROM accounts").
			WillDelayFor(3 * time.Second).WillReturnRows(sqlmock.NewRows([]string{"id", "type", "premdays", "lastday"}))
		ctx, cancel := context.WithTimeout(context.Background(), 300*time.Millisecond)
		_, _ = client.Login(ctx, &login_proto_messages.LoginRequest{Email: "hero@example.com", Password: "x"})
		cancel()
		// (the service ends its call a moment after the client: its line, if any, within a second)
		lines := 0
		for wait := 0; wait < 50 && lines < run; wait++ {
			time.Sleep(20 * time.Millisecond)
			written, _ := os.ReadFile(logPath)
			lines = strings.Count(string(written), "ERRO")
		}
		assert.Equal(t, run, lines, "call %d: the stall is written on the gRPC side", run)
	}
}
