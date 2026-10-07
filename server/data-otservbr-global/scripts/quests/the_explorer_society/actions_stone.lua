-- LunarisOT (P0-D): the spectral stone on the two bases' portal squares, first at the base that gave the mission
-- (SpectralStone: 1 = Angus, Port Hope; 2 = Mortimer, Northport), then at the other one. Mission storage only (the
-- questline is kept by lib/quests/the_explorer_society.lua).
local PORT_HOPE, NORTHPORT = 25018, 25019

local explorerSocietyStone = Action()
function explorerSocietyStone.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not target or not target:isItem() then
		return true
	end
	local ES = Storage.Quest.U7_6.ExplorerSociety
	local step = player:getStorageValue(ES.TheSpectralStone)
	local base = player:getStorageValue(ES.SpectralStone)
	local first, second = PORT_HOPE, NORTHPORT
	if base == 2 then
		first, second = NORTHPORT, PORT_HOPE
	end
	if step == 53 and target.uid == first then
		ExplorerSociety.advance(player, "TheSpectralStone", 54)
		toPosition:sendMagicEffect(CONST_ME_MAGIC_BLUE)
	elseif step == 54 and target.uid == second then
		ExplorerSociety.advance(player, "TheSpectralStone", 55)
		item:remove(1)
		toPosition:sendMagicEffect(CONST_ME_MAGIC_BLUE)
	end
	return true
end

explorerSocietyStone:id(4840)
explorerSocietyStone:register()
