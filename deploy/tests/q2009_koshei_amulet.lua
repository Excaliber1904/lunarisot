-- Q2-009: Koshei the Deathless, the amulet (finished by the sweaty cyclops, recorded in the KV store) used on Koshei's
-- remains opens the reward door.
local DOOR = Storage.Quest.U8_1.KosheiTheDeathless.RewardDoor

return function(t)
	local action = t.capture("data-otservbr-global/scripts/quests/koshei_the_deathless_quest/action_boss.lua")[1]
	local savedDoor, savedDone = t.player:getStorageValue(DOOR), t.player:kv():get("koshei-amulet-done")
	local amulets = t.player:getItemCount(7532)
	local amulet = t.player:addItem(7532, 1)
	local remains = { itemid = 7538 }
	local here = t.player:getPosition()

	t.player:kv():remove("koshei-amulet-done")
	t.player:setStorageValue(DOOR, -1)
	action.onUse(t.player, amulet, here, remains, here, false)
	t.check(t.player:getStorageValue(DOOR) ~= 1, "without the finished amulet the door stays shut")

	t.player:kv():set("koshei-amulet-done", true)
	local ok, err = pcall(action.onUse, t.player, amulet, here, remains, here, false)
	t.check(ok, "no Lua error " .. (ok and "" or tostring(err)))
	t.check(t.player:getStorageValue(DOOR) == 1 and t.player:getItemCount(7532) == amulets, "with the finished amulet: reward door open, amulet returned")

	t.player:setStorageValue(DOOR, savedDoor)
	if savedDone then
		t.player:kv():set("koshei-amulet-done", savedDone)
	else
		t.player:kv():remove("koshei-amulet-done")
	end
	t.player:removeItem(7532, t.player:getItemCount(7532) - amulets)
	t.done()
end
