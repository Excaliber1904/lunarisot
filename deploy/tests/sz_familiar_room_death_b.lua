-- A familiar's clock when its master dies in a room, part 2 of 2 (sz_familiar_room_death_a has the story): Bot Tester 3
-- logged in again after dying. Everything the death changed is put back (experience, skills, magic level, stamina, soul,
-- blessings, place, familiar look and unlock, the death row) from the state file part 1 wrote, and its familiar KV keys
-- as before; the file is removed. Server 2.
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/kt_death_lib.lua")
KtDeath.FILE = os.getenv("TIBIAOT_TEST_DIR") .. "/../../logs/server2/sz_familiar_room_death_state.lua"

return function(t)
	local bot = Player("Bot Tester 3")
	local snap = KtDeath.read()
	-- (no bot yet or no state: the file stays for the next part 1 to put back)
	if not t.check(bot ~= nil and snap ~= nil and snap.died ~= nil, "Bot Tester 3 logged in again and part 1 left its state") then
		return t.done()
	end
	t.check(bot:getLevel() < snap.level or bot:getExperience() < snap.exp, string.format("the death took experience (%d -> %d)", snap.exp, bot:getExperience()))
	for _, summon in ipairs(bot:getSummons()) do
		summon:remove()
	end
	if FamiliarTimer then
		FamiliarTimer.stop(bot:getId())
	end
	KtDeath.putBack(t, bot, snap)
	local keys = snap.familiarKeys or {}
	t.check(#bot:getSummons() == 0 and bot:kv():get("familiar-time-left") == (keys.left or nil) and bot:kv():get("familiar-summon-time") == (keys.untilTime or nil),
		"no familiar, its KV keys as before")
	t.done()
end
