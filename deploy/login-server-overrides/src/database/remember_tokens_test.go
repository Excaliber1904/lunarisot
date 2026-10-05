package database

import (
	"context"
	"database/sql/driver"
	"fmt"
	"regexp"
	"testing"
	"time"

	"github.com/DATA-DOG/go-sqlmock"
	"github.com/stretchr/testify/assert"
)

// LunarisOT (client launch chat, 2026-10-04): "Remember Me on This Device" tokens

var tokenNow = time.Unix(1_800_000_000, 0)

const tokenPasswordHash = "7c4a8d09ca3762af61e59520943dc26494f8941b" // sha1("123456")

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
		"expires", "email", "name", "password", "type", "premdays", "lastday"}
}

// a token row for account 7 ("hero@example.com"), made 10 days ago, valid for the account's current password
func tokenRowFor(id string, previousUntil int64, previousIP string, expires int64, passwordHash string) *sqlmock.Rows {
	salt := "00112233445566778899aabbccddeeff"
	return sqlmock.NewRows(tokenColumns()).AddRow(id, uint32(7), "chain-of-hero", previousUntil, previousIP, salt,
		passwordCheck(salt, tokenPasswordHash), tokenNow.Add(-10*24*time.Hour).Unix(), expires,
		"hero@example.com", "heroname", passwordHash, uint32(1), uint32(0), uint32(0))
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
	mock.ExpectBegin()
	mock.ExpectQuery(q("SELECT `password` FROM `accounts` WHERE `id` = ? FOR UPDATE")).WithArgs(uint32(7)).
		WillReturnRows(sqlmock.NewRows([]string{"password"}).AddRow(tokenPasswordHash))
	mock.ExpectQuery(q("SELECT `id` FROM `lunaris_login_tokens` WHERE `account_id` = ?")).WithArgs(uint32(7)).WillReturnRows(rows)
	mock.ExpectExec(q("DELETE FROM `lunaris_login_tokens` WHERE `id` = ?")).WithArgs("device-9").WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectExec(q("DELETE FROM `lunaris_login_tokens` WHERE `id` = ?")).WithArgs("device-10").WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectExec(q("INSERT INTO `lunaris_login_tokens`")).
		WithArgs(inserted, uint32(7), sqlmock.AnyArg(), sqlmock.AnyArg(), sqlmock.AnyArg(), tokenNow.Unix(), tokenNow.Unix(),
			tokenNow.Add(RememberTokenLifetime).Unix(), "203.0.113.7").
		WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectCommit()

	token, err := CreateRememberToken(context.Background(), db, 7, "203.0.113.7", tokenNow, tokenPasswordHash)
	assert.NoError(t, err)
	assert.Regexp(t, `^[0-9a-f]{64}$`, token)
	assert.Equal(t, HashToken(token), inserted.value, "only the token's SHA-256 is stored")
	assert.NoError(t, mock.ExpectationsWereMet(), "the two least recently used devices of 11 go: 10 with the new one")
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

	token, err := CreateRememberToken(context.Background(), db, 7, "203.0.113.7", tokenNow, tokenPasswordHash)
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

func TestUseRememberTokenRotates(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	token := "aa" + fmt.Sprintf("%062d", 0)
	hash := HashToken(token)
	newID := &capture{}
	mock.ExpectBegin()
	mock.ExpectQuery(q("FROM `lunaris_login_tokens` t INNER JOIN `accounts` a ON a.`id` = t.`account_id` WHERE t.`id` = ? FOR UPDATE")).
		WithArgs(hash).WillReturnRows(tokenRowFor(hash, 0, "", tokenNow.Add(time.Hour).Unix(), tokenPasswordHash))
	mock.ExpectExec(q("UPDATE `lunaris_login_tokens` SET `id` = ?, `previous_id` = ?, `previous_until` = ?, `previous_ip` = ?, `last_used` = ?, `expires` = ?, `last_ip` = ? WHERE `id` = ?")).
		WithArgs(newID, hash, tokenNow.Add(RememberTokenGrace).Unix(), "203.0.113.7", tokenNow.Unix(),
			tokenNow.Add(RememberTokenLifetime).Unix(), "203.0.113.7", hash).
		WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectCommit()

	acc, next, err := UseRememberToken(context.Background(), db, " Hero@Example.com", token, "203.0.113.7", tokenNow)
	assert.NoError(t, err)
	assert.Equal(t, uint32(7), acc.ID)
	assert.Equal(t, "hero@example.com", acc.Email)
	assert.Equal(t, tokenPasswordHash, acc.AuthHash, "its game session is checked against the password hash read here")
	assert.Regexp(t, `^[0-9a-f]{64}$`, next)
	assert.NotEqual(t, token, next)
	assert.Equal(t, HashToken(next), newID.value)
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
	mock.ExpectCommit()

	_, _, err = UseRememberToken(context.Background(), db, "HeroName", token, "203.0.113.7", tokenNow)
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
	mock.ExpectBegin()
	mock.ExpectQuery(q("WHERE t.`id` = ? FOR UPDATE")).WithArgs(oldHash).WillReturnRows(sqlmock.NewRows(tokenColumns()))
	mock.ExpectQuery(q("WHERE t.`previous_id` = ? FOR UPDATE")).WithArgs(oldHash).
		WillReturnRows(tokenRowFor("current-hash", tokenNow.Add(time.Minute).Unix(), "203.0.113.7", tokenNow.Add(time.Hour).Unix(), tokenPasswordHash))
	mock.ExpectExec(q("UPDATE `lunaris_login_tokens` SET `id` = ?, `last_used` = ?, `expires` = ?, `last_ip` = ? WHERE `id` = ?")).
		WithArgs(newID, tokenNow.Unix(), tokenNow.Add(RememberTokenLifetime).Unix(), "203.0.113.7", "current-hash").
		WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectCommit()

	acc, next, err := UseRememberToken(context.Background(), db, "hero@example.com", old, "203.0.113.7", tokenNow)
	assert.NoError(t, err, "a reply lost on a bad connection: the token before still works for 2 minutes")
	assert.Equal(t, uint32(7), acc.ID)
	assert.Equal(t, HashToken(next), newID.value)
	assert.NoError(t, mock.ExpectationsWereMet())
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
			mock.ExpectExec(q("DELETE FROM `lunaris_login_tokens` WHERE `chain` = ?")).WithArgs("chain-of-hero").WillReturnResult(sqlmock.NewResult(0, 1))
			mock.ExpectExec(q("DELETE FROM `account_sessions` WHERE `account_id` = ?")).WithArgs(uint32(7)).WillReturnResult(sqlmock.NewResult(0, 2))
			mock.ExpectCommit()

			acc, next, err := UseRememberToken(context.Background(), db, "hero@example.com", old, tc.ip, tokenNow)
			assert.ErrorIs(t, err, ErrRememberTokenReused, "the device's tokens end, and the account's game sessions too")
			assert.Equal(t, uint32(7), acc.ID, "the account is named in the log")
			assert.Empty(t, next)
			assert.NoError(t, mock.ExpectationsWereMet())
		})
	}
}

func TestUseRememberTokenEndsAfterAPasswordChangeOrExpiry(t *testing.T) {
	for _, tc := range []struct {
		name         string
		expires      int64
		passwordHash string
	}{
		{"the password changed", tokenNow.Add(time.Hour).Unix(), "b1b3773a05c0ed0176787a4f1574ff0075f7521e"},
		{"expired", tokenNow.Add(-time.Second).Unix(), tokenPasswordHash},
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
			mock.ExpectExec(q("DELETE FROM `lunaris_login_tokens` WHERE `chain` = ?")).WithArgs("chain-of-hero").WillReturnResult(sqlmock.NewResult(0, 1))
			mock.ExpectCommit()

			acc, next, err := UseRememberToken(context.Background(), db, "hero@example.com", token, "203.0.113.7", tokenNow)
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

	_, _, err = UseRememberToken(context.Background(), db, "someone.else@example.com", token, "203.0.113.7", tokenNow)
	assert.ErrorIs(t, err, ErrRememberTokenInvalid)
	assert.NoError(t, mock.ExpectationsWereMet(), "no row deleted, none updated")
}

func TestUseRememberTokenUnknownOrMalformed(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	for _, bad := range []string{"", "short", "ZZ" + fmt.Sprintf("%062d", 0), fmt.Sprintf("%064d", 0) + "0"} {
		_, _, err := UseRememberToken(context.Background(), db, "hero@example.com", bad, "203.0.113.7", tokenNow)
		assert.ErrorIs(t, err, ErrRememberTokenInvalid, "%q never reaches the database", bad)
	}

	token := "ff" + fmt.Sprintf("%062d", 0)
	hash := HashToken(token)
	mock.ExpectBegin()
	mock.ExpectQuery(q("WHERE t.`id` = ? FOR UPDATE")).WithArgs(hash).WillReturnRows(sqlmock.NewRows(tokenColumns()))
	mock.ExpectQuery(q("WHERE t.`previous_id` = ? FOR UPDATE")).WithArgs(hash).WillReturnRows(sqlmock.NewRows(tokenColumns()))
	mock.ExpectRollback()
	_, _, err = UseRememberToken(context.Background(), db, "hero@example.com", token, "203.0.113.7", tokenNow)
	assert.ErrorIs(t, err, ErrRememberTokenInvalid)
	assert.NoError(t, mock.ExpectationsWereMet())
}

func TestForgetRememberTokenEndsItsDevice(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	token := "12" + fmt.Sprintf("%062d", 0)
	hash := HashToken(token)
	mock.ExpectQuery(q("SELECT `chain` FROM `lunaris_login_tokens` WHERE `id` = ? OR `previous_id` = ? LIMIT 1")).WithArgs(hash, hash).
		WillReturnRows(sqlmock.NewRows([]string{"chain"}).AddRow("chain-of-hero"))
	mock.ExpectExec(q("DELETE FROM `lunaris_login_tokens` WHERE `chain` = ?")).WithArgs("chain-of-hero").WillReturnResult(sqlmock.NewResult(0, 2))

	assert.NoError(t, ForgetRememberToken(context.Background(), db, token))
	assert.NoError(t, ForgetRememberToken(context.Background(), db, "not-a-token"), "a malformed token is ignored")
	assert.NoError(t, mock.ExpectationsWereMet())
}

func TestPruneLoginRows(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	mock.ExpectExec(q("DELETE FROM `account_sessions` WHERE `expires` < ?")).WithArgs(tokenNow.Unix()).WillReturnResult(sqlmock.NewResult(0, 3))
	mock.ExpectExec(q("DELETE FROM `lunaris_login_tokens` WHERE `expires` < ?")).WithArgs(tokenNow.Unix()).WillReturnResult(sqlmock.NewResult(0, 1))
	assert.NoError(t, PruneLoginRows(context.Background(), db, tokenNow))
	assert.NoError(t, mock.ExpectationsWereMet())
}

func TestEnsureRememberTokens(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	mock.ExpectExec(q("CREATE TABLE IF NOT EXISTS `lunaris_login_tokens`")).WillReturnResult(sqlmock.NewResult(0, 0))
	assert.NoError(t, EnsureRememberTokens(db))
	assert.Error(t, EnsureRememberTokens(nil))
	assert.NoError(t, mock.ExpectationsWereMet())
}
