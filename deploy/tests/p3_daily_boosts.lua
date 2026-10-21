-- Phase 3 (#3 B/C): the daily boosted creature and boss are picked like real Tibia (data/libs/systems/daily_boosts.lua).
-- Checks the candidate rules, the 30-day history, the cooldown and bosstiary-slot reset, then writes a real next pick
-- (DailyBoosts.prepareNext, as the server save does). p3_daily_boosts.ps1 then restarts Canary and runs
-- p3_daily_boosts_after, which checks Canary loaded that pick.
-- Server 2 only (R1, the beta readiness chat, 2026-10-15; RUNNER-GROUPING.md section 15): it writes the day's boosted
-- pair and resets every character's cooldown for the boosted boss; on another database it stops before any write.
return function(t)
	if configManager.getString(configKeys.MYSQL_DB) ~= "lunaris_test2" then
		t.check(false, "runs on server 2 only (database lunaris_test2, not " .. configManager.getString(configKeys.MYSQL_DB) .. "): nothing was written")
		return t.done()
	end
	local creatures = DailyBoosts.creatureCandidates()
	local names = DailyBoosts.spawnedNames()
	local bad = {}
	for _, name in ipairs(creatures) do
		local mType = MonsterType(name)
		if mType:BestiaryStars() > 3 or mType:experience() <= 0 or #mType:getLoot() == 0 or not names[name:lower()] or not mType:isHostile() or #mType:getAttackList() == 0 then
			bad[#bad + 1] = name
		end
	end
	t.check(#creatures > 100 and #bad == 0, string.format("%d creature candidates, all Harmless to Medium, with experience and loot, attacking players (D97), spawning on the map%s", #creatures, #bad > 0 and (": wrong " .. table.concat(bad, ", ")) or ""))
	t.check(table.contains(creatures, "Rat") or table.contains(creatures, "rat"), "a normal creature (Rat) can be boosted")
	-- D97 (owner, 2026-10-07): the bestiary creatures that never attack players (not hostile, or no attack) are never candidates
	local harmless = {}
	for _, name in ipairs(Game.getBestiaryList(true)) do
		local mType = MonsterType(name)
		if mType and (not mType:isHostile() or #mType:getAttackList() == 0) then
			harmless[#harmless + 1] = name
		end
	end
	local candidate = {}
	for _, name in ipairs(harmless) do
		if DailyBoosts.isCreatureCandidate(name) then
			candidate[#candidate + 1] = name
		end
	end
	t.check(#harmless > 0 and #candidate == 0, string.format("%d bestiary creatures never attack players (%s ...): none is a candidate%s", #harmless, table.concat(harmless, ", ", 1, math.min(5, #harmless)), #candidate > 0 and (": " .. table.concat(candidate, ", ")) or ""))
	local excluded = {}
	for _, name in ipairs(Game.getBestiaryList(true)) do
		if not DailyBoosts.isCreatureCandidate(name) then
			local mType = MonsterType(name)
			if mType and mType:BestiaryStars() >= 4 then
				excluded.hard = excluded.hard or name
			elseif mType and not names[name:lower()] then
				excluded.unspawned = excluded.unspawned or name
			end
		end
	end
	t.check(excluded.hard ~= nil and not table.contains(creatures, excluded.hard), "Hard/Challenging creatures are never boosted (e.g. " .. tostring(excluded.hard) .. ")")
	t.check(excluded.unspawned ~= nil and not table.contains(creatures, excluded.unspawned), "creatures that never spawn on the map are never boosted (e.g. " .. tostring(excluded.unspawned) .. ")")

	local bosses = DailyBoosts.bossCandidates()
	local notArchfoe = {}
	for _, name in ipairs(bosses) do
		if MonsterType(name):bossRaceId() ~= 1 then
			notArchfoe[#notArchfoe + 1] = name
		end
	end
	t.check(#bosses > 20 and #notArchfoe == 0, string.format("%d boss candidates, all archfoes (Canary's pool)", #bosses))

	-- the 30-day rule
	local pool, recent = {}, {}
	for i = 1, 40 do
		pool[i] = "Creature " .. i
		if i <= 30 then
			recent[i] = pool[i]
		end
	end
	local repeated = false
	for _ = 1, 300 do
		local name = DailyBoosts.pick(pool, recent)
		repeated = repeated or tonumber(name:match("%d+")) <= 30
	end
	t.check(not repeated, "300 picks never repeat one of the last 30 days")
	local counts = {}
	for _ = 1, 1000 do
		local name = DailyBoosts.pick(pool, {})
		counts[name] = (counts[name] or 0) + 1
	end
	local low, high = 1000, 0
	for _, name in ipairs(pool) do
		low, high = math.min(low, counts[name] or 0), math.max(high, counts[name] or 0)
	end
	t.check(low >= 5 and high <= 60, string.format("even odds over 40 candidates (1000 picks: each %d-%d times; Canary's bell curve favoured the middle)", low, high))
	t.check(DailyBoosts.pick({ "A", "B" }, { "A", "B" }) == "A", "with every candidate recent, anything but the last one")

	-- start-up: the boosted boss's cooldowns and bosstiary slots are reset for everyone, once per boosted pair
	local kv = KV.scoped("daily-boosts")
	local saved = { kv:get("creature-history"), kv:get("boss-history"), kv:get("recorded") }
	-- (LunarisOT, the cloud steward for T2, 2026-10-20: cloud T2-04 keeps the day's pair in global_storage too; the
	-- made-up day's pair is put back like the keys above, or a crash before the next start would skip a real reset)
	local function recordedRow()
		local resultId = db.storeQuery("SELECT `value` FROM `global_storage` WHERE `key` = 'lunaris_boosts_recorded'")
		if not resultId then
			return nil
		end
		local value = Result.getString(resultId, "value")
		Result.free(resultId)
		return value
	end
	local savedRow = recordedRow()
	local boss = MonsterType(Game.getBoostedBoss())
	local bot = Player("Bot Tester 1")
	local ok, err = pcall(function()
		assert(boss and bot, "no boosted boss or Bot Tester 1 is offline")
		local raceId, guid = boss:raceId(), bot:getGuid()
		local key = string.format("player.%d.boss.cooldown.%d", guid, raceId)
		db.query(string.format("INSERT INTO `kv_store` (`key_name`, `timestamp`, `value`) VALUES ('%s', %d, 'x') ON DUPLICATE KEY UPDATE `value` = 'x'", key, os.time()))
		db.query(string.format("INSERT INTO `player_bosstiary` (`player_id`, `bossIdSlotOne`, `bossIdSlotTwo`, `removeTimes`, `tracker`) SELECT %d, 0, 0, 1, '' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM `player_bosstiary` WHERE `player_id` = %d)", guid, guid))
		db.query(string.format("UPDATE `player_bosstiary` SET `bossIdSlotOne` = %d WHERE `player_id` = %d", raceId, guid))
		local fakeDay = os.time() + 3 * 24 * 60 * 60
		t.check(DailyBoosts.onStartup(fakeDay) == true, "start-up handles a new day")
		local left = db.storeQuery(string.format("SELECT 1 FROM `kv_store` WHERE `key_name` = '%s'", key))
		if left then
			Result.free(left)
		end
		t.check(not left, "the boosted boss's cooldown (" .. boss:name() .. ") was reset for everyone")
		local slot = db.storeQuery(string.format("SELECT `bossIdSlotOne` FROM `player_bosstiary` WHERE `player_id` = %d", guid))
		local slotValue = slot and Result.getNumber(slot, "bossIdSlotOne")
		if slot then
			Result.free(slot)
		end
		t.check(slotValue == 0, "and it left the bosstiary slots it was in")
		local h = DailyBoosts.history("boss")
		t.check(h[#h] == boss:name(), "the day's boss joined the 30-day history")
		t.check(DailyBoosts.onStartup(fakeDay) == false, "a second start with the same pair does nothing")
	end)
	for i, key in ipairs({ "creature-history", "boss-history", "recorded" }) do
		if saved[i] ~= nil then
			kv:set(key, saved[i])
		else
			kv:remove(key)
		end
	end
	if savedRow ~= nil then
		db.query("INSERT INTO `global_storage` (`key`, `value`) VALUES ('lunaris_boosts_recorded', " .. db.escapeString(savedRow) .. ") ON DUPLICATE KEY UPDATE `value` = VALUES(`value`)")
	else
		db.query("DELETE FROM `global_storage` WHERE `key` = 'lunaris_boosts_recorded'")
	end
	t.check(recordedRow() == savedRow, "the pair kept in global_storage is put back (" .. tostring(savedRow) .. ")")
	t.check(ok, "start-up check ran: " .. tostring(err or "ok"))

	-- a real next pick, as at the server save
	local creature, nextBoss = DailyBoosts.prepareNext()
	local row = db.storeQuery("SELECT `date`, `boostname` FROM `boosted_creature`")
	local rowName, rowDate = Result.getString(row, "boostname"), Result.getNumber(row, "date")
	Result.free(row)
	t.check(creature ~= nil and rowName == creature and rowDate == tonumber(os.date("%d")) and DailyBoosts.isCreatureCandidate(creature), string.format("server save pick: creature %s written for day %d", tostring(creature), rowDate))
	t.check(nextBoss ~= nil and table.contains(bosses, nextBoss), "server save pick: boss " .. tostring(nextBoss))
	-- a cooldown on the next boss, which the restart must reset (checked by p3_daily_boosts_after)
	if nextBoss and bot then
		db.query(string.format("INSERT INTO `kv_store` (`key_name`, `timestamp`, `value`) VALUES ('player.%d.boss.cooldown.%d', %d, 'x') ON DUPLICATE KEY UPDATE `value` = 'x'", bot:getGuid(), MonsterType(nextBoss):raceId(), os.time()))
	end
	t.log("next start should boost " .. tostring(creature) .. " and " .. tostring(nextBoss))
	t.done()
end
