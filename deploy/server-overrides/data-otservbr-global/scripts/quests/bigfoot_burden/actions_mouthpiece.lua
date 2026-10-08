local bigfootPiece = Action()
function bigfootPiece.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if player:getStorageValue(Storage.Quest.U9_60.BigfootsBurden.Mouthpiece) < os.time() then -- (was ~= os.time(), which is always true: a mouthpiece on every click)
		player:addItem(20057, 1)
		-- LunarisOT (P0-G): the Roshamuul camp's box gives one every 24 hours (TibiaWiki "Mouthpiece for a Horn"; it was
		-- the boss cooldown, BOSS_DEFAULT_TIME_TO_FIGHT_AGAIN)
		player:setStorageValue(Storage.Quest.U9_60.BigfootsBurden.Mouthpiece, os.time() + 24 * 60 * 60)
	else
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "It is empty.")
	end
	return true
end

bigfootPiece:uid(9307)
bigfootPiece:register()
