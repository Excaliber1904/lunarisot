-- run.ps1 -Server 2 -Seconds 20 em10_kv_crash_b (only through deploy\tests\em_kv_held.ps1 -Crash, after it killed and started server 2)
-- Engine chat M, m10: what the database kept of em10_kv_crash_a's failed save after the crash: neither its key nor its
-- balance (before m10 the server save had written the key, so the crash left the key without the balance). Then the
-- trigger is dropped and the test key's row deleted (Gold Tester is offline: nothing in memory holds the key).
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/k_kv_lib.lua")
local EM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/em_lib.lua")
local SCOPE = "lunaris-k02-test"
local MARK = 7770001
local TRIGGER = "lunaris_m10_refuse"

return function(t)
	if not KTest.onServer2(t) then
		return t.done()
	end
	local guid
	local query = db.storeQuery("SELECT `id` FROM `players` WHERE `name` = " .. db.escapeString(EM.NAME))
	if query then
		guid = Result.getNumber(query, "id")
		Result.free(query)
	end
	if not t.check(guid ~= nil and guid > 0, EM.NAME .. " is in the database") then
		return t.done()
	end
	local prefix = "player." .. guid .. "." .. SCOPE .. "."
	t.check(KTest.balanceInDb(guid) ~= MARK and KTest.rows(prefix .. "crash") == 0, string.format("after the crash the database holds neither the failed save's balance nor its key (balance %d, key rows %d)", KTest.balanceInDb(guid), KTest.rows(prefix .. "crash")))
	db.query("DROP TRIGGER IF EXISTS `" .. TRIGGER .. "`")
	db.query("DELETE FROM `kv_store` WHERE `key_name` LIKE " .. db.escapeString(prefix .. "%"))
	t.check(not KTest.triggerExists(TRIGGER) and KTest.rowsLike(prefix .. "%") == 0, "the trigger is gone and no test key is left")
	t.done()
end
