-- A player's corpse text on a real death, part 2 of 2 (kt_corpse_death_a has the story): Bot Tester 3 logged in again
-- after dying. Everything the death changed is put back (experience, skills, magic level, stamina, soul, place, the
-- death row) from the state file part 1 wrote, and checked against it; the file is removed. Server 2.
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/kt_death_lib.lua")

return function(t)
	local bot = Player("Bot Tester 3")
	local snap = KtDeath.read()
	-- (no bot yet or no state: the file stays for the next part 1 to put back)
	if not t.check(bot ~= nil and snap ~= nil and snap.died ~= nil, "Bot Tester 3 logged in again and part 1 left its state") then
		return t.done()
	end
	t.check(bot:getLevel() < snap.level or bot:getExperience() < snap.exp, string.format("the death took experience (%d -> %d)", snap.exp, bot:getExperience()))
	KtDeath.putBack(t, bot, snap)
	t.done()
end
