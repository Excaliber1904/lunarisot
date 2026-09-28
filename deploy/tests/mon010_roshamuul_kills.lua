-- MON-010: killing a frazzlemaw or a silencer adds to the counts Sandomo pays for.
return function(t)
	local event = t.capture("data-otservbr-global/scripts/quests/roshamuul_quest/creaturescripts_lower_roshamuul.lua")[1]
	local keys = {
		Frazzlemaw = Storage.Quest.U10_30.RoshamuulQuest.Roshamuul_Killed_Frazzlemaws,
		Silencer = Storage.Quest.U10_30.RoshamuulQuest.Roshamuul_Killed_Silencers,
	}
	local pos = t.player:getPosition()
	for name, key in pairs(keys) do
		local before = t.player:getStorageValue(key)
		local monster = Game.createMonster(name, Position(pos.x + 2, pos.y, pos.z), false, true)
		t.check(monster ~= nil, name .. " created")
		if monster then
			event.onDeath(monster, nil, t.player, t.player)
			t.check(t.player:getStorageValue(key) == math.max(0, before) + 1, name .. " kill counted (" .. before .. " -> " .. t.player:getStorageValue(key) .. ")")
			monster:remove()
		end
		t.player:setStorageValue(key, before)
	end
	t.done()
end
