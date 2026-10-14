-- Part of deploy/tests/gi_create_item.ps1 (playtest chat C, part C2): arranges GOD's bags for the next /i case of
-- deploy/tests/gi_lib.lua and records GOD's messages until gi_check reads them. Needs the run armed by gi_precheck (or
-- checks GOD itself when the server restarted since). Run only through the runner.
local GI = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/gi_lib.lua")

return function(t)
	local p = GI.god()
	if not t.check(p ~= nil, "GOD is online") then
		return t.done()
	end
	local state = _G[GI.STATE]
	if not state or not state.armed then
		-- (gi_precheck's state is gone: check GOD here, before this case's "/i")
		if not GI.precheck(t, p) then
			return t.done()
		end
		state = { case = 0, armed = true }
		_G[GI.STATE] = state
	end
	if state.restore then
		state.restore()
		state.restore = nil
	end
	-- whatever the case before left (a setup or check that stopped half-way): the run's own
	GI.clean(p)
	state.case = state.case + 1
	state.arranged = false
	local case = GI.CASES[state.case]
	if not t.check(case ~= nil, "a case number " .. state.case .. " exists") then
		return t.done()
	end
	t.log(string.format("case %d: %s (%s)", state.case, case.say, case.why))

	local main = p:getSlotItem(CONST_SLOT_BACKPACK)
	if case.room == "bags" or case.room == "quiver" then
		-- a bag (or a quiver) of the test's into the main backpack (it may take the main backpack's last free place)
		local own = Game.createItem(case.room == "bags" and GI.BAG or GI.QUIVER, 1)
		own:setCustomAttribute(GI.TAG, "keep")
		if not t.check(main ~= nil and main:addItemEx(own) == RETURNVALUE_NOERROR, "a " .. case.room:gsub("s$", "") .. " of the test's inside GOD's main backpack") then
			return t.done()
		end
	end
	if case.room == "bags" then
		-- every other free place filled: the bag's 8 places are the only room, inside a full main backpack
		GI.fill(p, 0)
		if not t.check(main:getSize() == main:getCapacity() and GI.free(p) == 8, string.format("GOD's main backpack is full and the only room is the bag's 8 places (free: %d)", GI.free(p))) then
			return t.done()
		end
	elseif case.room == "none" then
		GI.fill(p, 0)
		if not t.check(GI.free(p) == 0, "no free place left in GOD's bags") then
			return t.done()
		end
	elseif case.room == "one" then
		GI.fill(p, 1)
		if not t.check(GI.free(p) == 1, string.format("exactly one free place left in GOD's bags (%d)", GI.free(p))) then
			return t.done()
		end
	elseif case.room == "quiver" then
		-- the quiver's 6 places and one more
		GI.fill(p, 1)
		if not t.check(GI.free(p) == 7, string.format("the quiver's 6 free places and one more left in GOD's bags (%d)", GI.free(p))) then
			return t.done()
		end
	end

	state.messages = {}
	state.restore = GI.recordMessages(p:getId(), state.messages)
	state.arranged = true
	-- the hooks go away by themselves if gi_check never comes (a stopped run): well after the runner's own end
	local mine = state.restore
	addEvent(function()
		if _G[GI.STATE] and _G[GI.STATE].restore == mine then
			mine()
			_G[GI.STATE].restore = nil
		end
	end, 120000)
	t.done()
end
