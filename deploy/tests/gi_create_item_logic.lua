-- The /i edge cases without a server (playtest chat C, part C2, 2026-10-14; deploy/tests/gi_create_item_logic.php runs
-- this with LuaJIT): Canary's API is stubbed as the engine behaves (a container refuses when full; a quiver takes only
-- ammunition; the gold pouch's rule is in the move code only, so a pouch takes anything here too; a carried container
-- asks the player's capacity; Game.createItem on a square has no limit; the engine's "wherever" never looks into the bags
-- inside a full main backpack), and the real script runs against it:
--   luajit gi_create_item_logic.lua <create_item.lua>
-- deploy/tests/gi_create_item.ps1 runs the common cases on a real server with GOD's own client.
local scriptPath = assert(arg[1], "usage: luajit gi_create_item_logic.lua <create_item.lua>")
local passed, failed = 0, 0
local function check(ok, what)
	if ok then
		passed = passed + 1
	else
		failed = failed + 1
	end
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

-- Canary's names (the values only need to differ)
CONST_SLOT_FIRST, CONST_SLOT_LAST, CONST_SLOT_BACKPACK, CONST_SLOT_WHEREEVER = 1, 13, 3, 0
INDEX_WHEREEVER = -1
FLAG_NOLIMIT, FLAG_IGNOREAUTOSTACK = 1, 8
RETURNVALUE_NOERROR, RETURNVALUE_NOTPOSSIBLE, RETURNVALUE_NOTENOUGHCAPACITY, RETURNVALUE_CONTAINERNOTENOUGHROOM, RETURNVALUE_NOTENOUGHROOM = 0, 1, 2, 3, 4
WEAPON_AMMO = 5
ITEM_GOLD_POUCH = 23721
TILESTATE_TELEPORT, TILESTATE_MAILBOX, TILESTATE_TRASHHOLDER = 1, 2, 4
MESSAGE_LOOK = 22
CONST_ME_MAGIC_GREEN = 13
logCommand = function() end
logger = { info = function() end, warn = function() end, error = function() end, debug = function() end }

-- Canary's data/libs/functions/string.lua
string.split = function(str, sep)
	local res = {}
	for v in str:gmatch("([^" .. sep .. "]+)") do
		res[#res + 1] = v
	end
	return res
end
string.trim = function(str)
	return str:match("^()%s*$") and "" or str:match("^%s*(.*%S)")
end

-- items.xml's values for the items the cases use (weights in hundredths of an ounce)
local TYPES = {
	[238] = { name = "great mana potion", plural = "great mana potions", stackable = true, weight = 310 },
	[3447] = { name = "arrow", plural = "arrows", stackable = true, ammo = true, weight = 70 },
	[2817] = { name = "blank parchment", weight = 200 },
	[3507] = { name = "label", weight = 10 },
	[2854] = { name = "backpack", container = 20, weight = 1800 },
	[2853] = { name = "bag", container = 8, weight = 800 },
	[35562] = { name = "quiver", container = 6, quiver = true, weight = 1700 },
	[23721] = { name = "gold pouch", container = 20, weight = 0 },
}

local world -- this case's player and square

-- items
local Item = {}
Item.__index = Item
local function newItem(id, count)
	local t = TYPES[id]
	if not t then
		return nil
	end
	local item = setmetatable({ id = id, count = t.stackable and math.max(1, count or 1) or 1 }, Item)
	if t.container then
		item.items = {}
	end
	return item
end
function Item:getId()
	return self.id
end
function Item:getCount()
	return self.count
end
function Item:isContainer()
	return self.items ~= nil
end
function Item:getSize()
	return #self.items
end
function Item:getCapacity()
	return TYPES[self.id].container
end
function Item:getItems()
	local copy = {}
	for i, v in ipairs(self.items) do
		copy[i] = v
	end
	return copy
end
function Item:weight()
	local t = TYPES[self.id]
	local w = t.weight * (t.stackable and self.count or 1)
	for _, inner in ipairs(self.items or {}) do
		w = w + inner:weight()
	end
	return w
end
function Item:getTopParent()
	local node = self.parent
	while node and not node.isPlayer and node.parent do
		node = node.parent
	end
	return node
end
function Item:remove()
	local parent = self.parent
	if parent then
		for i, v in ipairs(parent.items) do
			if v == self then
				table.remove(parent.items, i)
				break
			end
		end
	end
	self.parent = nil
	self.removed = true
	return true
end
function Item:decay() end
local function carrier(container)
	local node = container
	while node and not node.isPlayer do
		node = node.parent
	end
	return node
end
function Item:addItemEx(item, index, flags)
	if item.parent then
		return nil -- "Item already has a parent"
	end
	if #self.items >= self:getCapacity() then
		return RETURNVALUE_CONTAINERNOTENOUGHROOM
	end
	if TYPES[self.id].quiver and not TYPES[item.id].ammo then
		return RETURNVALUE_NOTPOSSIBLE
	end
	local player = carrier(self)
	if player and not player:hasRoomFor(item) then
		return RETURNVALUE_NOTENOUGHCAPACITY
	end
	table.insert(self.items, 1, item) -- (the engine puts a new item first)
	item.parent = self
	return RETURNVALUE_NOERROR
end
function Item:addItem(id, count)
	local item = newItem(id, count)
	if item and self:addItemEx(item) == RETURNVALUE_NOERROR then
		return item
	end
	return nil
end

-- the square
local Square = {}
Square.__index = Square
function Square:getItemCount()
	return #self.items
end
function Square:hasFlag(flag)
	return self.flags[flag] == true
end
function Tile()
	return world.square
end
local function drop(item)
	world.square.items[#world.square.items + 1] = item
	item.parent = world.square
end

Game = {}
function Game.createItem(id, count, position)
	local item = newItem(id, count)
	if item and position then
		drop(item) -- FLAG_NOLIMIT
	end
	return item
end

-- item types
local ItemTypeClass = {}
ItemTypeClass.__index = ItemTypeClass
function ItemType(key)
	local id = 0
	if type(key) == "number" then
		id = TYPES[key] and key or 0
	elseif type(key) == "string" then
		for typeId, t in pairs(TYPES) do
			if t.name == key:lower() then
				id = typeId
			end
		end
	end
	return setmetatable({ id = id }, ItemTypeClass)
end
function ItemTypeClass:getId()
	return self.id
end
function ItemTypeClass:isStackable()
	return TYPES[self.id] ~= nil and TYPES[self.id].stackable == true
end
function ItemTypeClass:getStackSize()
	return self:isStackable() and 100 or 1
end
function ItemTypeClass:getName()
	return TYPES[self.id] and TYPES[self.id].name or ""
end
function ItemTypeClass:getPluralName()
	return TYPES[self.id] and TYPES[self.id].plural or ""
end
function ItemTypeClass:getCharges()
	return 0
end
function ItemTypeClass:isFluidContainer()
	return false
end
function ItemTypeClass:isQuiver()
	return TYPES[self.id] ~= nil and TYPES[self.id].quiver == true
end
function ItemTypeClass:getWeaponType()
	return TYPES[self.id] and TYPES[self.id].ammo and WEAPON_AMMO or 0
end

-- the GM
local Player = {}
Player.__index = Player
function Player:getSlotItem(slot)
	return self.slots[slot]
end
function Player:hasRoomFor(item)
	if not self.cap then
		return true
	end
	local carried = 0
	for _, worn in pairs(self.slots) do
		carried = carried + worn:weight()
	end
	return carried + item:weight() <= self.cap
end
function Player:getPosition()
	local player = self
	return setmetatable({ x = 100, y = 100, z = 7 }, { __index = { sendMagicEffect = function(_, effect)
		if effect == CONST_ME_MAGIC_GREEN then
			player.effects = player.effects + 1
		end
	end } })
end
function Player:sendCancelMessage(text)
	self.said[#self.said + 1] = text
end
function Player:sendTextMessage(_, text)
	self.said[#self.said + 1] = text
end
function Player:wear(item)
	if not self:hasRoomFor(item) then
		return RETURNVALUE_NOTENOUGHCAPACITY
	end
	self.slots[CONST_SLOT_BACKPACK] = item
	item.parent = self
	return RETURNVALUE_NOERROR
end
--- The engine's addItemEx: a slot index puts the item there (or into the container worn there); "wherever" takes an
--- empty backpack slot for a container, else the main backpack itself (never the bags inside a full one); canDropOnMap
--- drops what found no place.
function Player:addItemEx(item, canDropOnMap, slotOrIndex)
	if item.parent then
		return nil
	end
	local main = self.slots[CONST_SLOT_BACKPACK]
	local ret
	if not canDropOnMap and slotOrIndex == CONST_SLOT_BACKPACK and not main then
		ret = item.items and self:wear(item) or RETURNVALUE_NOTPOSSIBLE
	elseif not main and item.items then
		ret = self:wear(item)
	elseif main then
		ret = main:addItemEx(item)
	else
		ret = RETURNVALUE_NOTENOUGHROOM
	end
	if ret ~= RETURNVALUE_NOERROR and canDropOnMap then
		drop(item)
		ret = RETURNVALUE_NOERROR
	end
	return ret
end
function Player:addItem(id, count)
	local list = {}
	for i = 1, math.max(1, count or 1) do
		local item = newItem(id, 1)
		self:addItemEx(item, true)
		list[i] = item
	end
	return #list == 1 and list[1] or list
end

-- loading the script: TalkAction("/i") hands over its onSay
local talkAction
function TalkAction()
	local ta = {}
	function ta:separator() end
	function ta:groupType() end
	function ta:register()
		talkAction = self
	end
	return ta
end
dofile(scriptPath)
assert(talkAction and talkAction.onSay, "the script registered no /i")

-- a case's world: the GM with a main backpack (unless none), its contents and the square
local function newWorld(opts)
	world = { square = setmetatable({ items = {}, flags = {} }, Square) }
	local player = setmetatable({ isPlayer = true, slots = {}, said = {}, effects = 0 }, Player)
	world.player = player
	if not opts.noBackpack then
		local main = newItem(2854)
		player.slots[CONST_SLOT_BACKPACK] = main
		main.parent = player
		for _, id in ipairs(opts.inMain or {}) do
			local item = newItem(id)
			main.items[#main.items + 1] = item
			item.parent = main
		end
		for _ = 1, opts.labels or 0 do
			local label = newItem(3507)
			main.items[#main.items + 1] = label
			label.parent = main
		end
	end
	for _ = 1, opts.onSquare or 0 do
		drop(newItem(3507))
	end
	for _, flag in ipairs(opts.flags or {}) do
		world.square.flags[flag] = true
	end
	if opts.capLeft then
		local carried = 0
		for _, worn in pairs(player.slots) do
			carried = carried + worn:weight()
		end
		player.cap = carried + opts.capLeft
	end
	return player
end

--- How many of item `id` the GM carries, how many lie on the square, and the new backpacks in his bags that hold nothing.
local function tally(player, id)
	local carried, emptyBackpacks = 0, 0
	local queue, i = { player.slots[CONST_SLOT_BACKPACK] }, 1
	while queue[i] do
		local container = queue[i]
		i = i + 1
		if i > 2 and container.id == 2854 and #container.items == 0 then
			emptyBackpacks = emptyBackpacks + 1
		end
		for _, item in ipairs(container.items) do
			if item.id == id then
				carried = carried + item.count
			end
			if item.items then
				queue[#queue + 1] = item
			end
		end
	end
	local onSquare = 0
	for _, item in ipairs(world.square.items) do
		if item.id == id then
			onSquare = onSquare + item.count
		end
	end
	return carried, onSquare, emptyBackpacks
end

local CASES = {
	{
		why = "a full main backpack with room in a bag inside it (the owner's case)",
		world = { inMain = { 2853 }, labels = 19 }, say = "great mana potion, 500", id = 238,
		bags = 500, feet = 0, message = "Made 500 great mana potions: 500 in your bags.", effect = true,
	},
	{
		why = "no backpack worn: a new one goes on, as Canary's script did",
		world = { noBackpack = true }, say = "great mana potion, 300", id = 238,
		bags = 300, feet = 0, message = "Made 300 great mana potions: 300 in your bags (1 new backpack).", effect = true, wears = 2854,
	},
	{
		why = "a quiver's places are not counted for potions: one free place becomes a new backpack",
		world = { inMain = { 35562 }, labels = 18 }, say = "great mana potion, 500", id = 238,
		bags = 500, feet = 0, message = "Made 500 great mana potions: 500 in your bags (1 new backpack).", effect = true,
	},
	{
		why = "arrows go into the quiver",
		world = { inMain = { 35562 }, labels = 19 }, say = "arrow, 300", id = 3447,
		bags = 300, feet = 0, message = "Made 300 arrows: 300 in your bags.", effect = true,
	},
	{
		why = "the gold pouch takes no potions",
		world = { inMain = { 23721 }, labels = 19 }, say = "great mana potion, 100", id = 238,
		bags = 0, feet = 100, message = "Made 100 great mana potions: 100 at your feet.", effect = true,
	},
	{
		why = "the GM's capacity takes a backpack but no stack: everything at the feet, no empty backpack made",
		world = { capLeft = 2000 }, say = "great mana potion, 2500", id = 238,
		bags = 0, feet = 2500, message = "Made 2500 great mana potions: 2500 at your feet.", effect = true,
	},
	{
		why = "capacity runs out after two new backpacks: the one that got nothing goes away again",
		world = { labels = 19, capLeft = 1800 + 31000 + 1800 + 100 }, say = "great mana potion, 5000", id = 238,
		bags = 100, feet = 4900, message = "Made 5000 great mana potions: 100 in your bags (1 new backpack), 4900 at your feet.", effect = true,
	},
	{
		why = "the square takes stacks only up to 1,000 items",
		world = { labels = 20, onSquare = 995 }, say = "great mana potion, 1000", id = 238,
		bags = 0, feet = 500, message = "Made 500 great mana potions: 500 at your feet. 500 not made: there is no more room.", effect = true,
	},
	{
		why = "a square that passes items on: nothing is made",
		world = { flags = { TILESTATE_TRASHHOLDER } }, say = "great mana potion, 100", id = 238,
		bags = 0, feet = 0, message = "Step off this square first: it takes away what lands on it.", effect = false,
	},
	{
		why = "a count of \"nan\"",
		world = {}, say = "great mana potion, nan", id = 238,
		bags = 0, feet = 0, message = "The count must be a number.", effect = false,
	},
	{
		why = "a count of 0",
		world = {}, say = "great mana potion, 0", id = 238,
		bags = 0, feet = 0, message = "The count must be at least 1.", effect = false,
	},
	{
		why = "more than 500 stacks",
		world = {}, say = "great mana potion, 50001", id = 238,
		bags = 0, feet = 0, message = "At most 50000 at once.", effect = false,
	},
	{
		why = "an id and a count without the comma",
		world = {}, say = "238 30", id = 238,
		bags = 30, feet = 0, message = "Made 30 great mana potions: 30 in your bags.", effect = true,
	},
	{
		why = "a name that is no item",
		world = {}, say = "nothing at all, 5", id = 238,
		bags = 0, feet = 0, message = "There is no item with that id or name.", effect = false,
	},
	{
		why = "a non-stackable item with room",
		world = {}, say = "blank parchment, 2", id = 2817,
		bags = 2, feet = 0, message = "Made 2 blank parchments: 2 with you.", effect = true,
	},
}

for n, case in ipairs(CASES) do
	local player = newWorld(case.world)
	local ok, err = pcall(talkAction.onSay, player, "/i", case.say)
	if not check(ok, string.format("case %d (/i %s): runs without an error%s", n, case.say, ok and "" or (": " .. tostring(err)))) then
		goto continue
	end
	do
		local carried, onSquare, emptyBackpacks = tally(player, case.id)
		check(carried == case.bags and onSquare == case.feet, string.format("case %d (%s): %d in the bags and %d on the square (wanted %d and %d)", n, case.why, carried, onSquare, case.bags, case.feet))
		check(#player.said == 1 and player.said[1] == case.message, string.format("case %d: the GM is told \"%s\" (got: %s)", n, case.message, table.concat(player.said, " | ")))
		check((player.effects > 0) == case.effect, string.format("case %d: the green effect %s (played %d times)", n, case.effect and "plays" or "does not play", player.effects))
		check(emptyBackpacks == 0, string.format("case %d: no empty new backpack left in the bags (%d)", n, emptyBackpacks))
		if case.wears then
			local worn = player.slots[CONST_SLOT_BACKPACK]
			check(worn ~= nil and worn.id == case.wears, string.format("case %d: the GM wears a new backpack", n))
		end
	end
	::continue::
end

-- every case checks its counts, message, effect and backpacks (a case that stops early counts as a failure)
check(passed + failed >= #CASES * 5, string.format("every case was checked (%d checks)", passed + failed))
print(string.format("gi_create_item_logic: %d passed, %d failed", passed, failed))
os.exit(failed == 0 and 0 or 1)
