-- run.ps1 -Server 2 -Seconds 20 j02_kv_logout_b   (after j02_kv_logout_a in the same server run; see its header)
-- Engine chat J (2026-10-05), `j02-kv-saved-with-player`: after the bot's real logout (no server save in between) the
-- database holds its changed key, the removed key's row is gone, and the global key set at the same time is still only
-- in memory. Then the test keys are removed (memory and database).
local function rows(key)
	local result = db.storeQuery("SELECT COUNT(*) AS `n` FROM `kv_store` WHERE `key_name` = " .. db.escapeString(key))
	if not result then
		return -1
	end
	local n = Result.getNumber(result, "n")
	Result.free(result)
	return n
end

return function(t)
	local probe = J02 and J02.logout
	if not t.check(probe ~= nil, "j02_kv_logout_a ran in this server run") then
		return t.done()
	end
	t.check(Player("Bot Tester 1") == nil, "Bot Tester 1 has logged out")
	local prefix = "player." .. probe.guid .. ".lunaris-j02-test."
	local kv = KV.scoped("player"):scoped(tostring(probe.guid)):scoped("lunaris-j02-test")

	t.check(rows(prefix .. "kept") == 1, "the changed key's row is in the database")
	-- (a forced load reads the database's value)
	t.check(kv:get("kept", true) == 4343, "the database holds the value set before the logout (4343): " .. tostring(kv:get("kept", true)))
	t.check(rows(prefix .. "gone") == 0, "the removed key's row was deleted by the logout's save")
	local account = KV.scoped("account"):scoped(tostring(probe.account))
	t.check(account:get("lunaris-j02-test", true) == 7, "the account's key is in the database")
	t.check(rows("lunaris-j02-test.sentinel") == 0, "the global key set with them is still only in memory: no server save ran in between")
	t.check(KV.scoped("lunaris-j02-test"):get("sentinel") == probe.sentinel, "the global key is in memory")

	-- clean up (memory and database)
	kv:remove("kept")
	kv:remove("gone")
	account:remove("lunaris-j02-test")
	KV.scoped("lunaris-j02-test"):remove("sentinel")
	db.query("DELETE FROM `kv_store` WHERE `key_name` LIKE " .. db.escapeString("player." .. probe.guid .. ".lunaris-j02-test.%") .. " OR `key_name` IN ('lunaris-j02-test.sentinel', " .. db.escapeString("account." .. probe.account .. ".lunaris-j02-test") .. ")")
	t.check(rows(prefix .. "kept") == 0 and rows("account." .. probe.account .. ".lunaris-j02-test") == 0, "test keys removed")
	J02.logout = nil
	t.done()
end
