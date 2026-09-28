-- NPC-013: a burning player asking Pydar to heal is told so and the fire is put out.
local function standNextTo(t, name)
	local npc = Npc(name)
	if not npc then
		return false
	end
	local p = npc:getPosition()
	for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { -1, -1 } }) do
		local target = Position(p.x + d[1], p.y + d[2], p.z)
		t.player:teleportTo(target)
		if t.player:getPosition() == target then
			return true
		end
	end
end

return function(t)
	local home = t.player:getPosition()
	if not t.check(standNextTo(t, "Pydar"), "standing next to Pydar") then
		return t.done()
	end
	local fire = Condition(CONDITION_FIRE)
	fire:setParameter(CONDITION_PARAM_DELAYED, true)
	fire:addDamage(20, 2000, -1)
	t.player:addCondition(fire)
	t.check(t.player:getCondition(CONDITION_FIRE) ~= nil, "burning")
	t.talk({ "hi", "heal" }, function(t)
		t.check(t.player:getCondition(CONDITION_FIRE) == nil, "the fire is out")
		t.player:removeCondition(CONDITION_FIRE)
		t.player:say("bye", TALKTYPE_PRIVATE_PN)
		t.after(1600, function(t)
			t.player:teleportTo(home)
			t.done()
		end)
	end, 900)
end
