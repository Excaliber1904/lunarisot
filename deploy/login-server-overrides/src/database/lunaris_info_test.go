package database

// LunarisOT (client chat, 2026-10-05): the daily reward's server save, as the game works it out.

import (
	"context"
	"database/sql"
	"regexp"
	"strconv"
	"testing"
	"time"

	"github.com/DATA-DOG/go-sqlmock"
	"github.com/stretchr/testify/assert"
)

func TestScheduledServerSaveIsTodaysOrYesterdays(t *testing.T) {
	early := time.Date(2026, 10, 5, 5, 0, 0, 0, time.Local)
	assert.Equal(t, time.Date(2026, 10, 4, 6, 0, 0, 0, time.Local).Unix(), ScheduledServerSave("06:00:00", early), "before today's save: yesterday's")
	late := time.Date(2026, 10, 5, 7, 0, 0, 0, time.Local)
	assert.Equal(t, time.Date(2026, 10, 5, 6, 0, 0, 0, time.Local).Unix(), ScheduledServerSave("06:00:00", late), "after it: today's")
	assert.Equal(t, time.Date(2026, 10, 5, 6, 30, 0, 0, time.Local).Unix(), ScheduledServerSave("6:30", late), "no seconds")
	assert.Equal(t, time.Date(2026, 10, 5, 6, 0, 0, 0, time.Local).Unix(), ScheduledServerSave("", late), "06:00 when the setting is missing")
	first := time.Date(2026, 11, 1, 2, 0, 0, 0, time.Local)
	assert.Equal(t, time.Date(2026, 10, 31, 6, 0, 0, 0, time.Local).Unix(), ScheduledServerSave("06:00:00", first), "the last day of the month before")
}

func TestLastDailyRewardSaveIsTheLaterOfStoredAndScheduled(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()
	ctx := context.Background()
	now := time.Date(2026, 10, 5, 7, 0, 0, 0, time.Local)
	scheduled := time.Date(2026, 10, 5, 6, 0, 0, 0, time.Local).Unix()
	query := regexp.QuoteMeta("SELECT `value` FROM `global_storage` WHERE `key` = ?")

	// the save did not run today (the server was down): the scheduled time, as the game does
	mock.ExpectQuery(query).WithArgs("14110").WillReturnRows(sqlmock.NewRows([]string{"value"}).AddRow(strconv.FormatInt(scheduled-86400, 10)))
	assert.Equal(t, scheduled, LastDailyRewardSave(ctx, db, "06:00:00", now))
	// a save run later than the schedule (by hand): the stored time
	mock.ExpectQuery(query).WithArgs("14110").WillReturnRows(sqlmock.NewRows([]string{"value"}).AddRow(strconv.FormatInt(scheduled+60, 10)))
	assert.Equal(t, scheduled+60, LastDailyRewardSave(ctx, db, "06:00:00", now))
	// nothing stored yet
	mock.ExpectQuery(query).WithArgs("14110").WillReturnError(sql.ErrNoRows)
	assert.Equal(t, scheduled, LastDailyRewardSave(ctx, db, "06:00:00", now))
	assert.NoError(t, mock.ExpectationsWereMet())
}

func TestLunarisAccountInfo(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()
	mock.ExpectQuery(regexp.QuoteMeta("SELECT `vip_until` FROM `accounts` WHERE `id` = ?")).WithArgs(uint32(9)).
		WillReturnRows(sqlmock.NewRows([]string{"vip_until"}).AddRow(uint64(1800000000)))
	mock.ExpectQuery(regexp.QuoteMeta("SELECT `p`.`name` FROM `players` `p` LEFT JOIN `player_storage` `s` ON `s`.`player_id` = `p`.`id` AND `s`.`key` = ? WHERE `p`.`account_id` = ? AND (`s`.`value` IS NULL OR `s`.`value` <> ?)")).
		WithArgs(13412, uint32(9), int64(1759658400)).WillReturnRows(sqlmock.NewRows([]string{"name"}).AddRow("Fresh Hero"))
	vip, ready, err := LunarisAccountInfo(context.Background(), db, 9, 1759658400)
	assert.NoError(t, err)
	assert.Equal(t, uint64(1800000000), vip)
	assert.Equal(t, []string{"Fresh Hero"}, ready)
	assert.NoError(t, mock.ExpectationsWereMet())
}
