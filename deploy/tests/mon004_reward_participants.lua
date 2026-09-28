-- MON-004: a creature appearing next to a reward boss (a summon here) no longer wipes the boss's participant list.
return function(t)
	local pos = t.player:getPosition()
	local bossPos = Position(pos.x + 3, pos.y, pos.z)
	local boss = Game.createMonster("Bakragore", bossPos, false, true)
	t.check(boss ~= nil, "Bakragore created")
	if not boss then
		return t.done()
	end
	local bossId = boss:getId()
	t.check(type(_G.GlobalBosses[bossId]) == "table", "reward enabled when it appeared")
	_G.GlobalBosses[bossId][123456] = { bossId = bossId, damageOut = 5000, damageIn = 0, healing = 0 }
	local rat = Game.createMonster("Rat", Position(pos.x + 3, pos.y + 1, pos.z), false, true)
	t.check(rat ~= nil, "a creature appeared next to it")
	t.check(_G.GlobalBosses[bossId] and _G.GlobalBosses[bossId][123456] ~= nil, "the participant is still in the reward list")
	if rat then
		rat:remove()
	end
	_G.GlobalBosses[bossId] = nil
	boss:remove()
	t.done()
end
