local othersEctoplasm = Action()

function othersEctoplasm.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	-- LunarisOT (P0-D): a use with no item as target (a creature, nothing) indexed a nil target: a Lua error
	if not target or not target.isItem or not target:isItem() then
		return false
	end
	if target.actionid == 4206 then
		if player:getStorageValue(Storage.Quest.U8_1.TibiaTales.IntoTheBonePit) ~= 1 then
			return false
		end

		player:setStorageValue(Storage.Quest.U8_1.TibiaTales.IntoTheBonePit, 2)
		item:transform(131)
		target:remove()
		toPosition:sendMagicEffect(CONST_ME_POFF)
	elseif target.itemid == 4094 then
		-- LunarisOT (P0-D): the mission's own storage decides; lib/quests/the_explorer_society.lua keeps the questline
		if player:getStorageValue(Storage.Quest.U7_6.ExplorerSociety.TheEctoplasm) == 45 then
			ExplorerSociety.advance(player, "TheEctoplasm", 46)
			toPosition:sendMagicEffect(CONST_ME_MAGIC_BLUE)
			item:transform(4853)
			target:remove()
		end
	end
	return true
end

othersEctoplasm:id(4852)
othersEctoplasm:register()
