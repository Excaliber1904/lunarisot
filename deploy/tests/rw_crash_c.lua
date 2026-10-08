-- Part c of the daily reward's crash test (deploy\tests\rw_claim_crash.ps1; server 2, after the second kill, which came
-- after the bot's logout saved its claim). All of it survived: the swords, the mark, the next day, the streak. Then the
-- bot is put back (no test sword, its daily reward state and place from before; its logout saves that).
-- Also the way to put the bot back after an interrupted run: run.ps1 -Server 2 -Bots 3 -Seconds 20 rw_crash_c
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rw_crash_lib.lua")

return function(t)
	local bot = Player("Bot Tester 3")
	if not t.check(bot ~= nil, "Bot Tester 3 is online") then
		return t.done()
	end
	local s = RwCrash.state(bot)
	t.check(s.swords == 2 and s.taken and s.day == RwCrash.DAY + 1 and s.streak == RwCrash.STREAK + 1,
		string.format("after a save and a crash: the reward and its mark together (swords %d, taken %s, day %d, streak %d)", s.swords, tostring(s.taken), s.day, s.streak))
	RwCrash.restore(t, bot)
	t.done()
end
