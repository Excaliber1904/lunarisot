-- NPC-004: Tyrias and Isimov (like Rahkem and the Rock with a Soft Spot) give the Twist of Fate, not the Embrace of Tibia.
local function standNextTo(t, name)
	local npc = Npc(name)
	if not npc then
		return false
	end
	local p = npc:getPosition()
	for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
		local target = Position(p.x + d[1], p.y + d[2], p.z)
		t.player:teleportTo(target)
		if t.player:getPosition() == target then
			return true
		end
	end
end

return function(t)
	local home = t.player:getPosition()
	local counts = {}
	for id = 1, 8 do
		counts[id] = t.player:getBlessingCount(id)
	end
	local bank = t.player:getBankBalance()
	t.player:setBankBalance(10000000)
	t.player:addBlessing(2, 1)
	local npcs = { "Tyrias", "Isimov" }
	local i = 0
	local function nextNpc(t)
		i = i + 1
		local name = npcs[i]
		if not name then
			for id = 1, 8 do
				local now = t.player:getBlessingCount(id)
				if now > counts[id] then
					t.player:removeBlessing(id, now - counts[id])
				end
			end
			t.player:setBankBalance(bank)
			t.player:teleportTo(home)
			return t.done()
		end
		for _, id in ipairs({ 1, 6 }) do
			local now = t.player:getBlessingCount(id)
			if now > 0 then
				t.player:removeBlessing(id, now)
			end
		end
		if not t.check(standNextTo(t, name), "standing next to " .. name) then
			return nextNpc(t)
		end
		t.talk({ "hi", "twist of fate", "yes" }, function(t)
			t.check(t.player:hasBlessing(1), name .. ": Twist of Fate received")
			t.check(not t.player:hasBlessing(6), name .. ": no Embrace of Tibia")
			t.player:say("bye", TALKTYPE_PRIVATE_PN)
			t.after(1600, nextNpc)
		end, 900)
	end
	nextNpc(t)
end
