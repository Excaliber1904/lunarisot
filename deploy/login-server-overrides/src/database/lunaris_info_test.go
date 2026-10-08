package database

// LunarisOT (client chat, 2026-10-05): the daily reward's server save, as the game works it out.

import (
	"context"
	"regexp"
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

// LunarisOT (the reward wall chat, 2026-10-07): the nights the clocks change, in the VPS's time zone (install.sh) - the
// game's own rule got the day before an hour wrong there (data/libs/systems/daily_reward.lua)
func TestScheduledServerSaveWhenTheClocksChange(t *testing.T) {
	zone, err := time.LoadLocation("America/New_York")
	if err != nil {
		t.Skip("no time zone data: ", err)
	}
	saved := time.Local
	time.Local = zone
	defer func() { time.Local = saved }()
	// back: 2026-11-01 02:00 EDT is 01:00 EST; at 03:00 EST the day began 31 October 06:00 EDT
	back := time.Date(2026, 11, 1, 3, 0, 0, 0, zone)
	assert.Equal(t, time.Date(2026, 10, 31, 6, 0, 0, 0, zone).Unix(), ScheduledServerSave("06:00:00", back), "after the clocks went back: the day before at 06:00 summer time")
	assert.Equal(t, int64(10*3600), time.Date(2026, 10, 31, 6, 0, 0, 0, zone).Unix()%86400, "(06:00 EDT is 10:00 UTC)")
	assert.Equal(t, time.Date(2026, 11, 1, 6, 0, 0, 0, zone).Unix(), ScheduledServerSave("06:00:00", back.Add(4*time.Hour)), "and that day's save at 06:00 standard time")
	// forward: 2027-03-14 02:00 EST is 03:00 EDT; at 04:30 EDT the day began 13 March 06:00 EST
	forward := time.Date(2027, 3, 14, 4, 30, 0, 0, zone)
	assert.Equal(t, time.Date(2027, 3, 13, 6, 0, 0, 0, zone).Unix(), ScheduledServerSave("06:00:00", forward), "after the clocks went forward: the day before at 06:00 standard time")
	assert.Equal(t, int64(11*3600), time.Date(2027, 3, 13, 6, 0, 0, 0, zone).Unix()%86400, "(06:00 EST is 11:00 UTC)")
}

func TestLunarisAccountInfo(t *testing.T) {
	db, mock, err := sqlmock.New()
	assert.NoError(t, err)
	defer db.Close()
	mock.ExpectQuery(regexp.QuoteMeta("SELECT `vip_until` FROM `accounts` WHERE `id` = ?")).WithArgs(uint32(9)).
		WillReturnRows(sqlmock.NewRows([]string{"vip_until"}).AddRow(uint64(1800000000)))
	// ready: no claim yet, or a claim before the day's start (the game's mark is the start of the day it was made in)
	mock.ExpectQuery(regexp.QuoteMeta("SELECT `p`.`name` FROM `players` `p` LEFT JOIN `player_storage` `s` ON `s`.`player_id` = `p`.`id` AND `s`.`key` = ? WHERE `p`.`account_id` = ? AND (`s`.`value` IS NULL OR `s`.`value` < ?)")).
		WithArgs(13412, uint32(9), int64(1759658400)).WillReturnRows(sqlmock.NewRows([]string{"name"}).AddRow("Fresh Hero"))
	vip, ready, err := LunarisAccountInfo(context.Background(), db, 9, 1759658400)
	assert.NoError(t, err)
	assert.Equal(t, uint64(1800000000), vip)
	assert.Equal(t, []string{"Fresh Hero"}, ready)
	assert.NoError(t, mock.ExpectationsWereMet())
}
