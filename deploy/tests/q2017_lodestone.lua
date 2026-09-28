-- Q2-017: Spike Tasks, the lodestone charges monoliths only during Gnombold's charge task (it worked without it, and
-- the report gave fame points and experience every time).
local S = Storage.Quest.U10_20.SpikeTaskQuest.Spike_Middle_Charge_Main

return function(t)
	local action = t.capture("data-otservbr-global/scripts/quests/spike_tasks/actions_lode_stone.lua")[1]
	local home = t.player:getPosition()
	local spot = Position(home.x + 1, home.y, home.z)
	local saved = t.player:getStorageValue(S)
	local counts = { [19207] = t.player:getItemCount(19207), [19216] = t.player:getItemCount(19216) }
	local stone = t.player:addItem(19207, 1)
	local monolith = Game.createItem(19217, 1, spot)

	t.player:setStorageValue(S, -1)
	local result = action.onUse(t.player, stone, stone:getPosition(), monolith, spot, false)
	t.check(result == false and t.player:getStorageValue(S) == -1 and t.player:getItemCount(19207) == counts[19207] + 1, "without the task the lodestone does nothing")

	t.player:setStorageValue(S, 0)
	action.onUse(t.player, stone, stone:getPosition(), monolith, spot, false)
	t.check(t.player:getStorageValue(S) == 1 and t.player:getItemCount(19216) == counts[19216] + 1, "with the task it charges (progress 1)")

	for id, count in pairs(counts) do
		t.player:removeItem(id, t.player:getItemCount(id) - count)
	end
	for _, id in ipairs({ 19217, 19379 }) do
		local left = Tile(spot):getItemById(id)
		if left then
			left:remove()
		end
	end
	t.player:setStorageValue(S, saved)
	t.after(1500, function(t)
		t.player:teleportTo(home) -- the lodestone may have moved the player
		t.done()
	end)
end
