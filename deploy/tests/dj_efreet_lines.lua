-- The Efreet djinns' CipSoft topics (P0-C1, quest lane 1, 2026-10-07): Ubaid, Baa'leal, Alesar, Malor and Yaman answer
-- every plain topic of their transcripts word for word (deploy/n3/djinn_efreet.json, built from deploy/n3/src/djinn by
-- deploy/n3/p0c1_build.php; the lines come from deploy/tests/dj_n3_efreet.lua, generated with it), and say CipSoft's
-- goodbyes. Bot Tester 1 is an Efreet ally for the test (they greet it with "hi"); each NPC comes to the bot (qw_lib
-- bring mode). Melchior, a human in Ankrahmun, is in the generated n3_djinn_war_efreet test.
-- Puts back: the quest's storages, the quest tracker, every NPC's place.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 300 dj_efreet_lines
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local DJ = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/dj_lib.lua")
local S = Storage.Quest.U7_4.DjinnWar

local saved

return function(t)
	QW.run(t, {
		bring = true,
		npcs = {
			Ubaid = Position(33046, 32622, 6),
			["Baa'leal"] = Position(33048, 32620, 4),
			Alesar = Position(33048, 32621, 5),
			Malor = Position(33044, 32621, 1),
			Yaman = Position(33045, 32620, 2),
		},
		setup = function(t, bot)
			saved = DJ.save(bot)
			DJ.reset(bot)
			-- an Efreet ally who finished the quest
			for _, key in ipairs({ S.Factions, S.Faction.EfreetDoor, S.EfreetFaction.Start }) do
				bot:setStorageValue(key, 1)
			end
			bot:setStorageValue(S.Faction.Greeting, 0)
			for _, key in ipairs({ S.EfreetFaction.Mission01, S.EfreetFaction.Mission02, S.EfreetFaction.Mission03 }) do
				bot:setStorageValue(key, 3)
			end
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
		steps = DJ.topicSteps("efreet", { "Ubaid", "Baa'leal", "Alesar", "Malor", "Yaman" }, {
			Ubaid = "Hail King Malor! See you on the battlefield, human worm.",
			["Baa'leal"] = "Stand down, soldier!",
			Alesar = "Finally.",
			Malor = "Farewell, human. When I have taken my rightful place I shall remember those who served me well. Even if they are only humans.",
			Yaman = "Goodbye human Bot Tester 1.",
		}),
	})
end
