-- The forge crash class (test only: build-ltc.ps1 -TestMods, never shipped; client launch chat, 2026-10-04;
-- deploy/ltc/cxx/c1-lua-error-outside-catch.diff; deploy/FORGE-ENGINE-AUDIT.md C1): a Lua call into C++ that throws
-- (here g_game.move with no position, the forge click's call) made OTClient 4.1 raise the Lua error inside its C++
-- catch block, which corrupts the Windows heap (0xC0000374). Many such calls, inside pcall, with memory churn between
-- them; then "<name> <value>" lines in the settings folder's lua-error-results.txt and the client closes. With our exe
-- every call returns its error and the client closes normally; the release exe is the control.
-- deploy/ltc/feasibility/lua-error.ps1 runs it.
LuaErrorTest = {}

local lines = {}

local function fact(name, value)
	lines[#lines + 1] = name .. ' ' .. tostring(value)
	g_logger.warning('[FACTS] ' .. name .. ' ' .. tostring(value))
end

function LuaErrorTest.init()
	scheduleEvent(function()
		local calls, caught, sample = 20000, 0, nil
		for i = 1, calls do
			local ok, err = pcall(g_game.move, nil, nil, 1)
			if not ok then
				caught = caught + 1
				sample = sample or tostring(err)
			end
			local churn = {}
			for j = 1, 8 do
				churn[j] = string.rep('x', 32 + (i * 7 + j * 13) % 400)
			end
		end
		fact('calls', calls)
		fact('caught', caught)
		fact('sample', (tostring(sample):gsub('%s+', ' ')))
		collectgarbage()
		fact('done', 1)
		pcall(g_resources.writeFileContents, '/lua-error-results.txt', table.concat(lines, '\n') .. '\n')
		scheduleEvent(function() g_app.exit() end, 300)
	end, 4000)
end
