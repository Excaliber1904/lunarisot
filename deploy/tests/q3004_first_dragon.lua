-- Q3-004: The First Dragon. Asking Tamoril about the lairs again keeps the dragon kills, Gelidrazah's access and the
-- sacred sites; the sites counter is the number of sites visited (a character zeroed by the old reset is repaired by
-- visiting a site again).
local F = Storage.Quest.U11_02.TheFirstDragon
local KEYS = { F.Questline, F.DragonCounter, F.GelidrazahAccess, F.SecretsCounter, F.ChestCounter, F.DesertTile, F.StoneSculptureTile, F.SuntowerTile }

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
	local saved = {}
	for _, key in ipairs(KEYS) do
		saved[key] = t.player:getStorageValue(key)
	end
	local home = t.player:getPosition()

	-- the sacred sites: one visited before, counter zeroed by the old Tamoril reset
	local sites = t.capture("data-otservbr-global/scripts/quests/the_first_dragon/movements_zorvorax_secrets.lua")[1]
	t.player:setStorageValue(F.DesertTile, 1)
	t.player:setStorageValue(F.StoneSculptureTile, -1)
	t.player:setStorageValue(F.SuntowerTile, -1)
	t.player:setStorageValue(F.SecretsCounter, 0)
	sites.onStepIn(t.player, { actionid = 25003 }, home, home)
	t.check(t.player:getStorageValue(F.SecretsCounter) == 2, "second site: counter 2 (the zeroed first site counts again)")
	sites.onStepIn(t.player, { actionid = 25004 }, home, home)
	sites.onStepIn(t.player, { actionid = 25002 }, home, home)
	t.check(t.player:getStorageValue(F.SecretsCounter) == 3, "all three sites: counter 3 (Zorvorax open), a repeat adds nothing")

	-- Tamoril, asked again during the event
	t.player:setStorageValue(F.Questline, 1)
	t.player:setStorageValue(F.DragonCounter, 150)
	t.player:setStorageValue(F.GelidrazahAccess, 1)
	t.player:setStorageValue(F.ChestCounter, -1) -- set to 0 only by that answer: proves it was given
	local realDate = os.date
	os.date = function(format, ...)
		if format == "*t" then
			local d = realDate("*t")
			d.month, d.day = 1, 20 -- inside Tamoril's event window
			return d
		end
		return realDate(format, ...)
	end
	if not t.check(standNextTo(t, "Tamoril"), "standing next to Tamoril") then
		os.date = realDate
		return t.done()
	end
	t.talk({ "hi", "find", "yes", "yes" }, function(t)
		os.date = realDate
		t.check(t.player:getStorageValue(F.DragonCounter) == 150 and t.player:getStorageValue(F.GelidrazahAccess) == 1 and t.player:getStorageValue(F.SecretsCounter) == 3,
			string.format("asking again keeps dragons %d, Gelidrazah %d, sites %d", t.player:getStorageValue(F.DragonCounter), t.player:getStorageValue(F.GelidrazahAccess), t.player:getStorageValue(F.SecretsCounter)))
		t.check(t.player:getStorageValue(F.ChestCounter) == 0, "Tamoril gave the lair answer (chest counter initialised)")
		t.player:say("bye", TALKTYPE_PRIVATE_PN)
		for key, value in pairs(saved) do
			t.player:setStorageValue(key, value)
		end
		t.after(1500, function(t)
			t.player:teleportTo(home)
			t.done()
		end)
	end, 900)
end
