package api

// LunarisOT (Astra review 04, A-05's review): a Remember Me login that fails before its game session (here its character
// list) answers with that failure and leaves the device its token: the replacement is rolled back. Before, the new token
// was committed first, and the client, which never got it, was taken for a copy at its next try after 2 minutes. The
// follow-up review: the world's name is checked before the token's transaction (config.lua is never read under its row
// locks), and the steps of a good token's login run in order.

import (
	"encoding/json"
	"errors"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"testing"

	"github.com/DATA-DOG/go-sqlmock"
	"github.com/opentibiabr/login-server/src/api/limiter"
	"github.com/opentibiabr/login-server/src/api/models"
	"github.com/opentibiabr/login-server/src/configs"
	"github.com/opentibiabr/login-server/src/database"
	"github.com/opentibiabr/login-server/src/serviceerrors"
	"github.com/stretchr/testify/assert"
)

const prepareToken = "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"

// prepareTokenRow: the device row of prepareToken, for hero@example.com (account 7) with the password "right-password"
func prepareTokenRow() *sqlmock.Rows {
	columns := []string{"id", "account_id", "chain", "previous_until", "previous_ip", "salt", "password_check", "created",
		"last_used", "expires", "last_ip", "email", "name", "password", "type", "premdays", "lastday"}
	salt := "00112233445566778899aabbccddeeff"
	passwordHash := database.PasswordHash("right-password")
	return sqlmock.NewRows(columns).
		AddRow(database.HashToken(prepareToken), uint32(7), prepareToken[:32], 0, "", salt, database.HashToken(salt+passwordHash),
			1_700_000_000, 1_900_000_000, 4_000_000_000, "203.0.113.7", "hero@example.com", "heroname", passwordHash, uint32(1),
			uint32(0), uint32(0))
}

func postPrepareToken(t *testing.T, api *Api) map[string]interface{} {
	t.Helper()
	b, _ := json.Marshal(models.RequestPayload{Type: "login", Email: "hero@example.com", Token: prepareToken, Remember: true})
	return post(newTestRouter(api), string(b), "203.0.113.7:5000")
}

// assertNothingCounted: the login counted no failed login for its address and account (all 4 free failures are left)
func assertNothingCounted(t *testing.T, api *Api) {
	t.Helper()
	for i := 1; i <= limiter.AccountFreeFailures; i++ {
		wait, _ := api.Failures.Failed("203.0.113.7", "hero@example.com")
		assert.Zero(t, wait, "free failure %d: the login before counted none", i)
	}
}

func TestATokenLoginThatFailsBeforeItsSessionKeepsItsToken(t *testing.T) {
	t.Setenv(configs.EnvServerPathKey, "") // (no config.lua check)
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	mock.ExpectBegin()
	mock.ExpectQuery(regexp.QuoteMeta("WHERE t.`id` = ? FOR UPDATE")).WithArgs(database.HashToken(prepareToken)).WillReturnRows(prepareTokenRow())
	mock.ExpectQuery("SELECT name, level, sex, vocation").WillReturnError(errors.New("the database went away"))
	mock.ExpectRollback()

	api := &Api{DB: db, LuaConfigManager: luaConfig(t, "authType = \"session\"\n"), Failures: limiter.NewFailureLimiter()}
	out := postPrepareToken(t, api)
	assert.Equal(t, float64(serviceerrors.CodeCharacterListLoadFailed), out["errorCode"], "the character list's failure is the answer")
	_, has := out["remembertoken"]
	assert.False(t, has)
	assert.NoError(t, mock.ExpectationsWereMet(), "rolled back: no new token was written, the device keeps the one it has")
	assertNothingCounted(t, api)
}

// the world's name is checked before the token's transaction: a mismatch answers its code with no database work at all
// (no transaction, no row lock while config.lua is read), and counts nothing
func TestATokenLoginChecksTheWorldBeforeItsTokensTransaction(t *testing.T) {
	dir := t.TempDir()
	assert.NoError(t, os.WriteFile(filepath.Join(dir, "config.lua"), []byte("serverName = \"Other\"\n"), 0o600))
	t.Setenv(configs.EnvServerPathKey, dir)
	t.Setenv(configs.EnvServerNameKey, "LunarisOT")
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	api := &Api{DB: db, LuaConfigManager: luaConfig(t, "authType = \"session\"\n"), Failures: limiter.NewFailureLimiter()}
	out := postPrepareToken(t, api)
	assert.Equal(t, float64(configs.ConfigErrorCodeServerNameMismatch), out["errorCode"], "the world's error, before any database work")
	_, has := out["remembertoken"]
	assert.False(t, has)
	assert.NoError(t, mock.ExpectationsWereMet())
	assertNothingCounted(t, api)
}

// a good token: the characters are read inside the token's transaction, the new token is committed, then the game
// session is made in its own transaction (with A-02's check that the device still exists), and the answer carries both
func TestATokenLoginsStepsRunInOrder(t *testing.T) {
	t.Setenv(configs.EnvServerPathKey, "") // (no config.lua check)
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	mock.ExpectBegin()
	mock.ExpectQuery(regexp.QuoteMeta("WHERE t.`id` = ? FOR UPDATE")).WithArgs(database.HashToken(prepareToken)).WillReturnRows(prepareTokenRow())
	mock.ExpectQuery("SELECT name, level, sex, vocation").WillReturnRows(sqlmock.NewRows([]string{"name", "level", "sex", "vocation",
		"looktype", "lookhead", "lookbody", "looklegs", "lookfeet", "lookaddons", "lastlogin"}).
		AddRow("Hero", 8, 1, 1, 128, 0, 0, 0, 0, 0, 1_700_000_000))
	mock.ExpectExec(regexp.QuoteMeta("UPDATE `lunaris_login_tokens` SET `id` = ?")).WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectCommit()
	mock.ExpectBegin()
	mock.ExpectQuery(regexp.QuoteMeta("SELECT `password` FROM `accounts` WHERE `id` = ? FOR UPDATE")).WithArgs(uint32(7)).
		WillReturnRows(sqlmock.NewRows([]string{"password"}).AddRow(database.PasswordHash("right-password")))
	mock.ExpectExec(regexp.QuoteMeta("INSERT INTO `account_sessions`")).WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectQuery(regexp.QuoteMeta("SELECT COUNT(*) FROM `lunaris_login_tokens` WHERE `id` = ?")).
		WillReturnRows(sqlmock.NewRows([]string{"n"}).AddRow(1))
	mock.ExpectCommit()

	api := &Api{DB: db, LuaConfigManager: luaConfig(t, "authType = \"session\"\n"), Failures: limiter.NewFailureLimiter()}
	out := postPrepareToken(t, api)
	_, failed := out["errorCode"]
	assert.False(t, failed, "a good token logs in: %v", out["errorMessage"])
	if session, ok := out["session"].(map[string]interface{}); assert.True(t, ok) {
		assert.Regexp(t, `^[0-9a-f]{64}$`, session["sessionkey"])
	}
	next, _ := out["remembertoken"].(string)
	assert.Regexp(t, `^[0-9a-f]{64}$`, next)
	assert.True(t, strings.HasPrefix(next, prepareToken[:32]), "the device's next token, same chain")
	assert.NotEqual(t, prepareToken, next)
	if play, ok := out["playdata"].(map[string]interface{}); assert.True(t, ok) {
		characters, _ := play["characters"].([]interface{})
		if assert.Len(t, characters, 1) {
			assert.Equal(t, "Hero", characters[0].(map[string]interface{})["name"])
		}
	}
	assert.NoError(t, mock.ExpectationsWereMet(), "in this order: token row, characters, new token, commit, then the session")
}
