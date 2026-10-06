-- Part d of the Cyclopedia title test (see j03_titles_a's header): after the login, state 3's titles: all 21 class
-- titles (Ink Eraser too), Executioner, and every Bosstiary title with Boss Executioner. Then the bot is put back:
-- its kill counts and titles as part a recorded them (its logout saves them; part e checks after the next login).
-- Also the way to put the bot back after an interrupted run (same server run): run.ps1 -Server 2 -Bots 1 -Seconds 20 j03_titles_d
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/j03_titles_lib.lua")

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil and J03T.orig ~= nil, "Bot Tester 1 is online and part a recorded its state") then
		return t.done()
	end
	for _, name in pairs(J03T.CLASS_TITLES) do
		t.check(J03T.has(bot, name), name .. ": unlocked (its class completed)")
	end
	for _, name in ipairs(J03T.BOSS_TITLES) do
		t.check(J03T.has(bot, name), name .. ": unlocked")
	end
	J03T.restore(t, bot)
	J03T.done = true
	t.done()
end
