-- NPC-020: declining a spell offer gets an answer (it was silence, and the offer stayed open for a later "yes").
-- Since 2026-10-01 spells come with the level (toggleLearnSpells = false): no offer is made, the teacher answers at once
-- (the GOD has no vocation, so Azalea says the spell is not for it) and a later "no" changes nothing.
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
	local heard = {}
	local originalSay = NpcHandler.say
	NpcHandler.say = function(self, message, npc, player, ...)
		heard[#heard + 1] = type(message) == "table" and table.concat(message, " ") or tostring(message)
		return originalSay(self, message, npc, player, ...)
	end
	local home = t.player:getPosition()
	local function finish(t)
		NpcHandler.say = originalSay
		t.player:teleportTo(home)
		t.done()
	end
	if not t.check(standNextTo(t, "Azalea"), "standing next to Azalea") then
		return finish(t)
	end
	t.talk({ "hi", "summon druid familiar", "no" }, function(t)
		local answer = "'Summon Druid Familiar' is not a spell for your vocation."
		t.check(heard[#heard] == answer or heard[#heard - 1] == answer, "answered at once: " .. tostring(heard[#heard - 1]) .. " / " .. tostring(heard[#heard]))
		t.player:say("bye", TALKTYPE_PRIVATE_PN)
		t.after(1600, finish)
	end, 900)
end
