-- LunarisOT (P0-D): the ice pick on the sharp icicles beneath Folda gives the icicle that melts in 10 minutes. The
-- mission's own storage decides (the novice missions come in any order); the questline is no longer checked or set here.
local explorerSocietyIcicle = Action()
function explorerSocietyIcicle.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if target and target:isItem() and target.itemid == 4994 and player:getStorageValue(Storage.Quest.U7_6.ExplorerSociety.TheIceDelivery) == 6 then
		ExplorerSociety.advance(player, "TheIceDelivery", 7)
		-- the icicle melts in 10 minutes (TibiaWiki); an item added by a script does not start its decay on its own
		local icicle = player:addItem(4837, 1)
		if icicle then
			icicle:decay()
		end
		toPosition:sendMagicEffect(CONST_ME_MAGIC_BLUE)
	end
	return true
end

explorerSocietyIcicle:id(4872)
explorerSocietyIcicle:register()
