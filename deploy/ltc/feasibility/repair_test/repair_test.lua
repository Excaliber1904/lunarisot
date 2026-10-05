-- Repair Files against a real feed (test only: build-ltc.ps1 -TestMods, never shipped; client launch chat, 2026-10-04).
-- When the client folder holds repair-test.txt, Repair Files runs once the modules are loaded, as Options > Repair Files
-- starts it, as many times as the file's number says; the final words of each run go to repair-test-result.txt, one
-- line each, and the box is closed (as its Ok or Later would). The file is deleted first, so it runs once.
-- deploy/ltc/feasibility/update-run.ps1 (its repair case) damages files, writes the file, starts the client and reads
-- the lines.
RepairTest = {}

local TRIGGER = 'repair-test.txt'
local RESULT = 'repair-test-result.txt'

function RepairTest.init()
	if not LunarisFS or not LunarisRepair or not LunarisFS.exists(TRIGGER) then
		return
	end
	local runs = tonumber((LunarisFS.read(TRIGGER) or ''):match('%d+')) or 1
	LunarisFS.delete(TRIGGER)
	local lines = {}
	local function record(text)
		lines[#lines + 1] = text
		LunarisFS.write(RESULT, table.concat(lines, '\n') .. '\n')
		g_logger.warning('[REPAIR TEST] ' .. text)
	end
	local function run(n)
		if n > runs then
			return
		end
		LunarisRepair.start()
		local tries = 0
		local function poll()
			tries = tries + 1
			local text = LunarisRepair.text()
			if (LunarisRepair.running() or text == '') and tries < 480 then
				scheduleEvent(poll, 250)
				return
			end
			record(text ~= '' and text or 'no answer in 2 minutes')
			LunarisRepair.terminate()
			scheduleEvent(function() run(n + 1) end, 500)
		end
		scheduleEvent(poll, 250)
	end
	scheduleEvent(function() run(1) end, 1500)
end
