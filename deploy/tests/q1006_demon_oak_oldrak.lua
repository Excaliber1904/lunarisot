-- Q1-006: Demon Oak. Oldrak only gives the hallowed-axe step (Progress 2) to players who have been in the infested
-- area (Progress 1, set by the entrance when it takes the holy icon); anyone else is told off.
local D = Storage.Quest.U8_2.TheDemonOak

local function standNextTo(t, name)
	local p = Npc(name):getPosition()
	for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
		local target = Position(p.x + d[1], p.y + d[2], p.z)
		t.player:teleportTo(target)
		if t.player:getPosition() == target then
			return true
		end
	end
end

return function(t)
	local saved = { t.player:getStorageValue(D.Progress), t.player:getStorageValue(D.Done) }
	local home = t.player:getPosition()
	t.player:setStorageValue(D.Progress, -1)
	t.player:setStorageValue(D.Done, -1)
	if not t.check(standNextTo(t, "Oldrak"), "standing next to Oldrak") then
		return t.done()
	end
	t.talk({ "hi", "demon oak", "yes" }, function(t)
		t.check(t.player:getStorageValue(D.Progress) == -1, "never been there: no hallowed-axe step")
		t.player:setStorageValue(D.Progress, 1)
		t.talk({ "hi", "demon oak", "yes" }, function(t)
			t.check(t.player:getStorageValue(D.Progress) == 2, "been there (Progress 1): hallowed-axe step (Progress 2)")
			t.player:say("bye", TALKTYPE_PRIVATE_PN)
			t.player:setStorageValue(D.Progress, saved[1])
			t.player:setStorageValue(D.Done, saved[2])
			t.after(1500, function(t)
				t.player:teleportTo(home)
				t.done()
			end)
		end, 900)
	end, 900)
end
