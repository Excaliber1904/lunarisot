-- Q1-012: Dangerous Depths kill counters count each player's own kills from the first one, and a worm dying without a
-- player as top damage dealer no longer raises a Lua error.
local D = Storage.Quest.U11_50.DangerousDepths.Dwarves

return function(t)
	local handlers = t.capture("data-otservbr-global/scripts/quests/dangerous_depth/creaturescripts_lost_exile_task.lua")
	local exile, worm = handlers[1], handlers[2]
	local saved = { t.player:getStorageValue(D.Subterranean), t.player:getStorageValue(D.Organisms), t.player:getStorageValue(D.Home), t.player:getStorageValue(D.LostExiles) }
	local fake = { getPosition = function() return Position(33800, 32300, 14) end, getName = function() return "Deepworm" end }

	t.player:setStorageValue(D.Subterranean, 1)
	t.player:setStorageValue(D.Organisms, -1)
	worm.onDeath(fake, nil, t.player, t.player)
	t.check(t.player:getStorageValue(D.Organisms) == 1, "first worm kill counts (1)")
	worm.onDeath(fake, nil, t.player, t.player)
	t.check(t.player:getStorageValue(D.Organisms) == 2, "second worm kill (2)")
	local ok, err = pcall(worm.onDeath, fake, nil, nil, nil)
	t.check(ok, "a worm without a player top damage dealer: no Lua error " .. (ok and "" or tostring(err)))

	t.player:setStorageValue(D.Home, 1)
	t.player:setStorageValue(D.LostExiles, -1)
	exile.onDeath(fake, nil, t.player, t.player)
	t.check(t.player:getStorageValue(D.LostExiles) == 1, "first lost exile kill counts (1)")

	t.player:setStorageValue(D.Subterranean, saved[1])
	t.player:setStorageValue(D.Organisms, saved[2])
	t.player:setStorageValue(D.Home, saved[3])
	t.player:setStorageValue(D.LostExiles, saved[4])
	t.done()
end
