-- Venore Daily Tasks, Sabotage (deploy/quests/norman-the-foreman.md, vdt4). The hidden mud hole, walked onto for real
-- (one step north from the square south of it, in a one-tick visit): without the job the bot stays on it; with the job
-- and no kills it lands in the cave; with five kills it stays; the rope at the cave's arrival square leads back up, not
-- onto the mud hole. Kills of little corym charlatans made at the test spot (the bot or its summon in the damage map,
-- the last hit by no one): nothing without the job; counted with it; a summon's kill for its master; a summoned
-- corym's death never; the fifth finishes the job, never above 5, nothing once paid. The five cave coryms carry the
-- death event. Experience, Bestiary and skills put back. Needs 1 bot (run.ps1 -Bots 1 -Seconds 60 vdt4_sabotage).
local VDT = VenoreDailyTasks
local VDTT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/vdt_lib.lua")
local S = VDT.STORAGE

local SOUTH_OF_HOLE = Position(VDT.POS.mudHole.x, VDT.POS.mudHole.y + 1, VDT.POS.mudHole.z)
local CAVE_CENTRE = Position(33027, 32148, 8)

local corpseSquares = {} -- where the test's kills fell (their corpses removed at the end)

local function kill(attacker, summonOf)
	local pos = VDTT.freeSquare(VDTT.SPOT, 3)
	local monster = pos and Game.createMonster("Little Corym Charlatan", pos, false, true)
	if not monster then
		return false
	end
	corpseSquares[#corpseSquares + 1] = pos
	if summonOf then
		monster:setMaster(summonOf)
	end
	doTargetCombatHealth(attacker:getId(), monster, COMBAT_ENERGYDAMAGE, -5, -5, CONST_ME_NONE)
	-- the hit must land (our Optional PvP world, the engine's worldType "no-pvp", refuses a player's hit on a player's summon): only then does the kill test anything
	local hit = monster:getDamageMap()[attacker:getId()] ~= nil
	monster:setTarget(nil)
	local amount = monster:getMaxHealth() * 5
	doTargetCombatHealth(0, monster, COMBAT_PHYSICALDAMAGE, -amount, -amount, CONST_ME_NONE)
	return hit
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local rec = VDTT.record(bot)
	VDTT.reset(bot)
	local home = bot:getPosition()
	local helper, masterId
	local messages = VDTT.captureMessages(bot)
	local otherSquares = {} -- where other creatures' corpses fell

	--- Another creature killed the same way (the bot in its damage map, the last hit by no one).
	local function killOther(attacker, name)
		local pos = VDTT.freeSquare(VDTT.SPOT, 3)
		local monster = pos and Game.createMonster(name, pos, false, true)
		if not monster then
			return false
		end
		otherSquares[#otherSquares + 1] = { pos = pos, corpse = MonsterType(name):corpseId() }
		doTargetCombatHealth(attacker:getId(), monster, COMBAT_ENERGYDAMAGE, -5, -5, CONST_ME_NONE)
		local hit = monster:getDamageMap()[attacker:getId()] ~= nil
		monster:setTarget(nil)
		local amount = monster:getMaxHealth() * 5
		doTargetCombatHealth(0, monster, COMBAT_PHYSICALDAMAGE, -amount, -amount, CONST_ME_NONE)
		return hit
	end

	local function step()
		return VDTT.visit(bot, SOUTH_OF_HOLE, home, function(b)
			b:move(DIRECTION_NORTH)
			return b:getPosition()
		end)
	end
	local function count()
		return bot:getStorageValue(S.SabotageKills)
	end
	local function finish()
		messages.stop()
		for _, id in ipairs({ helper, masterId }) do
			if id and Monster(id) then
				Monster(id):remove()
			end
		end
		for _, o in ipairs(otherSquares) do
			local tile = Tile(o.pos)
			local item = tile and tile:getItemById(o.corpse)
			if item then
				item:remove()
			end
		end
		local corpse = MonsterType("Little Corym Charlatan"):corpseId()
		for _, pos in ipairs(corpseSquares) do
			local tile = Tile(pos)
			local item = tile and tile:getItemById(corpse)
			while item do
				item:remove()
				item = tile:getItemById(corpse)
			end
		end
		local b = Player("Bot Tester 1")
		if b then
			local fixed = VDTT.restore(b, rec)
			t.check(VDTT.statsKept(b, rec), "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
		end
		t.done()
	end

	local steps = {
		function()
			-- the mud hole and the rope (each a one-tick visit)
			local p = step()
			t.check(p == VDT.POS.mudHole, "without the job: the bot stays on the mud hole (" .. p:toString() .. ")")
			bot:setStorageValue(S.Sabotage, 1)
			bot:setStorageValue(S.SabotageKills, 0)
			p = step()
			t.check(p == VDT.POS.caveArrival, "with the job: into the cave (" .. p:toString() .. ")")
		end,
		function()
			-- (a step of its own: the engine allows 10 teleports a second)
			local up = VDTT.visit(bot, VDT.POS.caveArrival, home, function(b)
				local ground = Tile(VDT.POS.caveArrival):getGround()
				onUseRope(b, nil, b:getPosition(), ground, Position(VDT.POS.caveArrival), false)
				return b:getPosition()
			end)
			t.check(up.z == 7 and up ~= VDT.POS.mudHole, "the rope leads back up, not onto the mud hole (" .. up:toString() .. ")")
			bot:setStorageValue(S.SabotageKills, 5)
			local p = step()
			t.check(p == VDT.POS.mudHole, "five killed: the bot stays on the mud hole")
			-- the cave coryms carry the death event
			local found, carry = 0, 0
			for _, creature in ipairs(Game.getSpectators(CAVE_CENTRE, false, false, 14, 14, 10, 10)) do
				local monster = creature:getMonster()
				if monster and monster:getName():lower() == VDT.CORYM then
					found = found + 1
					if table.contains(monster:getEvents(CREATURE_EVENT_DEATH), "VenoreDailyTasksCorymDeath") then
						carry = carry + 1
					end
				end
			end
			t.check(found == 5 and carry == 5, string.format("the five cave coryms carry the death event (%d of %d)", carry, found))
			-- kills
			bot:setStorageValue(S.Sabotage, -1)
			bot:setStorageValue(S.SabotageKills, -1)
			t.check(kill(bot), "a corym killed without the job")
		end,
		function()
			t.check(count() == -1, "without the job: not counted")
			bot:setStorageValue(S.Sabotage, 1)
			bot:setStorageValue(S.SabotageKills, 0)
			t.check(kill(bot), "a corym killed with the job")
		end,
		function()
			t.check(count() == 1, "counted: 1 of 5")
			local pos = VDTT.freeSquare(VDTT.SPOT, 3)
			local rat = pos and Game.createMonster("Rat", pos, false, true)
			if rat then
				rat:setMaster(bot)
				helper = rat:getId()
			end
			t.check(rat ~= nil and kill(rat), "a corym killed by the bot's summon")
		end,
		function()
			t.check(count() == 2, "the summon's kill counts for its master: 2 of 5")
			-- a monster's summon (the bot may hit it; a player's summon it may not on our Optional PvP world)
			local pos = VDTT.freeSquare(VDTT.SPOT, 3)
			local master = pos and Game.createMonster("Rat", pos, false, true)
			if master then
				masterId = master:getId()
			end
			t.check(master ~= nil and kill(bot, master), "a summoned corym killed (the bot in its damage map)")
		end,
		function()
			t.check(count() == 2, "a summoned corym never counts: still 2")
			-- its master only now: removing a master removes its summons, before their death would be processed
			if masterId and Monster(masterId) then
				Monster(masterId):remove()
			end
			t.check(killOther(bot, "Rat"), "a rat killed with the job")
		end,
		function()
			t.check(count() == 2, "another creature never counts: still 2")
			messages.clear()
			t.check(kill(bot) and kill(bot) and kill(bot), "three more")
		end,
		function()
			local updated = false
			for _, m in ipairs(messages.messages) do
				updated = updated or m == "Your questlog has been updated."
			end
			t.check(count() == 5 and bot:getStorageValue(S.Sabotage) == 2 and updated, "the fifth finishes the job (state 2, \"Your questlog has been updated.\")")
			t.check(kill(bot), "one more")
		end,
		function()
			t.check(count() == 5, "never above 5")
			bot:setStorageValue(S.Sabotage, 3)
			bot:setStorageValue(S.SabotageKills, 0)
			t.check(kill(bot), "paid: one more")
		end,
		function()
			t.check(count() == 0, "nothing once paid")
		end,
	}
	local function run(i)
		return function()
			if not Player("Bot Tester 1") then
				t.check(false, "Bot Tester 1 stayed online")
				return finish()
			end
			if i > #steps then
				return finish()
			end
			local ok, err = pcall(steps[i])
			if not ok then
				t.check(false, "Lua error: " .. tostring(err))
				return finish()
			end
			t.after(1200, run(i + 1))
		end
	end
	t.after(300, run(1))
end
