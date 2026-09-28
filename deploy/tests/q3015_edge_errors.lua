-- Q3-015: edge cases that raised Lua errors in five quest scripts.
local Q = "data-otservbr-global/scripts/quests/"

local function find(objects, method, value)
	for _, object in ipairs(objects) do
		for _, call in ipairs(object.calls) do
			if call[1] == method and call[2] == value then
				return object
			end
		end
	end
end

local function noError(t, what, fn, ...)
	local ok, err = pcall(fn, ...)
	t.check(ok, what .. ": no Lua error " .. (ok and "" or tostring(err)))
	return ok
end

return function(t)
	local home = t.player:getPosition()

	-- (1) Wrath of the Emperor: a second sacred coal while the pool is still purified
	local wote = t.capture(Q .. "wrath_of_the_emperor/actions_mission02_firstcontact_repair_teleport.lua")[1]
	local poolPos = Position(33282, 31037, 10)
	local pool = Tile(poolPos):getItemById(10494)
	if t.check(pool ~= nil and pool:getActionId() == 8025, "WotE: corrupted pool (10494, aid 8025) found") then
		local reverts = {}
		local realAddEvent = addEvent
		addEvent = function(fn, delay, ...)
			local args = { ... }
			reverts[#reverts + 1] = function()
				fn(unpack(args))
			end
			return 0
		end
		local coal = t.player:addItem(11334, 1)
		noError(t, "WotE: first coal", wote.onUse, t.player, coal, coal:getPosition(), pool, poolPos, false)
		local purified = Tile(poolPos):getItemById(10113)
		t.check(purified ~= nil and t.player:getItemCount(11334) == 0, "WotE: first coal purifies the pool and is used up")
		coal = t.player:addItem(11334, 1)
		if purified then
			noError(t, "WotE: second coal on the purified pool", wote.onUse, t.player, coal, coal:getPosition(), purified, poolPos, false)
		end
		t.check(t.player:getItemCount(11334) == 1, "WotE: second coal is kept")
		addEvent = realAddEvent
		for _, revert in ipairs(reverts) do
			revert()
		end
		t.check(Tile(poolPos):getItemById(10494) ~= nil, "WotE: pool corrupted again after the timer")
		t.player:removeItem(11334, t.player:getItemCount(11334))
	end

	-- (2) Pythius the Rotten killed with the top damage by a monster, or by a player's summon
	local pythius = t.capture(Q .. "the_hidden_city_of_beregar/creaturescripts_pythius_the_rotten_kill.lua")[1]
	local spot = Position(32572, 31405, 15)
	local dead = Game.createMonster("Rat", spot, true, true)
	local other = Game.createMonster("Rat", spot, true, true)
	noError(t, "Pythius: no killer", pythius.onDeath, dead, nil, nil, nil)
	noError(t, "Pythius: monster killer", pythius.onDeath, dead, nil, other, other)
	other:setMaster(t.player)
	noError(t, "Pythius: summon killer", pythius.onDeath, dead, nil, other, other)
	t.check(t.player:getPosition() == Position(32577, 31403, 15), "Pythius: the summon's owner is teleported to the reward room")
	dead:remove()
	other:remove()
	t.player:teleportTo(home)

	-- (3) Rookie Guard tarantula trap used on an empty tile or an inventory slot
	local trap = find(t.capture(Q .. "the_rookie_guard/mission12_into_fortress.lua"), "id", 12788)
	local mission = Storage.Quest.U9_1.TheRookieGuard.Mission12
	local savedMission = t.player:getStorageValue(mission)
	t.player:setStorageValue(mission, 8)
	noError(t, "Rookie Guard trap: empty tile", trap.onUse, t.player, { itemid = 12788 }, home, { itemid = 0 }, Position(home.x + 1, home.y + 1, home.z))
	noError(t, "Rookie Guard trap: inventory", trap.onUse, t.player, { itemid = 12788 }, home, { itemid = 0 }, Position(0xFFFF, 3, 0))
	t.player:setStorageValue(mission, savedMission)

	-- (4) and (5) timed boss spawns that fail to place the monster
	local mad = t.capture(Q .. "their_masters_voice/globalevents_their_master_voice_mad_mage.lua")[1]
	local pits = t.capture(Q .. "the_pits_of_inferno_quest/globalevents_pits_of_inferno_bosses.lua")[1]
	local realCreate = Game.createMonster
	Game.createMonster = function()
		return nil
	end
	local ok1 = pcall(mad.onThink, 0, 0)
	local ok2 = pcall(pits.onThink, 0, 0)
	Game.createMonster = realCreate
	t.check(ok1, "Mad Mage spawn failure: no Lua error")
	t.check(ok2, "Pits of Inferno boss spawn failure: no Lua error")

	t.done()
end
