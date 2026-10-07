-- run.ps1 -Server 2 -Bots 1 -Seconds 60 k02_kv_savepoint   (deploy\tests\engine-suite.ps1 runs it and checks the log)
-- Engine chat K (2026-10-07), `k02-kv-savepoint` (LAUNCH-PLAN finding (60)): a key that passes KVStore::set but that the
-- database still refuses (here a test trigger answers MariaDB's own "data too long", 1406, for every key containing
-- "lunaris-k02-test.refused") must never fail the rest of a save. With k02 the keys go in behind a savepoint: a refused part
-- is undone alone and split until the refused key is alone; the others go in, the refused one stays in memory and is
-- tried again at the next save. Before k02 the player's whole save failed (j02), and the server save wrote none of its
-- keys. Only a key's own refusal is isolated: any other error (the trigger answers "the table is full", 1114, for keys
-- containing "lunaris-k02-test.full") fails the whole save, as before, so the items and the keys stay together (the
-- review of 2026-10-07: isolated, a full disk had committed the items without the keys).
--   1. Bot Tester 1: a key removed, two good keys and a refused one, its bank balance + 1; its save: the balance, both good
--      keys and the removal in the database, the refused key not (still in memory).
--   2. The same save once more: the refused key is tried again and refused again, the rest goes on.
--   3. A key the table refuses for another reason ("full"): the whole save fails (balance and keys stay as before); once
--      that key is gone, the next save writes it all.
--   4. Six refused keys among 4,000 good ones: every good key goes in (before the review: one budget of 32 splits for all
--      refused keys, used up by about three; a range of good keys then waited for the next save).
--   5. The server save: a global refused key holds back no other; a global "full" key fails it whole, and once it is gone
--      the next server save writes the rest.
--   6. Put back on every path: the trigger dropped first, then every test key removed (memory and database), the balance.
-- (player:save() answers true for an online player whatever the save did: the checks read the database.)
-- [error] lines with k02 (engine-suite.ps1 allows these): per refused statement MariaDB's "Query:" and "MySQL error
-- [1406]" / "MySQL error [1114]" lines; "[KVSQL] - The database refused the key ..." per refused key and save;
-- "[IOLoginData::savePlayer] - Some of Bot Tester 1's keys were not saved" per such save of the bot; for each failed save
-- (step 3, step 5) "Writing the keys failed (MySQL error 1114)" through "Error occurred during transaction", then "Error
-- occurred saving player" and "Failed to save player Bot Tester 1." (step 3), or "Failed to save key-value store." (the
-- server saves of steps 5: also the one with a refused key, which returns false).
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/k_kv_lib.lua")

local SCOPE = "lunaris-k02-test"
local MANY = 4000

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
	local global = KV.scoped(SCOPE)
	local balance = bot:getBankBalance()
	local refusedMany = { "refused-m1", "refused-m2", "refused-m3", "refused-m4", "refused-m5", "refused-m6" }

	local function putBack()
		KTest.dropRefusingTrigger()
		for _, name in ipairs({ "gone", "a", "refused-1", "b", "c", "full-1" }) do
			kv:remove(name)
		end
		for i = 1, MANY do
			kv:remove("many.k" .. i)
		end
		for _, name in ipairs(refusedMany) do
			kv:remove(name)
		end
		for _, name in ipairs({ "good", "refused-global", "full-global", "good-2" }) do
			global:remove(name)
		end
		bot:setBankBalance(balance)
		bot:save()
		-- a server save without the trigger (everyone's waiting keys go in now), then any test row left is deleted
		saveServer()
		db.query("DELETE FROM `kv_store` WHERE `key_name` LIKE " .. db.escapeString(prefix .. "%") .. " OR `key_name` LIKE " .. db.escapeString(SCOPE .. ".%"))
	end

	local ok, err = pcall(function()
		t.check(KTest.rowsLike(prefix .. "%") == 0 and KTest.rowsLike(SCOPE .. ".%") == 0, "no test key in the database before the test")
		t.check(KTest.balanceInDb(guid) == balance, "the database holds the bot's bank balance " .. balance .. " before the test")
		kv:set("gone", 9)
		bot:save()
		t.check(KTest.rows(prefix .. "gone") == 1, "a key to remove in step 1 is in the database")
		t.check(KTest.addRefusingTrigger() and KTest.triggerExists(), "the test trigger refuses keys containing \"lunaris-k02-test.refused\" (1406) and \"lunaris-k02-test.full\" (1114)")

		-- 1. a removal, two good keys and a refused one in the bot's save
		kv:remove("gone")
		kv:set("a", 1)
		kv:set("refused-1", 2)
		kv:set("b", 3)
		bot:setBankBalance(balance + 1)
		bot:save()
		t.check(KTest.balanceInDb(guid) == balance + 1, "the bot's save reached the database with a refused key among its keys (balance " .. KTest.balanceInDb(guid) .. ")")
		t.check(KTest.rows(prefix .. "a") == 1 and KTest.rows(prefix .. "b") == 1, "both good keys beside the refused one are in the database")
		t.check(KTest.rows(prefix .. "gone") == 0 and kv:get("gone") == nil, "the removal undone with the refused part went in with its own part: the row is gone")
		t.check(KTest.rows(prefix .. "refused-1") == 0, "the refused key is not in the database")
		t.check(kv:get("refused-1") == 2, "the refused key is still in memory (tried again at the next save)")

		-- 2. the next save tries it again, and goes on again
		kv:set("b", 4)
		bot:setBankBalance(balance + 2)
		bot:save()
		-- (a forced load reads the database's value)
		t.check(KTest.balanceInDb(guid) == balance + 2 and KTest.rows(prefix .. "b") == 1 and kv:get("b", true) == 4, "the next save goes on too: balance " .. KTest.balanceInDb(guid) .. ", the changed key b = 4 in the database")
		t.check(KTest.rows(prefix .. "refused-1") == 0 and kv:get("refused-1") == 2, "the refused key was tried again and is still only in memory")

		-- 3. an error that is no key's own fails the whole save
		kv:remove("refused-1")
		kv:set("full-1", 5)
		kv:set("c", 6)
		bot:setBankBalance(balance + 3)
		bot:save()
		t.check(KTest.balanceInDb(guid) == balance + 2, "a save with a key the table refuses as \"full\" (1114) failed whole: the balance stays " .. (balance + 2) .. " (" .. KTest.balanceInDb(guid) .. ")")
		t.check(KTest.rows(prefix .. "c") == 0 and KTest.rows(prefix .. "full-1") == 0, "none of that save's keys went in (c, full-1)")
		t.check(kv:get("c") == 6, "they are still in memory, to be written")
		kv:remove("full-1")
		bot:save()
		t.check(KTest.balanceInDb(guid) == balance + 3 and KTest.rows(prefix .. "c") == 1, "with that key gone the next save wrote it all: balance " .. KTest.balanceInDb(guid) .. ", c in the database")

		-- 4. six refused keys among 4,000 good ones
		for i = 1, MANY do
			kv:set("many.k" .. i, i)
		end
		for _, name in ipairs(refusedMany) do
			kv:set(name, 7)
		end
		bot:setBankBalance(balance + 4)
		bot:save()
		local wentIn = KTest.rowsLike(prefix .. "many.%")
		t.check(KTest.balanceInDb(guid) == balance + 4, "the save with six refused keys among " .. MANY .. " went through (balance " .. KTest.balanceInDb(guid) .. ")")
		t.check(wentIn == MANY, "every good key went in: " .. wentIn .. " of " .. MANY)
		t.check(KTest.rowsLike(prefix .. "refused-m%") == 0, "none of the six refused keys is in the database")

		-- 5. the server save: a refused global key holds back no other; a "full" one fails it whole
		global:set("good", 5)
		global:set("refused-global", 6)
		saveServer()
		t.check(KTest.rows(SCOPE .. ".good") == 1, "the server save wrote the global good key beside a refused one")
		t.check(KTest.rows(SCOPE .. ".refused-global") == 0 and global:get("refused-global") == 6, "the refused global key is not in the database, still in memory")
		global:remove("refused-global")
		global:set("full-global", 7)
		global:set("good-2", 8)
		saveServer()
		t.check(KTest.rows(SCOPE .. ".good-2") == 0, "a server save with a global key the table refuses as \"full\" wrote nothing (good-2 is not in the database)")
		global:remove("full-global")
		saveServer()
		t.check(KTest.rows(SCOPE .. ".good-2") == 1, "with that key gone the next server save wrote good-2")
	end)
	if not ok then
		t.check(false, "the test ran without a Lua error: " .. tostring(err))
	end

	-- 6. put back on every path
	putBack()
	t.check(not KTest.triggerExists(), "the test trigger is gone")
	t.check(KTest.balanceInDb(guid) == balance, "the database holds the bot's balance " .. balance .. " again")
	t.check(KTest.rowsLike(prefix .. "%") == 0 and KTest.rowsLike(SCOPE .. ".%") == 0, "no test key left in the database")
	t.done()
end
