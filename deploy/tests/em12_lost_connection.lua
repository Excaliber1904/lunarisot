-- run.ps1 -Server 2 -Seconds 60 em12_lost_connection (only through deploy\tests\em_kv_held.ps1 -LostConnection, which starts
-- deploy\tests\em12_kill_slow_save.php, the second connection that cuts Canary's, just before it)
-- Engine chat M, m12 (engine chat J's finding (46), 2026-10-14; deploy/ENGINE-NEXT-CHAT-PROMPT.md part B3): a database
-- connection lost inside a transaction. Canary reconnects (MYSQL_OPT_RECONNECT, with a retry a second later: MariaDB's
-- client refuses the first reconnect inside a transaction), so the statement and the rest of the save ran on the new
-- connection in autocommit, one by one, while the server had rolled back what came before: the save's rollback undid
-- nothing. k02 checks its keys' savepoint (k02_lost_connection: the cut during the keys); this is the cut at the save's
-- first statement, the player's row. With m12 no reconnect inside a transaction: the statement fails, the save fails
-- whole, and the next save writes it all.
--   L1: a test trigger makes the UPDATE of Gold Tester's row at one balance sleep 4 s, and k02's trigger refuses a key
--       of the save as "the table is full"; the save: while the UPDATE sleeps, the second connection cuts Canary's.
--       Checked: Canary is on a new connection; the balance did not reach the database (before m12 the UPDATE ran
--       again in autocommit, and the refused key failed the save after it: the balance without the keys).
--   L2: the triggers dropped, the refused key gone: the next save writes the balance and the key.
--   The end: both triggers dropped first, the test keys removed (memory and database), the balance put back.
-- On the engine before m12 (m01-m11) L1's balance is in the database; L2 passes on both.
-- [error] lines it causes on purpose (deploy\tests\em_kv_held.ps1 allows them): MariaDB's "Query:" lines, "MySQL error
-- [2013]" (the lost connection), with m12 "The connection was lost inside a transaction", the rollback's "Message:"
-- line, "Error occurred during transaction", "Error occurred saving player", "Failed to save player Gold Tester."; before
-- m12 "MySQL error [2006]" (the refused reconnect), k02's 1114 lines and "Writing the keys failed".
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/k_kv_lib.lua")
local EM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/em_lib.lua")
local SCOPE = "lunaris-k02-test"
local MARK = 7770002 -- the bank balance at which the test trigger holds Gold Tester's row
local SLOW = "lunaris_m12_slow"

local function connectionId()
	return KTest.count("SELECT CONNECTION_ID() AS `n`")
end

return function(t)
	if not KTest.onServer2(t) then
		return t.done()
	end
	local p = EM.tester()
	if not t.check(p ~= nil, "Gold Tester is online (the runner's client)") then
		return t.done()
	end
	local guid = p:getGuid()
	local prefix = "player." .. guid .. "." .. SCOPE .. "."
	local own = p:kv():scoped(SCOPE)
	local balance = p:getBankBalance()

	local function putBack()
		db.query("DROP TRIGGER IF EXISTS `" .. SLOW .. "`")
		KTest.dropRefusingTrigger()
		own:remove("lost")
		own:remove("full-lost")
		local tester = EM.tester()
		if tester then
			tester:setBankBalance(balance)
			tester:save()
		end
		db.query("DELETE FROM `kv_store` WHERE `key_name` LIKE " .. db.escapeString(prefix .. "%"))
	end

	local ok, err = pcall(function()
		t.check(KTest.rowsLike(prefix .. "%") == 0, "no test key in the database before the test")
		t.check(KTest.balanceInDb(guid) == balance, "the database holds Gold Tester's bank balance " .. balance .. " before the test")
		db.query("DROP TRIGGER IF EXISTS `" .. SLOW .. "`")
		-- (4.004 s: while it sleeps the process list shows its statement, "DO SLEEP(4.004)", which em12_kill_slow_save.php
		-- looks for)
		db.query("CREATE TRIGGER `" .. SLOW .. "` BEFORE UPDATE ON `players` FOR EACH ROW BEGIN IF NEW.`id` = " .. guid .. " AND NEW.`balance` = " .. MARK .. " THEN DO SLEEP(4.004); END IF; END")
		t.check(KTest.triggerExists(SLOW) and KTest.addRefusingTrigger() and KTest.triggerExists(), "the test triggers: Gold Tester's row held 4 s at the balance " .. MARK .. ", and k02's (1114 for a \"full\" key)")

		-- L1: the save that loses its connection at its first statement
		own:set("lost", 1)
		own:set("full-lost", 2)
		p:setBankBalance(MARK)
		local before = connectionId()
		local started = os.time()
		p:save()
		local after = connectionId()
		t.log("the save took about " .. (os.time() - started) .. " s; database connection " .. before .. " before it, " .. after .. " after it")
		t.check(after ~= before and after > 0, "L1: the connection was cut during the save, and Canary is on a new one (was the killer running?)")
		t.check(KTest.balanceInDb(guid) == balance, string.format("L1: the save whose connection was lost wrote nothing: the balance stays %d (%d), it ran no statement outside its transaction", balance, KTest.balanceInDb(guid)))
		t.check(KTest.rows(prefix .. "lost") == 0, "L1: nor its key")

		-- L2: the next save writes it all
		db.query("DROP TRIGGER IF EXISTS `" .. SLOW .. "`")
		KTest.dropRefusingTrigger()
		own:remove("full-lost")
		p:save()
		t.check(KTest.balanceInDb(guid) == MARK and KTest.rows(prefix .. "lost") == 1, string.format("L2: the next save writes the balance (%d) and the key (rows %d)", KTest.balanceInDb(guid), KTest.rows(prefix .. "lost")))
	end)
	if not ok then
		t.check(false, "the test ran without a Lua error: " .. tostring(err))
	end

	-- the end: put back on every path
	putBack()
	t.check(not KTest.triggerExists(SLOW) and not KTest.triggerExists(), "both test triggers are gone")
	t.check(KTest.balanceInDb(guid) == balance, "the database holds Gold Tester's balance " .. balance .. " again")
	t.check(KTest.rowsLike(prefix .. "%") == 0, "no test key left in the database")
	t.done()
end
