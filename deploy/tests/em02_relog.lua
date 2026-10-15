-- run.ps1 -Server 2 -Seconds 40 em02_relog (only through deploy\tests\em_gold.ps1, after em02_change)
-- Engine chat M, m02's persistence case (2026-10-14): em02_change's last case (an NPC purchase whose change went partly
-- to the bank) wrote the tester's state; the runner's client logged "Gold Tester" out (its save) and in again. The bags
-- and the bank hold what they held before the logout: the change survives the save. Then the tester is emptied and the
-- client logs it out for good (the runner removes the character).
local EM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/em_lib.lua")
local STATE = os.getenv("TIBIAOT_TEST_DIR") .. "/../../logs/em02-state-" .. (configManager.getNumber(configKeys.GAME_PORT) == 7272 and "2" or "1") .. ".txt"
local RUNE = 3147

return function(t)
	local p = EM.tester()
	if not t.check(p ~= nil, "Gold Tester is online again (the runner's second client)") then
		return t.done()
	end
	local file = io.open(STATE, "r")
	local text = file and file:read("*a") or ""
	if file then
		file:close()
	end
	local carried, bank, runes = tonumber(text:match("carried=(%d+)")), tonumber(text:match("bank=(%d+)")), tonumber(text:match("runes=(%d+)"))
	if t.check(carried ~= nil and bank ~= nil and runes ~= nil, "em02_change left its state (" .. text:gsub("\n", " ") .. ")") then
		t.check(p:getMoney() == carried, string.format("the change carried survived the save (%d, before the logout %d)", p:getMoney(), carried))
		t.check(p:getBankBalance() == bank, string.format("the change in the bank survived the save (%d, before the logout %d)", p:getBankBalance(), bank))
		t.check(EM.count(p, RUNE) == runes, string.format("the rune bought survived the save (%d)", EM.count(p, RUNE)))
	end
	os.remove(STATE)
	local here = p:getPosition()
	EM.clear(p, here)
	t.check(p:getMoney() == 0 and p:getBankBalance() == 0 and EM.floorMoney(here) == 0, "the tester and its square are empty again")
	EM.send("quit")
	t.done()
end
