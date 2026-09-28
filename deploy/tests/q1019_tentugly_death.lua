-- Q1-019: only one TentuglysHeadDeath handler is left (the other file is emptied), and it gives "Release the Kraken"
-- and TentuglyKilled to the damage dealers.
return function(t)
	t.check(#t.capture("data-otservbr-global/scripts/quests/a_pirates_tail/creaturescripts_a_pirates_tail_bosses.lua") == 0, "the duplicate file defines nothing")
	local events = t.capture("data-otservbr-global/scripts/quests/a_pirates_tail/creaturescripts_tentugly_death.lua")
	t.check(#events == 1, "creaturescripts_tentugly_death.lua defines the handler")
	local key = Storage.Quest.U12_60.APiratesTail.TentuglyKilled
	local saved = t.player:getStorageValue(key)
	local had = t.player:hasAchievement("Release the Kraken")
	if had then
		t.player:removeAchievement("Release the Kraken")
	end
	local playerId = t.player:getId()
	local head = { getMonster = function(self) return self end, getDamageMap = function() return { [playerId] = { total = 100, ticks = 1 } } end }
	events[1].onDeath(head)
	t.check(t.player:hasAchievement("Release the Kraken"), "Release the Kraken granted")
	t.check(t.player:getStorageValue(key) == 1, "TentuglyKilled set")
	if not had then
		t.player:removeAchievement("Release the Kraken")
	end
	t.player:setStorageValue(key, saved)
	t.done()
end
