-- TibiaOT: the daily boosted creature and boss, picked like real Tibia (TibiaWiki: Boosted Creature, Cyclopedia -
-- Daily Boosted Boss). Canary draws any bestiary creature (also Hard/Challenging ones and creatures that never spawn
-- on the map), with a bell-shaped random that favours the middle of its list, only avoiding yesterday's; its boss
-- can repeat any day, and cooldowns are not reset.
--   Creature: gives experience and loot, attacks players (owner D97, 2026-10-07: never horses, chickens, deer and the
--             like), not Hard or Challenging in the bestiary, spawns on the map, not boosted in the last 30 days.
--   Boss:     an archfoe (Canary's pool), not boosted in the last 30 days; the day it is boosted, every character's
--             cooldown for it is reset.
-- Canary picks at start-up but keeps a row already dated today (Game::loadBoostedCreature, IOBosstiary::
-- loadBoostedBoss), and Lua cannot change the boost while running, so the next day's pair is written at the server
-- save (DailyBoosts.prepareNext, data/scripts/globalevents/global_server_save.lua), just before the restart.
-- A start that missed the save (a crash, a manual start, any start after midnight) would let Canary pick its own (any
-- bestiary creature: the Horse on 3 Oct 2026). So the start-up step DailyBoosts.prepareStart runs first, from
-- data-otservbr-global/npc/tibiaot_daily_boosts_start.lua (the npc folder loads after every creature and before
-- Canary reads the boost): it keeps the last save's pair until the next save, as the real game changes the boost only
-- at the server save, or picks a new pair by our rules. Start-up (data/scripts/globalevents/tibiaot_daily_boosts.lua)
-- then records the server day's pair in the 30-day history and resets the boss cooldowns once per boosted pair.
DailyBoosts = {
	historyDays = 30,
	maxCreatureStars = 3, -- bestiary difficulty: 4 = Hard, 5 = Challenging are never boosted
	archfoe = 1, -- MonsterType:bossRaceId() returns the bosstiary rarity (0 bane, 1 archfoe, 2 nemesis)
}

local function kv()
	return KV.scoped("daily-boosts")
end

local function history(kind)
	local list = {}
	for name in tostring(kv():get(kind .. "-history") or ""):gmatch("[^|]+") do
		list[#list + 1] = name
	end
	return list
end

-- newest last; keeps the last historyDays names
local function remember(kind, name)
	local list = history(kind)
	list[#list + 1] = name
	while #list > DailyBoosts.historyDays do
		table.remove(list, 1)
	end
	kv():set(kind .. "-history", table.concat(list, "|"))
end

function DailyBoosts.history(kind)
	return history(kind)
end

-- seconds after midnight when the daily server save happens: globalServerSaveTime plus the minutes of its warnings
-- (global_server_save.lua saves, and picks the next pair, at the end of them; TravellingTrader.saveSeconds the same)
function DailyBoosts.saveSeconds()
	local h, m, s = string.match(configManager.getString(configKeys.GLOBAL_SERVER_SAVE_TIME) or "", "^(%d+):(%d+):?(%d*)$")
	if not h then
		return 0
	end
	local warnings = configManager.getNumber(configKeys.GLOBAL_SERVER_SAVE_NOTIFY_DURATION) or 0
	return tonumber(h) * 3600 + tonumber(m) * 60 + (tonumber(s) or 0) + warnings * 60
end

-- the server day of a moment, "YYYYMMDD": the day that began at the last server save, read from the local clock (before
-- today's save it is still yesterday's; a fixed number of seconds back would be an hour off on the daylight-saving days)
function DailyBoosts.serverDay(time)
	local t = os.date("*t", time or os.time())
	if t.hour * 3600 + t.min * 60 + t.sec < DailyBoosts.saveSeconds() then
		t = os.date("*t", os.time({ year = t.year, month = t.month, day = t.day - 1, hour = 12 }))
	end
	return string.format("%04d%02d%02d", t.year, t.month, t.day)
end

-- lower-case names of every creature in the map's spawn file (cached)
local spawned
function DailyBoosts.spawnedNames()
	if spawned then
		return spawned
	end
	spawned = {}
	local path = DATA_DIRECTORY .. "/world/" .. configManager.getString(configKeys.MAP_NAME) .. "-monster.xml"
	local file = io.open(path, "r")
	if not file then
		logger.warn("[DailyBoosts] spawn file {} not found: every bestiary creature counts as spawned", path)
		return nil
	end
	local text = file:read("*a")
	file:close()
	for name in text:gmatch('name="([^"]+)"') do
		spawned[name:lower()] = true
	end
	return spawned
end

function DailyBoosts.isCreatureCandidate(name)
	local mType = MonsterType(name)
	if not mType or mType:raceId() == 0 then
		return false
	end
	if mType:BestiaryStars() > DailyBoosts.maxCreatureStars or mType:experience() <= 0 or #mType:getLoot() == 0 then
		return false
	end
	-- D97: a creature that never attacks players (not hostile, or no attack at all) is never boosted
	if not mType:isHostile() or #mType:getAttackList() == 0 then
		return false
	end
	local names = DailyBoosts.spawnedNames()
	return not names or names[name:lower()] == true
end

function DailyBoosts.creatureCandidates()
	local list = {}
	for _, name in ipairs(Game.getBestiaryList(true)) do
		if DailyBoosts.isCreatureCandidate(name) then
			list[#list + 1] = name
		end
	end
	table.sort(list)
	return list
end

function DailyBoosts.bossCandidates()
	local list, seen = {}, {}
	for _, mType in pairs(Game.getMonsterTypes()) do
		local raceId = mType:raceId()
		if raceId > 0 and not seen[raceId] and mType:bossRace() and mType:bossRaceId() == DailyBoosts.archfoe then
			seen[raceId] = true
			list[#list + 1] = mType:name()
		end
	end
	table.sort(list)
	return list
end

-- uniform pick, avoiding the recent names (and at least the last one, if everything was recent)
function DailyBoosts.pick(candidates, recent)
	local skip = {}
	for _, name in ipairs(recent) do
		skip[name:lower()] = true
	end
	local fresh = {}
	for _, name in ipairs(candidates) do
		if not skip[name:lower()] then
			fresh[#fresh + 1] = name
		end
	end
	if #fresh == 0 then
		local last = recent[#recent] and recent[#recent]:lower()
		for _, name in ipairs(candidates) do
			if name:lower() ~= last then
				fresh[#fresh + 1] = name
			end
		end
	end
	if #fresh == 0 then
		return nil
	end
	return fresh[math.random(#fresh)]
end

local function outfitColumns(mType)
	local o = mType:outfit()
	return string.format("`looktype` = %d, `lookfeet` = %d, `looklegs` = %d, `lookhead` = %d, `lookbody` = %d, `lookaddons` = %d, `lookmount` = %d", o.lookType or 0, o.lookFeet or 0, o.lookLegs or 0, o.lookHead or 0, o.lookBody or 0, o.lookAddons or 0, o.lookMount or 0)
end

-- Writes a pair into Canary's two rows, dated with this day of the month (Canary keeps a row dated today at start-up)
local function writePair(creature, boss, day)
	if creature then
		local mType = MonsterType(creature)
		db.query(string.format("UPDATE `boosted_creature` SET `date` = '%d', `boostname` = %s, `raceid` = '%d', %s", day, db.escapeString(mType:name()), mType:raceId(), outfitColumns(mType)))
	end
	if boss then
		local mType = MonsterType(boss)
		local o = mType:outfit()
		db.query(string.format("UPDATE `boosted_boss` SET `date` = '%d', `boostname` = %s, `raceid` = '%d', `looktypeEx` = %d, %s", day, db.escapeString(mType:name()), mType:raceId(), o.lookTypeEx or 0, outfitColumns(mType)))
	end
end

-- Writes the pair Canary will load at the next start today (the server save's restart), for the server day that
-- starts then. Returns creature, boss.
function DailyBoosts.prepareNext(time)
	time = time or os.time()
	local creature = DailyBoosts.pick(DailyBoosts.creatureCandidates(), history("creature"))
	local boss = DailyBoosts.pick(DailyBoosts.bossCandidates(), history("boss"))
	writePair(creature, boss, tonumber(os.date("%d", time)))
	kv():set("planned", DailyBoosts.serverDay(time) .. "|" .. tostring(creature) .. "|" .. tostring(boss))
	logger.info("[DailyBoosts] next boosted creature {}, boss {}", tostring(creature), tostring(boss))
	return creature, boss
end

-- a boost row: the day of the month it is dated with (Canary keeps a row dated today) and its name, or nil
local function boostRow(tableName)
	local resultId = db.storeQuery("SELECT `date`, `boostname` FROM `" .. tableName .. "`")
	if not resultId then
		return nil
	end
	local day, name = Result.getNumber(resultId, "date"), Result.getString(resultId, "boostname")
	Result.free(resultId)
	return day, name
end

-- At start-up, before Canary reads the boost (data-otservbr-global/npc/tibiaot_daily_boosts_start.lua). Rows dated today
-- (the save's restart, or an earlier start today) are left for Canary to keep while their creature passes the rules.
-- Otherwise Canary would pick its own, so: the last save's pair, written again with today's date, while it is still
-- the server day's (a start after midnight, before the next save: the boost changes only at the server save, as in the
-- real game) and its creature still passes the rules; else a new pair by our rules. Returns "today", "kept" or "picked".
function DailyBoosts.prepareStart(time)
	time = time or os.time()
	local today = tonumber(os.date("%d", time))
	local creatureDay, creatureName = boostRow("boosted_creature")
	local bossDay = boostRow("boosted_boss")
	if creatureDay == today and bossDay == today and creatureName and creatureName ~= "" and DailyBoosts.isCreatureCandidate(creatureName) then
		return "today"
	end
	local day, creature, boss = tostring(kv():get("planned") or ""):match("^(%d+)|([^|]+)|(.+)$")
	-- ("nil" is a pick that found no candidate: never looked up, MonsterType logs an error for an unknown name)
	if day == DailyBoosts.serverDay(time) and creature ~= "nil" and boss ~= "nil" and DailyBoosts.isCreatureCandidate(creature) and table.contains(DailyBoosts.bossCandidates(), boss) then
		writePair(creature, boss, today)
		logger.info("[DailyBoosts] boosts kept until the next server save: creature {}, boss {}", creature, boss)
		return "kept"
	end
	DailyBoosts.prepareNext(time)
	return "picked"
end

-- At start-up, once per boosted pair and server day (a restart after midnight keeps the save's pair: nothing again):
-- the pair joins the history, and the boss's cooldowns are reset for everyone (no one is online yet). Canary does the
-- bosstiary-slot reset itself only for its own picks, so it is done here too.
function DailyBoosts.onStartup(time)
	time = time or os.time()
	local creature, boss = Game.getBoostedCreature(), Game.getBoostedBoss()
	local pair = string.format("%s|%s|%s", DailyBoosts.serverDay(time), creature, boss)
	if kv():get("recorded") == pair then
		return false
	end
	-- LunarisOT (cloud T2-04): "recorded" is a global key, written to the database only at the next server save (hourly):
	-- a crash before it, while the cooldowns of the day's kills were already saved with their players, deleted them again
	-- at the next start (the boosted boss fought twice the same day). So the pair is also kept in `global_storage`, by
	-- SQL right after the reset, and read here.
	local resultId = db.storeQuery("SELECT `value` FROM `global_storage` WHERE `key` = 'lunaris_boosts_recorded'")
	if resultId then
		local recorded = Result.getString(resultId, "value")
		Result.free(resultId)
		if recorded == pair then
			-- (the history is a global key too: a crash lost today's names, which the reset's run had added)
			local creatures, bosses = history("creature"), history("boss")
			if creature ~= "" and creatures[#creatures] ~= creature then
				remember("creature", creature)
			end
			if boss ~= "" and MonsterType(boss) and bosses[#bosses] ~= boss then
				remember("boss", boss)
			end
			kv():set("recorded", pair)
			return false
		end
	end
	local planned = tostring(kv():get("planned") or "")
	if planned ~= pair then
		logger.info("[DailyBoosts] today's boosts ({}, {}) were not picked by us: Canary picked them (the start-up step did not run)", creature, boss)
	end
	local mType = boss ~= "" and MonsterType(boss)
	if mType then
		local raceId = mType:raceId()
		-- LunarisOT (cloud T2-04, the steward's reviews): a reset the database refused is not recorded as done (it would
		-- be for good now, in global_storage), and the history waits for it too: the next start tries again. Once the
		-- cooldowns are reset the day counts as done (a second reset would delete the kills since): a slot left is logged
		if not db.query(string.format("DELETE FROM `kv_store` WHERE `key_name` LIKE 'player.%%.boss.cooldown.%d'", raceId)) then
			logger.error("[DailyBoosts] the boosted boss's cooldowns ({}) were not reset; the next start tries again", boss)
			return false
		end
		local slotOne = db.query(string.format("UPDATE `player_bosstiary` SET `bossIdSlotOne` = 0 WHERE `bossIdSlotOne` = %d", raceId))
		local slotTwo = db.query(string.format("UPDATE `player_bosstiary` SET `bossIdSlotTwo` = 0 WHERE `bossIdSlotTwo` = %d", raceId))
		if not (slotOne and slotTwo) then
			logger.error("[DailyBoosts] the bosstiary slots holding the boosted boss ({}) were not all cleared", boss)
		end
	end
	if creature ~= "" then
		remember("creature", creature)
	end
	if mType then
		remember("boss", boss)
	end
	if not db.query(string.format("INSERT INTO `global_storage` (`key`, `value`) VALUES ('lunaris_boosts_recorded', %s) ON DUPLICATE KEY UPDATE `value` = VALUES(`value`)", db.escapeString(pair))) then
		logger.error("[DailyBoosts] today's boosts ({}) were not recorded in global_storage; a crash before the next server save resets the boss's cooldowns again", pair)
	end
	kv():set("recorded", pair)
	return true
end
