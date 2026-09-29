-- TibiaOT: the daily boosted creature and boss, picked like real Tibia (TibiaWiki: Boosted Creature, Cyclopedia -
-- Daily Boosted Boss). Canary draws any bestiary creature (also Hard/Challenging ones and creatures that never spawn
-- on the map), with a bell-shaped random that favours the middle of its list, only avoiding yesterday's; its boss
-- can repeat any day, and cooldowns are not reset.
--   Creature: gives experience and loot, not Hard or Challenging in the bestiary, spawns on the map, not boosted in
--             the last 30 days.
--   Boss:     an archfoe (Canary's pool), not boosted in the last 30 days; the day it is boosted, every character's
--             cooldown for it is reset.
-- Canary picks at start-up but keeps a row already dated today (Game::loadBoostedCreature, IOBosstiary::
-- loadBoostedBoss), and Lua cannot change the boost while running, so the next day's pair is written at the server
-- save (DailyBoosts.prepareNext, data/scripts/globalevents/global_server_save.lua), just before the restart.
-- After a restart that missed the save (crash, manual start on a new day) Canary's own pick stands until the next
-- save. Start-up (data/scripts/globalevents/tibiaot_daily_boosts.lua) records the day's pair in the 30-day history
-- and resets the boss cooldowns once per boosted pair.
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

-- Writes the pair Canary will load at the next start today (the server save's restart). Returns creature, boss.
function DailyBoosts.prepareNext(time)
	time = time or os.time()
	local day = tonumber(os.date("%d", time))
	local creature = DailyBoosts.pick(DailyBoosts.creatureCandidates(), history("creature"))
	local boss = DailyBoosts.pick(DailyBoosts.bossCandidates(), history("boss"))
	if creature then
		local mType = MonsterType(creature)
		db.query(string.format("UPDATE `boosted_creature` SET `date` = '%d', `boostname` = %s, `raceid` = '%d', %s", day, db.escapeString(mType:name()), mType:raceId(), outfitColumns(mType)))
	end
	if boss then
		local mType = MonsterType(boss)
		local o = mType:outfit()
		db.query(string.format("UPDATE `boosted_boss` SET `date` = '%d', `boostname` = %s, `raceid` = '%d', `looktypeEx` = %d, %s", day, db.escapeString(mType:name()), mType:raceId(), o.lookTypeEx or 0, outfitColumns(mType)))
	end
	kv():set("planned", os.date("%Y%m%d", time) .. "|" .. tostring(creature) .. "|" .. tostring(boss))
	logger.info("[DailyBoosts] next boosted creature {}, boss {}", tostring(creature), tostring(boss))
	return creature, boss
end

-- At start-up, once per boosted pair (a crash restart before the save and the save's restart can boost two pairs on
-- one day): the pair joins the history, and the boss's cooldowns are reset for everyone (no one is online yet).
-- Canary does the bosstiary-slot reset itself only for its own picks, so it is done here too.
function DailyBoosts.onStartup(time)
	time = time or os.time()
	local today = os.date("%Y%m%d", time)
	local creature, boss = Game.getBoostedCreature(), Game.getBoostedBoss()
	local pair = string.format("%s|%s|%s", today, creature, boss)
	if kv():get("recorded") == pair then
		return false
	end
	local planned = tostring(kv():get("planned") or "")
	if planned ~= pair then
		logger.info("[DailyBoosts] today's boosts ({}, {}) were picked by Canary (no server save before this start)", creature, boss)
	end
	if creature ~= "" then
		remember("creature", creature)
	end
	local mType = boss ~= "" and MonsterType(boss)
	if mType then
		remember("boss", boss)
		local raceId = mType:raceId()
		db.query(string.format("DELETE FROM `kv_store` WHERE `key_name` LIKE 'player.%%.boss.cooldown.%d'", raceId))
		db.query(string.format("UPDATE `player_bosstiary` SET `bossIdSlotOne` = 0 WHERE `bossIdSlotOne` = %d", raceId))
		db.query(string.format("UPDATE `player_bosstiary` SET `bossIdSlotTwo` = 0 WHERE `bossIdSlotTwo` = %d", raceId))
	end
	kv():set("recorded", pair)
	return true
end
