-- Tool: loads Bigfoot's Burden's lines into a running server, run by hand; not a check (R1, 2026-10-16).
-- Loads Bigfoot's Burden's lines and constants into a running server (P0-H1, quest lane 1, 2026-10-14) without a
-- restart: lib/quests/bigfoots_burden_lines.lua (data only) and lib/quests/bigfoots_burden.lua (constants). For an
-- old-code run of the bb tests on a server started before those files existed: the tests read the lines they expect
-- from them, while the NPCs and scripts in memory stay the old ones. No bot; changes no character.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Seconds 15 bb0_load_lines
return function(t)
	local ok, err = pcall(function()
		dofile(DATA_DIRECTORY .. "/lib/quests/bigfoots_burden_lines.lua")
		dofile(DATA_DIRECTORY .. "/lib/quests/bigfoots_burden.lua")
	end)
	t.check(ok, "the lines and constants load" .. (ok and "" or (": " .. tostring(err))))
	t.check(BigfootsBurdenLines ~= nil and BigfootsBurdenLines.gnomerik ~= nil, "BigfootsBurdenLines is there")
	t.done()
end
