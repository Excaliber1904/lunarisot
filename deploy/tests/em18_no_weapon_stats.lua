-- run.ps1 -Server 2 -Seconds 20 em18_no_weapon_stats (only through deploy\tests\em_gold.ps1, which logs "Gold Tester" in as a real client)
-- Engine chat M, m18 (part D1: the quality review's finding (15), lesson L17; deploy/ENGINE-NEXT-CHAT-PROMPT.md): a
-- player without a weapon who opens the Cyclopedia's character stats (the client's request 0xE5, "misc stats") made
-- Canary log "[error] getActiveAugments - Invalid weapon ID: 0" (WeaponProficiency::getActiveAugments asked for the
-- augments of no weapon), every time.
--   W1: the tester holds nothing; its client asks for its misc stats twice: the answer comes (the client is still in the
--       game afterwards) and the server log has no [error] line (em_gold.ps1 reads it: the test's real check).
--   W2, the control: the same with a sword in its hand: no [error] line either.
-- On the engine before m18 (exe 1B9230E9, 2026-10-15) W1 logs the [error] twice; W2 nothing.
local EM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/em_lib.lua")
local SWORD = 3264 -- a sword (melee weapon)
local MISC_STATS = 15 -- CYCLOPEDIA_CHARACTERINFO_MISCSTATS

return function(t)
	local p = EM.tester()
	if not t.check(p ~= nil, "Gold Tester is online (the runner's client)") then
		return t.done()
	end
	local spot = EM.quietSpot(EM.CENTER)
	if not t.check(spot ~= nil, "a quiet square near the temple") then
		return t.done()
	end
	p:teleportTo(spot)

	local n
	local steps = {
		-- W1: no weapon
		function()
			local tester = EM.tester()
			EM.clear(tester, spot)
			t.check(tester:getSlotItem(CONST_SLOT_LEFT) == nil and tester:getSlotItem(CONST_SLOT_RIGHT) == nil, "W1: the tester holds nothing")
			EM.send("cyclopedia", { type = MISC_STATS })
			return 700
		end,
		function()
			n = EM.send("cyclopedia", { type = MISC_STATS })
			return 1500
		end,
		function()
			t.check(EM.textsOf(n) ~= nil and EM.tester() ~= nil, "W1: the client asked twice and is still in the game (its log is read by em_gold.ps1)")
		end,
		-- W2: a sword in the hand
		function()
			local tester = EM.tester()
			local sword = Game.createItem(SWORD, 1)
			sword:setCustomAttribute(EM.TAG, 1)
			t.check(tester:addItemEx(sword, false, CONST_SLOT_LEFT) == RETURNVALUE_NOERROR, "W2: a sword in the tester's hand")
			n = EM.send("cyclopedia", { type = MISC_STATS })
			return 1500
		end,
		function()
			t.check(EM.textsOf(n) ~= nil and EM.tester() ~= nil, "W2: the client asked and is still in the game")
			EM.clear(EM.tester(), spot)
			t.done()
		end,
	}
	EM.run(t, steps, 500)
end
