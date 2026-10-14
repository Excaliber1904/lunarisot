-- Part of deploy/tests/gi_create_item.ps1 (playtest chat C, part C2): checks the /i case gi_setup arranged (how many test
-- items in GOD's bags and on his square, and the message he got), then takes away everything the case added, also when
-- its setup stopped half-way (the run is armed: GOD had none of it). Run only through the runner.
local GI = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/gi_lib.lua")

return function(t)
	local p = GI.god()
	local state = _G[GI.STATE]
	if not t.check(p ~= nil and state ~= nil and state.armed, "GOD is online and the run is armed") then
		return t.done()
	end
	if state.restore then
		state.restore()
		state.restore = nil
	end
	local case = GI.CASES[state.case]

	if t.check(case ~= nil and state.arranged, string.format("case %d was arranged", state.case)) then
		local carried, onSquare = GI.count(p, case.id)
		t.check(carried == case.bags and onSquare == case.feet, string.format("case %d (%s): %d in GOD's bags and %d on his square (wanted %d and %d)", state.case, case.say, carried, onSquare, case.bags, case.feet))
		t.check(table.contains(state.messages, case.message), string.format("case %d: GOD was told \"%s\" (got: %s)", state.case, case.message, table.concat(state.messages, " | ")))
	end

	local removed = GI.clean(p)
	local carriedA, squareA = GI.count(p, GI.STACKABLE)
	local carriedB, squareB = GI.count(p, GI.SINGLE)
	t.check(carriedA + squareA + carriedB + squareB == 0 and #GI.emptyBackpacks(p) == 0 and #GI.marked(p) == 0, string.format("case %d: everything it added taken away (%d items), GOD as before", state.case, removed))

	if state.case >= #GI.CASES then
		_G[GI.STATE] = nil
	end
	t.done()
end
