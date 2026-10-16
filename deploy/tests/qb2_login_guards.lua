-- The second quality backlog chat (2026-10-15, part A; finding (7) of "Findings (the quality backlog chat,
-- 2026-10-15)", lesson L70): the login and logout events outside the quest folders let the login or the logout
-- through when their library is missing or throws (a Lua error in any of them refuses it: CreatureEvents::playerLogin
-- and playerLogout), log each distinct failure once a start (at most 20, then one line that more are not logged), and
-- say what was left undone. Outside the
-- server, with LuaJIT and stubs. Run by qb2_login_guards.php, which gives the files in this order:
--   luajit qb2_login_guards.lua <adventure_blessing> <player/login> <lunaris_autoloot_option> <tibiaot_forge_prices>
--     <tibiaot_hall_of_fame> <tibiaot_level_stats> <player/tibiaot_moon_hunts> <tibiaot_welcome> <systems/concoctions>
--     <systems/phase_regalia> <customs/reward_exercise> <others/login> <familiar/on_logout> <familiar/on_login>
--     <tibiaot_gm_digest>
-- A check whose text starts with "[fault]" fails on the files before the fix; "[kept]" passed there too.
local files = {}
for i = 1, 15 do
	files[i] = assert(arg[i], "file " .. i .. " missing")
end

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

-- ------------------------------------------------------------------------------------------------ the engine's stubs
local logs = {}
logger = {
	info = function() end,
	warn = function() end,
	debug = function() end,
	error = function(fmt, ...)
		local args = { ... }
		local i = 0
		logs[#logs + 1] = (tostring(fmt):gsub("{}", function()
			i = i + 1
			return tostring(args[i])
		end))
	end,
}

local registered = {}
local function eventClass()
	return function(name)
		local object = { name = name }
		setmetatable(object, {
			__index = function(_, key)
				return function()
					return true
				end
			end,
		})
		object.register = function(self)
			if self.name then
				registered[self.name] = self
			end
			return true
		end
		return object
	end
end
CreatureEvent = eventClass()
GlobalEvent = eventClass()
EventCallback = eventClass()
MoveEvent = eventClass()

configKeys = setmetatable({}, {
	__index = function(_, key)
		return key
	end,
})
configManager = {
	getBoolean = function()
		return true
	end,
	getNumber = function()
		return 0
	end,
	getString = function()
		return ""
	end,
}
CORE_DIRECTORY = "data"
SERVER_NAME = "LunarisOT"
MESSAGE_LOGIN, MESSAGE_FAILURE, MESSAGE_GAME_HIGHLIGHT, MESSAGE_BOOSTED_CREATURE, MESSAGE_EVENT_ADVANCE = 1, 2, 3, 4, 5
GROUP_TYPE_GAMEMASTER, PLAYERSEX_FEMALE = 4, 0
SCHEDULE_EXP_RATE, SCHEDULE_SPAWN_RATE, SCHEDULE_LOOT_RATE, SCHEDULE_BOSS_LOOT_RATE, SCHEDULE_SKILL_RATE = 100, 100, 100, 100, 100
Game = {
	getBoostedCreature = function()
		return "Rat"
	end,
	getBoostedBoss = function()
		return "Ferumbras"
	end,
}
db = {
	query = function()
		return true
	end,
	storeQuery = function()
		return false
	end,
}
Result = { free = function() end }
function addEvent()
	return 1
end
function stopEvent() end
function table.contains(t, value)
	for _, v in pairs(t) do
		if v == value then
			return true
		end
	end
	return false
end
_G.OnExerciseTraining, _G.NextUseStaminaTime, _G.NextUseXpStamina, _G.NextUseConcoctionTime = {}, {}, {}, {}
function GetDailyRewardLastServerSave()
	return 0
end
-- the libraries another case takes away, put back before each case
local function resetLibraries()
	DailyReward = { init = function() end }
	QuestTrackerServerConfig = { loginLoadDelay = 1, initialSyncWindow = 1 }
	Storage = { PlayerWeaponReward = 1234 }
	Global = { Storage = { TibiaDrome = {} } }
	function TibiaOTEventsLoginLines()
		return {}
	end
end
-- the concoction ids are read at load as table keys: any name gives a number (none listed, so none is registered)
local nextConcoctionId = 0
local function makeConcoction()
	Concoction = {
		Ids = setmetatable({}, {
			__index = function()
				nextConcoctionId = nextConcoctionId + 1
				return nextConcoctionId
			end,
		}),
	}
end

-- a player: the methods the events call, and any other method answers nil
local outfitWindows, channels, loginTexts
local function makePlayer(lastLogin, access)
	local group = {
		getAccess = function()
			return access == true
		end,
		getId = function()
			return 1
		end,
	}
	local town = {
		getId = function()
			return 5
		end,
		getName = function()
			return "Thais"
		end,
	}
	local vocation = {
		getPromotion = function()
			return nil
		end,
		getBaseId = function()
			return 1
		end,
	}
	local player = {
		getName = function()
			return "Login Tester"
		end,
		getId = function()
			return 268435500
		end,
		getGuid = function()
			return 500
		end,
		getAccountId = function()
			return 7
		end,
		getLastLoginSaved = function()
			return lastLogin
		end,
		getGroup = function()
			return group
		end,
		getTown = function()
			return town
		end,
		getVocation = function()
			return vocation
		end,
		isPremium = function()
			return true
		end,
		isPromoted = function()
			return false
		end,
		getRewardList = function()
			return {}
		end,
		getSex = function()
			return 1
		end,
		updateBaseXpGain = function()
			return 0
		end,
		getFinalBonusStamina = function()
			return 1
		end,
		getOutfit = function()
			return { lookType = 128 }
		end,
		getStorageValue = function()
			return -1
		end,
		sendOutfitWindow = function()
			outfitWindows = outfitWindows + 1
		end,
		openChannel = function(_, id)
			channels[#channels + 1] = id
		end,
		sendTextMessage = function(_, _, text)
			loginTexts[#loginTexts + 1] = text
		end,
		kv = function()
			local scoped = {
				get = function()
					return nil
				end,
				set = function() end,
				remove = function() end,
			}
			return {
				get = function()
					return nil
				end,
				remove = function() end,
				scoped = function()
					return scoped
				end,
			}
		end,
	}
	return setmetatable(player, {
		__index = function()
			return function()
				return nil
			end
		end,
	})
end

-- the event as Canary runs it: a Lua error inside it, or anything but true, refuses the login or the logout
local function run(eventName, kind, lastLogin, access)
	outfitWindows, channels, loginTexts = 0, {}, {}
	local event = registered[eventName]
	local fn = event and event[kind == "login" and "onLogin" or "onLogout"]
	if type(fn) ~= "function" then
		return false, "no " .. kind .. " event " .. eventName
	end
	local ok, result = pcall(fn, makePlayer(lastLogin or 1, access))
	return ok and result == true, ok and tostring(result) or result
end

-- loads a file the way the server does (the Adventurer's Blessing's file loads its library with dofile first)
local realDofile = dofile
local function load(path)
	registered = {}
	_G.dofile = function(p)
		if tostring(p):match("libs/systems/blessing%.lua$") then
			return
		end
		return realDofile(p)
	end
	local ok, err = pcall(realDofile, path)
	_G.dofile = realDofile
	return check(ok, "loads: " .. path:match("[^/\\]+[/\\][^/\\]+$") .. (ok and "" or (": " .. tostring(err))))
end

-- ------------------------------------------------------------------------------------------------ the cases
-- Each case: its file, its event and kind, its library (global and field), and which of the fault checks already
-- passed on the file before the fix (kept). `work` installs a working library and returns a function that tells
-- whether it was used; `throw(msg)` one that throws; `noField` and `noLib` take the field or the whole library away.
local function fieldCase(t)
	local calls = 0
	t.work = t.work or function()
		calls = 0
		_G[t.global] = _G[t.global] or {}
		_G[t.global][t.field] = function()
			calls = calls + 1
			return true
		end
		return function()
			return calls == 1
		end
	end
	t.throw = t.throw or function(msg)
		_G[t.global] = _G[t.global] or {}
		_G[t.global][t.field] = function()
			error(msg)
		end
	end
	t.noField = t.noField or function()
		_G[t.global] = _G[t.global] or {}
		_G[t.global][t.field] = nil
	end
	t.noLib = t.noLib or function()
		_G[t.global] = nil
	end
	t.kept = t.kept or {}
	return t
end

local cases = {
	fieldCase({ file = 1, event = "AdventurerBlessingLogin", kind = "login", global = "Blessings", field = "doAdventurerBlessing" }),
	fieldCase({ file = 2, event = "PlayerLoginGlobal", kind = "login", global = "TibiaOTWelcome", field = "takesOutfitWindow", lastLogin = 0, kept = { noField = true, noLib = true } }),
	fieldCase({ file = 2, event = "PlayerLoginGlobal", kind = "login", global = "DailyReward", field = "init" }),
	fieldCase({ file = 2, event = "PlayerLoginGlobal", kind = "login", global = "QuestTrackerServerConfig", field = "loginLoadDelay", noThrow = true, kept = { noField = true } }),
	fieldCase({ file = 3, event = "LunarisAutoLootOptionLogin", kind = "login", global = "LunarisAutoLoot", field = "sendTo" }),
	fieldCase({ file = 4, event = "TibiaOTForgePricesLogin", kind = "login", global = "ForgePrices", field = "sendTo" }),
	fieldCase({ file = 5, event = "TibiaOTHallOfFameLogin", kind = "login", global = "HallOfFame", field = "onLogin", kept = { noLib = true } }),
	fieldCase({ file = 6, event = "TibiaOTLevelStatsLogin", kind = "login", global = "LevelStats", field = "check" }),
	fieldCase({ file = 7, event = "TibiaOTMoonHuntsLogin", kind = "login", global = "MoonHunts", field = "load" }),
	fieldCase({ file = 8, event = "TibiaOTWelcome", kind = "login", global = "TibiaOTWelcome", field = "pending" }),
	fieldCase({ file = 9, event = "ConcoctionsOnLogin", kind = "login", global = "Concoction", field = "initAll", beforeLoad = makeConcoction }),
	fieldCase({ file = 10, event = "PhaseRegaliaLogin", kind = "login", global = "PhaseRegalia", field = "refresh", kept = { throws = true, noField = true } }),
	fieldCase({ file = 11, event = "WinReward", kind = "login", global = "TOWNS_LIST", field = "AB_DENDRIEL" }),
	fieldCase({ file = 12, event = "PlayerLogin", kind = "login", global = "TOWNS_LIST", field = "DAWNPORT", kept = { noField = true } }),
	fieldCase({ file = 3, event = "LunarisAutoLootOptionLogout", kind = "logout", global = "LunarisAutoLoot", field = "lastChange" }),
	fieldCase({ file = 5, event = "TibiaOTHallOfFameLogout", kind = "logout", global = "HallOfFame", field = "onLogout", kept = { noLib = true } }),
	fieldCase({ file = 7, event = "TibiaOTMoonHuntsLogout", kind = "logout", global = "MoonHunts", field = "unload" }),
	fieldCase({ file = 10, event = "PhaseRegaliaLogout", kind = "logout", global = "PhaseRegalia", field = "onLogout" }),
	fieldCase({ file = 13, event = "FamiliarLogout", kind = "logout", global = "FamiliarTimer", field = "pause" }),
	fieldCase({ file = 14, event = "FamiliarLogin", kind = "login", global = "FAMILIAR_ID", field = "1", kept = { noField = true } }),
	fieldCase({ file = 15, event = "TibiaOTGmDigest", kind = "login", global = "TibiaOTGmDigest", field = "()", access = true }),
}

-- the cases whose library is a table of values, not a function: working = read, throwing = a read that errors
local function valueLibrary(c, values, used)
	c.work = function()
		local reads = 0
		_G[c.global] = setmetatable({}, {
			__index = function(_, key)
				reads = reads + 1
				return values[key]
			end,
		})
		return function()
			return reads > 0 and used()
		end
	end
	c.throw = function(msg)
		_G[c.global] = setmetatable({}, {
			__index = function()
				error(msg)
			end,
		})
	end
	c.noField = function()
		_G[c.global] = {}
	end
end
local function find(event, global)
	for _, c in ipairs(cases) do
		if c.event == event and c.global == global then
			return c
		end
	end
	error("no case " .. event .. " " .. global)
end
-- the quest tracker's delays: a table of numbers read when the login runs (a plain table: it cannot throw)
valueLibrary(find("PlayerLoginGlobal", "QuestTrackerServerConfig"), { loginLoadDelay = 500, initialSyncWindow = 3000 }, function()
	return true
end)
-- the exercise weapon reminder: Ab'Dendriel's id read, the reminder sent (the player's town is 5)
valueLibrary(find("WinReward", "TOWNS_LIST"), { AB_DENDRIEL = 1 }, function()
	return #loginTexts == 1
end)
-- the channels: world chat and advertising (town 5 is not Dawnport)
valueLibrary(find("PlayerLogin", "TOWNS_LIST"), { DAWNPORT = 33, DAWNPORT_TUTORIAL = 34 }, function()
	return #channels == 2
end)
-- the Auto Loot logout: the player's last change forgotten
do
	local c = find("LunarisAutoLootOptionLogout", "LunarisAutoLoot")
	c.work = function()
		LunarisAutoLoot = LunarisAutoLoot or {}
		LunarisAutoLoot.lastChange = { [500] = 1 }
		return function()
			return LunarisAutoLoot.lastChange[500] == nil
		end
	end
	c.throw = function(msg)
		LunarisAutoLoot = LunarisAutoLoot or {}
		LunarisAutoLoot.lastChange = setmetatable({}, {
			__newindex = function()
				error(msg)
			end,
		})
	end
end
-- the familiar's login reads its vocation's familiar (FAMILIAR_ID[base vocation id]; none for this one, so nothing made)
valueLibrary(find("FamiliarLogin", "FAMILIAR_ID"), {}, function()
	return true
end)
-- the GM's digest: a function of the same file (its two queries), the line sent to a GM
do
	local c = find("TibiaOTGmDigest", "TibiaOTGmDigest")
	c.work = function()
		local calls = 0
		TibiaOTGmDigest = function()
			calls = calls + 1
			return "[GM] digest"
		end
		return function()
			return calls == 1 and loginTexts[1] == "[GM] digest"
		end
	end
	c.throw = function(msg)
		TibiaOTGmDigest = function()
			error(msg)
		end
	end
	c.noField = function()
		TibiaOTGmDigest = nil
	end
end
-- the familiar's logout calls two functions: both used, then each can throw or be missing
do
	local c = find("FamiliarLogout", "FamiliarTimer")
	c.work = function()
		local paused, stopped = 0, 0
		FamiliarTimer = {
			pause = function()
				paused = paused + 1
			end,
			stop = function(id)
				stopped = stopped + (id == 268435500 and 1 or 0)
			end,
		}
		return function()
			return paused == 1 and stopped == 1
		end
	end
end

-- (re)loads a case's file with its libraries as they start: a fresh load empties the file's logged errors as well
local function fresh(c)
	resetLibraries()
	_G[c.global] = nil
	if c.beforeLoad then
		c.beforeLoad()
	end
	return load(files[c.file])
end

for _, c in ipairs(cases) do
	local label = c.event .. " (" .. c.kind .. ")"
	local function go(lastLogin)
		return run(c.event, c.kind, lastLogin == nil and c.lastLogin or lastLogin, c.access)
	end
	if fresh(c) then
		local tag = function(which)
			return c.kept[which] and "[kept] " or "[fault] "
		end
		-- working
		local worked = c.work()
		local ok, why = go()
		check(ok and worked(), label .. ": with its library working the " .. c.kind .. " goes through and uses " .. c.global .. "." .. c.field .. " (" .. tostring(why) .. ")")
		if c.event == "PlayerLoginGlobal" and c.global == "TibiaOTWelcome" then
			-- the welcome takes the first login's outfit window: login.lua sends none
			TibiaOTWelcome.takesOutfitWindow = function()
				return true
			end
			go(0)
			check(outfitWindows == 0, label .. ": when the welcome takes it, login.lua opens no outfit window (" .. outfitWindows .. ")")
		end
		if c.event == "TibiaOTWelcome" then
			-- a first login whose welcome works: the welcome is on its way (a timer), no outfit window yet
			logs = {}
			local first = go(0)
			check(first and outfitWindows == 0 and #logs == 0, label .. ": a first login whose welcome works opens no outfit window before it (" .. outfitWindows .. ", " .. #logs .. " error line(s))")
		end

		-- throwing: the login or logout goes through; one error line, the same error not logged again, another one is
		if not c.noThrow then
			c.throw("a broken library")
			logs = {}
			local first, whyFirst = go()
			local second = go()
			check(first and second, tag("throws") .. label .. ": a library that throws refuses no " .. c.kind .. " (" .. tostring(whyFirst) .. ")")
			check(#logs == 1 and logs[1]:find("a broken library", 1, true) and logs[1]:find("Login Tester", 1, true), tag("logged") .. label .. ": its error is logged once, with the player's name (" .. #logs .. " line(s): " .. tostring(logs[1]) .. ")")
			c.throw("another broken library")
			go()
			check(#logs == 2, tag("logged") .. label .. ": a different error is logged too (" .. #logs .. " line(s))")
			if c.event == "PlayerLoginGlobal" and c.global == "TibiaOTWelcome" then
				c.throw("a third broken library")
				go(0)
				check(outfitWindows == 1, tag("throws") .. label .. ": when the welcome's question throws, the outfit window opens at once (" .. outfitWindows .. ")")
			end
			if c.event == "TibiaOTWelcome" then
				-- (a first login asks no pending mark: the reminder line breaks instead)
				TibiaOTWelcome.reminder = function()
					error("a fourth broken library")
				end
				go(0)
				check(outfitWindows == 1, tag("throws") .. label .. ": a welcome that fails at a first login opens the outfit window instead (" .. outfitWindows .. ")")
			end
			if c.event == "FamiliarLogout" then
				-- its second part throwing: the logout goes through, its own line logged
				c.work()
				FamiliarTimer.stop = function()
					error("a broken stop")
				end
				logs = {}
				local out = go()
				check(out and #logs == 1 and logs[1]:find("timers were not stopped", 1, true) ~= nil, tag("throws") .. label .. ": FamiliarTimer.stop throwing refuses no logout, and says what was left undone (" .. tostring(logs[1]) .. ")")
			end
			-- at most 20 distinct errors a start, then one line that more are not logged (a fresh load: nothing logged yet)
			if fresh(c) then
				c.work()
				logs = {}
				for i = 1, 25 do
					c.throw("broken library number " .. i)
					go()
				end
				check(#logs == 21 and logs[21]:find("more errors", 1, true) ~= nil, tag("logged") .. label .. ": 20 distinct errors are logged a start, then one line that more are not (" .. #logs .. " line(s); the last: " .. tostring(logs[#logs]) .. ")")
			end
		end

		-- its field gone, then its whole library gone (a library that failed to load)
		if fresh(c) then
			c.work()
			c.noField()
			local noField, whyField = go()
			check(noField, tag("noField") .. label .. ": without " .. c.global .. "." .. c.field .. " the " .. c.kind .. " goes through (" .. tostring(whyField) .. ")")
		end
		if fresh(c) then
			c.work()
			c.noLib()
			logs = {}
			local noLib, whyLib = go()
			check(noLib, tag("noLib") .. label .. ": without " .. c.global .. " the " .. c.kind .. " goes through (" .. tostring(whyLib) .. ")")
			if c.event == "PlayerLogin" then
				check(#channels == 2, tag("noLib") .. label .. ": without TOWNS_LIST the chat channels still open (" .. #channels .. ")")
			end
			if c.event == "FamiliarLogout" then
				check(#logs == 2, tag("noLib") .. label .. ": without FamiliarTimer both parts left undone are logged (" .. #logs .. " line(s))")
			end
			if c.event == "PlayerLoginGlobal" and c.global == "DailyReward" then
				-- two parts of the login missing their library: the same error text, two lines, each saying its part
				fresh(c)
				c.work()
				c.noLib()
				TibiaOTEventsLoginLines = nil
				logs = {}
				go()
				check(#logs == 2 and logs[1] ~= logs[2], tag("noLib") .. label .. ": two parts with the same error each log their own line (" .. #logs .. " line(s))")
			end
		end
	end
end
print("DONE")
