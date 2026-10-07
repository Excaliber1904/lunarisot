package grpc_login_server

// LunarisOT (Astra review 04, A-05): the login's deadline bounds its database reads. A stalled database used to hold the
// password check and the character list for as long as it stalled, past the login's 10 seconds.

import (
	"context"
	"testing"
	"time"

	"github.com/DATA-DOG/go-sqlmock"
	"github.com/opentibiabr/login-server/src/configs"
	"github.com/opentibiabr/login-server/src/database"
	"github.com/opentibiabr/login-server/src/grpc/login_proto_messages"
	"github.com/opentibiabr/login-server/src/serviceerrors"
	"github.com/stretchr/testify/assert"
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
