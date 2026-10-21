-- Cloud T2 (2026-10-17; finding T2-04 of deploy/reviews/cloud/t2/FINDINGS.md): the daily boosts' start-up step
-- (DailyBoosts.onStartup, data/libs/systems/daily_boosts.lua) resets the boosted boss's cooldowns by SQL at once (a
-- DELETE of `player.%.boss.cooldown.<race>` in `kv_store`, the bosstiary slots), once per server day, guarded by the
-- global key "daily-boosts.recorded". A global key reaches the database only at the next server save (hourly; the
-- player's own keys are written at the player's save since engine j02). A crash in that first hour lost the guard while
-- the cooldowns of the boss's kills since the start were saved with their players: the next start deleted them again,
-- and the boosted boss could be fought twice the same day. Now the guard is also kept in `global_storage` by SQL. The
-- stand-ins: the key-value store's memory (gone with a crash), the database's rows (kept). The cloud steward for T2
-- (2026-10-20, after its review) added: a reset the database refused is not recorded, and the next start does it. Checks whose text starts
-- with "[fault]" fail on the file before the fix; the others pass on both. Outside the server, with LuaJIT:
--   luajit cloud_t2_boosts_crash.lua <data/libs/systems/daily_boosts.lua>
local path = assert(arg[1])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

-- ------------------------------------------------------------------------------- memory (lost by a crash) and rows
local kvMemory = {}
KV = { scoped = function() return { get = function(_, k) return kvMemory[k] end, set = function(_, k, v) kvMemory[k] = v return true end, remove = function(_, k) kvMemory[k] = nil end } end }
local today = tonumber(os.date("%d", os.time({ year = 2026, month = 10, day = 17, hour = 12 })))
local tables = { boosted_creature = { date = today, boostname = "Dragon" }, boosted_boss = { date = today, boostname = "Old Boss" } }
local globalStorage = {}
local savedCooldowns = {} -- kv_store rows `player.<guid>.boss.cooldown.<race>`
local deletes, slotResets = 0, 0
local refuseDelete, refuseSlot = 0, 0 -- (the steward's cases: the database refuses the next reset, or a slot's update)
db = {
	storeQuery = function(q)
		local t = q:match("FROM `([%w_]+)`")
		if t == "global_storage" then
			local key = q:match("`key` = '([^']+)'")
			return globalStorage[key] and ("gs:" .. key) or false
		end
		return tables[t] and t or false
	end,
	query = function(q)
		if q:find("^DELETE FROM `kv_store` WHERE `key_name` LIKE 'player%.%%%.boss%.cooldown%.%d+'") then
			if refuseDelete > 0 then
				refuseDelete = refuseDelete - 1
				return false
			end
			deletes = deletes + 1
			local race = q:match("cooldown%.(%d+)'")
			for key in pairs(savedCooldowns) do
				if key:match("%.boss%.cooldown%." .. race .. "$") then
					savedCooldowns[key] = nil
				end
			end
		elseif q:find("^UPDATE `player_bosstiary`") then
			if refuseSlot > 0 then
				refuseSlot = refuseSlot - 1
				return false
			end
			slotResets = slotResets + 1
		elseif q:find("^INSERT INTO `global_storage`") then
			local key, value = q:match("VALUES %('([^']+)', '(.-)'%) ON DUPLICATE")
			globalStorage[key] = value
		end
		return true
	end,
	escapeString = function(s) return "'" .. tostring(s):gsub("'", "''") .. "'" end,
}
Result = {
	getNumber = function(id, col) return tables[id] and tables[id][col] or 0 end,
	getString = function(id, col)
		if type(id) == "string" and id:sub(1, 3) == "gs:" then
			return globalStorage[id:sub(4)]
		end
		return tables[id] and tables[id][col] or ""
	end,
	free = function() end,
}
local errors = {}
logger = { info = function() end, warn = function() end, debug = function() end, error = function(f) errors[#errors + 1] = tostring(f) end }
configKeys = { MAP_NAME = "MAP_NAME", GLOBAL_SERVER_SAVE_TIME = "SAVE_TIME", GLOBAL_SERVER_SAVE_NOTIFY_DURATION = "SAVE_NOTIFY" }
configManager = {
	getString = function(k) return ({ MAP_NAME = "test", SAVE_TIME = "06:00:00" })[k] end,
	getNumber = function(k) return ({ SAVE_NOTIFY = 5 })[k] end,
}
DATA_DIRECTORY = "."
function table.contains(t, v)
	for _, x in pairs(t) do
		if x == v then
			return true
		end
	end
	return false
end
Game = { getBoostedCreature = function() return "Dragon" end, getBoostedBoss = function() return "Old Boss" end }
function MonsterType(name)
	if name ~= "Old Boss" then
		return nil
	end
	return { raceId = function() return 1234 end }
end

local ok, err = pcall(dofile, path)
check(ok, "daily_boosts.lua loads with the stand-ins (" .. tostring(err) .. ")")
if not ok then
	print("DONE")
	return
end

local function at(h, m, day)
	return os.time({ year = 2026, month = 10, day = day or 17, hour = h, min = m })
end

-- yesterday's kill of the boss: its cooldown is reset by today's first start
savedCooldowns["player.7.boss.cooldown.1234"] = true
check(DailyBoosts.onStartup(at(6, 6)) == true and deletes == 1, "the day's first start resets the boosted boss's cooldowns once (as before)")
check(savedCooldowns["player.7.boss.cooldown.1234"] == nil, "yesterday's cooldown is gone (as before)")
check(DailyBoosts.onStartup(at(6, 30)) == false and deletes == 1, "a second start with the key-value store's memory: nothing again (as before)")

-- 06:30: a player kills the boosted boss; its cooldown is saved with the player (a logout, j02)
savedCooldowns["player.8.boss.cooldown.1234"] = true
-- 06:40: a crash, before the hourly save wrote the global key; the server starts again at 06:42
kvMemory = {}
local again = DailyBoosts.onStartup(at(6, 42))
check(again == false and deletes == 1 and slotResets == 2, "[fault] the start after a crash the same server day resets nothing again (" .. deletes .. " resets, " .. slotResets .. " slot updates)")
check(savedCooldowns["player.8.boss.cooldown.1234"] == true, "[fault] the cooldown of the kill since the start stays: the boss is not fought twice the same day")
local creatures, bosses = DailyBoosts.history("creature"), DailyBoosts.history("boss")
check(#creatures == 1 and creatures[1] == "Dragon" and #bosses == 1 and bosses[1] == "Old Boss", "the 30-day history lost with the crash has today's pair again, once (" .. table.concat(creatures, ",") .. " / " .. table.concat(bosses, ",") .. ")")

-- the next server day's first start resets them again
local before = deletes
local nextDay = DailyBoosts.onStartup(at(6, 6, 18))
check(nextDay == true and deletes == before + 1 and savedCooldowns["player.8.boss.cooldown.1234"] == nil, "the next server day's start resets the cooldowns again (as before)")

check(#errors == 0, "no error was logged (" .. table.concat(errors, " | ") .. ")")

-- (the steward's case, after its review) the database refuses the reset: nothing is recorded, the next start resets
do
	local before19 = deletes
	refuseDelete = 1
	savedCooldowns["player.9.boss.cooldown.1234"] = true
	local first = DailyBoosts.onStartup(at(6, 6, 19))
	local logged = #errors
	local again = DailyBoosts.onStartup(at(6, 10, 19))
	check(first == false and logged == 1, "[fault] a reset the database refused is not recorded as done, and is logged (" .. tostring(first) .. ", " .. logged .. " logged)")
	check(again == true and deletes == before19 + 1 and savedCooldowns["player.9.boss.cooldown.1234"] == nil, "[fault] the next start resets the cooldowns (" .. tostring(again) .. ")")
	local bosses = DailyBoosts.history("boss")
	local count = 0
	for _, name in ipairs(bosses) do
		if name == "Old Boss" then
			count = count + 1
		end
	end
	check(count <= 3, "the retry adds no name twice to the history (Old Boss " .. count .. " times in 3 days)")
	errors = {}
end
-- (the second review) the cooldowns reset but a slot's update refused: the day counts as done (a second reset would
-- delete the kills since), and the slot left is logged
do
	local before20 = deletes
	refuseSlot = 1
	local first = DailyBoosts.onStartup(at(6, 6, 20))
	local logged = #errors
	local again = DailyBoosts.onStartup(at(6, 10, 20))
	check(first == true and again == false and deletes == before20 + 1, "a slot's refused update still records the day: no second reset (" .. (deletes - before20) .. " resets)")
	check(logged == 1, "[fault] the slot left is logged (" .. logged .. ")")
	errors = {}
end
print("DONE")
