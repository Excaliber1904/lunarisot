local mirror = Action()

-- the scrying crystal ball comes back a minute after it was blinded, for the next player
local function revertItem(position, itemId)
	local tile = Tile(position)
	if tile and not tile:getItemById(itemId) then
		local item = Game.createItem(itemId, 1, position)
		if item then
			item:setActionId(4001)
		end
	end
end

function mirror.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if player:getStorageValue(Storage.Quest.U8_1.ToBlindTheEnemy.Questline) == 1 then
		if target and target.isItem and target:isItem() and target:getActionId() == 4001 and target.itemid == 132 then
			local itemToRemove = Tile(toPosition):getItemById(132)
			if itemToRemove then
				itemToRemove:remove()
				toPosition:sendMagicEffect(CONST_ME_MAGIC_POWDER)
				player:setStorageValue(Storage.Quest.U8_1.ToBlindTheEnemy.Questline, 2)
				player:say("KABOOM !!", TALKTYPE_MONSTER_SAY, false, player, toPosition)
				addEvent(revertItem, 60 * 1000, toPosition, 132)
				item:remove(1)
			end

			return true
		end
	end

	return false
end

mirror:id(3463)
mirror:register()
