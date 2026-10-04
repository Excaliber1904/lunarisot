-- The forge chat (2026-10-04): the Exaltation Forge on a phone, by touch (deploy/ltc/feasibility/phone.ps1). Waits for
-- "Forge Tester" (set up by deploy/ltc/feasibility/forge-run.ps1 -SetupOnly, then logged in on the phone with
-- phone.ps1 -Do login -Account @forge -Character "Forge Tester"), gives it the forge suite's round 1 items, dust, cores,
-- slivers and gold in the bank, and opens the forge as using it does; the phone's taps do the rest. Runs for the
-- run.ps1 -Seconds given (e.g. 900). Its rows go back with forge-run.ps1 -RestoreOnly once it is out of the game.
return function(t)
	local NAME = "Forge Tester"
	local ITEMS = { { 34092, 0, 2 }, { 34093, 0, 1 }, { 28720, 2, 1 }, { 821, 0, 2 }, { 812, 2, 1 }, { 3557, 0, 1 } }
	local waited = 0
	local function setUp(t)
		local p = Player(NAME)
		if not p then
			waited = waited + 1
			if waited > 600 then
				t.check(false, NAME .. " logged in within 5 minutes")
				return t.done()
			end
			return t.after(500, setUp)
		end
		local backpack = p:getSlotItem(CONST_SLOT_BACKPACK) or p:addItem(2854, 1, false, 1, CONST_SLOT_BACKPACK)
		for _, item in ipairs(backpack:getItems(false)) do
			item:remove()
		end
		for _, entry in ipairs(ITEMS) do
			for _ = 1, entry[3] do
				local item = backpack:addItem(entry[1], 1)
				if item and entry[2] > 0 then
					item:setTier(entry[2])
				end
			end
		end
		backpack:addItem(37110, 12)
		backpack:addItem(37109, 100)
		p:setForgeDusts(200)
		p:setBankBalance(20000000000)
		p:openForge()
		local pos = p:getPosition()
		t.check(true, string.format("%s stocked at %d,%d,%d and the forge opened", NAME, pos.x, pos.y, pos.z))
		-- (done now: /test runs one test at a time, and one left open holds every later test back until a restart)
		t.done()
	end
	t.after(0, setUp)
end
