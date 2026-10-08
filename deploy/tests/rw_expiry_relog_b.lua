-- The rewards that last 7 days, across a save and a real login; the second half (rw_expiry_relog_a has the story):
-- Bot Tester 3 has just logged in again. Its day-5 items kept their expiry and look text through the save, and the
-- boost's two KV keys were saved with it (their kv_store rows: the login's removal is saved only at the next save);
-- the login took the expired training sword and the boost's 20 unused minutes (15 bought ones stay) and both keys.
-- Then everything is put back, and the state file with it. Server 2.
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rw_crash_lib.lua")
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rw_expiry_relog_lib.lua")

return function(t)
	local state = RwExpiryRelogLib.read()
	local p = Player("Bot Tester 3")
	-- (no bot yet or no state: the file stays for the next first half to put back)
	if not t.check(p ~= nil and state ~= nil and state.ready == true, "Bot Tester 3 is online and the first half left its state") then
		return t.done()
	end
	local ok, err = pcall(function()
		local key = DailyReward.expiryKey
		local kept, swords = 0, 0
		for _, item in ipairs(RwCrash.inboxSince(p, state.since)) do
			if item:getId() == 28540 then
				swords = swords + 1
			end
			for _, want in ipairs(state.five) do
				if item:getId() == want.id and item:getCustomAttribute(key) == want.expires and tostring(item:getAttribute(ITEM_ATTRIBUTE_DESCRIPTION)) == want.look then
					kept = kept + 1
					break
				end
			end
		end
		t.check(kept == #state.five, "after the save and the login the day-5 items keep their expiry and look text (" .. kept .. " of " .. #state.five .. ")")
		local saved = 0
		local rid = db.storeQuery("SELECT COUNT(*) AS `n` FROM `kv_store` WHERE `key_name` IN ("
			.. db.escapeString("player." .. p:getGuid() .. ".daily-reward-xp-boost") .. ", "
			.. db.escapeString("player." .. p:getGuid() .. ".daily-reward-xp-boost-expires") .. ")")
		if rid then
			saved = Result.getNumber(rid, "n")
			Result.free(rid)
		end
		t.check(saved == 2, "the boost's two KV keys were saved with the bot at its logout (" .. saved .. " rows)")
		t.check(swords == 0, "the login took the expired training sword from the inbox (" .. swords .. " left)")
		t.check(p:getXpBoostTime() == 15 * 60 and p:kv():get("daily-reward-xp-boost") == nil and p:kv():get("daily-reward-xp-boost-expires") == nil,
			"the login took the boost's 20 unused minutes and kept the 15 bought ones (" .. p:getXpBoostTime() .. " s)")
	end)
	if not ok then
		t.check(false, "error: " .. tostring(err))
	end
	RwExpiryRelogLib.putBack(p, state)
	t.check(p:getXpBoostTime() == state.boostTime and p:getPreyCards() == state.prey and RwExpiryRelogLib.read() == nil,
		"Bot Tester 3's XP boost and wildcards are as before, and the state file is gone")
	t.after(1600, function(t)
		t.check(RwExpiryRelogLib.home(state), "Bot Tester 3 is back in a protection zone")
		t.done()
	end)
end
