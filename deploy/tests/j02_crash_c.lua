-- Part c of the crash test (deploy\tests\j02_crash.ps1; server 2, after the second kill, which hit the bot online).
-- What the bot got while online is lost, the item and the key alike (nothing was saved since its login); what it had at
-- its last logout is still there. Then the bot is put back: no test rope, no test cooldown (its logout saves that).
-- Also the way to put the bot back after an interrupted run: run.ps1 -Server 2 -Bots 1 -Seconds 20 j02_crash_c
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/j02_crash_lib.lua")

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local onlineRopes = #J02Crash.ropes(bot, J02Crash.ONLINE_TEXT)
	local onlineCooldown = J02Crash.cooldown(bot, J02Crash.ONLINE_BOSS)
	t.check(onlineRopes == 0, "the rope got while online is lost with the crash (" .. onlineRopes .. ")")
	t.check(onlineCooldown == 0, "the " .. J02Crash.ONLINE_BOSS .. " cooldown got while online is lost the same way (" .. tostring(onlineCooldown) .. ")")
	t.check(#J02Crash.ropes(bot, J02Crash.SAVED_TEXT) == 1 and J02Crash.cooldown(bot, J02Crash.SAVED_BOSS) == J02Crash.SAVED_UNTIL, "what the bot had at its last logout is still there")
	J02Crash.restore(t, bot)
	t.done()
end
