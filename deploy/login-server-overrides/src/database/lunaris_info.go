package database

// LunarisOT (client chat, 2026-10-05): what the Lunaris Client's character list shows besides the characters: the
// account's VIP (bought on the website: everyone is premium, D5, so the session's premium time says nothing about it)
// and which characters can collect their daily reward now.

import (
	"context"
	"database/sql"
	"strconv"
	"strings"
	"time"
)

// the game's daily reward storages (data/modules/scripts/daily_reward/daily_reward.lua, DailyReward.storages)
const (
	// a character's: the server save after which it took its reward (avoidDouble)
	dailyRewardTakenKey = 13412
	// global: the last server save's time (lastServerSave)
	dailyRewardLastSaveKey = "14110"
)

// ScheduledServerSave is the time of the last daily server save by the clock: config.lua's globalServerSaveTime today,
// or yesterday when that is still ahead (the game's GetScheduledLastServerSave, data/libs/systems/daily_reward.lua; the
// same machine's local time as the game's os.time)
func ScheduledServerSave(saveTime string, now time.Time) int64 {
	hour, minute, second := 6, 0, 0
	parts := strings.Split(strings.TrimSpace(saveTime), ":")
	if len(parts) >= 2 {
		if v, err := strconv.Atoi(parts[0]); err == nil {
			hour = v
		}
		if v, err := strconv.Atoi(parts[1]); err == nil {
			minute = v
		}
		if len(parts) >= 3 {
			if v, err := strconv.Atoi(parts[2]); err == nil {
				second = v
			}
		}
	}
	local := now.In(time.Local)
	save := time.Date(local.Year(), local.Month(), local.Day(), hour, minute, second, 0, time.Local)
	if save.After(local) {
		save = save.AddDate(0, 0, -1)
	}
	return save.Unix()
}

// LastDailyRewardSave is the server save after which a daily reward counts as new: the later of the stored last save
// and the scheduled one (the game's GetDailyRewardLastServerSave)
func LastDailyRewardSave(ctx context.Context, db *sql.DB, saveTime string, now time.Time) int64 {
	last := ScheduledServerSave(saveTime, now)
	var stored string
	if err := db.QueryRowContext(ctx, "SELECT `value` FROM `global_storage` WHERE `key` = ?", dailyRewardLastSaveKey).Scan(&stored); err == nil {
		if v, err := strconv.ParseInt(strings.TrimSpace(stored), 10, 64); err == nil && v > last {
			last = v
		}
	}
	return last
}

// LunarisAccountInfo gives the account's VIP end (unix seconds, 0 for none) and its characters whose daily reward can be
// collected: a character took it when its storage 13412 holds the last server save's time (DailyReward.isRewardTaken)
func LunarisAccountInfo(ctx context.Context, db *sql.DB, accountID uint32, lastSave int64) (uint64, []string, error) {
	var vipUntil uint64
	if err := db.QueryRowContext(ctx, "SELECT `vip_until` FROM `accounts` WHERE `id` = ?", accountID).Scan(&vipUntil); err != nil {
		return 0, nil, err
	}
	rows, err := db.QueryContext(ctx, "SELECT `p`.`name` FROM `players` `p` LEFT JOIN `player_storage` `s` ON `s`.`player_id` = `p`.`id` AND `s`.`key` = ? WHERE `p`.`account_id` = ? AND (`s`.`value` IS NULL OR `s`.`value` <> ?)",
		dailyRewardTakenKey, accountID, lastSave)
	if err != nil {
		return 0, nil, err
	}
	defer rows.Close()
	ready := []string{}
	for rows.Next() {
		var name string
		if err := rows.Scan(&name); err != nil {
			return 0, nil, err
		}
		ready = append(ready, name)
	}
	return vipUntil, ready, rows.Err()
}
