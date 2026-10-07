-- The Marid djinns' CipSoft topics (P0-C1, quest lane 1, 2026-10-07): Umar, Bo'ques, Fa'hradin, Gabel, Haroun, Nah'bob
-- and Rata'mari answer every plain topic of their transcripts word for word (deploy/n3/djinn_marid.json, built from
-- deploy/n3/src/djinn by deploy/n3/p0c1_build.php; the lines come from deploy/tests/dj_n3_marid.lua, generated with it),
-- and say CipSoft's goodbyes. Bot Tester 1 is a Marid ally who finished the quest (they greet it with "hi"; Rata'mari
-- with the password); each NPC comes to the bot (qw_lib bring mode).
-- Puts back: the quest's storages, the quest tracker, every NPC's place.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 420 dj_marid_lines
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local DJ = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/dj_lib.lua")
local S = Storage.Quest.U7_4.DjinnWar

local saved

return function(t)
	local steps = DJ.topicSteps("marid", { "Umar", "Bo'ques", "Fa'hradin", "Gabel", "Haroun", "Nah'bob", "Rata'mari" }, {
		Umar = "<salutes>Aaaa -tention!",
		["Bo'ques"] = "Goodbye. I'm sure you will come back for more. They all do.",
		["Fa'hradin"] = "Farewell, human. I will always remember you. Unless I forget you, of course.",
		Gabel = "Farewell, stranger. May Uman open your mind and your heart to Daraman's wisdom!",
		Haroun = "Farewell! May the serene light of the enlightened one rest shine on your travels.",
		["Nah'bob"] = "Bye now, Bot Tester 1. Visit old Bob again one day!",
		["Rata'mari"] = "Remember - this conversation never took place!",
	})
	-- Rata'mari answers the password, not "hi"
	for _, s in ipairs(steps) do
		if s.npc == "Rata'mari" and s.say == "hi" then
			s.say = "piedpiper"
		end
	end
	QW.run(t, {
		bring = true,
		npcs = {
			Umar = Position(33102, 32531, 6),
			["Bo'ques"] = Position(33101, 32520, 5),
			["Fa'hradin"] = Position(33106, 32541, 5),
			Gabel = Position(33102, 32520, 1),
			Haroun = Position(33108, 32525, 4),
			["Nah'bob"] = Position(33104, 32520, 2),
			["Rata'mari"] = Position(33036, 32625, 7),
		},
		setup = function(t, bot)
			saved = DJ.save(bot)
			DJ.reset(bot)
			-- a Marid ally who finished the quest
			for _, key in ipairs({ S.Factions, S.Faction.MaridDoor, S.MaridFaction.Start }) do
				bot:setStorageValue(key, 1)
			end
			bot:setStorageValue(S.Faction.Greeting, 0)
			bot:setStorageValue(S.MaridFaction.Mission01, 2)
			bot:setStorageValue(S.MaridFaction.Mission02, 2)
			bot:setStorageValue(S.MaridFaction.RataMari, 2)
			bot:setStorageValue(S.MaridFaction.Mission03, 3)
			local spot = DJ.quietSpot(Position(32369, 32241, 7))
			t.check(spot ~= nil, "a quiet square in the Thais temple area (no other NPC within earshot)")
			if spot then
				bot:teleportTo(spot)
			end
		end,
		finish = function(t, bot)
			local fixed = DJ.restore(bot, saved, AFT.forgetTracker)
			t.log("put back: " .. (fixed == "" and "nothing else" or fixed))
		end,
		steps = steps,
	})
end
