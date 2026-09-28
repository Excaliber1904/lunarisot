-- MON-002: killing Feroxa's werewolf form (Feroxa3/Feroxa4) brings her last form (Feroxa5), which counts for the
-- bosstiary (race 1149). (MonsterType:bossRaceId() returns the rarity in v3.6.1, so raceId()/bossRace() are used.)
local ARENA = Position(33380, 31537, 11)

local function lastForms()
	local found = {}
	for _, creature in ipairs(Game.getSpectators(ARENA, false, false, 10, 10, 10, 10)) do
		if creature:isMonster() and creature:getMaxHealth() == 150000 then
			found[#found + 1] = creature
		end
	end
	return found
end

local function kill(t, form, nextForm)
	local wolf = Game.createMonster(form, ARENA, true, true)
	if not t.check(wolf ~= nil, "created " .. form) then
		return nextForm(t)
	end
	local id = wolf:getId()
	for _ = 1, 5 do
		local m = Monster(id)
		if m and m:getHealth() > 0 then
			doTargetCombatHealth(t.player, m, COMBAT_PHYSICALDAMAGE, -m:getMaxHealth(), -m:getMaxHealth(), CONST_ME_NONE, ORIGIN_SPELL)
		end
	end
	t.after(1000, function(t)
		t.check(Monster(id) == nil, form .. " died")
		local last = lastForms()
		t.check(#last == 1, form .. " death brings Feroxa5 (" .. #last .. ")")
		for _, m in ipairs(last) do
			m:remove()
		end
		nextForm(t)
	end)
end

return function(t)
	local mt = MonsterType("Feroxa5")
	t.check(mt:raceId() == 1149 and mt:bossRace() ~= nil, "Feroxa5 counts for bosstiary race 1149 (" .. tostring(mt:raceId()) .. ", " .. tostring(mt:bossRace()) .. ")")
	kill(t, "Feroxa3", function(t)
		kill(t, "Feroxa4", function(t)
			t.done()
		end)
	end)
end
