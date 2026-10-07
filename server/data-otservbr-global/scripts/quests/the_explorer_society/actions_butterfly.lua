-- LunarisOT (P0-D): the butterfly kit on a fresh corpse of the butterfly the mission asks for. The mission's own
-- storage decides (the novice missions come in any order: lib/quests/the_explorer_society.lua); the questline is
-- no longer checked or set here. The filled kits as TibiaWiki: purple 4865, blue 4866, red 4864 (they were shifted).
local CORPSES = {
	[4992] = { kit = 4865, from = 9, to = 10 }, -- purple
	[4993] = { kit = 4866, from = 12, to = 13 }, -- blue
	[4991] = { kit = 4864, from = 15, to = 16 }, -- red
}

local explorerSocietyButterfly = Action()
function explorerSocietyButterfly.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local corpse = target and target:isItem() and CORPSES[target.itemid]
	if corpse and player:getStorageValue(Storage.Quest.U7_6.ExplorerSociety.TheButterflyHunt) == corpse.from then
		ExplorerSociety.advance(player, "TheButterflyHunt", corpse.to)
		toPosition:sendMagicEffect(CONST_ME_MAGIC_BLUE)
		item:transform(corpse.kit)
		target:remove()
	end
	return true
end

explorerSocietyButterfly:id(4863)
explorerSocietyButterfly:register()
