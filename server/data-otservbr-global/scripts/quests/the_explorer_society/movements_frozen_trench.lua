-- LunarisOT (P0-D): The Frozen Trench (Lurik's mission; TibiaWiki "The Explorer Society Quest/Spoiler" and "Frozen
-- Trench"). The Tyrsung ship's planks were the only way down and had no script: the two dive squares (map item 470,
-- like Calassa's) take a diver wearing a helmet of the deep to the trench's first floor once The Undersea Kingdom is done
-- ("Before going to the Frozen Trench, you need to complete the Undersea Kingdom part"); the way back is the map's own
-- teleport (uid 14434). Standing in front of the frozen human (map uid 15032) on Lurik's mission tells the diver to
-- report back (lib/quests/the_explorer_society.lua).
local DIVE_SQUARES = { Position(32365, 31372, 6), Position(32366, 31372, 6) }
local LANDING = Position(32366, 31372, 11)
local HELMETS = { 5460, 11585, 13995, 14258 } -- helmet of the deep, depth galea (both ids each: TibiaWiki)

local dive = MoveEvent()

function dive.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end
	if player:getStorageValue(Storage.Quest.U7_6.ExplorerSociety.CalassaQuest) < 3 then
		player:teleportTo(fromPosition, true)
		fromPosition:sendMagicEffect(CONST_ME_POFF)
		return true
	end
	local head = player:getSlotItem(CONST_SLOT_HEAD)
	if not head or not table.contains(HELMETS, head.itemid) then
		player:teleportTo(fromPosition, true)
		fromPosition:sendMagicEffect(CONST_ME_POFF)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You must wear an underwater exploration helmet in order to dive.")
		return true
	end
	position:sendMagicEffect(CONST_ME_WATERSPLASH)
	player:teleportTo(LANDING)
	LANDING:sendMagicEffect(CONST_ME_WATERSPLASH)
	return true
end

dive:type("stepin")
for _, square in ipairs(DIVE_SQUARES) do
	dive:position(square)
end
dive:register()

local frozenHuman = MoveEvent()

function frozenHuman.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if player then
		ExplorerSociety.frozenHumanFound(player)
	end
	return true
end

frozenHuman:type("stepin")
frozenHuman:uid(15032)
frozenHuman:register()
