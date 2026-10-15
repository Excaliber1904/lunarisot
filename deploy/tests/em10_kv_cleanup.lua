-- run.ps1 -Server 2 -Seconds 15 em10_kv_cleanup (only through deploy\tests\em_kv_held.ps1, at its end on every path)
-- Engine chat M, m10 and m12: drops the test triggers of em10 and em12 (on Gold Tester's row at their marker balances;
-- k02's kv_store trigger) if a run stopped before its own end dropped them, and deletes the tester's test keys' rows.
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/k_kv_lib.lua")
local EM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/em_lib.lua")
local SCOPE = "lunaris-k02-test"

return function(t)
	if not KTest.onServer2(t) then
		return t.done()
	end
	db.query("DROP TRIGGER IF EXISTS `lunaris_m10_refuse`")
	db.query("DROP TRIGGER IF EXISTS `lunaris_m12_slow`") -- (em12_lost_connection's)
	KTest.dropRefusingTrigger()
	t.check(not KTest.triggerExists("lunaris_m10_refuse") and not KTest.triggerExists("lunaris_m12_slow") and not KTest.triggerExists(), "no test trigger is left")
	local query = db.storeQuery("SELECT `id` FROM `players` WHERE `name` = " .. db.escapeString(EM.NAME))
	if query then
		local guid = Result.getNumber(query, "id")
		Result.free(query)
		db.query("DELETE FROM `kv_store` WHERE `key_name` LIKE " .. db.escapeString("player." .. guid .. "." .. SCOPE .. ".%"))
	end
	db.query("DELETE FROM `kv_store` WHERE `key_name` LIKE " .. db.escapeString(SCOPE .. ".%") .. " OR `key_name` LIKE " .. db.escapeString("player.999999." .. SCOPE .. ".%"))
	t.check(KTest.rowsLike("%." .. SCOPE .. ".%") == 0 and KTest.rowsLike(SCOPE .. ".%") == 0, "no test key's row is left")
	t.done()
end
