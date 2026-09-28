-- MON-021: killing The Scourge of Oblivion gives Library Liberator and killing Giant Spider Wyda gives Someone's Bored
-- (their death events had names that do not exist).
local function kill(t, name, offset)
	local pos = t.player:getPosition()
	local monster = Game.createMonster(name, Position(pos.x + offset, pos.y + 1, pos.z), false, true)
	t.check(monster ~= nil, name .. " created")
	if not monster then
		return
	end
	monster:addHealth(-(monster:getHealth() - 50))
	doTargetCombatHealth(t.player, monster, COMBAT_PHYSICALDAMAGE, -5000, -5000, CONST_ME_NONE)
end

return function(t)
	local achievements = { "Library Liberator", "Someone's Bored" }
	local had = {}
	for _, a in ipairs(achievements) do
		had[a] = t.player:hasAchievement(a)
		if had[a] then
			t.player:removeAchievement(a)
		end
	end
	kill(t, "The Scourge of Oblivion", 2)
	kill(t, "Giant Spider Wyda", -2)
	t.after(1500, function(t)
		for _, a in ipairs(achievements) do
			t.check(t.player:hasAchievement(a), a .. " granted")
			if not had[a] then
				t.player:removeAchievement(a)
			end
		end
		t.done()
	end)
end
