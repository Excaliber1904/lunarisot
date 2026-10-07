-- LunarisOT (P0-D): the tracing paper on the atypical structure beneath Banuta. The mission's own storage decides (the
-- relic hunter's missions come in any order); the questline is no longer checked or set here.
local explorerSocietyPaper = Action()
function explorerSocietyPaper.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if target and target:isItem() and target.itemid == 2199 and target.uid == 3010 and player:getStorageValue(Storage.Quest.U7_6.ExplorerSociety.TheRuneWritings) == 42 then
		ExplorerSociety.advance(player, "TheRuneWritings", 43)
		item:transform(4843)
		toPosition:sendMagicEffect(CONST_ME_MAGIC_BLUE)
	end
	return true
end

explorerSocietyPaper:id(4842)
explorerSocietyPaper:register()
