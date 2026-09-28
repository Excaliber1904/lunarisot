-- Q2-031: the spirit meter only works on the gravestone during Spirit Hunters mission 1.
return function(t)
	local action = t.capture("data-otservbr-global/scripts/quests/spirit_hunters/actions_magical_device.lua")[1]
	local SH = Storage.Quest.U8_7.SpiritHunters
	local saved = { t.player:getStorageValue(SH.Mission01), t.player:getStorageValue(SH.TombUse) }
	local meter = { getId = function() return 4049 end }
	local grave = { itemid = 1979 }
	t.player:setStorageValue(SH.Mission01, -1)
	t.player:setStorageValue(SH.TombUse, 0)
	action.onUse(t.player, meter, t.player:getPosition(), grave, t.player:getPosition())
	t.check(t.player:getStorageValue(SH.TombUse) == 0, "without the mission: nothing happens")
	t.player:setStorageValue(SH.Mission01, 1)
	action.onUse(t.player, meter, t.player:getPosition(), grave, t.player:getPosition())
	t.check(t.player:getStorageValue(SH.TombUse) == 1, "during mission 1: counted")
	t.player:setStorageValue(SH.Mission01, saved[1])
	t.player:setStorageValue(SH.TombUse, saved[2])
	t.done()
end
