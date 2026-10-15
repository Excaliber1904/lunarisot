-- run.ps1 -Server 2 -Seconds 60 em10_kv_held (only through deploy\tests\em_kv_held.ps1, which logs "Gold Tester" in as a real client)
-- Engine chat M, m10 (engine chat K's finding (1), with J's (48), 2026-10-14; deploy/ENGINE-NEXT-CHAT-PROMPT.md part B2):
-- the server save wrote the keys of a player whose own save had failed. A player's keys go to the database with its own
-- save (j02); the server save (SaveManager::saveAll) saves the players, then writes every key in memory (KVSQL::saveAll),
-- so a failed save's keys reached the database without that save's items and gold (a wheel gem without the gold it
-- cost), and after a failed logout save the split stayed. With m10 an owner ("player.<guid>", "account.<id>") is held
-- while its save is under way and after its last save failed, until one commits, and the server save leaves a held
-- owner's keys to it; it also leaves out the players' and accounts' keys that have not changed since their own saves
-- (J's (48): it rewrote every one, every hour).
--   H1: a key set and the bank balance changed; the test trigger refuses Gold Tester's row at that balance, so its save
--       fails: neither reaches the database.
--   H2: the server save (its own save of Gold Tester fails again): the key still not in the database without the
--       balance; another key without an owner is written as before.
--   H3: the trigger gone, the next save of Gold Tester writes both.
--   H4: a changed key of an owner no save covers (no such player online) still goes with the server save.
--   H5 (J's (48)): a key written by Gold Tester's own save and unchanged since, its row deleted by someone else (SQL):
--       the server save does not write it back.
--   H6: k02's trigger refuses a key of Gold Tester's as "the table is full": its save fails whole, and the server save,
--       which wrote nothing at all (one key failed every key of everyone), now writes the other keys; with that key gone
--       the next save of Gold Tester writes its keys.
--   The end: both triggers dropped first, every test key removed (memory and database), the balance put back.
--   Then H7's start (m10's review): the trigger again, a key set and the balance changed, the save failed; the runner
--   logs the tester out (that save fails too) and em10_kv_reload checks what an offline load reads.
-- On the engine before m10 (exe 1FE89F9C, m01-m09) H2 writes the key without the balance, H5 writes the row back and
-- H6's server save writes nothing; H1, H3 and H4 pass on both.
-- [error] lines it causes on purpose (deploy\tests\em_kv_held.ps1 allows them): MariaDB's "Query:" and "MySQL error
-- [1114]" lines of both triggers; per failed save "Error occurred during transaction", "Error occurred saving player",
-- "Failed to save player Gold Tester."; for H6 "Writing the keys failed (MySQL error 1114)" (and before m10 "Failed to
-- save key-value store.").
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/k_kv_lib.lua")
local EM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/em_lib.lua")
local SCOPE = "lunaris-k02-test" -- (k02's trigger refuses this scope's keys whose name holds "lunaris-k02-test.full")
local MARK = 7770001 -- the bank balance at which the test trigger refuses Gold Tester's row
local TRIGGER = "lunaris_m10_refuse"
local NOBODY = 999999 -- a player id no character has: an owner no save covers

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
	local nobodyPrefix = "player." .. NOBODY .. "." .. SCOPE .. "."
	local own = p:kv():scoped(SCOPE)
	local nobody = kv.scoped("player." .. NOBODY):scoped(SCOPE)
	local global = kv.scoped(SCOPE)
	local balance = p:getBankBalance()

	local function addTrigger()
		db.query("DROP TRIGGER IF EXISTS `" .. TRIGGER .. "`")
		return db.query("CREATE TRIGGER `" .. TRIGGER .. "` BEFORE UPDATE ON `players` FOR EACH ROW BEGIN "
			.. "IF NEW.`id` = " .. guid .. " AND NEW.`balance` = " .. MARK .. " THEN SIGNAL SQLSTATE 'HY000' SET MYSQL_ERRNO = 1114, MESSAGE_TEXT = 'lunaris m10 test: the table is full'; END IF; "
			.. "END")
	end
	local function dropTrigger()
		return db.query("DROP TRIGGER IF EXISTS `" .. TRIGGER .. "`")
	end

	local function putBack()
		dropTrigger()
		KTest.dropRefusingTrigger()
		for _, name in ipairs({ "kept", "clean", "full-1", "with-full" }) do
			own:remove(name)
		end
		nobody:remove("offline")
		for _, name in ipairs({ "global-1", "global-2" }) do
			global:remove(name)
		end
		local tester = EM.tester()
		if tester then
			tester:setBankBalance(balance)
			tester:save()
		end
		-- a server save without the triggers (every waiting key goes in now), then any test row left is deleted
		saveServer()
		db.query("DELETE FROM `kv_store` WHERE `key_name` LIKE " .. db.escapeString(prefix .. "%") .. " OR `key_name` LIKE " .. db.escapeString(nobodyPrefix .. "%") .. " OR `key_name` LIKE " .. db.escapeString(SCOPE .. ".%"))
	end

	local ok, err = pcall(function()
		t.check(KTest.rowsLike(prefix .. "%") == 0 and KTest.rowsLike(nobodyPrefix .. "%") == 0 and KTest.rowsLike(SCOPE .. ".%") == 0, "no test key in the database before the test")
		t.check(KTest.balanceInDb(guid) == balance, "the database holds Gold Tester's bank balance " .. balance .. " before the test")
		t.check(addTrigger() and KTest.triggerExists(TRIGGER), "the test trigger refuses Gold Tester's row at the balance " .. MARK .. " (1114)")

		-- H1: a failed save writes nothing
		own:set("kept", 1)
		p:setBankBalance(MARK)
		p:save()
		t.check(KTest.balanceInDb(guid) == balance and KTest.rows(prefix .. "kept") == 0, string.format("H1: Gold Tester's save fails at its row: neither the balance nor the key reach the database (balance %d, key rows %d)", KTest.balanceInDb(guid), KTest.rows(prefix .. "kept")))

		-- H2: the server save leaves the failed save's keys to it
		global:set("global-1", 2)
		saveServer()
		t.check(KTest.balanceInDb(guid) == balance and KTest.rows(prefix .. "kept") == 0, string.format("H2: the server save (its own save of Gold Tester failed again) does not write the key without the balance (balance %d, key rows %d)", KTest.balanceInDb(guid), KTest.rows(prefix .. "kept")))
		t.check(KTest.rows(SCOPE .. ".global-1") == 1, "H2: a key without an owner goes with the server save, as before")

		-- H3: the next good save writes both
		t.check(dropTrigger() and not KTest.triggerExists(TRIGGER), "H3: the test trigger is gone")
		p:save()
		t.check(KTest.balanceInDb(guid) == MARK and KTest.rows(prefix .. "kept") == 1, string.format("H3: the next save of Gold Tester writes both: balance %d, key rows %d", KTest.balanceInDb(guid), KTest.rows(prefix .. "kept")))

		-- H4: an owner no save covers
		nobody:set("offline", 3)
		saveServer()
		t.check(KTest.rows(nobodyPrefix .. "offline") == 1, "H4: a changed key of an owner no save covers still goes with the server save")

		-- H5 (J's (48)): a key unchanged since its owner's save is not written again
		own:set("clean", 4)
		p:save()
		t.check(KTest.rows(prefix .. "clean") == 1, "H5: Gold Tester's own save wrote its key")
		db.query("DELETE FROM `kv_store` WHERE `key_name` = " .. db.escapeString(prefix .. "clean"))
		saveServer()
		t.check(KTest.rows(prefix .. "clean") == 0, "H5: its row deleted by someone else, the server save does not write it back (it rewrote every key in memory)")

		-- H6: one key the table refuses holds back no other key at the server save
		t.check(KTest.addRefusingTrigger() and KTest.triggerExists(), "H6: k02's trigger refuses keys containing \"lunaris-k02-test.full\" (1114)")
		own:set("full-1", 5)
		own:set("with-full", 6)
		p:setBankBalance(MARK + 1)
		p:save()
		t.check(KTest.balanceInDb(guid) == MARK and KTest.rows(prefix .. "with-full") == 0, string.format("H6: Gold Tester's save with a key the table refuses fails whole (balance %d, key rows %d)", KTest.balanceInDb(guid), KTest.rows(prefix .. "with-full")))
		global:set("global-2", 7)
		saveServer()
		t.check(KTest.rows(SCOPE .. ".global-2") == 1, "H6: the server save writes the other keys (it wrote none: the refused key of one player failed everyone's)")
		t.check(KTest.rows(prefix .. "with-full") == 0, "H6: and not the failed save's keys")
		own:remove("full-1")
		p:save()
		t.check(KTest.balanceInDb(guid) == MARK + 1 and KTest.rows(prefix .. "with-full") == 1, string.format("H6: with that key gone the next save of Gold Tester writes its keys and its balance (balance %d, key rows %d)", KTest.balanceInDb(guid), KTest.rows(prefix .. "with-full")))
	end)
	if not ok then
		t.check(false, "the test ran without a Lua error: " .. tostring(err))
	end

	-- the end: put back on every path
	putBack()
	t.check(not KTest.triggerExists(TRIGGER) and not KTest.triggerExists(), "both test triggers are gone")
	t.check(KTest.balanceInDb(guid) == balance, "the database holds Gold Tester's balance " .. balance .. " again")
	t.check(KTest.rowsLike(prefix .. "%") == 0 and KTest.rowsLike(nobodyPrefix .. "%") == 0 and KTest.rowsLike(SCOPE .. ".%") == 0, "no test key left in the database")

	-- H7's start (m10's review; em10_kv_reload reads the rest after the logout): a failed save again, left failed: the
	-- trigger stays, so the logout's save fails too
	local tester = EM.tester()
	if tester and t.check(addTrigger() and KTest.triggerExists(TRIGGER), "H7: the test trigger again, for the logout") then
		tester:kv():scoped(SCOPE):set("reload", 8)
		tester:setBankBalance(MARK)
		tester:save()
		t.check(KTest.balanceInDb(guid) == balance and KTest.rows(prefix .. "reload") == 0, "H7: Gold Tester's save failed at its row again: a key changed, the balance not saved")
	end
	t.done()
end
