-- MON-010: killing a frazzlemaw or a silencer adds to the counts Sandomo pays for, for each player who hurt it
-- (P0-G2, 2026-10-08: Roshamuul.hitters, the damage map; the deaths are stand-ins whose damage maps hold the god).
return function(t)
	local event = t.capture("data-otservbr-global/scripts/quests/roshamuul_quest/creaturescripts_lower_roshamuul.lua")[1]
	local keys = {
		Frazzlemaw = Storage.Quest.U10_30.RoshamuulQuest.Roshamuul_Killed_Frazzlemaws,
		Silencer = Storage.Quest.U10_30.RoshamuulQuest.Roshamuul_Killed_Silencers,
	}
	local pos = t.player:getPosition()
	local godId = t.player:getId()
	-- a counted kill also starts the Quest Log's Lower Roshamuul entry (P0-G2): put back too
	local lowerKey = Storage.Quest.U10_30.RoshamuulQuest.LowerQuestline
	local lowerBefore = t.player:getStorageValue(lowerKey)
	for name, key in pairs(keys) do
		local before = t.player:getStorageValue(key)
		local monster = Game.createMonster(name, Position(pos.x + 2, pos.y, pos.z), false, true)
		t.check(monster ~= nil, name .. " created")
		if monster then
			monster:remove()
			event.onDeath({ getName = function()
				return name
			end, getDamageMap = function()
				return { [godId] = { total = 100, ticks = 0 } }
			end }, nil, t.player, t.player)
			t.check(t.player:getStorageValue(key) == math.max(0, before) + 1, name .. " kill counted (" .. before .. " -> " .. t.player:getStorageValue(key) .. ")")
		end
		t.player:setStorageValue(key, before)
	end
	t.check(t.player:getStorageValue(lowerKey) == 1, "a counted kill starts the Quest Log's Lower Roshamuul entry")
	t.player:setStorageValue(lowerKey, lowerBefore)
	t.done()
end
