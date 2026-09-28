-- Q3-019: the first husky killed counts (HuskyKill 1, not 0).
return function(t)
	local event = t.capture("data-otservbr-global/scripts/quests/the_ice_islands_quest/creaturescripts_husky_kill.lua")[1]
	local key = Storage.Quest.U8_0.TheIceIslands.HuskyKill
	local saved = t.player:getStorageValue(key)
	t.player:setStorageValue(key, -1)
	local playerId = t.player:getId()
	local husky = { getDamageMap = function() return { [playerId] = { total = 10, ticks = 1 } } end }
	event.onDeath(husky)
	t.check(t.player:getStorageValue(key) == 1, "first husky: HuskyKill = " .. t.player:getStorageValue(key))
	event.onDeath(husky)
	t.check(t.player:getStorageValue(key) == 2, "second husky: 2")
	t.player:setStorageValue(key, saved)
	t.done()
end
