-- Q2-025 (Sandomo): registering inquisition gold adds it to the total record (it replaced the record).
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
	local R = Storage.Quest.U10_30.RoshamuulQuest
	-- (P0-G) the book resets the Walls' counters too: they start at 0 and are put back as well
	local walls = { R.Roshamuul_Horns_Blown, R.Roshamuul_Shrines_Desecrated, R.Roshamuul_Silencers_Lured, R.Roshamuul_Killed_Sights }
	local keys = { R.Roshamuul_Gold_Record, R.Roshamuul_Mortar_Thrown, R.Roshamuul_Killed_Frazzlemaws, R.Roshamuul_Killed_Silencers, walls[1], walls[2], walls[3], walls[4] }
	local saved = {}
	for _, k in ipairs(keys) do
		saved[k] = t.player:getStorageValue(k)
	end
	t.player:setStorageValue(R.Roshamuul_Gold_Record, 250)
	t.player:setStorageValue(R.Roshamuul_Mortar_Thrown, 1)
	t.player:setStorageValue(R.Roshamuul_Killed_Frazzlemaws, 3)
	t.player:setStorageValue(R.Roshamuul_Killed_Silencers, 2)
	for _, k in ipairs(walls) do
		t.player:setStorageValue(k, 0)
	end
	local home = t.player:getPosition()
	local function finish(t)
		for k, v in pairs(saved) do
			t.player:setStorageValue(k, v)
		end
		t.player:teleportTo(home)
		t.done()
	end
	if not t.check(standNextTo(t, "Sandomo"), "standing next to Sandomo") then
		return finish(t)
	end
	t.talk({ "hi", "gratitude", "repairs", "books", "yes" }, function(t)
		t.check(t.player:getStorageValue(R.Roshamuul_Gold_Record) == 355, "record 250 + 105 = " .. t.player:getStorageValue(R.Roshamuul_Gold_Record))
		t.player:say("bye", TALKTYPE_PRIVATE_PN)
		t.after(1600, finish)
	end, 900)
end
