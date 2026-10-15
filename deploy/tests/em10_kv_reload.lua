-- run.ps1 -Server 2 -Seconds 30 em10_kv_reload (only through deploy\tests\em_kv_held.ps1, after em10_kv_held and the tester's logout)
-- Engine chat M, m10 (its review, 2026-10-15): a failed save's keys once the player is loaded again. em10_kv_held left
-- Gold Tester's save failed (a key "reload" set, its balance refused by the test trigger), and the logout's save failed
-- too: its items and gold are the database's again at its next load, and so must its keys be. Before, a failed save's
-- keys stayed in memory and went in with the next good save beside the items of before (a wheel gem revealed twice
-- for one payment); and while an owner was held, every change of it was, a later one (a GM's namelock while it is
-- offline) too.
--   H8: a change made after the failed save (the tester offline) goes with the server save; the failed save's does not.
--   H7: an offline load of the tester (Game.getOfflinePlayer): the failed save's key reads the database's value again
--       (none), the later change stays, the balance is the database's.
--   The end: the trigger dropped first, the test keys removed (memory and database).
-- On m10's first version (exe CD171B57) H8's later change is held too and H7's key stays; both pass with m10.
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/k_kv_lib.lua")
local EM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/em_lib.lua")
local SCOPE = "lunaris-k02-test"
local MARK = 7770001
local TRIGGER = "lunaris_m10_refuse"

return function(t)
	if not KTest.onServer2(t) then
		return t.done()
	end
	if not t.check(EM.tester() == nil, "Gold Tester is offline (logged out by the runner's client)") then
		return t.done()
	end
	local guid
	local query = db.storeQuery("SELECT `id`, `balance` FROM `players` WHERE `name` = " .. db.escapeString(EM.NAME))
	local balance = -1
	if query then
		guid = Result.getNumber(query, "id")
		balance = Result.getNumber(query, "balance")
		Result.free(query)
	end
	if not t.check(guid ~= nil and guid > 0, EM.NAME .. " is in the database") then
		return t.done()
	end
	local prefix = "player." .. guid .. "." .. SCOPE .. "."
	local own = kv.scoped("player." .. guid):scoped(SCOPE)

	local ok, err = pcall(function()
		t.check(balance ~= MARK and KTest.rows(prefix .. "reload") == 0 and KTest.triggerExists(TRIGGER), string.format("the logout's save failed: the balance stays %d, the key is not in the database, the trigger is there", balance))
		t.check(own:get("reload") == 8, "the failed save's key is still in memory (" .. tostring(own:get("reload")) .. ")")

		-- H8: a later change goes with the server save, the failed save's does not
		own:set("newer", 9)
		saveServer()
		t.check(KTest.rows(prefix .. "newer") == 1, "H8: a change made after the failed save goes with the server save")
		t.check(KTest.rows(prefix .. "reload") == 0, "H8: the failed save's change still does not")

		-- H7: loaded again, the failed save's key is the database's again
		local p = Game.getOfflinePlayer(EM.NAME)
		if not t.check(p ~= nil, "H7: Gold Tester loaded offline") then
			return
		end
		t.check(own:get("reload") == nil, "H7: loaded again, the failed save's key reads the database's value: none (" .. tostring(own:get("reload")) .. ")")
		t.check(own:get("newer") == 9, "H7: the later change stays (" .. tostring(own:get("newer")) .. ")")
		t.check(p:getBankBalance() == balance, string.format("H7: and the balance is the database's (%d)", p:getBankBalance()))
	end)
	if not ok then
		t.check(false, "the test ran without a Lua error: " .. tostring(err))
	end

	-- the end: put back on every path
	db.query("DROP TRIGGER IF EXISTS `" .. TRIGGER .. "`")
	own:remove("reload")
	own:remove("newer")
	saveServer()
	db.query("DELETE FROM `kv_store` WHERE `key_name` LIKE " .. db.escapeString(prefix .. "%"))
	t.check(not KTest.triggerExists(TRIGGER) and KTest.rowsLike(prefix .. "%") == 0, "the trigger is gone and no test key is left")
	t.done()
end
