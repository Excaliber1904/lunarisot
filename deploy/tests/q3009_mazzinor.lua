-- Q3-009: hits on Mazzinor are credited to the attacker (they were turned into attacker-less health loss), and a
-- Wild Knowledge leaves its vortex when it dies.
return function(t)
	local home = t.player:getPosition()
	t.player:teleportTo(Position(32312, 32122, 7)) -- outside a protection zone
	local p = t.player:getPosition()
	local boss = Game.createMonster("Mazzinor", Position(p.x + 2, p.y, p.z), false, true)
	if not t.check(boss ~= nil, "Mazzinor created") then
		t.player:teleportTo(home)
		return t.done()
	end
	local before = boss:getHealth()
	doTargetCombatHealth(t.player, boss, COMBAT_ENERGYDAMAGE, -500, -500, CONST_ME_NONE)
	local map = boss:getDamageMap()
	t.check(boss:getHealth() < before, "Mazzinor lost health")
	t.check(map[t.player:getId()] ~= nil, "the hit is credited to the attacker")
	boss:remove()
	local knowledge = Game.createMonster("Wild Knowledge", Position(p.x - 2, p.y, p.z), false, true)
	if t.check(knowledge ~= nil, "Wild Knowledge created") then
		local pos = knowledge:getPosition()
		knowledge:addHealth(-(knowledge:getHealth() - 1))
		doTargetCombatHealth(t.player, knowledge, COMBAT_ENERGYDAMAGE, -500, -500, CONST_ME_NONE)
		t.after(800, function(t)
			local vortex = Tile(pos) and Tile(pos):getItemById(28673)
			t.check(vortex ~= nil and vortex:getActionId() == 4951, "its vortex appeared")
			if vortex then
				vortex:remove()
			end
			t.player:teleportTo(home)
			t.done()
		end)
		return
	end
	t.player:teleportTo(home)
	t.done()
end
