-- Q2-003: Heart of Destruction cracklers. Needs 3 bots (run.ps1 -Bots 3).
-- Four players on the vortex tiles polarize the room, Cracklers then turn into Depolarized Cracklers, and the
-- tenth depolarized death gives everyone in the room access to the Rupture (storage 14322).
local DIR = "data-otservbr-global/scripts/quests/heart_of_destruction/"
local VORTEX1 = { Position(32197, 31322, 14), Position(32202, 31328, 14), Position(32208, 31324, 14), Position(32210, 31334, 14) }
local ROOM = Position(32209, 31327, 14)

local function roomMonsters(name)
	local found = {}
	for _, creature in ipairs(Game.getSpectators(ROOM, false, false, 17, 17, 17, 17)) do
		if creature:isMonster() and (not name or creature:getName():lower() == name) then
			table.insert(found, creature)
		end
	end
	return found
end

return function(t)
	local bots = {}
	for i = 1, 3 do
		local bot = Player("Bot Tester " .. i)
		if not t.check(bot ~= nil, "Bot Tester " .. i .. " is online") then
			return t.done()
		end
		bots[i] = { player = bot, home = bot:getPosition(), access = bot:getStorageValue(14322) }
	end
	local home, access = t.player:getPosition(), t.player:getStorageValue(14322)
	local savedVortex, savedTransform, savedCount = vortexPositions, cracklerTransform, Game.getStorageValue(14323)
	for _, monster in ipairs(roomMonsters()) do
		monster:remove()
	end

	local handlers = t.capture(DIR .. "movements_vortex_crackler.lua")
	local stepIn = handlers[1].onStepIn
	local vortex = { itemid = 23471 }

	-- one player alone on a vortex: the other tiles are empty (was a Lua error)
	vortexPositions, cracklerTransform = 1, false
	t.player:teleportTo(VORTEX1[1])
	local ok, err = pcall(stepIn, t.player, vortex, VORTEX1[1], VORTEX1[1])
	t.check(ok, "one player on a vortex: no Lua error " .. (ok and "" or tostring(err)))
	t.check(cracklerTransform == false, "one player on a vortex: room not polarized")

	-- all four vortex tiles occupied
	for i = 1, 3 do
		bots[i].player:teleportTo(VORTEX1[i + 1])
	end
	ok, err = pcall(stepIn, bots[3].player, vortex, VORTEX1[4], VORTEX1[4])
	t.check(ok, "four players on the vortexes: no Lua error " .. (ok and "" or tostring(err)))
	t.check(cracklerTransform == true, "four players on the vortexes: room polarized")

	-- a Crackler turns into a Depolarized Crackler with the same health
	local transform = t.capture(DIR .. "creaturescripts_crackler_transform.lua")[1]
	local crackler = Game.createMonster("Crackler", Position(32200, 31322, 14), false, true)
	if t.check(crackler ~= nil, "created a Crackler") then
		crackler:addHealth(-1000)
		local health = crackler:getHealth()
		ok, err = pcall(transform.onThink, crackler, 1000)
		t.check(ok, "Crackler think: no Lua error " .. (ok and "" or tostring(err)))
		local depolarized = roomMonsters("depolarized crackler")
		t.check(#depolarized == 1 and depolarized[1]:getHealth() == health, "Crackler became a Depolarized Crackler with its health (" .. health .. ")")
		t.check(#roomMonsters("crackler") == 0, "the Crackler is gone")

		-- the 10th depolarized death gives access to everyone in the room
		local death = t.capture(DIR .. "creaturescripts_depolarized_death.lua")[1]
		t.player:setStorageValue(14322, -1)
		for i = 1, 3 do
			bots[i].player:setStorageValue(14322, -1)
		end
		Game.setStorageValue(14323, 9)
		if #depolarized == 1 then
			ok, err = pcall(death.onDeath, depolarized[1])
			t.check(ok, "10th depolarized death: no Lua error " .. (ok and "" or tostring(err)))
			local all = t.player:getStorageValue(14322) == 1
			for i = 1, 3 do
				all = all and bots[i].player:getStorageValue(14322) == 1
			end
			t.check(all, "10th depolarized death: all four players got Rupture access (14322 = 1)")
		end
	end

	for _, monster in ipairs(roomMonsters()) do
		monster:remove()
	end
	vortexPositions, cracklerTransform = savedVortex, savedTransform
	Game.setStorageValue(14323, savedCount)
	t.player:setStorageValue(14322, access)
	t.player:teleportTo(home)
	for i = 1, 3 do
		bots[i].player:setStorageValue(14322, bots[i].access)
		bots[i].player:teleportTo(bots[i].home)
	end
	t.done()
end
