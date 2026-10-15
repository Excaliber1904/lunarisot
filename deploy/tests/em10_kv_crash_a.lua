-- run.ps1 -Server 2 -Seconds 30 em10_kv_crash_a (only through deploy\tests\em_kv_held.ps1 -Crash, which then kills server 2)
-- Engine chat M, m10, the crash between a failed save and the next good one (deploy/ENGINE-NEXT-CHAT-PROMPT.md part B2;
-- j02_crash's pattern): Gold Tester's save fails at its row (the test trigger, as in em10_kv_held's H1), the server save
-- runs, then the runner kills server 2 with Gold Tester online and starts it again; em10_kv_crash_b reads what the
-- database kept. With m10 neither the key nor the balance; before m10 the key without the balance (the split the
-- crash makes permanent). The trigger stays for the kill (em10_kv_crash_b drops it, and the runner's end does too).
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/k_kv_lib.lua")
local EM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/em_lib.lua")
local SCOPE = "lunaris-k02-test"
local MARK = 7770001
local TRIGGER = "lunaris_m10_refuse"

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
	t.check(KTest.rowsLike(prefix .. "%") == 0, "no test key in the database before the test")
	t.check(KTest.balanceInDb(guid) == p:getBankBalance(), "the database holds Gold Tester's bank balance " .. p:getBankBalance())
	db.query("DROP TRIGGER IF EXISTS `" .. TRIGGER .. "`")
	t.check(db.query("CREATE TRIGGER `" .. TRIGGER .. "` BEFORE UPDATE ON `players` FOR EACH ROW BEGIN "
		.. "IF NEW.`id` = " .. guid .. " AND NEW.`balance` = " .. MARK .. " THEN SIGNAL SQLSTATE 'HY000' SET MYSQL_ERRNO = 1114, MESSAGE_TEXT = 'lunaris m10 test: the table is full'; END IF; "
		.. "END") and KTest.triggerExists(TRIGGER), "the test trigger refuses Gold Tester's row at the balance " .. MARK)
	p:kv():scoped(SCOPE):set("crash", 1)
	p:setBankBalance(MARK)
	p:save()
	saveServer()
	t.check(KTest.balanceInDb(guid) ~= MARK, "Gold Tester's save and the server save's save of it failed at its row (balance in the database " .. KTest.balanceInDb(guid) .. ")")
	t.done()
end
