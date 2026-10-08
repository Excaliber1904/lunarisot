package api

// LunarisOT (Astra review 04, A-05's review): a Remember Me login that fails before its game session (here its character
// list) answers with that failure and leaves the device its token: the replacement is rolled back. Before, the new token
// was committed first, and the client, which never got it, was taken for a copy at its next try after 2 minutes. The
// follow-up review: the world's name is checked before the token's transaction (config.lua is never read under its row
// locks), and the steps of a good token's login run in order. Round 2 (A-11): the game session is stored in the token's
// transaction too, so a session that fails leaves the token as it was.

import (
	"context"
	"database/sql/driver"
	"encoding/json"
	"errors"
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
	"github.com/opentibiabr/login-server/src/configs"
	"github.com/opentibiabr/login-server/src/database"
	"github.com/opentibiabr/login-server/src/logger"
	"github.com/opentibiabr/login-server/src/serviceerrors"
	"github.com/sirupsen/logrus"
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

// expectCharacters: the token's account's character list (one character)
func expectCharacters(mock sqlmock.Sqlmock) {
	mock.ExpectQuery("SELECT name, level, sex, vocation").WillReturnRows(sqlmock.NewRows([]string{"name", "level", "sex", "vocation",
		"looktype", "lookhead", "lookbody", "looklegs", "lookfeet", "lookaddons", "lastlogin"}).
		AddRow("Hero", 8, 1, 1, 128, 0, 0, 0, 0, 0, 1_700_000_000))
}

// a good token: the characters are read inside the token's transaction, then the new token and the game session are
// written in it and committed together (Astra 04 A-11), and the answer carries both
func TestATokenLoginsStepsRunInOrder(t *testing.T) {
	t.Setenv(configs.EnvServerPathKey, "") // (no config.lua check)
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	sessionID := &recorded{}
	mock.ExpectBegin()
	mock.ExpectQuery(regexp.QuoteMeta("WHERE t.`id` = ? FOR UPDATE")).WithArgs(database.HashToken(prepareToken)).WillReturnRows(prepareTokenRow())
	expectCharacters(mock)
	mock.ExpectExec(regexp.QuoteMeta("UPDATE `lunaris_login_tokens` SET `id` = ?")).WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectExec(regexp.QuoteMeta("INSERT INTO `account_sessions`")).WithArgs(sessionID, uint32(7), sqlmock.AnyArg()).
		WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectCommit()

	api := &Api{DB: db, LuaConfigManager: luaConfig(t, "authType = \"session\"\n"), Failures: limiter.NewFailureLimiter()}
	out := postPrepareToken(t, api)
	_, failed := out["errorCode"]
	assert.False(t, failed, "a good token logs in: %v", out["errorMessage"])
	if session, ok := out["session"].(map[string]interface{}); assert.True(t, ok) {
		assert.Regexp(t, `^[0-9a-f]{64}$`, session["sessionkey"])
		assert.Equal(t, database.HashToken(session["sessionkey"].(string)), sessionID.value, "the session stored is the one handed out")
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
	assert.NoError(t, mock.ExpectationsWereMet(), "in this order: token row, characters, new token, session, one commit")
}

// Astra 04 A-11: a good token whose game session can't be stored (here a lock wait) answers the session's error, hands out
// no new token and counts nothing: the new token is rolled back with the session, so the device keeps the token it has.
// Before, the new token was committed first and the client, which never got it, held a token already replaced
func TestATokenLoginWhoseSessionFailsKeepsItsToken(t *testing.T) {
	t.Setenv(configs.EnvServerPathKey, "") // (no config.lua check)
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	mock.ExpectBegin()
	mock.ExpectQuery(regexp.QuoteMeta("WHERE t.`id` = ? FOR UPDATE")).WithArgs(database.HashToken(prepareToken)).WillReturnRows(prepareTokenRow())
	expectCharacters(mock)
	mock.ExpectExec(regexp.QuoteMeta("UPDATE `lunaris_login_tokens` SET `id` = ?")).WillReturnResult(sqlmock.NewResult(0, 1))
	mock.ExpectExec(regexp.QuoteMeta("INSERT INTO `account_sessions`")).WillReturnError(errors.New("Error 1205: Lock wait timeout exceeded"))
	mock.ExpectRollback()

	api := &Api{DB: db, LuaConfigManager: luaConfig(t, "authType = \"session\"\n"), Failures: limiter.NewFailureLimiter()}
	out := postPrepareToken(t, api)
	assert.Equal(t, float64(serviceerrors.CodeSessionCreateFailed), out["errorCode"], "the session's error is the answer")
	_, has := out["remembertoken"]
	assert.False(t, has, "no new token")
	_, has = out["session"]
	assert.False(t, has, "no session")
	assert.NoError(t, mock.ExpectationsWereMet(), "no commit: the device keeps its token")
	assertNothingCounted(t, api)
}

// a player who closes the client while a token login's transaction runs is no error (L17; the review of A-11): the
// transaction rolls back, nobody is answered, nothing is counted, and the log gets no error line. Before, the login's
// cancelled read was logged as ACCOUNT_DATA_UNAVAILABLE
func TestATokenLoginWhoseClientLeavesLogsNoError(t *testing.T) {
	t.Setenv(configs.EnvServerPathKey, "") // (no config.lua check)
	logPath := filepath.Join(t.TempDir(), "login-server.txt")
	logger.Init(logrus.InfoLevel, logPath)
	t.Cleanup(func() { logger.Init(logrus.InfoLevel) })
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	mock.ExpectBegin()
	mock.ExpectQuery(regexp.QuoteMeta("WHERE t.`id` = ? FOR UPDATE")).WithArgs(database.HashToken(prepareToken)).
		WillDelayFor(2 * time.Second).WillReturnRows(prepareTokenRow())
	mock.ExpectRollback()

	api := &Api{DB: db, LuaConfigManager: luaConfig(t, "authType = \"session\"\n"), Failures: limiter.NewFailureLimiter()}
	b, _ := json.Marshal(models.RequestPayload{Type: "login", Email: "hero@example.com", Token: prepareToken, Remember: true})
	ctx, cancel := context.WithCancel(context.Background())
	request := httptest.NewRequest(http.MethodPost, "/login", strings.NewReader(string(b))).WithContext(ctx)
	request.RemoteAddr = "203.0.113.7:5000"
	time.AfterFunc(100*time.Millisecond, cancel) // the client leaves
	recorder := httptest.NewRecorder()
	newTestRouter(api).ServeHTTP(recorder, request)

	assert.Empty(t, recorder.Body.String(), "nobody to answer")
	written, _ := os.ReadFile(logPath)
	assert.NotContains(t, string(written), "ERRO", "no error line: %s", written)
	assertNothingCounted(t, api)
}

// ... and during the character read, after the token's lookup (Astra 04 round 3, B-11): the read's cancellation was
// written as CHARACTER_LIST_LOAD_FAILED, an error line, and its refusal was answered to nobody
func TestATokenLoginWhoseClientLeavesDuringTheCharactersLogsNoError(t *testing.T) {
	t.Setenv(configs.EnvServerPathKey, "") // (no config.lua check)
	logPath := filepath.Join(t.TempDir(), "login-server.txt")
	logger.Init(logrus.InfoLevel, logPath)
	t.Cleanup(func() { logger.Init(logrus.InfoLevel) })
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()

	mock.ExpectBegin()
	mock.ExpectQuery(regexp.QuoteMeta("WHERE t.`id` = ? FOR UPDATE")).WithArgs(database.HashToken(prepareToken)).WillReturnRows(prepareTokenRow())
	mock.ExpectQuery("SELECT name, level, sex, vocation").WillDelayFor(2 * time.Second).
		WillReturnRows(sqlmock.NewRows([]string{"name", "level", "sex", "vocation", "looktype", "lookhead", "lookbody", "looklegs", "lookfeet", "lookaddons", "lastlogin"}))
	mock.ExpectRollback()

	api := &Api{DB: db, LuaConfigManager: luaConfig(t, "authType = \"session\"\n"), Failures: limiter.NewFailureLimiter()}
	b, _ := json.Marshal(models.RequestPayload{Type: "login", Email: "hero@example.com", Token: prepareToken, Remember: true})
	ctx, cancel := context.WithCancel(context.Background())
	request := httptest.NewRequest(http.MethodPost, "/login", strings.NewReader(string(b))).WithContext(ctx)
	request.RemoteAddr = "203.0.113.7:5000"
	time.AfterFunc(150*time.Millisecond, cancel) // the client leaves during the character read
	recorder := httptest.NewRecorder()
	newTestRouter(api).ServeHTTP(recorder, request)

	assert.Empty(t, recorder.Body.String(), "nobody to answer")
	written, _ := os.ReadFile(logPath)
	assert.NotContains(t, string(written), "ERRO", "no error line: %s", written)
	assert.NoError(t, mock.ExpectationsWereMet(), "rolled back: the device keeps its token")
	assertNothingCounted(t, api)
}

// recorded keeps the value a statement got (sqlmock's argument matcher)
type recorded struct{ value string }

func (r *recorded) Match(v driver.Value) bool {
	s, ok := v.(string)
	r.value = s
	return ok
}
