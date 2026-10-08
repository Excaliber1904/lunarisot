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

// a character's daily reward storage (data/modules/scripts/daily_reward/daily_reward.lua, DailyReward.storages): the
// start of the reward day in which it took its reward (avoidDouble)
const dailyRewardTakenKey = 13412

// ScheduledServerSave is the time of the last daily server save by the clock: config.lua's globalServerSaveTime today,
// or yesterday when that is still ahead (the game's GetScheduledLastServerSave, data/libs/systems/daily_reward.lua; the
// same machine's local time as the game's os.time). The reward day starts there (DailyReward.cycleStart). time.Date
// works out each day's own daylight saving time.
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

// LunarisAccountInfo gives the account's VIP end (unix seconds, 0 for none) and its characters whose daily reward can be
// collected: a character took it when its storage 13412 is at or after the reward day's start, dayStart
// (DailyReward.isRewardTaken). LunarisOT (the reward wall chat, 2026-10-07): the game's day started at the later of
// the scheduled save and the time the save stored (global storage 14110, five minutes later, or any time with
// "/closeserver save"), and a claim matched only that time; the game now keeps the scheduled save alone, and so does
// this list (it compared with 14110 too: after the 06:05 save every character that had claimed showed as ready).
func LunarisAccountInfo(ctx context.Context, db *sql.DB, accountID uint32, dayStart int64) (uint64, []string, error) {
	var vipUntil uint64
	if err := db.QueryRowContext(ctx, "SELECT `vip_until` FROM `accounts` WHERE `id` = ?", accountID).Scan(&vipUntil); err != nil {
		return 0, nil, err
	}
	rows, err := db.QueryContext(ctx, "SELECT `p`.`name` FROM `players` `p` LEFT JOIN `player_storage` `s` ON `s`.`player_id` = `p`.`id` AND `s`.`key` = ? WHERE `p`.`account_id` = ? AND (`s`.`value` IS NULL OR `s`.`value` < ?)",
		dailyRewardTakenKey, accountID, dayStart)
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
