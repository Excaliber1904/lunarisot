-- Part of deploy/tests/gi_create_item.ps1 (playtest chat C, part C2): runs alone, before the runner says any "/i". Takes
-- away what an earlier run left when it stopped half-way (only when that run was armed: then everything of the test's
-- is its own), starts the case count afresh, and checks GOD as gi_lib's GI.precheck says; when all holds, the run is
-- armed. Run only through the runner.
local GI = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/gi_lib.lua")

return function(t)
	local p = GI.god()
	if not t.check(p ~= nil, "GOD is online") then
		return t.done()
	end
	local old = _G[GI.STATE]
	_G[GI.STATE] = nil
	if old then
		if old.restore then
			old.restore()
		end
		if old.armed then
			t.log(string.format("an earlier run stopped half-way: %d of its items taken away", GI.clean(p)))
		end
	end
	if GI.precheck(t, p) then
		_G[GI.STATE] = { case = 0, armed = true }
	end
	t.done()
end
