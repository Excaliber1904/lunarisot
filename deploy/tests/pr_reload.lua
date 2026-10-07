-- Helper (not a regression test): loads data/libs/systems/phase_regalia.lua again into the running server after an
-- edit, so the pr tests run the new code without a restart. The library keeps its wearer list and stand-ins
-- (PhaseRegalia = PhaseRegalia or {}); the hooks call PhaseRegalia's functions by name, so they use the new ones at once.
-- run.ps1 -Seconds 5 pr_reload
return function(t)
	local ok, err = pcall(dofile, CORE_DIRECTORY .. "/libs/systems/phase_regalia.lua")
	t.check(ok, "phase_regalia.lua loaded again" .. (ok and "" or (": " .. tostring(err))))
	t.check(type(PhaseRegalia.scheduleStrike) == "function" and type(PhaseRegalia.onPlayerCombat) == "function", "its functions are there")
	t.done()
end
