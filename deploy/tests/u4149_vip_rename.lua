-- run.ps1 -Server 2 -Seconds 20 u4149_vip_rename (only through deploy\tests\upstream_ports.ps1, which logs "Gold Tester" in as a real client)
-- Engine chat M, 00-upstream-4149 (part G; opentibiabr/canary#4149, open upstream on 2026-10-15): a client's VIP group
-- rename (packet 0xDF, action 2) for a group id the account does not have reached PlayerVIP::editGroup, which wrote
-- through the null group: one packet from any logged-in player brought the server down (and a crash rolls back every
-- unsaved player: a duplication tool).
--   V1: the tester's client renames group 200 (no account has it): the server answers nothing and runs on, the tester
--       still online, the account's VIP groups as they were.
-- On the engine before the port (exe ...) server 2 crashes on the packet: this test never ends (upstream_ports.ps1 sees
-- the server gone, starts it again and fails the part).
local EM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/em_lib.lua")

local function groupsOf(account)
	local result = db.storeQuery("SELECT COUNT(*) AS `n` FROM `account_vipgroups` WHERE `account_id` = " .. account)
	if not result then
		return -1
	end
	local n = Result.getNumber(result, "n")
	Result.free(result)
	return n
end

return function(t)
	local p = EM.tester()
	if not t.check(p ~= nil, "Gold Tester is online (the runner's client)") then
		return t.done()
	end
	local account = p:getAccountId()
	local before = groupsOf(account)
	local n
	local steps = {
		function()
			n = EM.send("vipgroup", { group = 200 })
			return 1600
		end,
		function()
			local tester = EM.tester()
			t.check(EM.textsOf(n) ~= nil, "V1: the client sent the rename of group 200 and is still connected")
			t.check(tester ~= nil, "V1: the server runs on and the tester is online")
			t.check(groupsOf(account) == before, string.format("V1: the account's VIP groups are as they were (%d)", before))
			t.done()
		end,
	}
	EM.run(t, steps, 500)
end
