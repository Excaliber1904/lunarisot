-- Q1-026: the mouthpiece chest gives one mouthpiece, then is empty until the cooldown ends.
return function(t)
	local action = t.capture("data-otservbr-global/scripts/quests/bigfoot_burden/actions_mouthpiece.lua")[1]
	local key = Storage.Quest.U9_60.BigfootsBurden.Mouthpiece
	local saved = t.player:getStorageValue(key)
	local before = t.player:getItemCount(20057)
	t.player:setStorageValue(key, -1)
	local chest = { uid = 9307, itemid = 0 }
	action.onUse(t.player, chest, t.player:getPosition(), nil, t.player:getPosition(), false)
	action.onUse(t.player, chest, t.player:getPosition(), nil, t.player:getPosition(), false)
	action.onUse(t.player, chest, t.player:getPosition(), nil, t.player:getPosition(), false)
	t.check(t.player:getItemCount(20057) == before + 1, "three clicks: one mouthpiece (" .. (t.player:getItemCount(20057) - before) .. ")")
	t.player:removeItem(20057, t.player:getItemCount(20057) - before)
	t.player:setStorageValue(key, saved)
	t.done()
end
