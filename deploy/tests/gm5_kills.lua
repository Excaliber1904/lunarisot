-- Goblin Merchant, Hungry Birds (deploy/quests/goblin-merchant.md, gm5): marsh stalkers made at the test spot and killed
-- from Lua (the bot or its summon in the damage map, the last hit by no one: no weapon proficiency): nothing without
-- the task; counted with it; a summon's kill counts for its master; a summoned marsh stalker's death never counts; the
-- fifth finishes the task, never above 5, nothing once done. The marsh stalkers spawned in the swamp carry the death
-- event. Kills are processed a moment later: each step checks the one before. Experience, Bestiary and skills put
-- back. Needs 1 bot (run.ps1 -Bots 1 -Seconds 60 gm5_kills).
local GM = GoblinMerchant
local GMT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/gm_lib.lua")
local S = GM.STORAGE

local SWAMP = Position(33030, 32010, 7) -- among the swamp's marsh stalker spawns

--- A marsh stalker next to the test spot, hit by `attacker` (5 energy damage: in the damage map) and finished by no one.
local corpseSquares = {} -- where the test's kills fell (their corpses removed at the end)

local function kill(attacker, summonOf)
	local pos = GMT.freeSquare(GMT.SPOT, 3)
	local monster = pos and Game.createMonster("Marsh Stalker", pos, false, true)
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
	local rec = GMT.record(bot)
	GMT.reset(bot)
	local helper, masterId -- the bot's summon; the rat that summons a marsh stalker
	local messages = GMT.captureMessages(bot)
	local otherSquares = {} -- where other creatures' corpses fell

	local function count()
		return bot:getStorageValue(S.KillCount)
	end

	--- Another creature killed the same way (the bot in its damage map, the last hit by no one).
	local function killOther(attacker, name)
		local pos = GMT.freeSquare(GMT.SPOT, 3)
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
		local corpse = MonsterType("Marsh Stalker"):corpseId()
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
			local fixed = GMT.restore(b, rec)
			t.check(GMT.statsKept(b, rec), "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
		end
		t.done()
	end

	local steps = {
		function()
			-- the death event on the spawned marsh stalkers
			local found, carry = 0, 0
			for _, creature in ipairs(Game.getSpectators(SWAMP, false, false, 60, 60, 60, 60)) do
				local monster = creature:getMonster()
				if monster and monster:getName() == "Marsh Stalker" then
					found = found + 1
					if table.contains(monster:getEvents(CREATURE_EVENT_DEATH), "GoblinMerchantMarshStalkerDeath") then
						carry = carry + 1
					end
				end
			end
			t.check(found > 0 and carry == found, string.format("the spawned marsh stalkers carry the death event (%d of %d)", carry, found))
			t.check(kill(bot), "a marsh stalker killed without the task")
		end,
		function()
			t.check(count() == -1, "without the task: not counted")
			bot:setStorageValue(S.Kill, 1)
			bot:setStorageValue(S.KillCount, 0)
			t.check(kill(bot), "a marsh stalker killed with the task")
		end,
		function()
			t.check(count() == 1 and bot:getStorageValue(S.Kill) == 1, "counted: 1 of 5")
			local pos = GMT.freeSquare(GMT.SPOT, 3)
			local rat = pos and Game.createMonster("Rat", pos, false, true)
			if rat then
				rat:setMaster(bot)
				helper = rat:getId()
			end
			t.check(rat ~= nil and kill(rat), "a marsh stalker killed by the bot's summon")
		end,
		function()
			t.check(count() == 2, "the summon's kill counts for its master: 2 of 5")
			-- a monster's summon (the bot may hit it; a player's summon it may not on our Optional PvP world)
			local pos = GMT.freeSquare(GMT.SPOT, 3)
			local master = pos and Game.createMonster("Rat", pos, false, true)
			if master then
				masterId = master:getId()
			end
			t.check(master ~= nil and kill(bot, master), "a summoned marsh stalker killed (the bot in its damage map)")
		end,
		function()
			t.check(count() == 2, "a summoned marsh stalker never counts: still 2")
			-- its master only now: removing a master removes its summons, before their death would be processed
			if masterId and Monster(masterId) then
				Monster(masterId):remove()
			end
			t.check(killOther(bot, "Rat"), "a rat killed with the task")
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
			t.check(count() == 5 and bot:getStorageValue(S.Kill) == 2 and updated, "the fifth finishes the task (state 2, \"Your questlog has been updated.\")")
			t.check(kill(bot), "one more")
		end,
		function()
			t.check(count() == 5, "never above 5")
			bot:setStorageValue(S.Kill, 3)
			bot:setStorageValue(S.KillCount, 0)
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
			t.after(800, run(i + 1))
		end
	end
	t.after(300, run(1))
end
