-- LunarisOT (P0-D): the botanist's container on the plant the mission asks for. The mission's own storage decides (the
-- novice missions come in any order: lib/quests/the_explorer_society.lua); the questline is no longer checked or set here.
local PLANTS = {
	[3874] = { sample = 4868, from = 18, to = 19 }, -- jungle bells
	[3885] = { sample = 4870, from = 21, to = 22 }, -- witches cauldron (TibiaWiki: 4870; 4869 is the rose sample)
	[3878] = { sample = 4869, from = 24, to = 25 }, -- giant jungle rose
}

local explorerSocietyBotanist = Action()

function explorerSocietyBotanist.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not target or not target:isItem() then
		return true
	end
	local plant = PLANTS[target.itemid]
	if plant and player:getStorageValue(Storage.Quest.U7_6.ExplorerSociety.ThePlantCollection) == plant.from then
		ExplorerSociety.advance(player, "ThePlantCollection", plant.to)
		toPosition:sendMagicEffect(CONST_ME_MAGIC_BLUE)
		item:transform(plant.sample)
	elseif target.itemid == 5658 and target.uid == 3152 and player:getStorageValue(Storage.Quest.U7_8.DruidOutfits.GriffinclawFlower) ~= 1 then --Mission-independent function that uses the same item
		toPosition:sendMagicEffect(CONST_ME_MAGIC_RED)
		item:transform(5937)
		target:transform(5687)
		player:setStorageValue(Storage.Quest.U7_8.DruidOutfits.GriffinclawFlower, 1)
		player:say("You successfully took a sample of the rare griffinclaw flower.", TALKTYPE_MONSTER_SAY)
	end

	return true
end

explorerSocietyBotanist:id(4867)
explorerSocietyBotanist:register()
