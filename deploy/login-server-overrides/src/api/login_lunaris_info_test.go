package api

// LunarisOT (client chat, 2026-10-05): the Lunaris Client's own block in the login answer (its character list's VIP line
// and daily reward markers). The Standard Client never asks for it, and its answer stays as it was.

import (
	"database/sql"
	"encoding/json"
	"regexp"
	"strings"
	"testing"

	"github.com/DATA-DOG/go-sqlmock"
	"github.com/opentibiabr/login-server/src/api/models"
	"github.com/opentibiabr/login-server/src/database"
	"github.com/opentibiabr/login-server/src/grpc/login_proto_messages"
	"github.com/stretchr/testify/assert"
)

func expectLunarisBlock(mock sqlmock.Sqlmock, vipUntil uint64, ready ...string) {
	mock.ExpectQuery(regexp.QuoteMeta("SELECT `value` FROM `global_storage` WHERE `key` = ?")).WithArgs("14110").
		WillReturnRows(sqlmock.NewRows([]string{"value"}).AddRow("100"))
	mock.ExpectQuery(regexp.QuoteMeta("SELECT `vip_until` FROM `accounts` WHERE `id` = ?")).WithArgs(uint32(7)).
		WillReturnRows(sqlmock.NewRows([]string{"vip_until"}).AddRow(vipUntil))
	rows := sqlmock.NewRows([]string{"name"})
	for _, name := range ready {
		rows.AddRow(name)
	}
	mock.ExpectQuery(regexp.QuoteMeta("SELECT `p`.`name` FROM `players` `p` LEFT JOIN `player_storage` `s`")).
		WithArgs(13412, uint32(7), sqlmock.AnyArg()).WillReturnRows(rows)
}

func TestTheLunarisBlockOnlyWhenTheLunarisClientAsks(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()
	svc := &countingLoginService{byEmail: map[string]*login_proto_messages.LoginResponse{"hero@example.com": okResponse("session-key-1")}}
	api := &Api{GrpcConnection: newCountingClient(t, svc), DB: db,
		LuaConfigManager: luaConfig(t, "authType = \"session\"\nglobalServerSaveTime = \"06:00:00\"\n")}
	router := newTestRouter(api)

	// the Standard Client: no block, and not one more database question
	out := post(router, loginBody("hero@example.com", "right-password"), "")
	_, has := out["lunaris"]
	assert.False(t, has, "the Standard Client's answer stays CipSoft's")
	assert.NotNil(t, out["session"])
	assert.NoError(t, mock.ExpectationsWereMet())

	// the Lunaris Client: the VIP end and the characters with a daily reward to collect
	mock.ExpectQuery(regexp.QuoteMeta("SELECT `account_id` FROM `account_sessions` WHERE `id` = ?")).
		WithArgs(database.HashToken("session-key-1")).WillReturnRows(sqlmock.NewRows([]string{"account_id"}).AddRow(uint32(7)))
	expectLunarisBlock(mock, 1900000000, "Knight Hero", "Druid Hero")
	b, _ := json.Marshal(models.RequestPayload{Type: "login", Email: "hero@example.com", Password: "right-password", Client: "lunaris"})
	out = post(router, string(b), "")
	block, ok := out["lunaris"].(map[string]interface{})
	if assert.True(t, ok, "the block is there") {
		assert.Equal(t, float64(1900000000), block["vipuntil"])
		assert.Equal(t, []interface{}{"Knight Hero", "Druid Hero"}, block["dailyrewardready"])
	}
	assert.NoError(t, mock.ExpectationsWereMet())

	// no VIP and every reward taken: the block says so (an empty list, never missing)
	mock.ExpectQuery(regexp.QuoteMeta("SELECT `account_id` FROM `account_sessions` WHERE `id` = ?")).
		WithArgs(database.HashToken("session-key-1")).WillReturnRows(sqlmock.NewRows([]string{"account_id"}).AddRow(uint32(7)))
	expectLunarisBlock(mock, 0)
	out = post(router, string(b), "")
	block, ok = out["lunaris"].(map[string]interface{})
	if assert.True(t, ok) {
		assert.Equal(t, float64(0), block["vipuntil"])
		assert.Equal(t, []interface{}{}, block["dailyrewardready"])
	}
	assert.NoError(t, mock.ExpectationsWereMet())

	// anything failing leaves the block out; the login itself goes on
	mock.ExpectQuery(regexp.QuoteMeta("SELECT `account_id` FROM `account_sessions` WHERE `id` = ?")).
		WithArgs(database.HashToken("session-key-1")).WillReturnError(sql.ErrNoRows)
	out = post(router, string(b), "")
	_, has = out["lunaris"]
	assert.False(t, has)
	assert.NotNil(t, out["session"])
	assert.Nil(t, out["errorCode"])
	assert.NoError(t, mock.ExpectationsWereMet())
}

func TestTheLunarisBlockNeverReachesTheStandardClientsBytes(t *testing.T) {
	svc := &countingLoginService{byEmail: map[string]*login_proto_messages.LoginResponse{"hero@example.com": okResponse("s1")}}
	api := &Api{GrpcConnection: newCountingClient(t, svc)}
	out := post(newTestRouter(api), loginBody("hero@example.com", "right-password"), "")
	text, _ := json.Marshal(out)
	assert.False(t, strings.Contains(string(text), "lunaris"), "no field of ours in the Standard Client's answer")
}
