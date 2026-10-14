-- LunarisOT (playtest chat C, 2026-10-14; deploy/playtest-fixes/C-ITEMS-GM-RESPAWN.md part C2): Canary's /i with the
-- stackable branch rewritten. The owner's "/i strong mana potion, 500" made nothing: with a full main backpack the new
-- backpack Canary's script made was never placed (Player::queryDestination skips a full main backpack without looking
-- into its bags, and addItemEx's answer went unchecked), every add into it failed, and the green effect played anyway.
-- Now a stackable count goes in whole stacks into the free places of the GM's bags (the main backpack, then the bags
-- inside it, breadth first; a new backpack when the stacks left outnumber the free places), the rest onto the GM's
-- square, and the GM is told how many were made and where; the effect plays only when something was made. A count
-- written without the comma ("/i strong mana potion 500") is taken too: no item name ends in a space and a number.
-- The stacks keep out of quivers and the gold pouch, a GM without a backpack gets one (as before), a new backpack that
-- got nothing goes away again, and on a square that passes items on (a trash holder, a teleport, a mailbox) nothing is
-- made. Non-stackables, charges, fluids and tiers work as in Canary's script.
local createItem = TalkAction("/i")

local BACKPACK = 2854
local MAX_STACKS = 500 -- one command makes at most 500 stacks
-- Game.createItem on a square has no item limit (FLAG_NOLIMIT), and past 65,535 items the engine drops one silently:
-- stacks go onto the GM's square only while it holds fewer than a player's drop limit (Tile::queryAdd)
local SQUARE_LIMIT = 1000

--- Whether `container` takes items of `itemType` at all: a quiver only ammunition, the gold pouch only money (the
--- pouch's rule is in the move code, not in Container::queryAdd, so /i keeps out of it).
local function takes(container, itemType)
	if ItemType(container:getId()):isQuiver() then
		return itemType:getWeaponType() == WEAPON_AMMO
	end
	return container:getId() ~= ITEM_GOLD_POUCH
end

--- The GM's containers that take `itemType` and have a free place: the main backpack first, then the bags inside it,
--- breadth first.
local function containersWithRoom(player, itemType)
	local found, queue = {}, {}
	local backpack = player:getSlotItem(CONST_SLOT_BACKPACK)
	if backpack and backpack:isContainer() then
		queue[1] = backpack
	end
	local i = 1
	while queue[i] do
		local container = queue[i]
		i = i + 1
		if container:getSize() < container:getCapacity() and takes(container, itemType) then
			found[#found + 1] = container
		end
		for _, inner in ipairs(container:getItems(false)) do
			if inner:isContainer() then
				queue[#queue + 1] = inner
			end
		end
	end
	return found
end

local function freePlaces(containers)
	local free = 0
	for _, container in ipairs(containers) do
		free = free + math.max(0, container:getCapacity() - container:getSize())
	end
	return free
end

--- Puts one new item into the first of `containers` that takes it, dropping the full ones from the list; returns the
--- item when it was placed. (An item no container took stays a temporary item, which the script environment frees
--- after the command.)
local function placeInBags(containers, id, count)
	local item = Game.createItem(id, count)
	if not item then
		return nil
	end
	local i = 1
	while containers[i] do
		local container = containers[i]
		if container:getSize() >= container:getCapacity() then
			table.remove(containers, i)
		elseif container:addItemEx(item, INDEX_WHEREEVER, FLAG_IGNOREAUTOSTACK) == RETURNVALUE_NOERROR then
			return item
		else
			i = i + 1
		end
	end
	return nil
end

--- Makes `count` of a stackable item: whole stacks into the GM's bags, the rest onto the GM's square.
--- Returns the number in the bags, the number at the feet, the new backpacks kept and the number not made.
local function makeStackable(player, itemType, count)
	local id, stackSize = itemType:getId(), math.max(1, itemType:getStackSize())
	local inBags, atFeet = 0, 0
	local newBackpacks = {}
	-- no backpack worn: a new one goes on (as Canary's script did)
	if not player:getSlotItem(CONST_SLOT_BACKPACK) then
		local backpack = Game.createItem(BACKPACK, 1)
		if backpack and player:addItemEx(backpack, false, CONST_SLOT_BACKPACK) == RETURNVALUE_NOERROR then
			newBackpacks[#newBackpacks + 1] = backpack
		end
	end
	local containers = containersWithRoom(player, itemType)
	local position = player:getPosition()
	local tile = Tile(position)
	while count > 0 do
		local n = math.min(count, stackSize)
		-- more stacks than free places: one place becomes a new backpack (20 more)
		if #containers > 0 and math.ceil(count / stackSize) > freePlaces(containers) then
			local backpack = placeInBags(containers, BACKPACK, 1)
			if backpack then
				newBackpacks[#newBackpacks + 1] = backpack
				containers[#containers + 1] = backpack
			end
		end
		if #containers > 0 and placeInBags(containers, id, n) then
			inBags = inBags + n
		else
			-- no bag took the stack (the GM's capacity, or bags that refuse it): the rest goes onto the square
			containers = {}
			if tile and tile:getItemCount() < SQUARE_LIMIT and Game.createItem(id, n, position) then
				atFeet = atFeet + n
			else
				break
			end
		end
		count = count - n
	end
	-- a new backpack that got no stack goes away again (the newest first: a later one can sit inside an earlier one)
	local kept = 0
	for i = #newBackpacks, 1, -1 do
		local backpack = newBackpacks[i]
		if backpack:getSize() == 0 then
			backpack:remove()
		else
			kept = kept + 1
		end
	end
	return inBags, atFeet, kept, count
end

--- Where the items of player:addItem ended up: carried by the GM, or not (on the GM's square).
local function countPlaces(player, result)
	local items = type(result) == "table" and result or { result }
	local carried, elsewhere = 0, 0
	for _, item in ipairs(items) do
		if item:getTopParent() == player then
			carried = carried + 1
		else
			elsewhere = elsewhere + 1
		end
	end
	return carried, elsewhere
end

local function plural(itemType, count)
	local name = itemType:getName()
	if count == 1 then
		return name
	end
	local pluralName = itemType:getPluralName()
	if pluralName ~= "" and pluralName ~= name then
		return pluralName
	end
	return name .. "s"
end

function createItem.onSay(player, words, param)
	-- create log
	logCommand(player, words, param)

	local split = param:split(",")
	local name = (split[1] or ""):trim()
	local countText = split[2]

	local itemType = ItemType(name)
	if itemType:getId() == 0 then
		itemType = ItemType(tonumber(name) or 0)
	end
	if itemType:getId() == 0 and not countText then
		-- "name count" (or "id count") without the comma
		local base, number = name:match("^(.-)%s+(%d+)$")
		if base then
			local baseType = ItemType(base)
			if baseType:getId() == 0 then
				baseType = ItemType(tonumber(base) or 0)
			end
			if baseType:getId() ~= 0 then
				itemType, countText = baseType, number
			end
		end
	end
	if itemType:getId() == 0 then
		player:sendCancelMessage("There is no item with that id or name.")
		return true
	end

	if itemType:getId() < 100 then
		return true
	end

	local charges = itemType:getCharges()
	local count = tonumber(countText or 1)
	if count ~= count then
		-- "nan": a number that compares false with everything
		player:sendCancelMessage("The count must be a number.")
		return true
	end
	-- a square that passes items on (a trash holder, a teleport, a mailbox) would take what lands at the GM's feet
	local tile = Tile(player:getPosition())
	if not tile or tile:hasFlag(TILESTATE_TRASHHOLDER) or tile:hasFlag(TILESTATE_TELEPORT) or tile:hasFlag(TILESTATE_MAILBOX) then
		player:sendCancelMessage("Step off this square first: it takes away what lands on it.")
		return true
	end

	if itemType:isStackable() then
		-- (a count that is no number makes one, as Canary's script did)
		count = math.floor(count or 1)
		local stackSize = math.max(1, itemType:getStackSize())
		if count < 1 then
			player:sendCancelMessage("The count must be at least 1.")
			return true
		end
		if count > MAX_STACKS * stackSize then
			player:sendCancelMessage(string.format("At most %d at once.", MAX_STACKS * stackSize))
			return true
		end
		local inBags, atFeet, backpacks, notMade = makeStackable(player, itemType, count)
		local made = inBags + atFeet
		if made == 0 then
			player:sendCancelMessage("Nothing was made: there is no room in your bags or on your square.")
			return true
		end
		local where = {}
		if inBags > 0 then
			where[#where + 1] = inBags .. " in your bags" .. (backpacks > 0 and string.format(" (%d new backpack%s)", backpacks, backpacks == 1 and "" or "s") or "")
		end
		if atFeet > 0 then
			where[#where + 1] = atFeet .. " at your feet"
		end
		local text = string.format("Made %d %s: %s.", made, plural(itemType, made), table.concat(where, ", "))
		if notMade > 0 then
			text = text .. string.format(" %d not made: there is no more room.", notMade)
		end
		player:sendTextMessage(MESSAGE_LOOK, text)
		player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
		return true
	end

	if count then
		if not itemType:isFluidContainer() then
			local min = 100
			if charges > 0 then
				min = charges
			end
			count = math.min(min, math.max(1, count))
		else
			count = math.max(0, count)
		end
	else
		if not itemType:isFluidContainer() then
			if charges <= 0 then
				count = 1
			end
		else
			count = 0
		end
	end

	local result
	local tier = tonumber(split[3])
	if count == nil then
		-- a charged item without a count: items.xml's charges
		result = player:addItem(itemType:getId(), 0)
	elseif not tier then
		result = player:addItem(itemType:getId(), count)
	else
		if tier <= 0 or tier > 10 then
			player:sendCancelMessage("Invalid tier count.")
			return true
		else
			result = player:addItem(itemType:getId(), count, true, 0, CONST_SLOT_WHEREEVER, tier)
		end
	end

	if result then
		if type(result) == "table" then
			for _, item in ipairs(result) do
				item:decay()
			end
		else
			result:decay()
		end
		local carried, elsewhere = countPlaces(player, result)
		local where = {}
		if carried > 0 then
			where[#where + 1] = carried .. " with you"
		end
		if elsewhere > 0 then
			where[#where + 1] = elsewhere .. " at your feet"
		end
		player:sendTextMessage(MESSAGE_LOOK, string.format("Made %d %s: %s.", carried + elsewhere, plural(itemType, carried + elsewhere), table.concat(where, ", ")))
		player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
	else
		player:sendCancelMessage("Nothing was made.")
	end
	return true
end

createItem:separator(" ")
createItem:groupType("god")
createItem:register()
