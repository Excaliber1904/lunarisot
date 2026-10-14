-- run.ps1 -Seconds 150 eq_moves (only through deploy\tests\eq_moves.ps1, which logs "Equip Tester" in as a real client)
-- Playtest chat C, part C1 (2026-10-14; deploy/playtest-fixes/C-ITEMS-GM-RESPAWN.md): the owner dragged gear his level
-- was too low for onto a worn slot, and the worn item went to the ground while nothing was equipped. Canary's
-- Player::queryAdd answers "needs an exchange" for an occupied slot BEFORE its equip check, Game::internalMoveItem then
-- moves the worn item to where the new one came from, asks again, gets "You cannot dress this object there." and never
-- moves the worn item back; the equip hotkey (Game::playerEquipItem) takes the worn item off before its equip fails,
-- and Player:onMoveItem's two-handed block (data/events/scripts/player.lua) puts the other hand's item into the bag
-- before the engine's checks. A failed equip must move nothing.
--
-- A throwaway level-25 knight (deploy/tests/eq_tester.php; GOD wears anything: ignoreweaponcheck) is played by a scripted
-- real client (deploy/tests/pr_client.php, C4b's), so every case goes through the packets a player's client sends: a
-- drag (0x78) from the floor or from the open backpack to a slot, and the equip hotkey (0x77). Each case marks its items
-- (custom attribute "eq-test"), then checks where each one is and the text the client got. Cases 1-10 and 14-17 fail on
-- the old code (1-4, 8-10 and 15-17: the engine before l01; 5-7 and 14: player.lua's two-handed block before playtest
-- chat C; 15-17 also on l01's first version, which its adversarial review sent back: a worn item's decay stopped by the
-- swap's undo from a bag, and the hotkey's other ways of leaving a worn item in the bag); cases 11-13 are the swaps that
-- must keep working.
-- Nothing is left behind: the test removes its floor items and empties the tester; eq_moves.ps1 removes the tester.
local NAME = "Equip Tester"
local TAG = "eq-test"
local CANNOT = "You cannot dress this object there."
local HEAVY = "This object is too heavy for you to carry."
local ROOM = "You cannot put more objects in this container."
local HANDS = "Both hands need to be free."
local FLOORBAG_CID = 13 -- the number the client opens a bag on the floor as
local BP_CID = 12 -- the number the client opens the backpack as (pr_client.php closes 12 and 13 when it quits)

local ID = {
	backpack = 2854,
	leatherHelmet = 3355, steelHelmet = 3351, chainHelmet = 3352, werewolfHelmet = 22062, -- werewolf helmet: level 100
	sword = 3264, thaianSword = 7391, broadsword = 3301, -- thaian sword: two-handed, knights of level 50; broadsword: two-handed, no level
	woodenShield = 3412, corruptionShield = 11688, -- shield of corruption: knights of level 80
	leatherArmor = 3361, brassArmor = 3359, plateArmor = 3357, paladinArmor = 8063, -- paladin armor: paladins only
	label = 3507, -- a label: 20 of them fill the backpack
	enchantedStaff = 3321, -- two-handed, runs out (60 s, then a staff)
	bag = 2853, bow = 3350, potion = 237, -- bow: two-handed, no level or vocation; potion: a strong mana potion
}
local NAMES = {
	[3355] = "leather helmet", [3351] = "steel helmet", [3352] = "chain helmet", [22062] = "werewolf helmet",
	[3264] = "sword", [7391] = "thaian sword", [3301] = "broadsword", [3412] = "wooden shield",
	[11688] = "shield of corruption", [3361] = "leather armor", [3359] = "brass armor", [3357] = "plate armor",
	[8063] = "paladin armor", [2854] = "backpack", [3507] = "label", [3321] = "enchanted staff", [2853] = "bag",
	[3350] = "bow", [237] = "strong mana potion",
}

-- ------------------------------------------------------------------------- the scripted client (as deploy/tests/pr_lib.lua)
local CLIENT_DIR = os.getenv("TIBIAOT_TEST_DIR") .. "/../../logs/pr-client-" .. (configManager.getNumber(configKeys.GAME_PORT) == 7272 and "2" or "1")
local SLUG = "equip-tester"
local sent = 0

local function send(op, fields)
	sent = sent + 1
	local parts = { string.format('"n":%d', sent), string.format('"op":"%s"', op) }
	for key, value in pairs(fields or {}) do
		parts[#parts + 1] = string.format('"%s":%.0f', key, value)
	end
	local path = CLIENT_DIR .. "/" .. SLUG .. ".req"
	local file = assert(io.open(path .. ".tmp", "w"))
	file:write("{" .. table.concat(parts, ",") .. "}")
	file:close()
	for _ = 1, 20 do
		os.remove(path)
		if os.rename(path .. ".tmp", path) then
			return sent
		end
	end
	error("the request could not be written")
end

local function readAck()
	local file = io.open(CLIENT_DIR .. "/" .. SLUG .. ".ack", "r")
	if not file then
		return nil, {}
	end
	local text = file:read("*a") or ""
	file:close()
	local texts = {}
	local list = (text:match('"texts":%[(.*)%]') or ""):gsub('\\"', "\1")
	for s in list:gmatch('"(.-)"') do
		texts[#texts + 1] = (s:gsub("\1", '"'):gsub("\\/", "/"))
	end
	return tonumber(text:match('"n":(%d+)')), texts
end

-- ---------------------------------------------------------------------------------------------------------- helpers
local function tester()
	return Player(NAME)
end

local function mark(item, tag)
	item:setCustomAttribute(TAG, tag)
	return item
end

local function tagOf(item)
	return item and item:getCustomAttribute(TAG) or nil
end

--- Every marked item the tester and the floor square hold: tag -> place ("head", "left", "right", "armor", "backpack",
--- "floor"), and how many items carry each tag (a duplicate shows as a count above 1).
local function places(p, floor)
	local where, count = {}, {}
	local function seen(item, place)
		local tag = tagOf(item)
		if tag then
			where[tag] = place
			count[tag] = (count[tag] or 0) + 1
		end
	end
	local slotNames = { [CONST_SLOT_HEAD] = "head", [CONST_SLOT_ARMOR] = "armor", [CONST_SLOT_LEFT] = "left", [CONST_SLOT_RIGHT] = "right", [CONST_SLOT_LEGS] = "legs", [CONST_SLOT_FEET] = "feet", [CONST_SLOT_NECKLACE] = "necklace", [CONST_SLOT_RING] = "ring", [CONST_SLOT_AMMO] = "ammo" }
	for slot, slotName in pairs(slotNames) do
		seen(p:getSlotItem(slot), slotName)
	end
	local bp = p:getSlotItem(CONST_SLOT_BACKPACK)
	if bp then
		for _, item in ipairs(bp:getItems(true)) do
			seen(item, "backpack")
		end
	end
	local tile = Tile(floor)
	for _, item in ipairs(tile and tile:getItems() or {}) do
		seen(item, "floor")
		-- a bag on the floor square: what it holds is "floorbag"
		if item:isContainer() then
			for _, inner in ipairs(item:getItems(true)) do
				seen(inner, "floorbag")
			end
		end
	end
	return where, count
end

--- Takes the test's items off the floor square.
local function clearFloor(floor)
	local tile = Tile(floor)
	for _, item in ipairs(tile and tile:getItems() or {}) do
		if tagOf(item) then
			item:remove()
		end
	end
end

--- Empties the tester's slots (but the backpack) and the backpack, and the floor square.
local function clear(p, floor)
	for slot = CONST_SLOT_FIRST, CONST_SLOT_LAST do
		if slot ~= CONST_SLOT_BACKPACK then
			local item = p:getSlotItem(slot)
			if item then
				item:remove()
			end
		end
	end
	local bp = p:getSlotItem(CONST_SLOT_BACKPACK)
	if bp then
		for _, item in ipairs(bp:getItems(false)) do
			item:remove()
		end
	end
	clearFloor(floor)
end

--- The tester's base capacity (no Lua getter: setCapacity sets the base, getCapacity adds bonuses, gear and the wheel).
local function baseCapacity(p)
	local total = p:getCapacity()
	p:setCapacity(0)
	local extras = p:getCapacity()
	p:setCapacity(total - extras)
	return total - extras
end

local function wear(p, id, slot, tag)
	local item = mark(Game.createItem(id, 1), tag)
	local ret = p:addItemEx(item, false, slot)
	if ret ~= RETURNVALUE_NOERROR then
		error(string.format("could not put the %s on slot %d (%d)", NAMES[id], slot, ret))
	end
	return item
end

local function inBag(p, id, tag)
	local bp = p:getSlotItem(CONST_SLOT_BACKPACK)
	local item = bp:addItem(id, 1)
	if not item then
		error("could not put the " .. NAMES[id] .. " into the backpack")
	end
	return mark(item, tag)
end

local function onFloor(floor, id, tag)
	local item = Game.createItem(id, 1, floor)
	if not item then
		error("could not put the " .. NAMES[id] .. " on the floor")
	end
	return mark(item, tag)
end

--- The client's square for an item: on the floor (its stack position), in a bag on the floor (the client opened it as
--- FLOORBAG_CID) or in the open backpack (its index).
local function from(p, floor, item)
	local tag = tagOf(item)
	local tile = Tile(floor)
	for _, onFloor in ipairs(tile and tile:getItems() or {}) do
		if tagOf(onFloor) == tag then
			return { fromx = floor.x, fromy = floor.y, fromz = floor.z, id = item:getId(), stack = tile:getThingIndex(onFloor) }
		end
		if onFloor:isContainer() then
			for index = 0, onFloor:getSize() - 1 do
				local inner = onFloor:getItem(index)
				if inner and tagOf(inner) == tag then
					return { fromx = 65535, fromy = 64 + FLOORBAG_CID, fromz = index, id = item:getId(), stack = index }
				end
			end
		end
	end
	local bp = p:getSlotItem(CONST_SLOT_BACKPACK)
	for index = 0, bp:getSize() - 1 do
		local it = bp:getItem(index)
		if it and tagOf(it) == tagOf(item) then
			return { fromx = 65535, fromy = 64 + BP_CID, fromz = index, id = item:getId(), stack = index }
		end
	end
	error("the " .. NAMES[item:getId()] .. " is neither on the floor square nor in the backpack")
end

local function toSlot(fields, slot)
	fields.tox, fields.toy, fields.toz, fields.count = 65535, slot, 0, 1
	return fields
end

--- A free square near Thais' temple for the tester, with a free square east of it for the floor items: ground, nothing
--- on it, nobody on it, not a house (a forced teleport into a house is refused: lesson L69), no teleport or stairs.
local function freeSquares(center)
	local function free(pos)
		local tile = Tile(pos)
		if not tile or not tile:getGround() or tile:getItemCount() > 0 or tile:getTopCreature() or tile:getHouse() then
			return false
		end
		return not tile:hasProperty(CONST_PROP_BLOCKSOLID) and not tile:hasProperty(CONST_PROP_BLOCKPATH) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:hasFlag(TILESTATE_TELEPORT)
	end
	for radius = 2, 7 do
		for dy = -radius, radius do
			for dx = -radius, radius do
				local s = Position(center.x + dx, center.y + dy, center.z)
				local f = Position(s.x + 1, s.y, s.z)
				if (math.abs(dx) == radius or math.abs(dy) == radius) and free(s) and free(f) then
					return s, f
				end
			end
		end
	end
	return nil
end

-- ------------------------------------------------------------------------------------------------------------ cases
-- Each case: setup(p, floor) puts the items in place and returns the client's op and fields; expect = where each tag must
-- be afterwards; text = a text the client must have got (nil: no refusal expected).
local CASES = {
	{
		name = "1 floor -> head: a helmet above the level is refused, the worn one stays on",
		setup = function(p, floor)
			wear(p, ID.leatherHelmet, CONST_SLOT_HEAD, "c1-worn")
			local new = onFloor(floor, ID.werewolfHelmet, "c1-new")
			return "move", toSlot(from(p, floor, new), CONST_SLOT_HEAD)
		end,
		expect = { ["c1-worn"] = "head", ["c1-new"] = "floor" },
		text = CANNOT,
	},
	{
		name = "2 backpack -> head: the same from the bag",
		setup = function(p, floor)
			wear(p, ID.leatherHelmet, CONST_SLOT_HEAD, "c2-worn")
			local new = inBag(p, ID.werewolfHelmet, "c2-new")
			return "move", toSlot(from(p, floor, new), CONST_SLOT_HEAD)
		end,
		expect = { ["c2-worn"] = "head", ["c2-new"] = "backpack" },
		text = CANNOT,
	},
	{
		-- (nothing moved here on the old code either: the full bag refused the swap; the case proves the refusal's words)
		name = "3 full backpack -> head: refused as an item the tester may not wear, nothing moves",
		setup = function(p, floor)
			wear(p, ID.leatherHelmet, CONST_SLOT_HEAD, "c3-worn")
			local new = inBag(p, ID.werewolfHelmet, "c3-new")
			local bp = p:getSlotItem(CONST_SLOT_BACKPACK)
			for i = 1, bp:getCapacity() - bp:getSize() do
				mark(bp:addItem(ID.label, 1), "c3-label-" .. i)
			end
			return "move", toSlot(from(p, floor, new), CONST_SLOT_HEAD)
		end,
		expect = { ["c3-worn"] = "head", ["c3-new"] = "backpack" },
		text = CANNOT,
	},
	{
		name = "4 floor -> weapon hand: a two-hander above the level is refused, the sword stays in the hand",
		setup = function(p, floor)
			wear(p, ID.sword, CONST_SLOT_LEFT, "c4-worn")
			local new = onFloor(floor, ID.thaianSword, "c4-new")
			return "move", toSlot(from(p, floor, new), CONST_SLOT_LEFT)
		end,
		expect = { ["c4-worn"] = "left", ["c4-new"] = "floor" },
		text = CANNOT,
	},
	{
		name = "5 backpack -> weapon hand, a shield worn: the two-hander is refused, the shield stays on",
		setup = function(p, floor)
			wear(p, ID.woodenShield, CONST_SLOT_RIGHT, "c5-shield")
			local new = inBag(p, ID.thaianSword, "c5-new")
			return "move", toSlot(from(p, floor, new), CONST_SLOT_LEFT)
		end,
		expect = { ["c5-shield"] = "right", ["c5-new"] = "backpack" },
		text = CANNOT,
	},
	{
		name = "6 backpack -> weapon hand, a sword and a shield worn: the two-hander is refused, both stay",
		setup = function(p, floor)
			wear(p, ID.sword, CONST_SLOT_LEFT, "c6-sword")
			wear(p, ID.woodenShield, CONST_SLOT_RIGHT, "c6-shield")
			local new = inBag(p, ID.thaianSword, "c6-new")
			return "move", toSlot(from(p, floor, new), CONST_SLOT_LEFT)
		end,
		expect = { ["c6-sword"] = "left", ["c6-shield"] = "right", ["c6-new"] = "backpack" },
		text = CANNOT,
	},
	{
		name = "7 backpack -> shield hand beside a two-hander: the shield is refused, the two-hander stays",
		setup = function(p, floor)
			wear(p, ID.broadsword, CONST_SLOT_LEFT, "c7-twohander")
			local new = inBag(p, ID.corruptionShield, "c7-new")
			return "move", toSlot(from(p, floor, new), CONST_SLOT_RIGHT)
		end,
		expect = { ["c7-twohander"] = "left", ["c7-new"] = "backpack" },
		text = CANNOT,
	},
	{
		name = "8 floor -> armor: another vocation's armor is refused, the worn one stays on",
		setup = function(p, floor)
			wear(p, ID.brassArmor, CONST_SLOT_ARMOR, "c8-worn")
			local new = onFloor(floor, ID.paladinArmor, "c8-new")
			return "move", toSlot(from(p, floor, new), CONST_SLOT_ARMOR)
		end,
		expect = { ["c8-worn"] = "armor", ["c8-new"] = "floor" },
		text = CANNOT,
	},
	{
		name = "9 floor -> armor, too heavy even with the worn one off: refused, the worn one stays on",
		setup = function(p, floor)
			wear(p, ID.leatherArmor, CONST_SLOT_ARMOR, "c9-worn")
			local new = onFloor(floor, ID.plateArmor, "c9-new")
			-- 30 oz free (the case starts at the base capacity): 30 + the leather armor's 60 is less than the plate
			-- armor's 120
			p:setCapacity(baseCapacity(p) + 3000 - p:getFreeCapacity())
			if p:getFreeCapacity() ~= 3000 then
				error("the free capacity is " .. p:getFreeCapacity() .. ", not 3000")
			end
			return "move", toSlot(from(p, floor, new), CONST_SLOT_ARMOR)
		end,
		expect = { ["c9-worn"] = "armor", ["c9-new"] = "floor" },
		text = HEAVY,
	},
	{
		name = "10 the equip hotkey: a helmet above the level is refused, the worn one stays on",
		setup = function(p, floor)
			wear(p, ID.leatherHelmet, CONST_SLOT_HEAD, "c10-worn")
			inBag(p, ID.werewolfHelmet, "c10-new")
			return "equip", { id = ID.werewolfHelmet }
		end,
		expect = { ["c10-worn"] = "head", ["c10-new"] = "backpack" },
		text = CANNOT,
	},
	{
		name = "14 a bag with one free place, a sword and a shield worn: a two-hander the tester may wear is refused, nothing moves",
		setup = function(p, floor)
			wear(p, ID.sword, CONST_SLOT_LEFT, "c14-sword")
			wear(p, ID.woodenShield, CONST_SLOT_RIGHT, "c14-shield")
			local new = inBag(p, ID.broadsword, "c14-new")
			local bp = p:getSlotItem(CONST_SLOT_BACKPACK)
			-- one free place: the shield would take it, and the swap would find none for the sword
			for i = 1, bp:getCapacity() - bp:getSize() - 1 do
				mark(bp:addItem(ID.label, 1), "c14-label-" .. i)
			end
			return "move", toSlot(from(p, floor, new), CONST_SLOT_LEFT)
		end,
		expect = { ["c14-sword"] = "left", ["c14-shield"] = "right", ["c14-new"] = "backpack" },
		text = ROOM,
	},
	{
		-- the review of 2026-10-14: the swap's undo from a container (here a bag on the floor) must not stop the worn
		-- item's decay (a container stops it for what leaves it, Container::removeItemByIndex)
		name = "15 a bag on the floor -> weapon hand, too heavy even with the worn one off: the enchanted staff stays on and keeps running out",
		setup = function(p, floor)
			local staff = wear(p, ID.enchantedStaff, CONST_SLOT_LEFT, "c15-worn")
			staff:decay()
			local bag = onFloor(floor, ID.bag, "c15-bag")
			mark(bag:addItem(ID.broadsword, 1), "c15-new")
			-- 10 oz free: 10 + the staff's 38 is less than the broadsword's 52.5
			p:setCapacity(baseCapacity(p) + 1000 - p:getFreeCapacity())
			if p:getFreeCapacity() ~= 1000 then
				error("the free capacity is " .. p:getFreeCapacity() .. ", not 1000")
			end
			return "use", { x = floor.x, y = floor.y, z = floor.z, id = ID.bag, stack = Tile(floor):getThingIndex(bag), index = FLOORBAG_CID }
		end,
		expect = { ["c15-worn"] = "left", ["c15-new"] = "floorbag" },
		next = {
			setup = function(p, floor)
				local new
				for _, item in ipairs(Tile(floor):getItems() or {}) do
					if tagOf(item) == "c15-bag" then
						new = item:getItem(0)
					end
				end
				if not new or tagOf(new) ~= "c15-new" then
					error("the broadsword is not in the bag on the floor")
				end
				return "move", toSlot(from(p, floor, new), CONST_SLOT_LEFT)
			end,
			expect = { ["c15-worn"] = "left", ["c15-new"] = "floorbag" },
			text = HEAVY,
			verify = function(p, floor, memo)
				local staff = p:getSlotItem(CONST_SLOT_LEFT)
				memo.left = staff and staff:getAttribute(ITEM_ATTRIBUTE_DURATION) or 0
				return memo.left > 0, "the enchanted staff has " .. memo.left .. " ms left"
			end,
			next = {
				wait = 2000,
				setup = function()
					return "noop", {}
				end,
				expect = { ["c15-worn"] = "left", ["c15-new"] = "floorbag" },
				verify = function(p, floor, memo)
					local staff = p:getSlotItem(CONST_SLOT_LEFT)
					local left = staff and staff:getAttribute(ITEM_ATTRIBUTE_DURATION) or 0
					return left > 0 and left <= memo.left - 1500, string.format("the enchanted staff keeps running out (%d ms left, %d before)", left, memo.left)
				end,
			},
		},
	},
	{
		-- the review of 2026-10-14: the hotkey took the sword off, then the bow did not fit beside the shield
		name = "16 the equip hotkey, a bow with a sword and a shield worn: refused, the sword and the shield stay",
		setup = function(p, floor)
			wear(p, ID.sword, CONST_SLOT_LEFT, "c16-sword")
			wear(p, ID.woodenShield, CONST_SLOT_RIGHT, "c16-shield")
			inBag(p, ID.bow, "c16-new")
			return "equip", { id = ID.bow }
		end,
		expect = { ["c16-sword"] = "left", ["c16-shield"] = "right", ["c16-new"] = "backpack" },
		text = HANDS,
	},
	{
		-- the review of 2026-10-14: a hotkey for an item no hand takes (a modified client can send one)
		name = "17 the equip hotkey for a potion, a sword worn: refused, the sword stays",
		setup = function(p, floor)
			wear(p, ID.sword, CONST_SLOT_LEFT, "c17-sword")
			inBag(p, ID.potion, "c17-new")
			return "equip", { id = ID.potion }
		end,
		expect = { ["c17-sword"] = "left", ["c17-new"] = "backpack" },
		text = CANNOT,
	},
	-- the swaps that work and must keep working
	{
		name = "11 floor -> head, then backpack -> head: the new helmet is worn, the old one goes where the new one was",
		setup = function(p, floor)
			wear(p, ID.leatherHelmet, CONST_SLOT_HEAD, "c11-first")
			local new = onFloor(floor, ID.steelHelmet, "c11-second")
			return "move", toSlot(from(p, floor, new), CONST_SLOT_HEAD)
		end,
		expect = { ["c11-first"] = "floor", ["c11-second"] = "head" },
		next = {
			setup = function(p, floor)
				local new = inBag(p, ID.chainHelmet, "c11-third")
				return "move", toSlot(from(p, floor, new), CONST_SLOT_HEAD)
			end,
			expect = { ["c11-first"] = "floor", ["c11-second"] = "backpack", ["c11-third"] = "head" },
		},
	},
	{
		name = "12 backpack -> weapon hand with a shield worn: the two-hander is worn, the shield goes into the bag",
		setup = function(p, floor)
			wear(p, ID.woodenShield, CONST_SLOT_RIGHT, "c12-shield")
			local new = inBag(p, ID.broadsword, "c12-new")
			return "move", toSlot(from(p, floor, new), CONST_SLOT_LEFT)
		end,
		expect = { ["c12-shield"] = "backpack", ["c12-new"] = "left" },
		next = {
			-- and a shield beside the two-hander: the two-hander goes into the bag
			setup = function(p, floor)
				local shield = inBag(p, ID.woodenShield, "c12-shield2")
				return "move", toSlot(from(p, floor, shield), CONST_SLOT_RIGHT)
			end,
			expect = { ["c12-shield"] = "backpack", ["c12-new"] = "backpack", ["c12-shield2"] = "right" },
		},
	},
	{
		name = "13 the equip hotkey with a helmet the tester may wear: worn, the old one into the bag",
		setup = function(p, floor)
			wear(p, ID.leatherHelmet, CONST_SLOT_HEAD, "c13-worn")
			inBag(p, ID.steelHelmet, "c13-new")
			return "equip", { id = ID.steelHelmet }
		end,
		expect = { ["c13-worn"] = "backpack", ["c13-new"] = "head" },
	},
}

return function(t)
	local p = tester()
	if not t.check(p ~= nil, NAME .. " is online (eq_moves.ps1 logs it in)") then
		return t.done()
	end
	for id, name in pairs(NAMES) do
		if ItemType(id):getName() ~= name then
			t.check(false, string.format("item %d is the %s (it is %q)", id, name, ItemType(id):getName()))
			return t.done()
		end
	end
	if not t.check(p:getGroup():getId() == 1 and p:getLevel() == 25, "the tester is a normal level-25 player (GOD would wear anything)") then
		return t.done()
	end
	if not t.check(not ItemType(ID.label):isStackable(), "a label is not stackable (19 of them fill the backpack)") then
		return t.done()
	end

	local thais = Town("Thais")
	local temple = thais and thais:getTemplePosition() or Position(32369, 32241, 7)
	local square, floor = freeSquares(temple)
	if not t.check(square ~= nil, "a free square and a free floor square east of it near Thais' temple") then
		return t.done()
	end
	local base0 = baseCapacity(p)
	local startPos = p:getPosition()
	if not t.check(p:teleportTo(square) and p:getPosition() == square, string.format("the tester stands at %d,%d,%d (the floor items east of it)", square.x, square.y, square.z)) then
		return t.done()
	end

	-- a backpack the client opens once (a use on an open container would close it again)
	clear(p, floor)
	if not p:getSlotItem(CONST_SLOT_BACKPACK) then
		local bp = mark(Game.createItem(ID.backpack, 1), "eq-backpack")
		if not t.check(p:addItemEx(bp, false, CONST_SLOT_BACKPACK) == RETURNVALUE_NOERROR, "the tester wears a backpack") then
			return t.done()
		end
	end

	local finished = false
	local function finish(t, why)
		if finished then
			return
		end
		finished = true
		local q = tester()
		if q then
			clear(q, floor)
			q:setCapacity(base0)
			if q:getPosition() ~= startPos then
				q:teleportTo(startPos)
			end
		else
			clearFloor(floor)
		end
		if why then
			t.check(false, why)
		end
		t.check(not q or baseCapacity(q) == base0, "the tester's capacity put back")
		local tile = Tile(floor)
		local left = 0
		for _, item in ipairs(tile and tile:getItems() or {}) do
			left = left + (tagOf(item) and 1 or 0)
		end
		t.check(left == 0, "no test item left on the floor square")
		send("quit", {})
		t.after(1500, function(t)
			t.done()
		end)
	end
	-- the fallback: whatever happens, the floor is cleared within the run's 150 s
	t.after(130000, function(t)
		finish(t, "the test did not end within 130 s")
	end)

	local steps = {}
	steps[#steps + 1] = { op = "use", fields = function(p)
		local bp = p:getSlotItem(CONST_SLOT_BACKPACK)
		return { x = 65535, y = CONST_SLOT_BACKPACK, z = 0, id = bp:getId(), stack = 0, index = BP_CID }
	end }
	-- every case's parts in order: the case itself, then its `next`, that one's `next` ...; a part may wait first
	-- (`wait` ms) and check more (`verify(p, floor, memo)`, memo shared by the case's parts)
	for _, case in ipairs(CASES) do
		local part, number = case, 1
		case.memo = {}
		while part do
			steps[#steps + 1] = { case = case, part = part, number = number }
			part, number = part.next, number + 1
		end
	end

	local i = 0
	local function nextStep(t)
		if finished then
			return
		end
		i = i + 1
		local step = steps[i]
		if not step then
			return finish(t)
		end
		local q = tester()
		if not q then
			return finish(t, "the tester logged out during the test")
		end
		local part = step.part
		if part and part.wait and not step.waited then
			step.waited = true
			i = i - 1
			return t.after(part.wait, nextStep)
		end
		local op, fields
		if step.op then
			op, fields = step.op, step.fields(q)
		else
			if step.number == 1 then
				q:setCapacity(base0)
				clear(q, floor)
			end
			local ok, a, b = pcall(part.setup, q, floor)
			if not ok then
				return finish(t, "case " .. step.case.name .. ": setup failed: " .. tostring(a))
			end
			op, fields = a, b
		end
		local okSend, n = pcall(send, op, fields)
		if not okSend then
			return finish(t, "the request could not be sent: " .. tostring(n))
		end
		local tries = 0
		local function poll(t)
			if finished then
				return
			end
			local got, texts = readAck()
			if got ~= n then
				tries = tries + 1
				if tries > 60 then
					return finish(t, "the client never answered request " .. n .. " (" .. op .. ")")
				end
				return t.after(250, poll)
			end
			if part then
				local r = tester()
				if not r then
					return finish(t, "the tester logged out during the test")
				end
				local where, count = places(r, floor)
				local wrong = {}
				for tag, place in pairs(part.expect) do
					if where[tag] ~= place or count[tag] ~= 1 then
						wrong[#wrong + 1] = string.format("%s is %s (%d), not %s", tag, tostring(where[tag]), count[tag] or 0, place)
					end
				end
				table.sort(wrong)
				local label = step.case.name .. (step.number > 1 and (" (part " .. step.number .. ")") or "")
				t.check(#wrong == 0, label .. (#wrong > 0 and (": " .. table.concat(wrong, "; ")) or ""))
				if part.text then
					t.check(table.contains(texts, part.text), label .. ": the client got \"" .. part.text .. "\" (got: " .. table.concat(texts, " | ") .. ")")
				else
					t.check(not table.contains(texts, CANNOT) and not table.contains(texts, HANDS), label .. ": no refusal (got: " .. table.concat(texts, " | ") .. ")")
				end
				if part.verify then
					local ok, verdict, detail = pcall(part.verify, r, floor, step.case.memo)
					t.check(ok and verdict, label .. ": " .. tostring(ok and detail or verdict))
				end
			end
			t.after(300, nextStep)
		end
		t.after(250, poll)
	end
	nextStep(t)
end
