-- Part b of the crash test of `k02-kv-savepoint` (deploy\tests\k02_crash.ps1; server 2, after the kill). The rope and the
-- boss cooldown Bot Tester 1 got before its logout came back: the logout save went through although one of the bot's
-- keys was refused by the database. (Before k02 that save failed whole: both lost.) The refused key itself was never
-- written, so it is gone with the kill (memory). Then the test trigger is dropped and the bot put back.
-- Also the way to put things back after an interrupted run: run.ps1 -Server 2 -Bots 1 -Seconds 20 k02_crash_b
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/j02_crash_lib.lua")
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/k_kv_lib.lua")

return function(t)
	KTest.dropRefusingTrigger()
	t.check(not KTest.triggerExists(), "the test trigger is gone")
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local ropes = #J02Crash.ropes(bot, J02Crash.SAVED_TEXT)
	local cooldown = J02Crash.cooldown(bot, J02Crash.SAVED_BOSS)
	t.check(ropes == 1, "after the crash the rope from before the logout is there (" .. ropes .. ")")
	t.check(cooldown == J02Crash.SAVED_UNTIL, "after the crash the " .. J02Crash.SAVED_BOSS .. " cooldown from before the logout is there (" .. tostring(cooldown) .. ")")
	t.check(bot:kv():scoped("lunaris-k02-test"):get("refused-crash") == nil, "the refused key was never written: gone with the crash")
	J02Crash.restore(t, bot)
	bot:kv():scoped("lunaris-k02-test"):remove("refused-crash")
	db.query("DELETE FROM `kv_store` WHERE `key_name` LIKE " .. db.escapeString("player." .. bot:getGuid() .. ".lunaris-k02-test.%"))
	t.done()
end
