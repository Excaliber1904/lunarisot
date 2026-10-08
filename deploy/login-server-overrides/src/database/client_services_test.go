package database

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"os"
	"testing"
	"time"

	"github.com/DATA-DOG/go-sqlmock"
	"github.com/gin-gonic/gin"
	mysqlDriver "github.com/go-sql-driver/mysql"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

func TestHandleCacheInfoCountsPlayersNotStaff(t *testing.T) {
	db, mock, err := sqlmock.New()
	require.NoError(t, err)
	defer db.Close()
	// (the website's rule: no staff character, no character on a staff account)
	mock.ExpectQuery(`SELECT COUNT\(\*\) FROM players_online o INNER JOIN players p ON p.id = o.player_id INNER JOIN accounts a ON a.id = p.account_id WHERE p.group_id < \? AND a.type < \?`).
		WithArgs(4, 4).WillReturnRows(sqlmock.NewRows([]string{"count"}).AddRow(42))

	gin.SetMode(gin.TestMode)
	w := httptest.NewRecorder()
	c, _ := gin.CreateTestContext(w)
	HandleCacheInfo(c, db)

	var body map[string]interface{}
	require.NoError(t, json.Unmarshal(w.Body.Bytes(), &body))
	assert.Equal(t, 200, w.Code)
	assert.Equal(t, float64(42), body["playersonline"])
	for _, key := range []string{"twitchstreams", "twitchviewer", "gamingyoutubestreams", "gamingyoutubeviewer", "lastupdatetimestamp"} {
		assert.Contains(t, body, key)
	}
	assert.NoError(t, mock.ExpectationsWereMet())
}

func TestHandleCacheInfoAnswersZeroOnDatabaseError(t *testing.T) {
	db, mock, err := sqlmock.New()
	require.NoError(t, err)
	defer db.Close()
	mock.ExpectQuery(`SELECT COUNT`).WillReturnError(errors.New("down"))

	w := httptest.NewRecorder()
	c, _ := gin.CreateTestContext(w)
	HandleCacheInfo(c, db)
	var body map[string]interface{}
	require.NoError(t, json.Unmarshal(w.Body.Bytes(), &body))
	assert.Equal(t, 200, w.Code)
	assert.Equal(t, float64(0), body["playersonline"])
}

func TestLoadCompendiumMapsWebsiteNews(t *testing.T) {
	db, mock, err := sqlmock.New()
	require.NoError(t, err)
	defer db.Close()
	now := time.Date(2026, 12, 20, 12, 0, 0, 0, time.UTC)
	recent := now.Add(-24 * time.Hour).Unix()
	old := now.Add(-10 * 24 * time.Hour).Unix()
	mock.ExpectQuery(`SELECT id, title, body, date, last_modified_date FROM myaac_news WHERE hide = 0 AND type = \? ORDER BY date DESC, id DESC LIMIT \?`).
		WithArgs(1, 50).
		WillReturnRows(sqlmock.NewRows([]string{"id", "title", "body", "date", "last_modified_date"}).
			AddRow(2, "Holiday Double XP", "<p>From 23 Dec.</p>", recent, 0).
			AddRow(1, "Welcome to LunarisOT", "The server is up.", old, recent+60))

	entries, maxEdit, err := LoadCompendium(context.Background(), db, now)
	require.NoError(t, err)
	require.Len(t, entries, 2)
	assert.Equal(t, CompendiumEntry{Category: "USEFUL INFO", Headline: "Holiday Double XP", ID: 2, IsRead: false, Message: "<p>From 23 Dec.</p>", PublishDate: recent, Type: "REGULAR"}, entries[0])
	assert.True(t, entries[1].IsRead, "a post older than 3 days shows as read")
	assert.Equal(t, recent+60, maxEdit, "maxeditdate is the latest publish or edit time")
}

func TestLoadCompendiumWithoutWebsiteTables(t *testing.T) {
	db, mock, err := sqlmock.New()
	require.NoError(t, err)
	defer db.Close()
	mock.ExpectQuery(`SELECT id, title`).WillReturnError(&mysqlDriver.MySQLError{Number: 1146, Message: "Table 'canary.myaac_news' doesn't exist"})

	entries, maxEdit, err := LoadCompendium(context.Background(), db, time.Now())
	require.NoError(t, err)
	assert.Empty(t, entries)
	assert.Equal(t, int64(0), maxEdit)
}

// Astra 04 round 3 (X-06's sweep, L17): a player who closes the client while the login screen's numbers or news are read
// is no error; a database that fails while the client still waits writes its line
func TestTheLoginScreensReadsLogNothingForAClientThatLeft(t *testing.T) {
	for _, tc := range []struct {
		name   string
		query  string
		handle func(*gin.Context, *sql.DB)
		line   string
	}{
		{"players online", `SELECT COUNT`, HandleCacheInfo, "players online:"},
		{"the Compendium", `SELECT id, title`, HandleNews, "compendium:"},
	} {
		for _, left := range []bool{true, false} {
			name := tc.name + ", the client left"
			if !left {
				name = tc.name + ", the database failed"
			}
			t.Run(name, func(t *testing.T) {
				logPath := logTo(t)
				db, mock, err := sqlmock.New()
				require.NoError(t, err)
				defer db.Close()
				if left {
					mock.ExpectQuery(tc.query).WillDelayFor(3 * time.Second).WillReturnRows(sqlmock.NewRows([]string{"n"}))
				} else {
					mock.ExpectQuery(tc.query).WillReturnError(errors.New("down"))
				}
				w := httptest.NewRecorder()
				c, _ := gin.CreateTestContext(w)
				ctx, cancel := context.WithCancel(context.Background())
				defer cancel()
				c.Request = httptest.NewRequest(http.MethodGet, "/", nil).WithContext(ctx)
				if left {
					time.AfterFunc(200*time.Millisecond, cancel) // the client leaves during the read
				}
				tc.handle(c, db)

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

func TestHandleNewsFormat(t *testing.T) {
	db, mock, err := sqlmock.New()
	require.NoError(t, err)
	defer db.Close()
	mock.ExpectQuery(`SELECT id, title`).WillReturnRows(sqlmock.NewRows([]string{"id", "title", "body", "date", "last_modified_date"}))

	w := httptest.NewRecorder()
	c, _ := gin.CreateTestContext(w)
	HandleNews(c, db)
	var body map[string]interface{}
	require.NoError(t, json.Unmarshal(w.Body.Bytes(), &body))
	assert.Equal(t, 200, w.Code)
	assert.Equal(t, []interface{}{}, body["gamenews"], "no posts is an empty list, not null")
	for _, key := range []string{"isreturner", "lastupdatetimestamp", "maxeditdate", "showrewardnews"} {
		assert.Contains(t, body, key)
	}
}
