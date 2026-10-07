-- run.ps1 -Server 2 -Bots 1 -Seconds 40 k04_kv_removed_keys   (deploy\tests\engine-suite.ps1 runs it)
-- Engine chat K (2026-10-07), `k04-kv-removed-keys` (LAUNCH-PLAN finding (63)): a removed key was one DELETE each in the
-- player's save (300 removed keys made the save 14 ms slower), and every server save (hourly) sent its DELETE again, since
-- nothing marked it written. With k04 the removed keys of a save go out in one DELETE per thousand, and a removal whose
-- DELETE is committed is never sent again; it stays in memory as "removed", so reading it asks no database (the review of
-- 2026-10-07: k04's first version let it leave memory, and every monster kill then read a key removed at start-up from
-- the database). Counted with this database session's own counters (Canary has one connection; other threads' queries
-- count too, so the margins are wide):
--   1. Bot Tester 1 gets 300 keys (one save writes them); the fewest DELETEs of three saves with nothing changed are the
--      save's own (items, depot...; other keys a save removes go out in the same statement as the test's with k04).
--   2. The 300 removed, one save: at most 1 DELETE statement more than that (one per key before: 300 more), rows gone.
--   3. Reading 10 of them asks the database nothing (memory answers "removed"; k04's first version: 10 reads).
--   4. The next server save sends no DELETE for them: with a server save just before as the baseline, at most 2 more; and
--      that server save went through (a global key set before it is in the database).
--   5. The batched DELETE uses the primary key (EXPLAIN).
-- Test keys: player.<guid>.lunaris-k04-test.k1..k300 and the global lunaris-k04-test.marker, all removed at the end, on
-- every path. No [error] line expected.
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/k_kv_lib.lua")

local SCOPE = "lunaris-k04-test"
local N = 300

local function timed(fn)
	local started = os.clock()
	fn()
	return (os.clock() - started) * 1000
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
	local global = KV.scoped(SCOPE)

	local function putBack()
		for i = 1, N do
			kv:remove("k" .. i)
		end
		global:remove("marker")
		bot:save()
		saveServer()
		db.query("DELETE FROM `kv_store` WHERE `key_name` LIKE " .. db.escapeString(prefix .. "%") .. " OR `key_name` LIKE " .. db.escapeString(SCOPE .. ".%"))
	end

	local ok, err = pcall(function()
		t.check(KTest.rowsLike(prefix .. "%") == 0 and KTest.rowsLike(SCOPE .. ".%") == 0, "no test key in the database before the test")

		-- 1. the keys, and the DELETEs of a save with nothing changed
		for i = 1, N do
			kv:set("k" .. i, i)
		end
		bot:save()
		t.check(KTest.rowsLike(prefix .. "%") == N, N .. " test keys in the database")
		-- (the fewest of three saves: a save can also delete other keys of the bot, e.g. the wheel's destroyed gems; with
		-- k04 those go out in the same statement as the test's)
		local own
		for _ = 1, 3 do
			local before = KTest.status("Com_delete")
			bot:save()
			local sent = KTest.status("Com_delete") - before
			own = own and math.min(own, sent) or sent
		end
		t.log("a save of the bot with no key changed sends " .. own .. " DELETE statements of its own (items, depot...)")

		-- 4's baseline: a server save now (it also writes every removal still waiting)
		saveServer()
		local before = KTest.status("Com_delete")
		saveServer()
		local serverSaveOwn = KTest.status("Com_delete") - before
		t.log("a server save sends " .. serverSaveOwn .. " DELETE statements with no test key removed")

		-- 2. one save after removing all of them
		for i = 1, N do
			kv:remove("k" .. i)
		end
		before = KTest.status("Com_delete")
		local ms = timed(function()
			bot:save()
		end)
		local sent = KTest.status("Com_delete") - before - own
		t.log(string.format("the save with %d removed keys took %.2f ms and sent %d DELETE statements more than one with none", N, ms, sent))
		t.check(sent <= 1, N .. " removed keys went out in one DELETE statement at most (" .. sent .. " more than a save with none; one each made " .. N .. ")")
		t.check(KTest.rowsLike(prefix .. "%") == 0, "their rows are gone from the database")

		-- 3. memory answers for them: no read asks the database
		local selects = KTest.status("Com_select")
		local found = 0
		for i = 1, 10 do
			if kv:get("k" .. i) ~= nil then
				found = found + 1
			end
		end
		local asked = KTest.status("Com_select") - selects
		t.check(found == 0, "the removed keys read as removed")
		t.check(asked <= 1, "memory answered: 10 reads of written removals asked the database " .. asked .. " times (k04's first version: 10)")

		-- 4. the next server save sends no DELETE for them, and it went through
		global:set("marker", 1)
		before = KTest.status("Com_delete")
		saveServer()
		local again = KTest.status("Com_delete") - before - serverSaveOwn
		t.check(KTest.rows(SCOPE .. ".marker") == 1, "that server save went through (the global key set before it is in the database)")
		t.check(again <= 2, "the next server save sent no DELETE for the removed keys (" .. again .. " more than the baseline)")

		-- 5. the batched DELETE finds its rows by the primary key
		local plan = db.storeQuery("EXPLAIN DELETE FROM `kv_store` WHERE `key_name` IN (" .. db.escapeString(prefix .. "k1") .. ", " .. db.escapeString(prefix .. "k2") .. ")")
		local key = plan and Result.getString(plan, "key") or ""
		if plan then
			Result.free(plan)
		end
		t.check(key == "PRIMARY", "the batched DELETE uses the primary key (EXPLAIN key: " .. key .. ")")
	end)
	if not ok then
		t.check(false, "the test ran without a Lua error: " .. tostring(err))
	end

	putBack()
	t.check(KTest.rowsLike(prefix .. "%") == 0 and KTest.rowsLike(SCOPE .. ".%") == 0, "no test key left in the database")
	t.done()
end
