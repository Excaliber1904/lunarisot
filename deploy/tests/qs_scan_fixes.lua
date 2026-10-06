-- C3 (2026-10-06): the three fixes from the Astra 03 chat's quality scan, checked outside the server with LuaJIT and
-- stubs (CLAUDE.md section 4: pure logic, standalone). Run by deploy/tests/qs_scan_fixes.php, which runs it on the
-- files as they are (every check passes) and on the files from before the fixes (each fix's check must fail):
--   luajit qs_scan_fixes.lua <moon_hunts.lua> <hall_of_fame.lua> <reward_chest.lua>
-- 1. Moon Hunts writes a character's totals and hunt progress (absolute values) with db.query, in call order, never
--    with db.asyncQuery (each async query is its own thread-pool task with no order; lesson L01); the log stays async;
--    a batch the database refuses stays to be written.
-- 2. The Hall of Fame's next kill id never goes back when the kills are reloaded (a reload can read MAX(id) before the
--    last kill's asynchronous INSERT landed); its marks, kills and teams are written at once.
-- 3. The reward chest skips a fight participant who cannot be loaded: the others still get their loot, the Hall of
--    Fame still gets the kill (without them), the unique items' roll goes to the first participant actually rewarded,
--    and the fight's record is still cleared.
local mhPath, hofPath, rcPath = arg[1], arg[2], arg[3]

local function report(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
end

-- the engine's globals these files touch while they load and in the functions checked
local calls = {}
db = {
	query = function(q)
		calls[#calls + 1] = { kind = "sync", q = q }
		return true
	end,
	asyncQuery = function(q)
		calls[#calls + 1] = { kind = "async", q = q }
		return true
	end,
	escapeString = function(s)
		return "'" .. tostring(s):gsub("'", "''") .. "'"
	end,
	storeQuery = function(q)
		return false
	end,
	asyncStoreQuery = function() end,
}
Result = {
	getNumber = function()
		return 0
	end,
	getString = function()
		return ""
	end,
	next = function()
		return false
	end,
	free = function() end,
}
logger = { info = function() end, warn = function() end, error = function() end, debug = function() end, trace = function() end }
local function vivify()
	return setmetatable({}, {
		__index = function(t, k)
			local v = vivify()
			rawset(t, k, v)
			return v
		end,
	})
end
Storage = vivify()
Storage.MoonHunts = { Started = 66100, Slot1 = 66101, Slot2 = 66102, Slot3 = 66103 }
SKILL_FIST, SKILL_CLUB, SKILL_SWORD, SKILL_AXE, SKILL_DISTANCE, SKILL_SHIELD, SKILL_FISHING, SKILL_MAGLEVEL, SKILL_LEVEL = 0, 1, 2, 3, 4, 5, 6, 7, 8
function table.contains(t, v)
	for _, x in pairs(t) do
		if x == v then
			return true
		end
	end
	return false
end

-- ---------------------------------------------------------------------------------------- 1. Moon Hunts' write order
local ok, err = pcall(dofile, mhPath)
if not ok then
	report(false, "moon_hunts.lua loads with the stubs: " .. tostring(err))
else
	local MH = MoonHunts
	MH.players[5] = { marks = 1, earned = 2, spent = 0, finished = 0, firsts = 0, wildcardWeek = 0, wildcardsBought = 0,
		hunts = { rotworms = { slot = 1, kills = 3, exp = 0, restUntil = 0, done = 0, firstAt = 0 } }, slots = { "rotworms" }, dirty = { rotworms = true } }
	calls = {}
	MH.savePlayer(5)
	MH.flush(5)
	MH.log(5, "claim", "rotworms", 1, 0)
	local totals, progress, log
	for _, c in ipairs(calls) do
		if c.q:find("lunaris_hunts_players", 1, true) then
			totals = c.kind
		elseif c.q:find("lunaris_hunts_progress", 1, true) then
			progress = c.kind
		elseif c.q:find("lunaris_hunts_log", 1, true) then
			log = c.kind
		end
	end
	report(totals == "sync", "Moon Hunts writes a character's totals (absolute) at once, in order (" .. tostring(totals) .. ")")
	report(progress == "sync", "Moon Hunts writes hunt progress (absolute) at once, in order (" .. tostring(progress) .. ")")
	report(log == "async", "its log rows (only inserted) may stay asynchronous (" .. tostring(log) .. ")")
	-- a batch the database refuses stays to be written (the review: a claim's lost progress row could be claimed twice)
	local realQuery = db.query
	db.query = function(q)
		calls[#calls + 1] = { kind = "sync", q = q }
		return not q:find("lunaris_hunts_progress", 1, true)
	end
	MH.players[5].dirty = { rotworms = true }
	MH.flush(5)
	db.query = realQuery
	report(MH.players[5].dirty.rotworms == true, "a progress batch the database refused stays marked to be written")
end

-- ---------------------------------------------------------------------------------------- 2. the kill id never back
ok, err = pcall(dofile, hofPath)
if not ok then
	report(false, "hall_of_fame.lua loads with the stubs: " .. tostring(err))
else
	local HOF = HallOfFame
	local maxId = 10
	db.storeQuery = function(q)
		if q:find("MAX(`id`)", 1, true) then
			return 1
		end
		return false
	end
	Result.getNumber = function(id, field)
		return field == "id" and maxId or 0
	end
	HOF.nextKillId = 50 -- a kill was just recorded (id 49) and its INSERT has not landed: MAX still says 10
	HOF.load()
	report(HOF.nextKillId == 50, "a reload with an older MAX(id) does not hand out a used kill id (next " .. tostring(HOF.nextKillId) .. ", expected 50)")
	HOF.nextKillId = 3
	HOF.load()
	report(HOF.nextKillId == maxId + 1, "a reload still moves the next kill id past the database's (next " .. tostring(HOF.nextKillId) .. ", expected 11)")
	db.storeQuery = function()
		return false
	end
	Result.getNumber = function()
		return 0
	end
	-- the first's mark and a boss kill with its team are written at once (the review: an INSERT still on its way when
	-- the next HOF.load runs would make the next one "the first" again)
	Game = { getPlayers = function()
		return {}
	end }
	local hero = {
		getGuid = function()
			return 9
		end,
		getName = function()
			return "Kael Duskmoor"
		end,
		getLevel = function()
			return 200
		end,
		getVocation = function()
			return { getId = function()
				return 4
			end }
		end,
	}
	HOF.allow[9] = true
	calls = {}
	HOF.reach(hero, "level:200", "level", "reach level 200")
	HOF.bosses[99] = { name = "Test Boss", class = "Archfoe", reward = true }
	HOF.bossKills[99], HOF.bossTeams[99] = nil, nil
	HOF.bossKill(99, { { player = hero, guid = 9, score = 10 } })
	local mark, kill, team
	for _, c in ipairs(calls) do
		if c.q:find("lunaris_hof_marks", 1, true) then
			mark = c.kind
		elseif c.q:find("lunaris_hof_kill_members", 1, true) then
			team = c.kind
		elseif c.q:find("lunaris_hof_kills", 1, true) then
			kill = c.kind
		end
	end
	report(mark == "sync", "a Hall of Fame mark is written at once (" .. tostring(mark) .. ")")
	report(kill == "sync" and team == "sync", "a boss kill and its team are written at once (" .. tostring(kill) .. ", " .. tostring(team) .. ")")
	HOF.allow[9] = nil
end

-- ---------------------------------------------------------------------------------------- 3. a participant who is gone
local events = {}
CreatureEvent = function(name)
	local e = { name = name }
	function e:register()
		events[name] = self
	end
	return e
end
local hofKills, hofScores = 0, nil
HallOfFame = {
	onBossKill = function(_, scores)
		hofKills = hofKills + 1
		hofScores = scores
	end,
}
AncientFeud, CurseSpreads, Almanac = nil, nil, nil
configManager = { getNumber = function()
	return 0
end }
configKeys = { BOOSTED_BOSS_LOOT_BONUS = 1 }
MESSAGE_LOOT, ITEM_BAG = 1, 2825
local looted, saved = {}, {}
local topTo = {}
local function fakePlayer(guid)
	return {
		guid = guid,
		getReward = function(self)
			return {
				addRewardBossItems = function(_, loot)
					looted[guid] = true
				end,
				getContentDescription = function()
					return ""
				end,
			}
		end,
		getStamina = function()
			return 2520
		end,
		getSlotBossId = function()
			return 0
		end,
		getBossBonus = function()
			return 0
		end,
		save = function()
			saved[guid] = true
		end,
	}
end
Player = function()
	return nil -- everyone offline: the chest loads them with Game.getOfflinePlayer
end
Game = {
	getBoostedBoss = function()
		return ""
	end,
	getMonsterTypes = function()
		return {}
	end,
	getOfflinePlayer = function(guid)
		if guid == 111 then
			return nil -- a deleted character
		end
		return fakePlayer(guid)
	end,
	createItem = function() end,
}
ResetAndSetTargetList = function() end
ok, err = pcall(dofile, rcPath)
if not ok or not events.BossDeath then
	report(false, "reward_chest.lua loads with the stubs: " .. tostring(err))
else
	local mType = {
		isRewardBoss = function()
			return true
		end,
		raceId = function()
			return 0
		end,
		getBossReward = function(self, factor, top, equipment, loot, player)
			if top then
				topTo[#topTo + 1] = player and player.guid
			end
			return loot or {}
		end,
	}
	local boss = {
		getType = function()
			return mType
		end,
		getId = function()
			return 7
		end,
		getName = function()
			return "Test Boss"
		end,
		getDamageMap = function()
			return {}
		end,
		isPlayer = function()
			return false
		end,
		getMaster = function()
			return nil
		end,
		generateGemAtelierLoot = function()
			return {}
		end,
	}
	local corpse = {
		isContainer = function()
			return true
		end,
		registerReward = function() end,
		getAttribute = function()
			return 123
		end,
	}
	-- the gone character did the most damage and took the most, so it has the top score and the chest meets it first
	_G.GlobalBosses = { [7] = { [111] = { playerId = 0, damageOut = 900, damageIn = 50, healing = 0 }, [222] = { playerId = 0, damageOut = 300, damageIn = 10, healing = 0 } } }
	local fine, e = pcall(events.BossDeath.onDeath, boss, corpse)
	report(fine, "the chest gets through a fight whose top participant cannot be loaded" .. (fine and "" or (" (" .. tostring(e) .. ")")))
	report(looted[222] == true and saved[222] == true and not looted[111], "the other participant still gets the loot (and is saved)")
	report(hofKills == 1, "the Hall of Fame still gets the kill (" .. hofKills .. ")")
	report(_G.GlobalBosses[7] == nil, "the fight's record is still cleared")
	report(#topTo == 1 and topTo[1] == 222, "the boss's unique items are rolled for the first participant actually rewarded (" .. table.concat(topTo, ",") .. ")")
	local skippedScore
	for _, con in ipairs(hofScores or {}) do
		if con.guid == 111 then
			skippedScore = con.score
		end
	end
	report(skippedScore == 0, "the participant left out of the loot is left out of the Hall of Fame too (score " .. tostring(skippedScore) .. ")")
end
