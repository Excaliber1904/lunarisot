-- The second quality backlog chat (2026-10-15, part B; finding (108)'s rest, lesson L60): items scripts make start the
-- decay real Tibia gives them, and the moonlight crystals make the enchanted werewolf helmet the player chose, in its
-- resting form. Outside the server, with LuaJIT and stubs; whether a started decay then runs is the engine's, checked on
-- the server by qb2_decay_server.lua. Run by qb2_decay_starts.php:
--   luajit qb2_decay_starts.lua <moonlight_crystals.lua> <register_actions.lua> <chayenne actions_reward.lua>
--     <actions_lions_rock.lua> <items.xml>
-- A check whose text starts with "[fault]" fails on the files before the fix.
local crystalsFile, registerFile, chayenneFile, lionsFile, itemsFile = assert(arg[1]), assert(arg[2]), assert(arg[3]), assert(arg[4]), assert(arg[5])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

-- ------------------------------------------------------------------------------------------------ items.xml
local items = {}
do
	local f = assert(io.open(itemsFile, "rb"))
	local xml = f:read("*a")
	f:close()
	local function attributes(body)
		local entry = {}
		for k, v in body:gmatch('<attribute key="([%w_]+)" value="([^"]*)"') do
			entry[k:lower()] = v
		end
		return entry
	end
	for id, body in xml:gmatch('<item id="(%d+)"[^>]-[^/]>(.-)</item>') do
		items[tonumber(id)] = attributes(body)
	end
	-- (a range: every id of it, as Canary reads fromid/toid)
	for from, to, body in xml:gmatch('<item fromid="(%d+)" toid="(%d+)"[^>]-[^/]>(.-)</item>') do
		for id = tonumber(from), tonumber(to) do
			items[id] = attributes(body)
		end
	end
end

-- ------------------------------------------------------------------------------------------------ the engine's stubs
-- every capitalised global the scripts read and this file does not set: an object that answers anything with itself
local anything = setmetatable({}, {})
getmetatable(anything).__index = function()
	return anything
end
getmetatable(anything).__call = function()
	return anything
end
setmetatable(_G, {
	__index = function(_, key)
		if type(key) == "string" and key:match("^[A-Z][%w_]*$") then
			return anything
		end
	end,
})
function table.contains(t, value)
	for _, v in pairs(t) do
		if v == value then
			return true
		end
	end
	return false
end
-- (the pick's own quest hooks answer "not mine")
CurseSpreads, Roshamuul = false, false

local positionMeta = {
	__eq = function(a, b)
		return a.x == b.x and a.y == b.y and a.z == b.z
	end,
}
positionMeta.__index = {
	sendMagicEffect = function() end,
}
Position = setmetatable({}, {
	__call = function(_, x, y, z)
		if type(x) == "table" then
			x, y, z = x.x, x.y, x.z
		end
		return setmetatable({ x = x, y = y, z = z }, positionMeta)
	end,
})

local made -- the items a script made: { itemid, decayed }
local refuseAdd = false -- (player:addItem gives nothing: no room at all)
local tiles -- "x,y,z" -> list of items on it
local events -- addEvent's calls: { fn, delay, args }
local function key(p)
	return p.x .. "," .. p.y .. "," .. p.z
end
local function newItem(id, position)
	local item = { itemid = id, decayed = false, position = position }
	-- (as Canary: Item::canDecay refuses a type with no duration or no decayTo, items.hpp's decayTo default -1; so the decay
	-- runs only when items.xml gives the type both)
	function item:decay()
		local entry = items[self.itemid] or {}
		self.decayed = tonumber(entry.duration or "0") > 0 and entry.decayto ~= nil
		return true
	end
	function item:remove()
		self.removed = true
		return true
	end
	function item:transform(to)
		if self.dead then
			error("the Item object was kept across addEvent and is gone")
		end
		self.itemid = to
		return true
	end
	function item:getId()
		return self.itemid
	end
	function item:getPosition()
		return self.position or Position(0, 0, 0)
	end
	function item:addItem(childId)
		local child = newItem(childId)
		made[#made + 1] = child
		return child
	end
	return item
end
Tile = function(pos)
	local list = tiles[key(pos)] or {}
	return {
		getItemById = function(_, id)
			for _, it in ipairs(list) do
				if it.itemid == id then
					return it
				end
			end
			return nil
		end,
	}
end
function addEvent(fn, delay, ...)
	events[#events + 1] = { fn = fn, delay = delay, args = { ... } }
	return #events
end
local registered = {}
local function eventObject()
	local object = {}
	setmetatable(object, {
		__index = function()
			return function()
				return true
			end
		end,
	})
	object.ids = {}
	object.id = function(self, ...)
		for _, id in ipairs({ ... }) do
			self.ids[id] = true
		end
		return true
	end
	object.register = function(self)
		registered[#registered + 1] = self
	end
	return object
end
Action = eventObject
MoveEvent = eventObject

local storage = {}
local function newPlayer()
	local p = {}
	function p:getStorageValue(k)
		return storage[k] or -1
	end
	function p:setStorageValue(k, v)
		storage[k] = v
	end
	function p:addItem(id)
		if refuseAdd then
			return nil
		end
		local item = newItem(id)
		made[#made + 1] = item
		return item
	end
	function p:sendTextMessage() end
	function p:say() end
	function p:getPosition()
		return Position(1, 1, 1)
	end
	return p
end
local function lastHandler(field)
	for i = #registered, 1, -1 do
		local fn = rawget(registered[i], field)
		if fn then
			return fn
		end
	end
end
local function madeItem(id)
	for _, it in ipairs(made) do
		if it.itemid == id then
			return it
		end
	end
end
local function reset()
	made, tiles, registered, events = {}, {}, {}, {}
	for k in pairs(storage) do
		storage[k] = nil
	end
end

-- ------------------------------------------------------------------------------------------------ the helmets
-- CipSoft's (the client's appearances: 22088 for sorcerers and druids, 22113-22115 knights, 22116 paladins, each
-- "expirestop", worn form "expire"; TibiaWiki "Enchanted Werewolf Helmet (...)": Magic 22088/22127, Sword 22113/22128,
-- Club 22114/22129, Axe 22115/22130, Distance 22116/22132; Fist 50191, its worn form 50192 by the appearances)
local helmets = {
	{ choice = 0, who = "a sorcerer", id = 22088, skill = "magiclevelpoints", vocation = "Sorcerer" },
	{ choice = 1, who = "a druid", id = 22088, skill = "magiclevelpoints", vocation = "Druid" },
	{ choice = 2, who = "a paladin", id = 22116, skill = "skilldist", vocation = "Paladin" },
	{ choice = 3, who = "a club knight", id = 22114, skill = "skillclub", vocation = "Knight" },
	{ choice = 4, who = "an axe knight", id = 22115, skill = "skillaxe", vocation = "Knight" },
	{ choice = 5, who = "a sword knight", id = 22113, skill = "skillsword", vocation = "Knight" },
}
-- a vocation list of items.xml ("Knight;true, Elite Knight") has this exact name
local function hasVocation(list, name)
	for part in (list or ""):gmatch("[^,]+") do
		if (part:gsub(";.*", ""):gsub("^%s+", ""):gsub("%s+$", "")) == name then
			return true
		end
	end
	return false
end
local promoted = { Sorcerer = "Master Sorcerer", Druid = "Elder Druid", Paladin = "Royal Paladin", Knight = "Elite Knight", Monk = "Exalted Monk" }
local skillWords = { magiclevelpoints = "magic", skilldist = "paladins", skillclub = "club fighting", skillaxe = "axe fighting", skillsword = "sword fighting", skillfist = "fist fighting" }

for _, h in ipairs(helmets) do
	reset()
	dofile(crystalsFile)
	local onUse = lastHandler("onUse")
	-- (Maeryn's choice: the storage key is read through the stubbed Storage table, the same key every time)
	storage[anything] = h.choice
	local target = newItem(22062)
	local crystals = newItem(22083)
	local ok = onUse(newPlayer(), crystals, Position(1, 1, 1), target, Position(1, 1, 1), false)
	local given = made[1]
	check(ok == true and given and given.itemid == h.id and target.removed, "[fault] the crystals on a werewolf helmet give " .. h.who .. " (Maeryn's choice " .. h.choice .. ") the helmet " .. h.id .. " (" .. tostring(given and given.itemid) .. ")")
	local rest = given and items[given.itemid] or {}
	local worn = items[tonumber(rest.transformequipto or "") or -1] or {}
	check(given ~= nil and rest.duration == nil and worn.duration == "3600" and worn.decayto == "22062", "[fault] " .. h.who .. "'s helmet waits until it is worn: no time of its own, and its worn form lasts an hour, then becomes a werewolf helmet (" .. tostring(rest.duration) .. ", " .. tostring(worn.duration) .. ")")
end

-- items.xml: each resting helmet's worn form gives the skill CipSoft's ids carry, to the vocation they name
for _, h in ipairs(helmets) do
	local rest = items[h.id] or {}
	local worn = items[tonumber(rest.transformequipto or "") or -1] or {}
	local vocations = worn.vocation or ""
	check(worn[h.skill] == "1" and hasVocation(vocations, h.vocation) and hasVocation(vocations, promoted[h.vocation]) and (rest.description or ""):find(skillWords[h.skill], 1, true) ~= nil, "[fault] items.xml: helmet " .. h.id .. " (worn " .. tostring(rest.transformequipto) .. ") gives " .. h.skill .. " to " .. h.vocation .. " and says so (" .. tostring(rest.description) .. "; " .. vocations .. ")")
	-- Canary turns it into its worn form only through an equip MoveEvent (MoveEvent::EquipItem), which items.xml's
	-- "moveevent" block registers: on the head, from level 100, for its vocations (CipSoft's flags on both forms)
	check(rest.script == "moveevent" and rest.slot == "head" and rest.level == "100" and hasVocation(rest.vocation, h.vocation) and hasVocation(rest.vocation, promoted[h.vocation]), "[fault] items.xml: helmet " .. h.id .. " is worn on the head from level 100 by " .. h.vocation .. "s, so wearing it starts its hour (" .. tostring(rest.script) .. ", " .. tostring(rest.slot) .. ", " .. tostring(rest.vocation) .. ")")
end
do
	local rest = items[50191] or {}
	local worn = items[tonumber(rest.transformequipto or "") or -1] or {}
	check(worn.skillfist == "1" and (worn.vocation or ""):find("Monk", 1, true) ~= nil, "items.xml: the monk's helmet 50191 (worn 50192) gives fist fighting to monks, as before")
	check(rest.script == "moveevent" and rest.slot == "head" and hasVocation(rest.vocation, "Monk") and hasVocation(rest.vocation, "Exalted Monk"), "[fault] items.xml: the monk's helmet 50191 is worn on the head by monks, so wearing it starts its hour")
end
-- the amulet stays as it was: the resting enchanted amulet
do
	reset()
	dofile(crystalsFile)
	local onUse = lastHandler("onUse")
	onUse(newPlayer(), newItem(22083), Position(1, 1, 1), newItem(22060), Position(1, 1, 1), false)
	check(made[1] and made[1].itemid == 22061, "the crystals on a werewolf amulet still give the resting enchanted amulet 22061")
end
-- no room for the helmet at all: the werewolf helmet and the crystal stay
do
	reset()
	dofile(crystalsFile)
	local onUse = lastHandler("onUse")
	storage[anything] = 4
	local target, crystals = newItem(22062), newItem(22083)
	refuseAdd = true
	local ok = onUse(newPlayer(), crystals, Position(1, 1, 1), target, Position(1, 1, 1), false)
	refuseAdd = false
	check(not target.removed and not crystals.removed, "[fault] when the enchanted helmet cannot be given, the werewolf helmet and the crystal stay (" .. tostring(ok) .. ")")
end
-- no choice made at Maeryn: nothing happens
do
	reset()
	dofile(crystalsFile)
	local onUse = lastHandler("onUse")
	local target = newItem(22062)
	local ok = onUse(newPlayer(), newItem(22083), Position(1, 1, 1), target, Position(1, 1, 1), false)
	check(ok == false and #made == 0 and not target.removed, "without a choice at Maeryn the crystals do nothing, as before")
end

-- ------------------------------------------------------------------------------------------------ made items
do -- Dawnport's beach: the shovel's broken shells
	reset()
	dofile(registerFile)
	local sand = Position(32089, 31937, 7)
	tiles[key(sand)] = { newItem(19401) }
	storage[anything] = 1 -- (the amulet errand: TheLostAmulet == 1)
	local realRandom = math.random
	math.random = function(a)
		return a == 100 and 50 or 1 -- (50: the shells)
	end
	local ok = pcall(onUseShovel, newPlayer(), newItem(3457), Position(1, 1, 1), newItem(231), sand, false)
	math.random = realRandom
	local shells = madeItem(21395)
	check(ok and shells and shells.decayed, "[fault] the shovel's broken shells on Dawnport's beach start their decay (" .. tostring(shells and shells.decayed) .. ")")
end

do -- Grimvale's silver vein: the vial of liquid silver
	reset()
	dofile(registerFile)
	local realRandom = math.random
	math.random = function(a, b)
		return (a == 1 and b == 10) and 3 or 1 -- (3: the vial)
	end
	local vein = newItem(22075, Position(33000, 31700, 9))
	local ok, err = pcall(onUsePick, newPlayer(), newItem(3456), Position(1, 1, 1), vein, Position(33000, 31700, 9), false)
	math.random = realRandom
	local vial = madeItem(22058)
	check(ok and vial and vial.decayed, "[fault] the pick's vial of liquid silver starts its decay (" .. tostring(vial and vial.decayed) .. (ok and "" or ", " .. tostring(err)) .. ")")
	check(vein.itemid == 4464, "the silver vein still turns empty (" .. vein.itemid .. ")")
end

do -- Chayenne's reward: the enchanted dracoyle statue in the beach backpack
	reset()
	dofile(chayenneFile)
	local onUse = lastHandler("onUse")
	local ok = pcall(onUse, newPlayer(), newItem(1), Position(1, 1, 1), nil, Position(1, 1, 1))
	local statue = madeItem(9034)
	check(ok and statue and statue.decayed, "[fault] the reward's enchanted dracoyle statue starts its decay (" .. tostring(statue and statue.decayed) .. ")")
	check(madeItem(5949) and madeItem(16244) and madeItem(6570), "the reward's backpack and its other items as before")
end

do -- Lion's Rock: the lion's mane flower, and the bush growing back
	reset()
	dofile(lionsFile)
	local onUse
	for _, action in ipairs(registered) do
		-- (the flower's Action: the bush 21388)
		if action.ids[21388] then
			onUse = rawget(action, "onUse")
		end
	end
	local bushPosition = Position(33100, 32200, 7)
	local bush = newItem(21388, bushPosition)
	tiles[key(bushPosition)] = { bush }
	local ok = pcall(onUse, newPlayer(), bush, bushPosition, nil, bushPosition, false)
	local flower = madeItem(21389)
	check(ok and flower and flower.decayed, "[fault] the picked lion's mane flower starts its decay (" .. tostring(flower and flower.decayed) .. ")")
	check(bush.itemid == 21935 and #events == 1 and events[1].delay == 60000, "the bush is picked and grows back in a minute (" .. bush.itemid .. ", " .. #events .. " event(s))")
	-- a minute later the Lua object of the bush may be gone (a reload, the square cleaned): the bush on the square grows back
	bush.dead = true
	local fresh = newItem(21935, bushPosition)
	tiles[key(bushPosition)] = { fresh }
	local grew = events[1] and pcall(events[1].fn, table.unpack and table.unpack(events[1].args) or unpack(events[1].args))
	check(grew and fresh.itemid == 21388, "[fault] the bush grows back by its square, not by an Item object kept across addEvent (" .. tostring(grew) .. ", " .. fresh.itemid .. ")")
	-- the square without its picked bush a minute later (cleaned, or the bush gone): nothing to do, no error
	tiles[key(bushPosition)] = {}
	local empty, why = pcall(events[1].fn, table.unpack and table.unpack(events[1].args) or unpack(events[1].args))
	check(empty, "[fault] a square without the picked bush a minute later: no error (" .. tostring(why) .. ")")
end

print("DONE")
