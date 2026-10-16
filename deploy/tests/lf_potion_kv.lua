-- The Lua fixes chat (2026-10-16, part C2; engine chat K's finding (2), lesson L14): every potion read the player's
-- "!flask" setting from the key-value store (data/scripts/actions/items/potions.lua), and the store never caches a key
-- it lacks, so for every player who never said "!flask on" each potion was a database read. Now the setting is read
-- once per login into PotionFlasks (by player id), set by !flask (talkactions/player/flask.lua) and emptied at logout
-- (creaturescripts/player/logout.lua). The stand-ins: the engine's objects the three files touch, a key-value store
-- that counts its reads (each read of a missing key is a query, as in Canary). Outside the server, with LuaJIT. Run by
-- lf_potion_kv.php:
--   luajit lf_potion_kv.lua <potions.lua> <flask.lua> <logout.lua>
local potionsFile, flaskFile, logoutFile = assert(arg[1]), assert(arg[2]), assert(arg[3])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

-- an object that takes any method call and answers itself (conditions, combats, positions)
local function anything()
	local obj = {}
	return setmetatable(obj, { __index = function() return function() return obj end end })
end

local actions, talkactions, events = {}, {}, {}
Action = function()
	local a = setmetatable({ ids = {} }, { __index = { id = function(self, id) self.ids[#self.ids + 1] = id end, register = function() end } })
	actions[#actions + 1] = a
	return a
end
TalkAction = function(words)
	local t = setmetatable({ words = words }, { __index = { separator = function() end, groupType = function() end, register = function() end } })
	talkactions[#talkactions + 1] = t
	return t
end
CreatureEvent = function(name)
	local e = setmetatable({ name = name }, { __index = { register = function() end } })
	events[#events + 1] = e
	return e
end
Condition = anything
Combat = anything
Variant = function() return {} end
VOCATION = { BASE_ID = setmetatable({}, { __index = function() return 1 end }) }
configKeys = setmetatable({}, { __index = function(_, k) return k end })
configManager = { getNumber = function() return 2000 end, getBoolean = function() return true end, getString = function() return "" end }
CONTAINER_POSITION = 65535
systemTime = function() return 0 end
doTargetCombatHealth = function() end
doTargetCombatMana = function() end
table.contains = table.contains or function(t, v)
	for _, x in ipairs(t) do
		if x == v then
			return true
		end
	end
	return false
end
string.trim = string.trim or function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
_G.NextUseStaminaTime = {}
_G.OnExerciseTraining = {}

-- the stand-in key-value store: a read of a key it lacks is a database query, as in Canary
local store, reads = {}, 0
local function newPlayer(id)
	local p = { id = id, flasks = 0, dropped = 0 }
	local kv = {
		get = function(_, key)
			reads = reads + 1
			return store[id .. ":" .. key]
		end,
		set = function(_, key, value)
			store[id .. ":" .. key] = value
		end,
		remove = function(_, key)
			store[id .. ":" .. key] = nil
		end,
	}
	return setmetatable(p, {
		__index = function(_, name)
			if name == "getId" then
				return function(self) return self.id end
			elseif name == "kv" then
				return function() return kv end
			elseif name == "getGroup" then
				return function() return { getAccess = function() return true end } end
			elseif name == "addItem" then
				return function(self) self.flasks = self.flasks + 1 end
			elseif name == "inBossFight" or name == "isInGhostMode" then
				return function() return nil end
			end
			return function() return anything() end
		end,
	})
end
Game = { createItem = function() end }

for _, file in ipairs({ potionsFile, flaskFile, logoutFile }) do
	dofile(file)
end
local onUse = actions[1] and actions[1].onUse
local flask = talkactions[1]
local logout
for _, e in ipairs(events) do
	if e.onLogout then
		logout = e
	end
end
check(onUse ~= nil and flask ~= nil and flask.onSay ~= nil and logout ~= nil, "the potion's Action, !flask and the logout event loaded")

local potion = setmetatable({}, { __index = function(_, name)
	if name == "getId" then
		return function() return 266 end -- a health potion (flask 285)
	end
	return function() return anything() end
end })
local fromBag = { x = CONTAINER_POSITION, y = 3, z = 0 }

local function drink(player, n)
	for _ = 1, n do
		onUse(player, potion, fromBag, player, fromBag, false)
	end
end

-- a player who never said "!flask on": the flasks stay, and the store is read once per login, not per potion
local a = newPlayer(268435457)
reads = 0
drink(a, 20)
check(a.flasks == 20, "20 potions without \"!flask on\": 20 empty flasks (" .. a.flasks .. ")")
check(reads <= 1, "[query] 20 potions read the key-value store at most once (" .. reads .. " reads)")

-- "!flask on": the flasks vanish at once, without a read
reads = 0
flask.onSay(a, "!flask", "on")
local before = a.flasks
drink(a, 5)
check(a.flasks == before, "after \"!flask on\" the next potions leave no flask (" .. (a.flasks - before) .. ")")
check(reads == 0, "[query] and read nothing (" .. reads .. " reads)")

-- "!flask off": the flasks come back at once
flask.onSay(a, "!flask", "off")
before = a.flasks
drink(a, 3)
check(a.flasks == before + 3, "after \"!flask off\" the flasks are kept again (" .. (a.flasks - before) .. " of 3)")

-- a relog: logout empties the copy, the next login reads the setting saved in the store once
flask.onSay(a, "!flask", "on")
logout.onLogout(a)
check(PotionFlasks == nil or PotionFlasks[a.id] == nil, "the logout empties the player's entry")
reads = 0
before = a.flasks
drink(a, 4)
check(a.flasks == before and reads <= 1, "[query] after a relog \"!flask on\" still holds (no flask), read once (" .. reads .. " reads)")

-- two players apart
local b = newPlayer(268435458)
before = b.flasks
drink(b, 2)
check(b.flasks == before + 2, "another player without \"!flask on\" keeps the flasks")

print("DONE")
