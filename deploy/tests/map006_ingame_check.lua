-- MAP-006, in the game: see map006_ingame_setup.lua
return function(t)
	local s = MAP006_SAVED
	t.check(t.player:getStorageValue(5000) >= 1 and t.player:getItemCount(9058) == s.count + 1, "opening the Bounac chest in the game gives its gold ingot (quest_system1)")
	t.player:removeItem(9058, t.player:getItemCount(9058) - s.count)
	t.player:setStorageValue(5000, s.storage)
	t.player:teleportTo(s.home)
	t.done()
end
