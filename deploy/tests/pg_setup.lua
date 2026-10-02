-- The GM shortcuts in deploy/LION-SANCTUM-PLAYTEST.md, said by GOD's real client, part 1 of 3:
--   run.ps1 -Bots 1 -Seconds 40 pg_setup "@say /setstorage Storage.Quest.U10_80.GrimvaleQuest.AncientFeud.Questline, 8, Bot Tester 1" "@say /setstorage Storage.Quest.U10_80.GrimvaleQuest.AncientFeud.Kills, 300, Bot Tester 1" "@say /setstorage Storage.Quest.U10_80.GrimvaleQuest.AncientFeudDoors, 1, Bot Tester 1" "@say /getstorage Bot Tester 1, Storage.Quest.U10_80.GrimvaleQuest.AncientFeud.Kills" "@say /i 9691, 5" "@say /i 34017" "@say /goto Domizian" "@say /c Bot Tester 1" pg_check
-- Records GOD's and Bot Tester 1's state; part 3 checks what each command did and puts everything back.
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")

return function(t)
	local god, bot = t.player, Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	PlaytestGuideTest = {
		godHome = god:getPosition(),
		botHome = bot:getPosition(),
		godItems = AFT.snapshot(god),
		botStorages = {},
	}
	for _, key in ipairs(AFT.KEYS) do
		PlaytestGuideTest.botStorages[key] = bot:getStorageValue(key)
	end
	AFT.reset(bot)
	t.check(AncientFeud.stage(bot) == 0, "Bot Tester 1 starts without the quest")
	t.done()
end
