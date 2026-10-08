-- The daily reward's claim against a second database connection (the reward wall chat, 2026-10-07; CLAUDE.md section 4,
-- races). deploy\tests\rw_claim_race.ps1 starts the locker (rw_claim_race_locker.php), which holds Bot Tester 3's
-- player_storage rows in an open transaction while the game claims and saves. The claim lives in the player's memory
-- (the reward, the Instant Reward Access, the "claimed" mark, the lane's day, the streak) and the player's save writes
-- all of it in one transaction: the save waits behind the lock, then the database holds the reward and its mark
-- together. No second claim gets in meanwhile (the game thread waits with the save), and one right after is refused.
-- Server 2. Run: deploy\tests\rw_claim_race.ps1
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rw_crash_lib.lua")

return function(t)
	local bot = Player("Bot Tester 3")
	if not t.check(bot ~= nil, "Bot Tester 3 is online") then
		return t.done()
	end
	if not t.check(not RwCrash.leftover(), "no interrupted run's state is left (else: run rw_crash_c to put the bot back)") then
		return t.done()
	end
	if not t.check(RwCrash.saveOriginal(bot), "the bot's state is kept in " .. RwCrash.FILE) then
		return t.done()
	end
	local guid = bot:getGuid()
	local function signal()
		local rid = db.storeQuery("SELECT `value` FROM `tibiaot_test_signal` WHERE `name` = 'rwclaim'")
		if not rid then
			return ""
		end
		local value = Result.getString(rid, "value")
		Result.free(rid)
		return value
	end
	local function finish(t)
		local b = Player("Bot Tester 3")
		if b then
			RwCrash.restore(t, b)
		end
		db.query("UPDATE `tibiaot_test_signal` SET `value` = 'done' WHERE `name` = 'rwclaim'")
		t.after(1500, function(t)
			db.query("DELETE FROM `tibiaot_test_signal` WHERE `name` = 'rwclaim'")
			t.done()
		end)
	end

	local spot = RwCrash.besideShrine(bot)
	if not t.check(spot ~= nil, "a free square beside a reward shrine") then
		return finish(t)
	end
	bot:teleportTo(spot)
	RwCrash.openDay(bot)
	bot:save()
	-- (the training swords the bot has in the database before the claim: the claim adds 2 to them)
	local swordsBefore = 0
	local countId = db.storeQuery("SELECT COUNT(*) AS `n` FROM `player_items` WHERE `player_id` = " .. guid .. " AND `itemtype` = " .. RwCrash.SWORD)
	if countId then
		swordsBefore = Result.getNumber(countId, "n")
		Result.free(countId)
	end
	db.query("CREATE TABLE IF NOT EXISTS `tibiaot_test_signal` (`name` VARCHAR(32) NOT NULL PRIMARY KEY, `value` VARCHAR(64) NOT NULL DEFAULT '')")
	db.query("REPLACE INTO `tibiaot_test_signal` (`name`, `value`) VALUES ('rwclaim', 'ready:" .. guid .. "')")

	local tries = 0
	local function waitLocked(t)
		if signal() ~= "locked" then
			tries = tries + 1
			if tries > 200 then
				t.check(false, "the locker held the bot's rows within 20 s")
				return finish(t)
			end
			return t.after(100, waitLocked)
		end
		local b = Player("Bot Tester 3")
		RwCrash.claim(b)
		local s = RwCrash.state(b)
		t.check(s.swords == 2 and s.taken, "online: the claim (2 swords, the mark) while the bot's rows are held")
		-- the player's save: it waits behind the locker's transaction, then writes everything at once
		b:save()
		local stored, swords = nil, 0
		local rid = db.storeQuery("SELECT `value` FROM `player_storage` WHERE `player_id` = " .. guid .. " AND `key` = " .. DailyReward.storages.avoidDouble)
		if rid then
			stored = Result.getNumber(rid, "value")
			Result.free(rid)
		end
		-- (the Store inbox is an inventory slot, saved with the player's items: player_items; player_inboxitems is the
		-- depot's mail inbox)
		rid = db.storeQuery("SELECT COUNT(*) AS `n` FROM `player_items` WHERE `player_id` = " .. guid .. " AND `itemtype` = " .. RwCrash.SWORD)
		if rid then
			swords = Result.getNumber(rid, "n")
			Result.free(rid)
		end
		local released = signal()
		t.check(released == "released:1", "the save waited behind the second connection's lock (" .. released .. ")")
		t.check(stored == DailyReward.cycleStart() and swords == swordsBefore + 2,
			string.format("after the lock: the database holds the reward and its mark together (mark %s, swords %d, %d before)", tostring(stored), swords, swordsBefore))
		RwCrash.claim(b)
		t.check(RwCrash.swords(b) == 2, "a claim right after is refused (" .. RwCrash.swords(b) .. " swords)")
		finish(t)
	end
	t.after(100, waitLocked)
end
