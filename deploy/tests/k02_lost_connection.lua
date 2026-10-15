-- engine-suite.ps1 runs it (it starts deploy\tests\k02_kill_slow_insert.php first, the second connection that cuts
-- Canary's); by hand: start that script, then run.ps1 -Server 2 -Bots 1 -Seconds 90 k02_lost_connection
-- Engine chat K (2026-10-07), `k02-kv-savepoint` (the review of 2026-10-07, its finding 3): the keys' savepoint is
-- released after they went in, and that RELEASE was not checked. When the database connection is lost during the keys'
-- INSERT, the server rolls the save's transaction back; Canary reconnects (MYSQL_OPT_RECONNECT, retryQuery) and runs the
-- INSERT again on the new connection, outside any transaction; the RELEASE then fails (the savepoint is gone), and so the
-- save counted as done: the player's row and the DELETE of a removed key were lost with the old transaction, while the
-- key's removal counted as written and was never sent again (its row stays, the key comes back at the next start). With
-- the check the save fails, and the next save writes all of it.
--   0. Bot Tester 1: a key "gone" in the database. A test trigger makes the INSERT of the key "slow" sleep 4 s.
--   1. "gone" removed, "slow" set, the bank balance + 1; the save: while the INSERT sleeps, the second connection cuts
--      Canary's. Checked: Canary is on a new connection; the player's row did not change (rolled back with the old one).
--   2. The trigger dropped; the next save: the row of "gone" is deleted and the balance + 1 is in the database.
--   3. Put back on every path: the trigger dropped, the test keys removed, the balance back.
-- [error] lines (engine-suite.ps1 allows these): MariaDB's "Query:" lines and "MySQL error [2013]" (the lost
-- connection), "[2006]" (the reconnect refused once inside a transaction), "[1305]" (RELEASE without its savepoint);
-- then "The keys' savepoint is gone" through "Error occurred during transaction", "Error occurred saving player" and
-- "Failed to save player Bot Tester 1.".
-- (Engine chat M, 2026-10-15, m12: Canary no longer reconnects inside a transaction. At the cut the INSERT fails, and the
-- save with it ("The connection was lost inside a transaction", "Writing the keys failed (MySQL error 2013)", the
-- rollback's "Message:" line); the next query outside it reconnects. The checks are the same.)
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/k_kv_lib.lua")

local SCOPE = "lunaris-k02-test"
local SLOW_TRIGGER = "lunaris_k02_slow"

local function connectionId()
	return KTest.count("SELECT CONNECTION_ID() AS `n`")
end

return function(t)
	if not KTest.onServer2(t) then
		return t.done()
	end
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local guid = bot:getGuid()
	local prefix = "player." .. guid .. "." .. SCOPE .. "."
	local kv = bot:kv():scoped(SCOPE)
	local balance = bot:getBankBalance()

	local function putBack()
		db.query("DROP TRIGGER IF EXISTS `" .. SLOW_TRIGGER .. "`")
		kv:remove("gone")
		kv:remove("slow")
		bot:setBankBalance(balance)
		bot:save()
		db.query("DELETE FROM `kv_store` WHERE `key_name` LIKE " .. db.escapeString(prefix .. "%"))
	end

	local ok, err = pcall(function()
		t.check(KTest.rowsLike(prefix .. "%") == 0, "no test key in the database before the test")
		t.check(KTest.balanceInDb(guid) == balance, "the database holds the bot's bank balance " .. balance .. " before the test")

		-- 0. a key to remove, and the trigger that holds the INSERT of "slow"
		kv:set("gone", 1)
		bot:save()
		t.check(KTest.rows(prefix .. "gone") == 1, "the key to remove is in the database")
		db.query("DROP TRIGGER IF EXISTS `" .. SLOW_TRIGGER .. "`")
		-- (4.002 s: while it sleeps, MariaDB's process list shows the trigger's own statement, "DO SLEEP(4.002)", which
		-- k02_kill_slow_insert.php looks for; no other statement sleeps that long)
		db.query("CREATE TRIGGER `" .. SLOW_TRIGGER .. "` BEFORE INSERT ON `kv_store` FOR EACH ROW BEGIN IF NEW.`key_name` LIKE '%lunaris-k02-test.slow%' THEN DO SLEEP(4.002); END IF; END")
		t.check(KTest.triggerExists(SLOW_TRIGGER), "the test trigger holds every INSERT of the key \"slow\" for 4 s")

		-- 1. the save that loses its connection
		local before = connectionId()
		kv:remove("gone")
		kv:set("slow", 1)
		bot:setBankBalance(balance + 1)
		local started = os.time()
		bot:save()
		local after = connectionId()
		t.log("the save took about " .. (os.time() - started) .. " s; database connection " .. before .. " before it, " .. after .. " after it")
		t.check(after ~= before and after > 0, "the connection was cut during the save, and Canary reconnected (was the killer running?)")
		t.check(KTest.balanceInDb(guid) == balance, "the save's player row did not reach the database (rolled back with the lost connection)")

		-- 2. the next save writes all of it
		db.query("DROP TRIGGER IF EXISTS `" .. SLOW_TRIGGER .. "`")
		bot:save()
		t.check(KTest.balanceInDb(guid) == balance + 1, "the next save wrote the player's row: balance " .. KTest.balanceInDb(guid))
		t.check(KTest.rows(prefix .. "gone") == 0, "the removal whose DELETE was lost with the connection was sent again: its row is gone (without the check it stays for good)")
		t.check(kv:get("gone") == nil, "the key reads as removed")
	end)
	if not ok then
		t.check(false, "the test ran without a Lua error: " .. tostring(err))
	end

	-- 3. put back on every path
	putBack()
	t.check(not KTest.triggerExists(SLOW_TRIGGER), "the test trigger is gone")
	t.check(KTest.balanceInDb(guid) == balance, "the database holds the bot's balance " .. balance .. " again")
	t.check(KTest.rowsLike(prefix .. "%") == 0, "no test key left in the database")
	t.done()
end
