-- Part b of the crash test (deploy\tests\j02_crash.ps1; server 2, after the first kill). Both things Bot Tester 1 got
-- before its logout came back: the rope (items were always saved at logout) and the boss cooldown (a key: before j02
-- it waited for the server save and was lost). Then, for the second kill, the bot gets another cooldown and another
-- rope and stays online: the harness kills server 2 before any save; part c checks both are gone (the same way).
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/j02_crash_lib.lua")

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local ropes = #J02Crash.ropes(bot, J02Crash.SAVED_TEXT)
	local cooldown = J02Crash.cooldown(bot, J02Crash.SAVED_BOSS)
	t.check(ropes == 1, "after the crash the rope from before the logout is there (" .. ropes .. ")")
	t.check(cooldown == J02Crash.SAVED_UNTIL, "after the crash the " .. J02Crash.SAVED_BOSS .. " cooldown from before the logout is there (" .. tostring(cooldown) .. ")")

	bot:setBossCooldown(J02Crash.ONLINE_BOSS, J02Crash.ONLINE_UNTIL)
	local rope = J02Crash.addRope(bot, J02Crash.ONLINE_TEXT)
	t.check(rope ~= nil and J02Crash.cooldown(bot, J02Crash.ONLINE_BOSS) == J02Crash.ONLINE_UNTIL, "online: the bot got another rope and the " .. J02Crash.ONLINE_BOSS .. " cooldown")
	t.log("server 2 is killed now, with the bot online (nothing saved since its login)")
	t.done()
end
