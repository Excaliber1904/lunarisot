-- Ravenous Madness, the kills (deploy/quests/ravenous-madness.md, rm2). Rabid wolves and ragged rabid wolves killed from
-- Lua next to Bot Tester 1 outside the Thais temple (each dies in the tick it appears): a rabid wolf counts only at
-- step 1 (no message, the Quest Log counts), a ragged one never, a summon's kill for its master, the summon's own
-- death never, the 20th moves to step 2 ("Your questlog has been updated."), never above 20. Trollwut through a
-- stand-in of the dead boss (a real kill would change the Bosstiary and the Hall of Fame for good; rm6 checks that the
-- real Trollwut carries the event): at step 3 it counts only for a player standing in his room or den (one-tick
-- visit), not outside, not in the doorway's square; at another step nothing. Experience, Bestiary counters, items and
-- storages are put back. Needs 1 bot (run.ps1 -Bots 1 -Seconds 60 rm2_kills).
local RM = RavenousMadness
local RMT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rm_lib.lua")
local S = RM.STEP

local SOUTH_OF_DOOR = Position(32531, 32177, 9) -- the corridor in front of the quest door
local ROOM -- a free square in Trollwut's room (his spawn walks there), found when the test starts

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	ROOM = RMT.freeSquare(Position(32531, 32171, 9), 4, RM.inBossArea)
	if not t.check(ROOM ~= nil, "a free square in Trollwut's room") then
		return t.done()
	end
	local rec = RMT.record(bot)
	RMT.reset(bot, rec.tibiaTales)
	local messages = RMT.captureMessages(bot)
	bot:teleportTo(RMT.SPOT)
	local summon, hitSummon, summonMaster

	local function updated()
		for _, m in ipairs(messages.messages) do
			if m == "Your questlog has been updated." then
				return true
			end
		end
		return false
	end

	local steps = {
		function(b)
			RMT.kill(b, "rabid wolf")
		end,
		function(b)
			t.check(RM.kills(b) == 0 and RM.step(b) == 0, "no mission: a rabid wolf counts nothing")
			RM.setStep(b, S.TAKEN)
			b:setStorageValue(RM.STORAGE.WolfKills, 0)
			messages.clear()
			RMT.kill(b, "rabid wolf")
		end,
		function(b)
			t.check(RM.kills(b) == 1 and not updated() and RM.questLog(b):find("Rabid wolves slain: 1 of 20", 1, true) ~= nil, "step 1: a rabid wolf counts, no message, the Quest Log says 1 of 20")
			RMT.kill(b, "ragged rabid wolf")
		end,
		function(b)
			t.check(RM.kills(b) == 1, "a ragged rabid wolf counts nothing")
			summon = Game.createMonster("rabid wolf", Position(RMT.SPOT.x - 1, RMT.SPOT.y, RMT.SPOT.z), false, true)
			if summon then
				summon:setMaster(b)
				RMT.kill(b, "rabid wolf", summon)
			end
		end,
		function(b)
			t.check(summon ~= nil and RM.kills(b) == 2, "a summon's kill counts for its master")
			if summon and not summon:isRemoved() then
				summon:remove()
			end
			-- a summoned rabid wolf's own death: a monster's summon (on our Optional PvP world, the engine's "no-pvp", the
			-- bot cannot hit a player's summon, so killing its own would test nothing)
			local pos = RMT.freeSquare(RMT.SPOT, 3)
			local master = pos and Game.createMonster("rat", pos, false, true)
			pos = master and RMT.freeSquare(RMT.SPOT, 3)
			local wolf = pos and Game.createMonster("rabid wolf", pos, false, true)
			if wolf then
				wolf:setMaster(master)
				RMT.scratch(b, wolf)
				hitSummon = wolf:getDamageMap()[b:getId()] ~= nil
				RMT.finish(wolf)
			end
			summonMaster = master
		end,
		function(b)
			t.check(hitSummon and RM.kills(b) == 2, "a summoned rabid wolf's own death (the bot in its damage map) counts nothing")
			-- its master only now: removing a master removes its summons, before their death would be processed
			if summonMaster and not summonMaster:isRemoved() then
				summonMaster:remove()
			end
			RM.setStep(b, S.CAUSE)
			RMT.kill(b, "rabid wolf")
		end,
		function(b)
			t.check(RM.kills(b) == 2, "step 3: a rabid wolf counts nothing")
			RM.setStep(b, S.TAKEN)
			b:setStorageValue(RM.STORAGE.WolfKills, 19)
			messages.clear()
			RMT.kill(b, "rabid wolf")
		end,
		function(b)
			t.check(RM.kills(b) == 20 and RM.step(b) == S.REPORT and updated(), "the 20th: step 2 and \"Your questlog has been updated.\"")
			t.check(RM.questLog(b) == RM.LOG[2], "the Quest Log: " .. RM.questLog(b))
			RM.setStep(b, S.TAKEN)
			RMT.kill(b, "rabid wolf")
		end,
		function(b)
			t.check(RM.kills(b) == 20 and RM.step(b) == S.TAKEN, "never above 20")
			-- Trollwut (a stand-in): at step 3, outside his room
			RM.setStep(b, S.CAUSE)
			RM.onDeath(RMT.standIn("Trollwut", { b }))
			t.check(RM.step(b) == S.CAUSE and b:getStorageValue(RM.STORAGE.DenGate) ~= 1, "Trollwut dies while the player stands outside the den: nothing")
			RMT.visit(b, SOUTH_OF_DOOR, RMT.SPOT, function(v)
				RM.onDeath(RMT.standIn("Trollwut", { v }))
			end)
			t.check(RM.step(b) == S.CAUSE and not RM.inBossArea(Position(32531, 32176, 9)), "in front of his door, and the doorway itself, are outside his room: nothing")
		end,
		function(b)
			-- a new server tick: the engine sends one Quest Log message per tick
			messages.clear()
			local where = RMT.visit(b, ROOM, RMT.SPOT, function(v)
				local here = v:getPosition()
				RM.onDeath(RMT.standIn("Trollwut", { v }))
				return here
			end)
			t.check(where == ROOM and RM.step(b) == S.TROLLWUT and b:getStorageValue(RM.STORAGE.DenGate) == 1 and updated(), "in his room at step 3: step 4, the den gate's key, the Quest Log message")
		end,
		function(b)
			RM.setStep(b, S.TAKEN)
			b:setStorageValue(RM.STORAGE.DenGate, -1)
			RMT.visit(b, ROOM, RMT.SPOT, function(v)
				RM.onDeath(RMT.standIn("Trollwut", { v }))
			end)
			t.check(RM.step(b) == S.TAKEN and b:getStorageValue(RM.STORAGE.DenGate) ~= 1, "in his room at step 1: nothing")
			RM.onDeath(RMT.standIn("Rabid Wolf", {}))
			t.check(true, "a death nobody damaged: no error")
		end,
		function(b)
			messages.stop()
			local fixed = RMT.restore(b, rec)
			b:teleportTo(rec.home)
			t.check(RM.step(b) == 0 and b:getExperience() == rec.exp, "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
		end,
	}
	local function run(i)
		return function(t)
			local b = Player("Bot Tester 1")
			if not b then
				t.check(false, "Bot Tester 1 stayed online")
				return t.done()
			end
			b:addHealth(b:getMaxHealth())
			if i > #steps then
				return t.done()
			end
			local ok, err = pcall(steps[i], b)
			if not ok then
				t.check(false, "Lua error: " .. tostring(err))
				messages.stop()
				RMT.restore(b, rec)
				b:teleportTo(rec.home)
				return t.done()
			end
			t.after(1200, run(i + 1))
		end
	end
	t.after(1200, run(1))
end
