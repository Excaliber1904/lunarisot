-- Tool: a rescue step run by hand (run.ps1 p0e_bot_rescue), not a check: no runner calls it (R1, 2026-10-16).
-- P0-E helper: brings Bot Tester 1 back to its town's temple at once (if a test left it somewhere dangerous) and says
-- where it was and how it is.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Seconds 10 p0e_bot_rescue
return function(t)
	local bot = Player("Bot Tester 1")
	if not bot then
		t.log("Bot Tester 1 is not online")
		return t.done()
	end
	local was = bot:getPosition()
	local temple = bot:getTown():getTemplePosition()
	bot:teleportTo(temple, false)
	t.log(string.format("Bot Tester 1 was at %s with %d/%d health; now at %s", was:toString(), bot:getHealth(), bot:getMaxHealth(), bot:getPosition():toString()))
	t.check(bot:getPosition() == temple, "Bot Tester 1 is in its temple")
	t.done()
end
