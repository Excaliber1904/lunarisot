-- run.ps1 -Server 2 -Bots 1 -Seconds 30 k01_kv_key_limits   (deploy\tests\engine-suite.ps1 runs it and checks the log)
-- Engine chat K (2026-10-07), `k01-kv-key-limits` (LAUNCH-PLAN finding (60)): kv_store.key_name is varchar(191) in
-- utf8mb3 and MariaDB runs in strict mode, so it refuses a longer key or one with a character it can't store (an emoji,
-- bytes that are no UTF-8). Since j02 a player's keys are written in the player's save, and one refused key made that
-- whole save fail, the logout's too. With k01 KVStore::set refuses such a key at once with an [error] line, and the save
-- goes through. (player:save() answers true for an online player whatever the save did: the checks read the database.)
--   Part 1 (any exe; the bug on the exe before): Bot Tester 1 gets a key of 192 characters and a good one, and its bank
--   balance + 1 gold; then its save. With k01 the balance and the good key reach the database and the long key is in
--   neither memory nor the database; before k01 the save failed whole: neither reached the database. Then all is put back
--   (on the exe before too: the long key's removal deletes no row, so the bot's saves work again).
--   Part 2 (only with k01: on the exe before such keys can't be taken out again until a restart): the limits exactly as
--   MariaDB 11.4 draws them (measured 2026-10-07 on a copy of kv_store's column): 191 characters and 191 characters of
--   3 bytes go in, an encoded surrogate goes in; 192 characters, 4-byte characters, invalid bytes, overlong and cut
--   sequences are refused; get() (20 reads) and keys() of a refused key answer nothing without asking the database.
-- [error] lines this test makes with k01 (engine-suite.ps1 expects exactly these, all "Key refused"): part 1 two (the
-- set and the remove of the long key), part 2 eight (seven refused sets, one refused remove).
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/k_kv_lib.lua")

local SCOPE = "lunaris-k01-test"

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
	-- the keys that fit, set by the test (removed again on every path)
	local fitting = { "good" }

	local ok, err = pcall(function()
		t.check(KTest.rowsLike(prefix .. "%") == 0, "no test key in the database before the test")
		local charset = db.storeQuery("SELECT @@character_set_client AS `c`")
		if charset then
			t.log("the game's database connection talks " .. Result.getString(charset, "c") .. " (the column is utf8mb3)")
			Result.free(charset)
		end

		-- part 1: a key of 192 characters in the bot's save
		t.check(KTest.balanceInDb(guid) == balance, "the database holds the bot's bank balance " .. balance .. " before the test")
		local long = KTest.nameForLength(prefix, 192)
		kv:set("good", 1)
		kv:set(long, 1)
		bot:setBankBalance(balance + 1)
		bot:save()
		local k01 = kv:get(long) == nil
		t.log(k01 and "this exe refuses keys the database can't hold (k01)" or "this exe keeps a key the database can't hold in memory (no k01)")
		t.check(KTest.balanceInDb(guid) == balance + 1, "the save reached the database with a 192-character key set: the bank balance " .. (balance + 1) .. " (" .. KTest.balanceInDb(guid) .. ")")
		t.check(KTest.rows(prefix .. "good") == 1, "the good key set with it is in the database")
		t.check(k01, "the 192-character key is not in memory (refused when it was set)")
		t.check(KTest.rows(prefix .. long) == 0, "the 192-character key is not in the database")

		-- put back (also on the exe before: the long key's removal deletes no row, so the next save works)
		kv:remove(long)
		kv:remove("good")
		bot:setBankBalance(balance)
		bot:save()
		t.check(KTest.balanceInDb(guid) == balance and KTest.rowsLike(prefix .. "%") == 0, "the bot is back: the database holds its balance " .. balance .. " and no test key")

		if not k01 then
			t.log("part 2 is skipped on an exe without k01 (its refused keys would block the bot's saves until a restart)")
			return
		end

		-- part 2: the limits as MariaDB draws them; each name starts with an ASCII tag, so the database is asked by that tag
		-- (a query naming a key it can't hold fails with "Illegal mix of collations" and logs errors)
		local euro = string.char(0xE2, 0x82, 0xAC)
		local fits = {
			{ "191 characters", "f1-" .. KTest.nameForLength(prefix .. "f1-", 191, "b") },
			{ "191 characters of 3 bytes", "f2-" .. string.rep(euro, 191 - #prefix - 3) },
			{ "an encoded surrogate (MariaDB takes it)", "f3-" .. string.char(0xED, 0xA0, 0x80) },
		}
		local refused = {
			{ "192 characters of 3 bytes", "r1-" .. string.rep(euro, 192 - #prefix - 3) },
			{ "an emoji (4 bytes)", "r2-" .. string.char(0xF0, 0x9F, 0x98, 0x80) },
			{ "the smallest 4-byte character", "r3-" .. string.char(0xF0, 0x90, 0x80, 0x80) },
			{ "a byte that is no UTF-8", "r4-" .. string.char(0xFF) },
			{ "a lone continuation byte", "r5-" .. string.char(0x80) .. "x" },
			{ "an overlong sequence", "r6-" .. string.char(0xC0, 0xAF) },
			{ "a cut sequence", "r7-" .. string.char(0xE2, 0x82) },
		}
		for _, case in ipairs(fits) do
			fitting[#fitting + 1] = case[2]
			kv:set(case[2], 7)
		end
		for _, case in ipairs(refused) do
			kv:set(case[2], 7)
		end
		bot:setBankBalance(balance + 2)
		bot:save()
		t.check(KTest.balanceInDb(guid) == balance + 2, "the bot's save reached the database with every case set")
		for _, case in ipairs(fits) do
			local tag = case[2]:sub(1, 3)
			t.check(kv:get(case[2]) == 7 and KTest.rowsLike(prefix .. tag .. "%") == 1, "fits: " .. case[1] .. " (in memory and in the database)")
		end
		for _, case in ipairs(refused) do
			local tag = case[2]:sub(1, 3)
			t.check(kv:get(case[2]) == nil and KTest.rowsLike(prefix .. tag .. "%") == 0, "refused: " .. case[1])
		end
		-- (20 reads: without k01's check each one is a query, which also fails with "Illegal mix of collations")
		local selects = KTest.status("Com_select")
		local got = 0
		for _ = 1, 20 do
			if kv:get(refused[2][2]) ~= nil then
				got = got + 1
			end
		end
		local asked = KTest.status("Com_select") - selects
		t.check(got == 0 and asked <= 1, "get() of a refused key answers nothing, with no query for it: 20 reads asked the database " .. asked .. " times")
		local listed = bot:kv():scoped(SCOPE .. "." .. refused[2][2]):keys()
		t.check(type(listed) == "table" and #listed == 0, "keys() under a refused prefix lists nothing")

		-- put back: the keys that fit removed (one more [error]: removing a refused key is refused too)
		for _, case in ipairs(fits) do
			kv:remove(case[2])
		end
		kv:remove(refused[2][2])
		bot:setBankBalance(balance)
		bot:save()
		t.check(KTest.balanceInDb(guid) == balance and KTest.rowsLike(prefix .. "%") == 0, "the bot is back: the database holds its balance " .. balance .. " and no test key")
	end)
	if not ok then
		t.check(false, "the test ran without a Lua error: " .. tostring(err))
		-- put back what the test may have left (only keys that fit: removing a refused one logs an error)
		for _, name in ipairs(fitting) do
			kv:remove(name)
		end
		bot:setBankBalance(balance)
		bot:save()
		db.query("DELETE FROM `kv_store` WHERE `key_name` LIKE " .. db.escapeString(prefix .. "%"))
	end
	t.done()
end
