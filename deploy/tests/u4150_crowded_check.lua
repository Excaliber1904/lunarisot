-- run.ps1 -Server 2 -Seconds 20 u4150_crowded_check (only through deploy\tests\upstream_ports.ps1)
-- Engine chat M, 00-upstream-4150 (part G): after the tester's login (u4150_crowded_setup: no square at its saved
-- position, its temple's square crowded with 9 rats), the tester is in the game on the temple's square among the rats;
-- then every rat within 4 squares of it is taken away (they may have walked).
--   L1: the tester is online on its temple's square (the server placed it there on both builds).
-- The bug shows on the client's side: on the engine before the port (exe 08E1757F) its login brought world data but not
-- its own appear (0x17), so pr_client.php says "in the world without its own appear" and the runner's login check
-- fails (CipSoft's client and the Lunaris Client wait for 0x17: "connecting").
local EM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/em_lib.lua")

return function(t)
	local result = db.storeQuery("SELECT `town_id` FROM `players` WHERE `name` = " .. db.escapeString(EM.NAME))
	if not t.check(result ~= nil, "the tester's players row") then
		return t.done()
	end
	local town = Town(Result.getNumber(result, "town_id"))
	Result.free(result)
	if not t.check(town ~= nil, "the tester's town") then
		return t.done()
	end
	local temple = town:getTemplePosition()
	local tester = EM.tester()
	t.check(tester ~= nil and tester:getPosition() == temple, "L1: the tester logged in on its crowded temple square " .. temple:toString() .. (tester and (" (on " .. tester:getPosition():toString() .. ")") or " (offline)"))
	local gone = 0
	for _, c in ipairs(Game.getSpectators(temple, false, false, 4, 4, 4, 4)) do
		if c:isMonster() and c:getName() == "Rat" then
			c:remove()
			gone = gone + 1
		end
	end
	local left = 0
	for _, c in ipairs(Game.getSpectators(temple, false, false, 4, 4, 4, 4)) do
		if c:isMonster() and c:getName() == "Rat" then
			left = left + 1
		end
	end
	t.check(left == 0, string.format("the rats taken away (%d), none left", gone))
	t.done()
end
