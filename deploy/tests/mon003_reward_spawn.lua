-- MON-003: reward bosses that also set monster.name get their reward chest on spawn (the name's hazard callback could
-- replace the reward callback, depending on pairs() order).
return function(t)
	local home = t.player:getPosition()
	t.player:teleportTo(Position(32312, 32122, 7)) -- outside a protection zone
	local p = t.player:getPosition()
	for _, name in ipairs({ "The Rootkraken", "Eradicator2" }) do
		local boss = Game.createMonster(name, Position(p.x + 3, p.y, p.z), false, true)
		if t.check(boss ~= nil, name .. " created") then
			t.check(type(_G.GlobalBosses[boss:getId()]) == "table", name .. ": reward enabled on spawn")
			_G.GlobalBosses[boss:getId()] = nil
			boss:remove()
		end
	end
	t.player:teleportTo(home)
	t.done()
end
