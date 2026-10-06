-- Part a of the crash test: deploy\tests\j02_crash.ps1 runs it (server 2 only; it kills server 2's canary.exe).
-- Engine chat J (2026-10-05), `j02-kv-saved-with-player` (LAUNCH-PLAN Quests finding (35)). Bot Tester 1 gets a boss
-- cooldown (a key) and a rope (an item), then its client logs out after the run: the logout saves both. The harness
-- then kills server 2 (no server save) and starts it again; part b checks that both came back.
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/j02_crash_lib.lua")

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
	bot:setBossCooldown(J02Crash.SAVED_BOSS, J02Crash.SAVED_UNTIL)
	local rope = J02Crash.addRope(bot, J02Crash.SAVED_TEXT)
	t.check(rope ~= nil and J02Crash.cooldown(bot, J02Crash.SAVED_BOSS) == J02Crash.SAVED_UNTIL, "the bot got the rope and the " .. J02Crash.SAVED_BOSS .. " cooldown")
	t.log("the bot's client logs out after this run (its save); then server 2 is killed and started again")
	t.done()
end
