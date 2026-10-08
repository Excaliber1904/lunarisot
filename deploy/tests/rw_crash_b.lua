-- Part b of the daily reward's crash test (deploy\tests\rw_claim_crash.ps1; server 2, after the first kill, which hit
-- the bot online right after its claim). Neither the reward nor its mark survived: no sword, the day still open, the
-- lane and the streak as saved before the claim. Then the bot claims again and its client logs out after the run (its
-- save); the harness kills server 2 after that logout (no server save); part c must find all of it.
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rw_crash_lib.lua")

return function(t)
	local bot = Player("Bot Tester 3")
	if not t.check(bot ~= nil, "Bot Tester 3 is online") then
		return t.done()
	end
	local s = RwCrash.state(bot)
	t.check(s.swords == 0 and not s.taken and s.day == RwCrash.DAY and s.streak == RwCrash.STREAK,
		string.format("after the crash: neither the reward nor its mark (swords %d, taken %s, day %d, streak %d)", s.swords, tostring(s.taken), s.day, s.streak))
	local spot = RwCrash.besideShrine(bot)
	if not t.check(spot ~= nil, "a free square beside a reward shrine") then
		return t.done()
	end
	bot:teleportTo(spot)
	RwCrash.claim(bot)
	s = RwCrash.state(bot)
	t.check(s.swords == 2 and s.taken, "online: the claim again (2 swords, the mark)")
	t.log("the bot's client logs out after this run (its save); then server 2 is killed and started again")
	t.done()
end
