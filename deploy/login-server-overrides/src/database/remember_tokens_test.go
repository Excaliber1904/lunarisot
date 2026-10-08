package database

import (
	"context"
	"database/sql"
	"database/sql/driver"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"testing"
	"time"

	"github.com/DATA-DOG/go-sqlmock"
	mysqlDriver "github.com/go-sql-driver/mysql"
	"github.com/opentibiabr/login-server/src/logger"
	"github.com/opentibiabr/login-server/src/serviceerrors"
	"github.com/sirupsen/logrus"
	"github.com/stretchr/testify/assert"
)

// LunarisOT (client launch chat, 2026-10-04): "Remember Me on This Device" tokens

var tokenNow = time.Unix(1_800_000_000, 0)

// at: a clock that always reads t
func at(t time.Time) func() time.Time { return func() time.Time { return t } }

const tokenPasswordHash = "7c4a8d09ca3762af61e59520943dc26494f8941b" // sha1("123456")

// the device of the test rows: a token's first 32 hex digits (Astra 04 A-01)
const heroChain = "0123456789abcdef0123456789abcdef"

func q(statement string) string { return regexp.QuoteMeta(statement) }

// capture keeps the value a statement got, for later checks
type capture struct{ value string }

func (c *capture) Match(v driver.Value) bool {
	s, ok := v.(string)
	c.value = s
	return ok
}

func tokenColumns() []string {
	return []string{"id", "account_id", "chain", "previous_until", "previous_ip", "salt", "password_check", "created",
		"last_used", "expires", "last_ip", "email", "name", "password", "type", "premdays", "lastday"}
}

// a token row for account 7 ("hero@example.com"), made 10 days ago and last used an hour ago, valid for the account's
// current password
func tokenRowFor(id string, previousUntil int64, previousIP string, expires int64, passwordHash string) *sqlmock.Rows {
	salt := "00112233445566778899aabbccddeeff"
	return sqlmock.NewRows(tokenColumns()).AddRow(id, uint32(7), heroChain, previousUntil, previousIP, salt,
		passwordCheck(salt, tokenPasswordHash), tokenNow.Add(-10*24*time.Hour).Unix(), tokenNow.Add(-time.Hour).Unix(), expires,
		"192.0.2.33", "hero@example.com", "heroname", passwordHash, uint32(1), uint32(0), uint32(0))
}

func TestHashTokenIsHexSha256(t *testing.T) {
	assert.Equal(t, "2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824", HashToken("hello"))
}

func TestTokenExpiryIsThirtyDaysCappedAtOneHundredEighty(t *testing.T) {
	assert.Equal(t, tokenNow.Add(RememberTokenLifetime).Unix(), tokenExpiry(tokenNow, tokenNow))
	created := tokenNow.Add(-170 * 24 * time.Hour)
	assert.Equal(t, created.Add(RememberTokenMaxAge).Unix(), tokenExpiry(created, tokenNow), "10 days left of the 180")
}

func TestCreateRememberTokenKeepsTenDevices(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	rows := sqlmock.NewRows([]string{"id"})
	for i := 0; i < 11; i++ {
		rows.AddRow(fmt.Sprintf("device-%d", i))
	}
	inserted := &capture{}
	chain := &capture{}
	mock.ExpectBegin()
	mock.ExpectQuery(q("SELECT `password` FROM `accounts` WHERE `id` = ? FOR UPDATE")).WithArgs(uint32(7)).
		WillReturnRows(sqlmock.NewRows([]string{"password"}).AddRow(tokenPasswordHash))
	// (the database lists the devices still working, by their last use: a mark never counts, D94 refined, Astra 04 B-10)
	mock.ExpectQuery(q("SELECT `id` FROM `lunaris_login_tokens` WHERE `account_id` = ? AND `expires` >= ? ORDER BY `last_used` DESC, `created` DESC")).
		WithArgs(uint32(7), tokenNow.Unix()).WillReturnRows(rows)
	// (the two least recently used end, keeping their marks: never deleted here)
	mock.ExpectExec(q("UPDATE `lunaris_login_tokens` SET `expires` = LEAST(`expires`, ?) WHERE `id` = ?")).WithArgs(tokenNow.Unix()-1, "device-9").WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectExec(q("UPDATE `lunaris_login_tokens` SET `expires` = LEAST(`expires`, ?) WHERE `id` = ?")).WithArgs(tokenNow.Unix()-1, "device-10").WillReturnResult(sqlmock.NewResult(0, 1))
	// (the marks, newest first: the two just ended; fewer than 20, so none goes)
	mock.ExpectQuery(q(marksQuery)).WithArgs(uint32(7), tokenNow.Unix()).
		WillReturnRows(sqlmock.NewRows([]string{"id"}).AddRow("device-10").AddRow("device-9"))
	mock.ExpectExec(q("INSERT INTO `lunaris_login_tokens`")).
		WithArgs(inserted, uint32(7), chain, sqlmock.AnyArg(), sqlmock.AnyArg(), tokenNow.Unix(), tokenNow.Unix(),
			tokenNow.Add(RememberTokenLifetime).Unix(), "203.0.113.7").
		WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectCommit()

	token, err := CreateRememberToken(context.Background(), db, 7, "203.0.113.7", at(tokenNow), tokenPasswordHash)
	assert.NoError(t, err)
	assert.Regexp(t, `^[0-9a-f]{64}$`, token)
	assert.Equal(t, HashToken(token), inserted.value, "only the token's SHA-256 is stored")
	assert.Regexp(t, `^[0-9a-f]{32}$`, chain.value)
	assert.Equal(t, chain.value, token[:32], "Astra 04 A-01: a token starts with its device's chain")
	assert.NoError(t, mock.ExpectationsWereMet(), "the two least recently used of 11 working devices end: 10 work with the new one")
}

// the marks query of a password login with Remember Me (B-10's review)
const marksQuery = "SELECT `id` FROM `lunaris_login_tokens` WHERE `account_id` = ? AND `expires` < ? ORDER BY `expires` DESC, `id`"

// B-10's review: marks no longer count toward the 10, so a script with the account's password could add one a login, each
// kept a day; an account keeps at most 20, and that login deletes the oldest past them
func TestCreateRememberTokenKeepsTwentyMarks(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	mock.ExpectBegin()
	mock.ExpectQuery(q("SELECT `password` FROM `accounts` WHERE `id` = ? FOR UPDATE")).WithArgs(uint32(7)).
		WillReturnRows(sqlmock.NewRows([]string{"password"}).AddRow(tokenPasswordHash))
	mock.ExpectQuery(q("SELECT `id` FROM `lunaris_login_tokens` WHERE `account_id` = ? AND `expires` >= ?")).
		WithArgs(uint32(7), tokenNow.Unix()).WillReturnRows(sqlmock.NewRows([]string{"id"}).AddRow("working-0").AddRow("working-1"))
	marks := sqlmock.NewRows([]string{"id"})
	for i := 0; i < 23; i++ {
		marks.AddRow(fmt.Sprintf("mark-%02d", i))
	}
	mock.ExpectQuery(q(marksQuery)).WithArgs(uint32(7), tokenNow.Unix()).WillReturnRows(marks)
	for _, oldest := range []string{"mark-20", "mark-21", "mark-22"} {
		mock.ExpectExec(q("DELETE FROM `lunaris_login_tokens` WHERE `id` = ?")).WithArgs(oldest).WillReturnResult(sqlmock.NewResult(0, 1))
	}
	mock.ExpectExec(q("INSERT INTO `lunaris_login_tokens`")).WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectCommit()

	_, err = CreateRememberToken(context.Background(), db, 7, "203.0.113.7", at(tokenNow), tokenPasswordHash)
	assert.NoError(t, err)
	assert.NoError(t, mock.ExpectationsWereMet(), "the 3 oldest of 23 marks go, the 20 newest stay; no working device ends")
}

// A-12's review: the cap judges the devices by the time read once the account's row is locked (a device that ended while
// the login waited is no working one, and the devices it ends get a time after the wait)
func TestCreateRememberTokenJudgesTheDevicesByTheTimeAfterTheAccountsLock(t *testing.T) {
	clock := &lockedClock{after: 1, marker: "FROM `accounts` WHERE `id` = ? FOR UPDATE"}
	db, mock := newLockedMock(t, clock)
	defer db.Close()

	later := tokenNow.Add(5 * time.Second)
	mock.ExpectBegin()
	mock.ExpectQuery(q("SELECT `password` FROM `accounts` WHERE `id` = ? FOR UPDATE")).WithArgs(uint32(7)).
		WillReturnRows(sqlmock.NewRows([]string{"password"}).AddRow(tokenPasswordHash))
	mock.ExpectQuery(q("SELECT `id` FROM `lunaris_login_tokens` WHERE `account_id` = ? AND `expires` >= ?")).
		WithArgs(uint32(7), later.Unix()).WillReturnRows(sqlmock.NewRows([]string{"id"}))
	mock.ExpectQuery(q(marksQuery)).WithArgs(uint32(7), later.Unix()).WillReturnRows(sqlmock.NewRows([]string{"id"}))
	mock.ExpectExec(q("INSERT INTO `lunaris_login_tokens`")).
		WithArgs(sqlmock.AnyArg(), uint32(7), sqlmock.AnyArg(), sqlmock.AnyArg(), sqlmock.AnyArg(), later.Unix(), later.Unix(),
			later.Add(RememberTokenLifetime).Unix(), "203.0.113.7").
		WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectCommit()

	_, err := CreateRememberToken(context.Background(), db, 7, "203.0.113.7", clock.now, tokenPasswordHash)
	assert.NoError(t, err)
	assert.NoError(t, mock.ExpectationsWereMet(), "the time after the account's lock, never the login's start")
}

// security review 2026-10-04: a password changed between the login's check and the token makes no token
func TestCreateRememberTokenRefusedWhenThePasswordChangedDuringTheLogin(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	mock.ExpectBegin()
	mock.ExpectQuery(q("SELECT `password` FROM `accounts` WHERE `id` = ? FOR UPDATE")).WithArgs(uint32(7)).
		WillReturnRows(sqlmock.NewRows([]string{"password"}).AddRow("b1b3773a05c0ed0176787a4f1574ff0075f7521e"))
	mock.ExpectRollback()

	token, err := CreateRememberToken(context.Background(), db, 7, "203.0.113.7", at(tokenNow), tokenPasswordHash)
	assert.ErrorIs(t, err, ErrPasswordChangedDuringLogin)
	assert.Empty(t, token)
	assert.NoError(t, mock.ExpectationsWereMet(), "nothing inserted")
}

func TestCreateSessionChecksThePasswordInOneTransaction(t *testing.T) {
	for _, tc := range []struct {
		name    string
		current string
		made    bool
	}{
		{"the password is still the one checked", "7C4A8D09CA3762AF61E59520943DC26494F8941B", true},
		{"the password changed during the login", "b1b3773a05c0ed0176787a4f1574ff0075f7521e", false},
	} {
		t.Run(tc.name, func(t *testing.T) {
			db, mock, err := sqlmock.New()
			assert.NoError(t, err)
			defer db.Close()

			mock.ExpectBegin()
			mock.ExpectQuery(q("SELECT `password` FROM `accounts` WHERE `id` = ? FOR UPDATE")).WithArgs(uint32(7)).
				WillReturnRows(sqlmock.NewRows([]string{"password"}).AddRow(tc.current))
			if tc.made {
				mock.ExpectExec(q("INSERT INTO `account_sessions` (`id`, `account_id`, `expires`) VALUES (?, ?, ?)")).
					WithArgs(sqlmock.AnyArg(), uint32(7), sqlmock.AnyArg()).WillReturnResult(sqlmock.NewResult(0, 1))
				mock.ExpectCommit()
			} else {
				mock.ExpectRollback()
			}

			acc := &Account{ID: 7, AuthHash: tokenPasswordHash}
			key, err := acc.CreateSession(context.Background(), db)
			if tc.made {
				assert.NoError(t, err)
				assert.Regexp(t, `^[0-9a-f]{64}$`, key)
			} else {
				assert.Error(t, err)
				assert.Empty(t, key)
			}
			assert.NoError(t, mock.ExpectationsWereMet())
		})
	}
}

// a good token is replaced, and the login's game session is stored in the same transaction, before its one commit
// (Astra 04 A-11)
func TestUseRememberTokenRotates(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	token := "aa" + fmt.Sprintf("%062d", 0)
	hash := HashToken(token)
	newID := &capture{}
	sessionID := &capture{}
	keptSession := &capture{}
	mock.ExpectBegin()
	mock.ExpectQuery(q("FROM `lunaris_login_tokens` t INNER JOIN `accounts` a ON a.`id` = t.`account_id` WHERE t.`id` = ? FOR UPDATE")).
		WithArgs(hash).WillReturnRows(tokenRowFor(hash, 0, "", tokenNow.Add(time.Hour).Unix(), tokenPasswordHash))
	mock.ExpectExec(q("UPDATE `lunaris_login_tokens` SET `id` = ?, `previous_id` = ?, `previous_until` = ?, `previous_ip` = ?, `last_used` = ?, `expires` = ?, `last_ip` = ?, `previous_session` = ? WHERE `id` = ?")).
		WithArgs(newID, hash, tokenNow.Add(RememberTokenGrace).Unix(), "203.0.113.7", tokenNow.Unix(),
			tokenNow.Add(RememberTokenLifetime).Unix(), "203.0.113.7", keptSession, hash).
		WillReturnResult(sqlmock.NewResult(0, 1))
	// (with its own 3-second lock wait: a held account_sessions never keeps the device and the account locked for the
	// whole login)
	mock.ExpectExec(q("SET STATEMENT innodb_lock_wait_timeout = 3 FOR INSERT INTO `account_sessions` (`id`, `account_id`, `expires`) VALUES (?, ?, ?)")).
		WithArgs(sessionID, uint32(7), tokenNow.Add(24*time.Hour).Unix()).WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectCommit()

	acc, next, sessionKey, err := UseRememberToken(context.Background(), db, " Hero@Example.com", token, "203.0.113.7", at(tokenNow), nil)
	assert.NoError(t, err)
	assert.Equal(t, uint32(7), acc.ID)
	assert.Equal(t, "hero@example.com", acc.Email)
	assert.Regexp(t, `^[0-9a-f]{64}$`, next)
	assert.NotEqual(t, token, next)
	assert.Equal(t, heroChain, next[:32], "Astra 04 A-01: the next token starts with the device's chain too")
	assert.Equal(t, HashToken(next), newID.value)
	assert.Regexp(t, `^[0-9a-f]{64}$`, sessionKey)
	assert.Equal(t, HashToken(sessionKey), sessionID.value, "the session table keeps only the key's SHA-256")
	assert.Equal(t, sessionID.value, keptSession.value, "B-10: the device keeps the id of the game session this replacement made")
	assert.NoError(t, mock.ExpectationsWereMet(), "the new token and the session, then one commit")
}

// Astra 04 A-11: a game session that can't be stored rolls the new token back with it, so the device keeps the token it
// has. It used to be stored after the new token's commit: the client got an error without the new token, and its next
// try with the old one, more than 2 minutes later or from elsewhere, was taken for a copy
func TestUseRememberTokenASessionThatFailsLeavesTheTokenAsItWas(t *testing.T) {
	for _, tc := range []struct {
		name string
		err  error
		code int
	}{
		{"a lock wait", &mysqlDriver.MySQLError{Number: 1205, Message: "Lock wait timeout exceeded"}, serviceerrors.CodeSessionCreateFailed},
		{"no sessions table", &mysqlDriver.MySQLError{Number: 1146, Message: "Table 'canary.account_sessions' doesn't exist"}, serviceerrors.CodeSessionStorageUnavailable},
	} {
		t.Run(tc.name, func(t *testing.T) {
			db, mock, err := sqlmock.New()
			assert.NoError(t, err)
			defer db.Close()

			token := heroChain + "0123456789abcdef0123456789abcdef"
			hash := HashToken(token)
			mock.ExpectBegin()
			mock.ExpectQuery(q("WHERE t.`id` = ? FOR UPDATE")).WithArgs(hash).
				WillReturnRows(tokenRowFor(hash, 0, "", tokenNow.Add(time.Hour).Unix(), tokenPasswordHash))
			mock.ExpectExec(q("UPDATE `lunaris_login_tokens` SET `id` = ?")).WillReturnResult(sqlmock.NewResult(0, 1))
			mock.ExpectExec(q("INSERT INTO `account_sessions`")).WillReturnError(tc.err)
			mock.ExpectRollback()

			acc, next, sessionKey, err := UseRememberToken(context.Background(), db, "hero@example.com", token, "203.0.113.7", at(tokenNow), nil)
			publicErr, ok := serviceerrors.FromError(err)
			if assert.True(t, ok, "the session's own error: %v", err) {
				assert.Equal(t, tc.code, publicErr.Code)
			}
			if assert.NotNil(t, acc, "the account comes with it (an admin's answer carries a hint)") {
				assert.Equal(t, uint32(7), acc.ID)
			}
			assert.Empty(t, next, "no new token is handed out")
			assert.Empty(t, sessionKey)
			assert.NoError(t, mock.ExpectationsWereMet(), "no commit: the new token is rolled back with the session")
		})
	}
}

// Astra 04 (A-05's review): a login that fails before its new token is written (the world's name, the characters) keeps
// the token it has. It used to fail after the replacement, so the client kept a token already replaced, and its next
// try more than 2 minutes later was taken for a copy
func TestUseRememberTokenKeepsTheTokenWhenTheLoginFailsBeforeReplacing(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	token := heroChain + "0123456789abcdef0123456789abcdef"
	hash := HashToken(token)
	mock.ExpectBegin()
	mock.ExpectQuery(q("WHERE t.`id` = ? FOR UPDATE")).WithArgs(hash).
		WillReturnRows(tokenRowFor(hash, 0, "", tokenNow.Add(time.Hour).Unix(), tokenPasswordHash))
	mock.ExpectRollback()

	failed := errors.New("the character list could not be read")
	var seen *Account
	acc, next, sessionKey, err := UseRememberToken(context.Background(), db, "hero@example.com", token, "203.0.113.7", at(tokenNow),
		func(tx *sql.Tx, a *Account) error {
			seen = a
			return failed
		})
	assert.ErrorIs(t, err, failed)
	assert.Nil(t, acc)
	assert.Empty(t, next)
	assert.Empty(t, sessionKey)
	if assert.NotNil(t, seen) {
		assert.Equal(t, uint32(7), seen.ID, "it ran for the token's account")
	}
	assert.NoError(t, mock.ExpectationsWereMet(), "no UPDATE: the device keeps the token it has")
}

// a password login whose password changed during it is answered as a wrong password (code 3); a Remember Me login no
// longer makes its session here (Astra 04 A-11: UseRememberToken stores it with the new token)
func TestCreateSessionWhenThePasswordChangedDuringAPasswordLogin(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()
	mock.ExpectBegin()
	mock.ExpectQuery(q("SELECT `password` FROM `accounts` WHERE `id` = ? FOR UPDATE")).WithArgs(uint32(7)).
		WillReturnRows(sqlmock.NewRows([]string{"password"}).AddRow("b1b3773a05c0ed0176787a4f1574ff0075f7521e"))
	mock.ExpectRollback()

	acc := &Account{ID: 7, AuthHash: tokenPasswordHash}
	key, err := acc.CreateSession(context.Background(), db)
	assert.Empty(t, key)
	publicErr, ok := serviceerrors.FromError(err)
	if assert.True(t, ok) {
		assert.Equal(t, serviceerrors.CodeInvalidCredentials, publicErr.Code)
	}
	assert.NoError(t, mock.ExpectationsWereMet())
}

// Astra 04 X-03: the game sessions' index by account, made when missing (online, waiting at most 2 seconds for the
// table); p5_astra04.php shows live what it changes (a revocation no longer holds up other accounts' logins)
func TestEnsureSessionIndex(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	statistics := q("SELECT COUNT(*) FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'account_sessions' AND COLUMN_NAME = 'account_id' AND SEQ_IN_INDEX = 1")
	mock.ExpectQuery(statistics).WillReturnRows(sqlmock.NewRows([]string{"n"}).AddRow(0))
	mock.ExpectExec(q("SET STATEMENT lock_wait_timeout = 2 FOR CREATE INDEX IF NOT EXISTS `account_sessions_account` ON `account_sessions` (`account_id`) ALGORITHM = INPLACE LOCK = NONE")).
		WillReturnResult(sqlmock.NewResult(0, 0))
	assert.NoError(t, EnsureSessionIndex(context.Background(), db))
	mock.ExpectQuery(statistics).WillReturnRows(sqlmock.NewRows([]string{"n"}).AddRow(1))
	assert.NoError(t, EnsureSessionIndex(context.Background(), db), "there: nothing is changed")
	assert.Error(t, EnsureSessionIndex(context.Background(), nil))
	assert.NoError(t, mock.ExpectationsWereMet())
}

func TestUseRememberTokenAcceptsTheAccountName(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	token := "ab" + fmt.Sprintf("%062d", 0)
	hash := HashToken(token)
	mock.ExpectBegin()
	mock.ExpectQuery(q("WHERE t.`id` = ? FOR UPDATE")).WithArgs(hash).
		WillReturnRows(tokenRowFor(hash, 0, "", tokenNow.Add(time.Hour).Unix(), tokenPasswordHash))
	mock.ExpectExec(q("UPDATE `lunaris_login_tokens`")).WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectExec(q("INSERT INTO `account_sessions`")).WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectCommit()

	_, _, _, err = UseRememberToken(context.Background(), db, "HeroName", token, "203.0.113.7", at(tokenNow), nil)
	assert.NoError(t, err, "the login takes the e-mail or the account name")
	assert.NoError(t, mock.ExpectationsWereMet())
}

func TestUseRememberTokenGraceFromTheSameAddress(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	old := "bb" + fmt.Sprintf("%062d", 0)
	oldHash := HashToken(old)
	newID := &capture{}
	sessionID := &capture{}
	keptSession := &capture{}
	mock.ExpectBegin()
	mock.ExpectQuery(q("WHERE t.`id` = ? FOR UPDATE")).WithArgs(oldHash).WillReturnRows(sqlmock.NewRows(tokenColumns()))
	mock.ExpectQuery(q("WHERE t.`previous_id` = ? FOR UPDATE")).WithArgs(oldHash).
		WillReturnRows(tokenRowFor("current-hash", tokenNow.Add(time.Minute).Unix(), "203.0.113.7", tokenNow.Add(time.Hour).Unix(), tokenPasswordHash))
	// (B-10: the game session the lost reply carried goes, as nobody got it)
	mock.ExpectExec(q("SET STATEMENT innodb_lock_wait_timeout = 3 FOR DELETE FROM `account_sessions` WHERE `id` = (SELECT `previous_session` FROM `lunaris_login_tokens` WHERE `id` = ?)")).
		WithArgs("current-hash").WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectExec(q("UPDATE `lunaris_login_tokens` SET `id` = ?, `last_used` = ?, `expires` = ?, `last_ip` = ?, `previous_session` = ? WHERE `id` = ?")).
		WithArgs(newID, tokenNow.Unix(), tokenNow.Add(RememberTokenLifetime).Unix(), "203.0.113.7", keptSession, "current-hash").
		WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectExec(q("INSERT INTO `account_sessions`")).WithArgs(sessionID, uint32(7), tokenNow.Add(24*time.Hour).Unix()).
		WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectCommit()

	acc, next, sessionKey, err := UseRememberToken(context.Background(), db, "hero@example.com", old, "203.0.113.7", at(tokenNow), nil)
	assert.NoError(t, err, "a reply lost on a bad connection: the token before still works for 2 minutes")
	assert.Equal(t, uint32(7), acc.ID)
	assert.Equal(t, HashToken(next), newID.value)
	assert.Equal(t, heroChain, next[:32])
	assert.Regexp(t, `^[0-9a-f]{64}$`, sessionKey)
	assert.Equal(t, sessionID.value, keptSession.value, "B-10: the device keeps the new game session's id in place of the lost one's")
	assert.NoError(t, mock.ExpectationsWereMet())
}

// a refusal on the grace path (the token replaced less than 2 minutes ago, offered again from the same address) leaves
// the row as it was too: no UPDATE (Astra 04, the follow-up review of the login's preparation)
func TestUseRememberTokenGraceRefusedChangesNothing(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	old := "bc" + fmt.Sprintf("%062d", 0)
	oldHash := HashToken(old)
	mock.ExpectBegin()
	mock.ExpectQuery(q("WHERE t.`id` = ? FOR UPDATE")).WithArgs(oldHash).WillReturnRows(sqlmock.NewRows(tokenColumns()))
	mock.ExpectQuery(q("WHERE t.`previous_id` = ? FOR UPDATE")).WithArgs(oldHash).
		WillReturnRows(tokenRowFor("current-hash", tokenNow.Add(time.Minute).Unix(), "203.0.113.7", tokenNow.Add(time.Hour).Unix(), tokenPasswordHash))
	mock.ExpectRollback()

	refused := errors.New("the character list could not be read")
	acc, next, _, err := UseRememberToken(context.Background(), db, "hero@example.com", old, "203.0.113.7", at(tokenNow),
		func(*sql.Tx, *Account) error { return refused })
	assert.ErrorIs(t, err, refused)
	assert.Nil(t, acc)
	assert.Empty(t, next)
	assert.NoError(t, mock.ExpectationsWereMet(), "no UPDATE: the device keeps its token and what is left of its 2 minutes")
}

// neverPrepared: the login's preparation (its characters) runs only for a good token, never for one that is refused
func neverPrepared(t *testing.T) func(*sql.Tx, *Account) error {
	return func(*sql.Tx, *Account) error {
		t.Error("the login was prepared for a token that is refused")
		return nil
	}
}

func TestUseRememberTokenReplacedOneEndsTheDevice(t *testing.T) {
	for _, tc := range []struct {
		name          string
		previousUntil int64
		previousIP    string
		ip            string
	}{
		{"after the grace", tokenNow.Add(-time.Second).Unix(), "203.0.113.7", "203.0.113.7"},
		{"from another address within the grace", tokenNow.Add(time.Minute).Unix(), "203.0.113.7", "198.51.100.4"},
	} {
		t.Run(tc.name, func(t *testing.T) {
			db, mock, err := sqlmock.New()
			assert.NoError(t, err)
			defer db.Close()

			old := "cc" + fmt.Sprintf("%062d", 0)
			oldHash := HashToken(old)
			mock.ExpectBegin()
			mock.ExpectQuery(q("WHERE t.`id` = ? FOR UPDATE")).WithArgs(oldHash).WillReturnRows(sqlmock.NewRows(tokenColumns()))
			mock.ExpectQuery(q("WHERE t.`previous_id` = ? FOR UPDATE")).WithArgs(oldHash).
				WillReturnRows(tokenRowFor("current-hash", tc.previousUntil, tc.previousIP, tokenNow.Add(time.Hour).Unix(), tokenPasswordHash))
			mock.ExpectExec(q("DELETE FROM `lunaris_login_tokens` WHERE `chain` = ?")).WithArgs(heroChain).WillReturnResult(sqlmock.NewResult(0, 1))
			mock.ExpectExec(q("DELETE FROM `account_sessions` WHERE `account_id` = ?")).WithArgs(uint32(7)).WillReturnResult(sqlmock.NewResult(0, 2))
			mock.ExpectCommit()

			acc, next, _, err := UseRememberToken(context.Background(), db, "hero@example.com", old, tc.ip, at(tokenNow), neverPrepared(t))
			assert.ErrorIs(t, err, ErrRememberTokenReused, "the device's tokens end, and the account's game sessions too")
			assert.Equal(t, uint32(7), acc.ID, "the account is named in the log")
			assert.Empty(t, next)
			assert.NoError(t, mock.ExpectationsWereMet())
		})
	}
}

// Astra 04 A-01: a thief who used a copied token twice (T0 -> T1 -> T2) left no row naming T0, so the owner's T0 was
// answered as an unknown token and the thief's T2 stayed valid. Every token starts with its device's chain, so an older
// token of a device that still exists is a copy, however many times the device's token was replaced since.
func TestUseRememberTokenAnOlderTokenOfTheDeviceIsACopy(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	older := heroChain + "fedcba9876543210fedcba9876543210"
	olderHash := HashToken(older)
	mock.ExpectBegin()
	mock.ExpectQuery(q("WHERE t.`id` = ? FOR UPDATE")).WithArgs(olderHash).WillReturnRows(sqlmock.NewRows(tokenColumns()))
	mock.ExpectQuery(q("WHERE t.`previous_id` = ? FOR UPDATE")).WithArgs(olderHash).WillReturnRows(sqlmock.NewRows(tokenColumns()))
	mock.ExpectQuery(q("WHERE t.`chain` = ? FOR UPDATE")).WithArgs(heroChain).
		WillReturnRows(tokenRowFor("current-hash", tokenNow.Add(-time.Hour).Unix(), "198.51.100.4", tokenNow.Add(time.Hour).Unix(), tokenPasswordHash))
	mock.ExpectExec(q("DELETE FROM `lunaris_login_tokens` WHERE `chain` = ?")).WithArgs(heroChain).WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectExec(q("DELETE FROM `account_sessions` WHERE `account_id` = ?")).WithArgs(uint32(7)).WillReturnResult(sqlmock.NewResult(0, 2))
	mock.ExpectCommit()

	acc, next, _, err := UseRememberToken(context.Background(), db, "hero@example.com", older, "203.0.113.7", at(tokenNow), neverPrepared(t))
	assert.ErrorIs(t, err, ErrRememberTokenReused, "the device ends, and the account's game sessions with it")
	if assert.NotNil(t, acc, "the account is named in the log") {
		assert.Equal(t, uint32(7), acc.ID)
	}
	assert.Empty(t, next)
	assert.NoError(t, mock.ExpectationsWereMet())
}

// a copy ends the device only when offered for its own e-mail: a chain (or an old token) alone ends nothing
func TestUseRememberTokenACopyForAnotherEmailChangesNothing(t *testing.T) {
	for _, tc := range []struct {
		name string
		path string
		row  *sqlmock.Rows
	}{
		{"an older token of the device", "chain", tokenRowFor("current-hash", 0, "", tokenNow.Add(time.Hour).Unix(), tokenPasswordHash)},
		{"the replaced token after its grace", "previous_id", tokenRowFor("current-hash", tokenNow.Add(-time.Second).Unix(), "203.0.113.7", tokenNow.Add(time.Hour).Unix(), tokenPasswordHash)},
	} {
		t.Run(tc.name, func(t *testing.T) {
			db, mock, err := sqlmock.New()
			assert.NoError(t, err)
			defer db.Close()

			older := heroChain + "fedcba9876543210fedcba9876543210"
			olderHash := HashToken(older)
			mock.ExpectBegin()
			mock.ExpectQuery(q("WHERE t.`id` = ? FOR UPDATE")).WithArgs(olderHash).WillReturnRows(sqlmock.NewRows(tokenColumns()))
			if tc.path == "chain" {
				mock.ExpectQuery(q("WHERE t.`previous_id` = ? FOR UPDATE")).WithArgs(olderHash).WillReturnRows(sqlmock.NewRows(tokenColumns()))
				mock.ExpectQuery(q("WHERE t.`chain` = ? FOR UPDATE")).WithArgs(heroChain).WillReturnRows(tc.row)
			} else {
				mock.ExpectQuery(q("WHERE t.`previous_id` = ? FOR UPDATE")).WithArgs(olderHash).WillReturnRows(tc.row)
			}
			mock.ExpectRollback()

			acc, next, _, err := UseRememberToken(context.Background(), db, "someone.else@example.com", older, "203.0.113.7", at(tokenNow), neverPrepared(t))
			assert.ErrorIs(t, err, ErrRememberTokenInvalid)
			assert.Nil(t, acc)
			assert.Empty(t, next)
			assert.NoError(t, mock.ExpectationsWereMet(), "nothing deleted")
		})
	}
}

// Astra 04 B-09: MariaDB ends one of two transactions that lock a device and the account in opposite orders (a token login,
// and a password login making the 11th device; or the hourly prune's scan) as a deadlock, 1213, which rolls it back
// whole. A token login that lost answered an error, and the client then forgot its device. It is tried again now
func TestUseRememberTokenTriesADeadlockAgain(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	token := heroChain + "0123456789abcdef0123456789abcdef"
	hash := HashToken(token)
	deadlock := &mysqlDriver.MySQLError{Number: 1213, Message: "Deadlock found when trying to get lock; try restarting transaction"}
	prepared := 0
	// the first try loses at its session's insert (the error comes wrapped as the session's own: its cause counts)
	mock.ExpectBegin()
	mock.ExpectQuery(q("WHERE t.`id` = ? FOR UPDATE")).WithArgs(hash).
		WillReturnRows(tokenRowFor(hash, 0, "", tokenNow.Add(time.Hour).Unix(), tokenPasswordHash))
	mock.ExpectExec(q("UPDATE `lunaris_login_tokens` SET `id` = ?")).WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectExec(q("INSERT INTO `account_sessions`")).WillReturnError(deadlock)
	mock.ExpectRollback()
	// the second runs the whole transaction again
	mock.ExpectBegin()
	mock.ExpectQuery(q("WHERE t.`id` = ? FOR UPDATE")).WithArgs(hash).
		WillReturnRows(tokenRowFor(hash, 0, "", tokenNow.Add(time.Hour).Unix(), tokenPasswordHash))
	mock.ExpectExec(q("UPDATE `lunaris_login_tokens` SET `id` = ?")).WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectExec(q("INSERT INTO `account_sessions`")).WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectCommit()

	acc, next, sessionKey, err := UseRememberToken(context.Background(), db, "hero@example.com", token, "203.0.113.7", at(tokenNow),
		func(*sql.Tx, *Account) error { prepared++; return nil })
	assert.NoError(t, err, "the second try logs in")
	if assert.NotNil(t, acc) {
		assert.Equal(t, uint32(7), acc.ID)
	}
	assert.Regexp(t, `^[0-9a-f]{64}$`, next)
	assert.Regexp(t, `^[0-9a-f]{64}$`, sessionKey)
	assert.Equal(t, 2, prepared, "the login's preparation (its characters) runs again with it")
	assert.NoError(t, mock.ExpectationsWereMet())
}

// ... at most twice more; and nothing but a deadlock is tried again (a lock wait, 1205, ends only its statement)
func TestUseRememberTokenRetriesOnlyDeadlocksAndOnlyTwice(t *testing.T) {
	for _, tc := range []struct {
		name  string
		err   error
		tries int
	}{
		{"three deadlocks", &mysqlDriver.MySQLError{Number: 1213, Message: "Deadlock found"}, 3},
		{"a lock wait", &mysqlDriver.MySQLError{Number: 1205, Message: "Lock wait timeout exceeded"}, 1},
		{"another error", errors.New("the database went away"), 1},
	} {
		t.Run(tc.name, func(t *testing.T) {
			db, mock, err := sqlmock.New()
			assert.NoError(t, err)
			defer db.Close()

			token := heroChain + "0123456789abcdef0123456789abcdef"
			for i := 0; i < tc.tries; i++ {
				mock.ExpectBegin()
				mock.ExpectQuery(q("WHERE t.`id` = ? FOR UPDATE")).WillReturnError(tc.err)
				mock.ExpectRollback()
			}
			_, next, _, err := UseRememberToken(context.Background(), db, "hero@example.com", token, "203.0.113.7", at(tokenNow), nil)
			assert.ErrorIs(t, err, tc.err)
			assert.Empty(t, next)
			assert.NoError(t, mock.ExpectationsWereMet(), "%d tries", tc.tries)
		})
	}
}

// a password login's new device (CreateRememberToken) is tried again after a deadlock too: before, the login went on
// without a token
func TestCreateRememberTokenTriesADeadlockAgain(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	for try := 0; try < 2; try++ {
		mock.ExpectBegin()
		mock.ExpectQuery(q("SELECT `password` FROM `accounts` WHERE `id` = ? FOR UPDATE")).WithArgs(uint32(7)).
			WillReturnRows(sqlmock.NewRows([]string{"password"}).AddRow(tokenPasswordHash))
		mock.ExpectQuery(q("SELECT `id` FROM `lunaris_login_tokens` WHERE `account_id` = ?")).WillReturnRows(sqlmock.NewRows([]string{"id"}))
		mock.ExpectQuery(q(marksQuery)).WillReturnRows(sqlmock.NewRows([]string{"id"}))
		if try == 0 {
			mock.ExpectExec(q("INSERT INTO `lunaris_login_tokens`")).WillReturnError(&mysqlDriver.MySQLError{Number: 1213, Message: "Deadlock found"})
			mock.ExpectRollback()
		} else {
			mock.ExpectExec(q("INSERT INTO `lunaris_login_tokens`")).WillReturnResult(sqlmock.NewResult(0, 1))
			mock.ExpectCommit()
		}
	}
	token, err := CreateRememberToken(context.Background(), db, 7, "203.0.113.7", at(tokenNow), tokenPasswordHash)
	assert.NoError(t, err)
	assert.Regexp(t, `^[0-9a-f]{64}$`, token)
	assert.NoError(t, mock.ExpectationsWereMet())
}

// ... and a forget: one that lost a deadlock to a login replacing the same device's token (the A-04 crossing) was dropped
// with an error line, and the device stayed remembered
func TestForgetRememberTokenTriesADeadlockAgain(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	token := heroChain + "12" + fmt.Sprintf("%030d", 0)
	mock.ExpectBegin()
	mock.ExpectQuery(q("WHERE t.`id` = ? FOR UPDATE")).WillReturnError(&mysqlDriver.MySQLError{Number: 1213, Message: "Deadlock found"})
	mock.ExpectRollback()
	expectForgetLookup(mock, token, "id", tokenRowFor("current-hash", 0, "", tokenNow.Add(time.Hour).Unix(), tokenPasswordHash))
	mock.ExpectExec(q("UPDATE `lunaris_login_tokens` SET `expires` = LEAST(`expires`, ?) WHERE `chain` = ?")).WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectCommit()

	assert.NoError(t, ForgetRememberToken(context.Background(), db, token, at(tokenNow)))
	assert.NoError(t, mock.ExpectationsWereMet(), "the second try ends the device")
}

func TestNewTokenForAHandMadeChain(t *testing.T) {
	token, err := newTokenFor("chain-of-hero")
	assert.NoError(t, err)
	assert.Regexp(t, `^[0-9a-f]{64}$`, token, "a chain that is no 32 hex digits gets 64 random ones (the client needs 64 hex digits)")
	token, err = newTokenFor(heroChain)
	assert.NoError(t, err)
	assert.Equal(t, heroChain, token[:32])
	assert.Regexp(t, `^[0-9a-f]{64}$`, token)
}

// a device whose token expired, or whose password changed, ends: its row stays as its mark (owner D94), so presenting its
// last token can't wipe what catches an older one
func TestUseRememberTokenEndsAfterAPasswordChangeOrExpiry(t *testing.T) {
	for _, tc := range []struct {
		name         string
		expires      int64
		passwordHash string
	}{
		{"the password changed", tokenNow.Add(time.Hour).Unix(), "b1b3773a05c0ed0176787a4f1574ff0075f7521e"},
		{"expired", tokenNow.Add(-time.Second).Unix(), tokenPasswordHash},
		{"forgotten (a mark)", tokenNow.Add(-time.Hour).Unix(), tokenPasswordHash},
	} {
		t.Run(tc.name, func(t *testing.T) {
			db, mock, err := sqlmock.New()
			assert.NoError(t, err)
			defer db.Close()

			token := "dd" + fmt.Sprintf("%062d", 0)
			hash := HashToken(token)
			mock.ExpectBegin()
			mock.ExpectQuery(q("WHERE t.`id` = ? FOR UPDATE")).WithArgs(hash).
				WillReturnRows(tokenRowFor(hash, 0, "", tc.expires, tc.passwordHash))
			mock.ExpectExec(q("UPDATE `lunaris_login_tokens` SET `expires` = LEAST(`expires`, ?) WHERE `chain` = ?")).
				WithArgs(tokenNow.Unix()-1, heroChain).WillReturnResult(sqlmock.NewResult(0, 1))
			mock.ExpectCommit()

			acc, next, _, err := UseRememberToken(context.Background(), db, "hero@example.com", token, "203.0.113.7", at(tokenNow), neverPrepared(t))
			assert.ErrorIs(t, err, ErrRememberTokenInvalid)
			assert.Nil(t, acc)
			assert.Empty(t, next)
			assert.NoError(t, mock.ExpectationsWereMet())
		})
	}
}

func TestUseRememberTokenForAnotherEmailChangesNothing(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	token := "ee" + fmt.Sprintf("%062d", 0)
	hash := HashToken(token)
	mock.ExpectBegin()
	mock.ExpectQuery(q("WHERE t.`id` = ? FOR UPDATE")).WithArgs(hash).
		WillReturnRows(tokenRowFor(hash, 0, "", tokenNow.Add(time.Hour).Unix(), tokenPasswordHash))
	mock.ExpectRollback()

	_, _, _, err = UseRememberToken(context.Background(), db, "someone.else@example.com", token, "203.0.113.7", at(tokenNow), neverPrepared(t))
	assert.ErrorIs(t, err, ErrRememberTokenInvalid)
	assert.NoError(t, mock.ExpectationsWereMet(), "no row deleted, none updated")
}

func TestUseRememberTokenUnknownOrMalformed(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	for _, bad := range []string{"", "short", "ZZ" + fmt.Sprintf("%062d", 0), fmt.Sprintf("%064d", 0) + "0"} {
		_, _, _, err := UseRememberToken(context.Background(), db, "hero@example.com", bad, "203.0.113.7", at(tokenNow), neverPrepared(t))
		assert.ErrorIs(t, err, ErrRememberTokenInvalid, "%q never reaches the database", bad)
	}

	token := "ff" + fmt.Sprintf("%062d", 0)
	hash := HashToken(token)
	mock.ExpectBegin()
	mock.ExpectQuery(q("WHERE t.`id` = ? FOR UPDATE")).WithArgs(hash).WillReturnRows(sqlmock.NewRows(tokenColumns()))
	mock.ExpectQuery(q("WHERE t.`previous_id` = ? FOR UPDATE")).WithArgs(hash).WillReturnRows(sqlmock.NewRows(tokenColumns()))
	mock.ExpectQuery(q("WHERE t.`chain` = ? FOR UPDATE")).WithArgs(token[:32]).WillReturnRows(sqlmock.NewRows(tokenColumns()))
	mock.ExpectRollback()
	_, _, _, err = UseRememberToken(context.Background(), db, "hero@example.com", token, "203.0.113.7", at(tokenNow), neverPrepared(t))
	assert.ErrorIs(t, err, ErrRememberTokenInvalid)
	assert.NoError(t, mock.ExpectationsWereMet())
}

// expectForgetLookup: a forget's lookups, as a login's: the current token, then the token it replaced, then the chain;
// the row comes back from the lookup named by `at` ("" for none)
func expectForgetLookup(mock sqlmock.Sqlmock, token, at string, row *sqlmock.Rows) {
	hash := HashToken(token)
	mock.ExpectBegin()
	for _, lookup := range []struct{ column, arg string }{{"id", hash}, {"previous_id", hash}, {"chain", token[:32]}} {
		if lookup.column == at {
			mock.ExpectQuery(q("WHERE t.`" + lookup.column + "` = ? FOR UPDATE")).WithArgs(lookup.arg).WillReturnRows(row)
			return
		}
		mock.ExpectQuery(q("WHERE t.`" + lookup.column + "` = ? FOR UPDATE")).WithArgs(lookup.arg).WillReturnRows(sqlmock.NewRows(tokenColumns()))
	}
}

// Forget This Device ends the device but keeps its row as a mark (owner D94, Astra 04 A-08: deleting it let a thief who
// forgot the stolen device keep the game session its token had made, since the owner's older token then matched
// nothing). Its expiry only moves back: a second forget can't stretch the mark. The token it replaced, while the device
// still works, ends the device and the one game session that replacement made (owner D94, refined 2026-10-08, Astra 04
// B-10): the client forgets a sign-in whose answer never came that way, and only a thief who used a copied token once
// holds that session; the device's current token ends no game session
func TestForgetRememberTokenEndsItsDeviceAndKeepsItsMark(t *testing.T) {
	for _, tc := range []struct {
		name string
		at   string
		row  *sqlmock.Rows
	}{
		{"its current token", "id", tokenRowFor("current-hash", 0, "", tokenNow.Add(time.Hour).Unix(), tokenPasswordHash)},
		{"the token it replaced, the device still working", "previous_id",
			tokenRowFor("current-hash", tokenNow.Add(-time.Hour).Unix(), "203.0.113.7", tokenNow.Add(time.Hour).Unix(), tokenPasswordHash)},
		{"its current token, forgotten already", "id", tokenRowFor("current-hash", 0, "", tokenNow.Add(-time.Hour).Unix(), tokenPasswordHash)},
	} {
		t.Run(tc.name, func(t *testing.T) {
			db, mock, err := sqlmock.New()
			assert.NoError(t, err)
			defer db.Close()

			token := heroChain + "12" + fmt.Sprintf("%030d", 0)
			expectForgetLookup(mock, token, tc.at, tc.row)
			mock.ExpectExec(q("UPDATE `lunaris_login_tokens` SET `expires` = LEAST(`expires`, ?) WHERE `chain` = ?")).
				WithArgs(tokenNow.Unix()-1, heroChain).WillReturnResult(sqlmock.NewResult(0, 1))
			if tc.at == "previous_id" {
				// (B-10: the game session that replacement made, kept with the device; a forget by the current token ends none)
				mock.ExpectExec(q("SET STATEMENT innodb_lock_wait_timeout = 3 FOR DELETE FROM `account_sessions` WHERE `id` = (SELECT `previous_session` FROM `lunaris_login_tokens` WHERE `id` = ?)")).
					WithArgs("current-hash").WillReturnResult(sqlmock.NewResult(0, 1))
			}
			mock.ExpectCommit()

			assert.NoError(t, ForgetRememberToken(context.Background(), db, token, at(tokenNow)))
			assert.NoError(t, mock.ExpectationsWereMet(), "the row stays as the device's mark (never deleted); only the token it replaced ends a game session, the one that replacement made")
		})
	}

	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()
	assert.NoError(t, ForgetRememberToken(context.Background(), db, "not-a-token", at(tokenNow)), "a malformed token is ignored")
	token := heroChain + "34" + fmt.Sprintf("%030d", 0)
	expectForgetLookup(mock, token, "", nil)
	mock.ExpectRollback()
	assert.NoError(t, ForgetRememberToken(context.Background(), db, token, at(tokenNow)), "an unknown token changes nothing")
	assert.NoError(t, mock.ExpectationsWereMet())
}

// a forget with a token older than the device's current one is a copy, as at a login (the owner, 2026-10-07, D94: the
// client sends its old token as a forget whenever the player types the password, unticks Remember Me or forgets the
// device, so a thief who had forgotten the stolen device was never caught there): the device's mark goes, and every game
// session of the account with it
func TestForgetRememberTokenWithAnOlderTokenIsACopy(t *testing.T) {
	for _, tc := range []struct {
		name string
		at   string
		row  *sqlmock.Rows
	}{
		{"the token it replaced, after the device ended", "previous_id",
			tokenRowFor("thiefs-token-hash", tokenNow.Add(-time.Hour+2*time.Minute).Unix(), "198.51.100.4", tokenNow.Add(-time.Hour).Unix(), tokenPasswordHash)},
		{"an older one, the device ended", "chain",
			tokenRowFor("thiefs-token-hash", 0, "198.51.100.4", tokenNow.Add(-time.Hour).Unix(), tokenPasswordHash)},
		{"an older one, the device still working (two uses since it)", "chain",
			tokenRowFor("thiefs-token-hash", tokenNow.Add(-time.Minute).Unix(), "198.51.100.4", tokenNow.Add(time.Hour).Unix(), tokenPasswordHash)},
	} {
		t.Run(tc.name, func(t *testing.T) {
			db, mock, err := sqlmock.New()
			assert.NoError(t, err)
			defer db.Close()

			older := heroChain + "fedcba9876543210fedcba9876543210"
			expectForgetLookup(mock, older, tc.at, tc.row)
			mock.ExpectExec(q("DELETE FROM `lunaris_login_tokens` WHERE `chain` = ?")).WithArgs(heroChain).WillReturnResult(sqlmock.NewResult(0, 1))
			mock.ExpectExec(q("DELETE FROM `account_sessions` WHERE `account_id` = ?")).WithArgs(uint32(7)).WillReturnResult(sqlmock.NewResult(0, 1))
			mock.ExpectCommit()

			assert.NoError(t, ForgetRememberToken(context.Background(), db, older, at(tokenNow)))
			assert.NoError(t, mock.ExpectationsWereMet(), "the device and every game session of the account end")
		})
	}
}

// an older token of a device that was forgotten (its mark: expires in the past) is still a copy at a login: the mark goes,
// and every game session of the account with it (owner D94); so is the token it replaced, sent again within its 2
// minutes from the same address (the thief's, a shared one): a device that has ended takes no lost reply's grace
func TestUseRememberTokenAnOlderTokenOfAForgottenDeviceIsACopy(t *testing.T) {
	for _, tc := range []struct {
		name  string
		path  string
		until int64
	}{
		{"the token it replaced", "previous_id", tokenNow.Add(-time.Hour + 2*time.Minute).Unix()},
		{"the token it replaced, within its 2 minutes from the same address", "previous_id", tokenNow.Add(time.Minute).Unix()},
		{"an older one", "chain", tokenNow.Add(-time.Hour + 2*time.Minute).Unix()},
	} {
		t.Run(tc.name, func(t *testing.T) {
			db, mock, err := sqlmock.New()
			assert.NoError(t, err)
			defer db.Close()

			older := heroChain + "fedcba9876543210fedcba9876543210"
			olderHash := HashToken(older)
			// (forgotten a minute ago, right after the thief's login from 203.0.113.7 replaced the owner's token)
			mark := tokenRowFor("thiefs-token-hash", tc.until, "203.0.113.7", tokenNow.Add(-time.Minute).Unix(), tokenPasswordHash)
			mock.ExpectBegin()
			mock.ExpectQuery(q("WHERE t.`id` = ? FOR UPDATE")).WithArgs(olderHash).WillReturnRows(sqlmock.NewRows(tokenColumns()))
			if tc.path == "chain" {
				mock.ExpectQuery(q("WHERE t.`previous_id` = ? FOR UPDATE")).WithArgs(olderHash).WillReturnRows(sqlmock.NewRows(tokenColumns()))
				mock.ExpectQuery(q("WHERE t.`chain` = ? FOR UPDATE")).WithArgs(heroChain).WillReturnRows(mark)
			} else {
				mock.ExpectQuery(q("WHERE t.`previous_id` = ? FOR UPDATE")).WithArgs(olderHash).WillReturnRows(mark)
			}
			mock.ExpectExec(q("DELETE FROM `lunaris_login_tokens` WHERE `chain` = ?")).WithArgs(heroChain).WillReturnResult(sqlmock.NewResult(0, 1))
			mock.ExpectExec(q("DELETE FROM `account_sessions` WHERE `account_id` = ?")).WithArgs(uint32(7)).WillReturnResult(sqlmock.NewResult(0, 1))
			mock.ExpectCommit()

			acc, next, _, err := UseRememberToken(context.Background(), db, "hero@example.com", older, "203.0.113.7", at(tokenNow), neverPrepared(t))
			assert.ErrorIs(t, err, ErrRememberTokenReused, "the thief's game session ends")
			if assert.NotNil(t, acc) {
				assert.Equal(t, uint32(7), acc.ID)
			}
			assert.Empty(t, next)
			assert.NoError(t, mock.ExpectationsWereMet())
		})
	}
}

// game sessions go once they end; a device's row 24 hours (and a minute) after it ended: its mark, D94
func TestPruneLoginRows(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	mock.ExpectExec(q("DELETE FROM `account_sessions` WHERE `expires` < ?")).WithArgs(tokenNow.Unix()).WillReturnResult(sqlmock.NewResult(0, 3))
	mock.ExpectExec(q("DELETE FROM `lunaris_login_tokens` WHERE `expires` < ?")).WithArgs(tokenNow.Add(-24*time.Hour - time.Minute).Unix()).WillReturnResult(sqlmock.NewResult(0, 1))
	assert.NoError(t, PruneLoginRows(context.Background(), db, tokenNow))
	assert.NoError(t, mock.ExpectationsWereMet())
}

func TestEnsureRememberTokens(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	// a table made before previous_session (Astra 04 B-10) gets it, in place (INSTANT); each statement waits at most 2
	// seconds for the table, the CREATE too, which waits for a held table even when it exists (B-10's review: the start
	// runs it before the HTTP side listens, and MariaDB's own wait is a year)
	ctx := context.Background()
	create := q("SET STATEMENT lock_wait_timeout = 2 FOR CREATE TABLE IF NOT EXISTS `lunaris_login_tokens`")
	columns := q("SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'lunaris_login_tokens' AND COLUMN_NAME = 'previous_session'")
	mock.ExpectExec(create).WillReturnResult(sqlmock.NewResult(0, 0))
	mock.ExpectQuery(columns).WillReturnRows(sqlmock.NewRows([]string{"n"}).AddRow(0))
	mock.ExpectExec(q("SET STATEMENT lock_wait_timeout = 2 FOR ALTER TABLE `lunaris_login_tokens` ADD COLUMN IF NOT EXISTS `previous_session` CHAR(64) NULL DEFAULT NULL, ALGORITHM = INSTANT")).
		WillReturnResult(sqlmock.NewResult(0, 0))
	assert.NoError(t, EnsureRememberTokens(ctx, db))
	// ... and one that has it is left alone (no ALTER at every start)
	mock.ExpectExec(create).WillReturnResult(sqlmock.NewResult(0, 0))
	mock.ExpectQuery(columns).WillReturnRows(sqlmock.NewRows([]string{"n"}).AddRow(1))
	assert.NoError(t, EnsureRememberTokens(ctx, db))
	assert.Error(t, EnsureRememberTokens(ctx, nil))
	assert.NoError(t, mock.ExpectationsWereMet())
	assert.Contains(t, createRememberTokensTable, "`previous_session` CHAR(64) NULL DEFAULT NULL", "a new table has it from the start")
}

// lockedClock (Astra 04 A-12): reads tokenNow until the token's row has been looked up `after` times, then 5 seconds
// later, as when the lookup waited for the device's row while a forget committed (the row read then holds the forget's
// mark). A time read before the lookup, as the login's own start was, gets tokenNow. marker: the statement counted as
// the lookup ("" for a token's row; the account's FOR UPDATE for a password login's new device)
type lockedClock struct {
	lookups, after int
	marker         string
}

func (c *lockedClock) now() time.Time {
	if c.lookups >= c.after {
		return tokenNow.Add(5 * time.Second)
	}
	return tokenNow
}

// newLockedMock: sqlmock with its own matcher, counting each lookup (of a token's row, or c.marker) as it runs
func newLockedMock(t *testing.T, c *lockedClock) (*sql.DB, sqlmock.Sqlmock) {
	t.Helper()
	marker := c.marker
	if marker == "" {
		marker = "FROM `lunaris_login_tokens` t INNER JOIN"
	}
	db, mock, err := sqlmock.New(sqlmock.QueryMatcherOption(sqlmock.QueryMatcherFunc(func(expected, actual string) error {
		err := sqlmock.QueryMatcherRegexp.Match(expected, actual)
		if err == nil && strings.Contains(actual, marker) {
			c.lookups++
		}
		return err
	})))
	assert.NoError(t, err)
	return db, mock
}

// logTo: the login server's log goes to a file of the test's own (put back at its end)
func logTo(t *testing.T) string {
	t.Helper()
	logPath := filepath.Join(t.TempDir(), "login-server.txt")
	logger.Init(logrus.InfoLevel, logPath)
	t.Cleanup(func() { logger.Init(logrus.InfoLevel) })
	return logPath
}

// B-10's review: the delete of the game session the token's replacement made waited out its 3 seconds (a held session
// row: the hourly prune, Canary's start). The forget used to fail whole, the device's end with it, and the client sends a
// forget once: the owner's forget of a stolen token was lost. The device ends now without that session, with a warning
func TestForgetRememberTokenEndsTheDeviceWhenItsSessionIsHeld(t *testing.T) {
	logPath := logTo(t)
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	token := heroChain + "12" + fmt.Sprintf("%030d", 0)
	working := func() *sqlmock.Rows {
		return tokenRowFor("current-hash", tokenNow.Add(-time.Hour).Unix(), "203.0.113.7", tokenNow.Add(time.Hour).Unix(), tokenPasswordHash)
	}
	expectForgetLookup(mock, token, "previous_id", working())
	mock.ExpectExec(q("UPDATE `lunaris_login_tokens` SET `expires` = LEAST(`expires`, ?) WHERE `chain` = ?")).
		WithArgs(tokenNow.Unix()-1, heroChain).WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectExec(q("SET STATEMENT innodb_lock_wait_timeout = 3 FOR DELETE FROM `account_sessions`")).
		WillReturnError(&mysqlDriver.MySQLError{Number: 1205, Message: "Lock wait timeout exceeded; try restarting transaction"})
	mock.ExpectRollback()
	// (the second try: the device ends, its session left)
	expectForgetLookup(mock, token, "previous_id", working())
	mock.ExpectExec(q("UPDATE `lunaris_login_tokens` SET `expires` = LEAST(`expires`, ?) WHERE `chain` = ?")).
		WithArgs(tokenNow.Unix()-1, heroChain).WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectCommit()

	assert.NoError(t, ForgetRememberToken(context.Background(), db, token, at(tokenNow)))
	assert.NoError(t, mock.ExpectationsWereMet(), "the device ends on the second try, without the held session")
	written, _ := os.ReadFile(logPath)
	assert.Contains(t, string(written), "WARN", "a warning, no error (L17): %s", written)
	assert.Contains(t, string(written), "account 7's device was forgotten by the token it replaced")
	assert.NotContains(t, string(written), "ERRO")
}

// ... and a lost reply's grace whose delete of the lost session lost a deadlock (to the hourly prune) runs again; one
// whose delete waited out its 3 seconds fails the login with the token as it was (no client of ours sends it: our client
// never sends a token twice)
func TestUseRememberTokenGraceTriesADeadlockAgain(t *testing.T) {
	for _, tc := range []struct {
		name    string
		failure *mysqlDriver.MySQLError
	}{
		{"a deadlock: tried again", &mysqlDriver.MySQLError{Number: 1213, Message: "Deadlock found"}},
		{"a lock wait: the login fails, nothing changes", &mysqlDriver.MySQLError{Number: 1205, Message: "Lock wait timeout exceeded"}},
	} {
		t.Run(tc.name, func(t *testing.T) {
			db, mock, err := sqlmock.New()
			assert.NoError(t, err)
			defer db.Close()

			old := heroChain + "fedcba9876543210fedcba9876543210"
			oldHash := HashToken(old)
			lookups := func() {
				mock.ExpectBegin()
				mock.ExpectQuery(q("WHERE t.`id` = ? FOR UPDATE")).WithArgs(oldHash).WillReturnRows(sqlmock.NewRows(tokenColumns()))
				mock.ExpectQuery(q("WHERE t.`previous_id` = ? FOR UPDATE")).WithArgs(oldHash).
					WillReturnRows(tokenRowFor("current-hash", tokenNow.Add(time.Minute).Unix(), "203.0.113.7", tokenNow.Add(time.Hour).Unix(), tokenPasswordHash))
			}
			graceDelete := q("SET STATEMENT innodb_lock_wait_timeout = 3 FOR DELETE FROM `account_sessions` WHERE `id` = (SELECT `previous_session` FROM `lunaris_login_tokens` WHERE `id` = ?)")
			lookups()
			mock.ExpectExec(graceDelete).WithArgs("current-hash").WillReturnError(tc.failure)
			mock.ExpectRollback()
			if tc.failure.Number == 1213 {
				lookups()
				mock.ExpectExec(graceDelete).WithArgs("current-hash").WillReturnResult(sqlmock.NewResult(0, 1))
				mock.ExpectExec(q("UPDATE `lunaris_login_tokens` SET `id` = ?, `last_used` = ?")).WillReturnResult(sqlmock.NewResult(0, 1))
				mock.ExpectExec(q("INSERT INTO `account_sessions`")).WillReturnResult(sqlmock.NewResult(0, 1))
				mock.ExpectCommit()
			}

			acc, next, _, err := UseRememberToken(context.Background(), db, "hero@example.com", old, "203.0.113.7", at(tokenNow), nil)
			if tc.failure.Number == 1213 {
				assert.NoError(t, err)
				assert.Regexp(t, `^[0-9a-f]{64}$`, next)
			} else {
				assert.Error(t, err)
				assert.Nil(t, acc)
				assert.Empty(t, next, "no new token: the device keeps the one it has")
			}
			assert.NoError(t, mock.ExpectationsWereMet())
		})
	}
}

// Astra 04 A-12: a forget that committed while the login waited for the device's row (here: the row read holds its mark,
// the device ended at tokenNow+2) is judged by the time after the wait. The login, which started at tokenNow, took the
// device for working and made it work again; it is refused now, the mark kept
func TestUseRememberTokenJudgesTheRowByTheTimeAfterItsLock(t *testing.T) {
	clock := &lockedClock{after: 1}
	db, mock := newLockedMock(t, clock)
	defer db.Close()

	token := heroChain + "0123456789abcdef0123456789abcdef"
	hash := HashToken(token)
	mock.ExpectBegin()
	mock.ExpectQuery(q("WHERE t.`id` = ? FOR UPDATE")).WithArgs(hash).
		WillReturnRows(tokenRowFor(hash, 0, "", tokenNow.Add(time.Second).Unix(), tokenPasswordHash))
	mock.ExpectExec(q("UPDATE `lunaris_login_tokens` SET `expires` = LEAST(`expires`, ?) WHERE `chain` = ?")).
		WithArgs(tokenNow.Add(5*time.Second).Unix()-1, heroChain).WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectCommit()

	acc, next, _, err := UseRememberToken(context.Background(), db, "hero@example.com", token, "203.0.113.7", clock.now, neverPrepared(t))
	assert.ErrorIs(t, err, ErrRememberTokenInvalid, "the device was forgotten while the login waited")
	assert.Nil(t, acc)
	assert.Empty(t, next)
	assert.NoError(t, mock.ExpectationsWereMet(), "no new token: the mark stays")
}

// ... the token it replaced, sent again within its 2 minutes from the same address while the device was forgotten: a
// copy (D94), never a lost reply's grace that makes the ended device work again
func TestUseRememberTokenGraceJudgedByTheTimeAfterItsLock(t *testing.T) {
	clock := &lockedClock{after: 2}
	db, mock := newLockedMock(t, clock)
	defer db.Close()

	old := heroChain + "fedcba9876543210fedcba9876543210"
	oldHash := HashToken(old)
	mock.ExpectBegin()
	mock.ExpectQuery(q("WHERE t.`id` = ? FOR UPDATE")).WithArgs(oldHash).WillReturnRows(sqlmock.NewRows(tokenColumns()))
	mock.ExpectQuery(q("WHERE t.`previous_id` = ? FOR UPDATE")).WithArgs(oldHash).
		WillReturnRows(tokenRowFor("current-hash", tokenNow.Add(time.Minute).Unix(), "203.0.113.7", tokenNow.Add(time.Second).Unix(), tokenPasswordHash))
	mock.ExpectExec(q("DELETE FROM `lunaris_login_tokens` WHERE `chain` = ?")).WithArgs(heroChain).WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectExec(q("DELETE FROM `account_sessions` WHERE `account_id` = ?")).WithArgs(uint32(7)).WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectCommit()

	acc, next, _, err := UseRememberToken(context.Background(), db, "hero@example.com", old, "203.0.113.7", clock.now, neverPrepared(t))
	assert.ErrorIs(t, err, ErrRememberTokenReused, "the device had ended: no grace")
	if assert.NotNil(t, acc) {
		assert.Equal(t, uint32(7), acc.ID)
	}
	assert.Empty(t, next)
	assert.NoError(t, mock.ExpectationsWereMet())
}

// ... and a forget of that token, waiting while another forget ended the device: a copy (D94), not an ordinary forget that
// leaves the thief's game session
func TestForgetRememberTokenJudgedByTheTimeAfterItsLock(t *testing.T) {
	clock := &lockedClock{after: 2}
	db, mock := newLockedMock(t, clock)
	defer db.Close()

	older := heroChain + "fedcba9876543210fedcba9876543210"
	expectForgetLookup(mock, older, "previous_id",
		tokenRowFor("thiefs-token-hash", tokenNow.Add(-time.Minute).Unix(), "198.51.100.4", tokenNow.Add(time.Second).Unix(), tokenPasswordHash))
	mock.ExpectExec(q("DELETE FROM `lunaris_login_tokens` WHERE `chain` = ?")).WithArgs(heroChain).WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectExec(q("DELETE FROM `account_sessions` WHERE `account_id` = ?")).WithArgs(uint32(7)).WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectCommit()

	assert.NoError(t, ForgetRememberToken(context.Background(), db, older, clock.now))
	assert.NoError(t, mock.ExpectationsWereMet(), "the device and every game session of the account end")
}

// ... and on every try: a deadlock's second try reads the time again after its own lookup (the device was forgotten
// between the two tries)
func TestUseRememberTokenReadsTheTimeAgainOnATry(t *testing.T) {
	clock := &lockedClock{after: 2}
	db, mock := newLockedMock(t, clock)
	defer db.Close()

	token := heroChain + "0123456789abcdef0123456789abcdef"
	hash := HashToken(token)
	mock.ExpectBegin()
	mock.ExpectQuery(q("WHERE t.`id` = ? FOR UPDATE")).WithArgs(hash).
		WillReturnRows(tokenRowFor(hash, 0, "", tokenNow.Add(time.Hour).Unix(), tokenPasswordHash))
	mock.ExpectExec(q("UPDATE `lunaris_login_tokens` SET `id` = ?")).WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectExec(q("INSERT INTO `account_sessions`")).WillReturnError(&mysqlDriver.MySQLError{Number: 1213, Message: "Deadlock found"})
	mock.ExpectRollback()
	mock.ExpectBegin()
	mock.ExpectQuery(q("WHERE t.`id` = ? FOR UPDATE")).WithArgs(hash).
		WillReturnRows(tokenRowFor(hash, 0, "", tokenNow.Add(time.Second).Unix(), tokenPasswordHash))
	mock.ExpectExec(q("UPDATE `lunaris_login_tokens` SET `expires` = LEAST(`expires`, ?) WHERE `chain` = ?")).
		WithArgs(tokenNow.Add(5*time.Second).Unix()-1, heroChain).WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectCommit()

	_, next, _, err := UseRememberToken(context.Background(), db, "hero@example.com", token, "203.0.113.7", clock.now, nil)
	assert.ErrorIs(t, err, ErrRememberTokenInvalid, "the second try sees the device forgotten")
	assert.Empty(t, next)
	assert.NoError(t, mock.ExpectationsWereMet())
}
