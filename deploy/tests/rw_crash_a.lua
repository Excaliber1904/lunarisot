-- Part a of the daily reward's crash test: deploy\tests\rw_claim_crash.ps1 runs it (server 2 only; it kills server 2's
-- canary.exe). Bot Tester 3: its state is kept in a file, an open day (the lane at day 6, streak 4) is SAVED (the
-- baseline), then it claims two training swords at a shrine while online. The harness kills server 2 right after this
-- run, before any save: part b must find neither the swords nor the "claimed" mark nor the next day.
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rw_crash_lib.lua")

return function(t)
	local bot = Player("Bot Tester 3")
	if not t.check(bot ~= nil, "Bot Tester 3 is online") then
		return t.done()
	end
	if not t.check(RwCrash.swords(bot) == 0, "no training sword in the bot's Store inbox (else: run rw_crash_c to put it back)") then
		return t.done()
	end
	if not t.check(RwCrash.saveOriginal(bot), "the bot's state is kept in " .. RwCrash.FILE) then
		return t.done()
	end
	RwCrash.openDay(bot)
	bot:save()
	local spot = RwCrash.besideShrine(bot)
	if not t.check(spot ~= nil, "a free square beside a reward shrine") then
		return t.done()
	end
	bot:teleportTo(spot)
	RwCrash.claim(bot)
	local s = RwCrash.state(bot)
	t.check(s.swords == 2 and s.taken and s.day == RwCrash.DAY + 1 and s.streak == RwCrash.STREAK + 1,
		string.format("online: the claim gave 2 swords (%d), the mark (%s), day %d, streak %d", s.swords, tostring(s.taken), s.day, s.streak))
	t.log("server 2 is killed now, with the bot online (nothing saved since the claim)")
	t.done()
end
