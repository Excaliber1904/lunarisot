-- Part a of the crash test of `k02-kv-savepoint` (deploy\tests\k02_crash.ps1 runs it; server 2 only: it kills server 2).
-- Engine chat K (2026-10-07), LAUNCH-PLAN finding (60): Bot Tester 1 gets a boss cooldown (a key), a rope (an item) and a
-- key the database refuses (the test trigger of k_kv_lib.lua, as strict mode refuses a key it can't hold); its client
-- then logs out after the run, and the harness kills server 2 (no server save) and starts it again. Part b checks that
-- the rope and the cooldown came back: the logout save went through with the refused key present. Before k02 that
-- logout save failed whole, and everything since the bot's last save was lost.
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/j02_crash_lib.lua")
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/k_kv_lib.lua")

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local clean = J02Crash.cooldown(bot, J02Crash.SAVED_BOSS) == 0 and J02Crash.cooldown(bot, J02Crash.ONLINE_BOSS) == 0
		and #J02Crash.ropes(bot, J02Crash.SAVED_TEXT) + #J02Crash.ropes(bot, J02Crash.ONLINE_TEXT) == 0
	if not t.check(clean, "the bot has neither test cooldown nor a test rope (else: run j02_crash_c to put it back)") then
		return t.done()
	end
	if not t.check(KTest.addRefusingTrigger() and KTest.triggerExists(), "the test trigger refuses keys containing \"lunaris-k02-test.refused\"") then
		KTest.dropRefusingTrigger()
		return t.done()
	end
	bot:kv():scoped("lunaris-k02-test"):set("refused-crash", 1)
	bot:setBossCooldown(J02Crash.SAVED_BOSS, J02Crash.SAVED_UNTIL)
	local rope = J02Crash.addRope(bot, J02Crash.SAVED_TEXT)
	t.check(rope ~= nil and J02Crash.cooldown(bot, J02Crash.SAVED_BOSS) == J02Crash.SAVED_UNTIL, "the bot got the rope and the " .. J02Crash.SAVED_BOSS .. " cooldown, beside a key the database refuses")
	t.log("the bot's client logs out after this run (its save); then server 2 is killed and started again")
	t.done()
end
