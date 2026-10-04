-- The client in a folder whose name is not plain ASCII (test only: build-ltc.ps1 -TestMods, never shipped; client launch
-- chat, 2026-10-04): Windows user names such as "Usuário" or "José" put the installed client under such a folder
-- (%LOCALAPPDATA%\Programs\LunarisOT). Each way the updater, Repair Files and the boot step reach the client's own files
-- is tried after init.lua, as "<name> <value>" lines in the settings folder's unicode-facts.txt (the log file may not
-- open in such a folder) and in the log; then the client closes. deploy/ltc/feasibility/unicode-path.ps1 copies a test
-- build into such folders, runs it and reads the lines.
UnicodePath = {}

local lines = {}

local function fact(name, value)
	lines[#lines + 1] = name .. ' ' .. tostring(value)
	g_logger.warning('[FACTS] ' .. name .. ' ' .. tostring(value))
end

local function try(name, f)
	local ok, value = pcall(f)
	fact(name, ok and tostring(value) or ('error ' .. tostring(value)))
end

function UnicodePath.init()
	scheduleEvent(function()
		local work = g_resources.getWorkDir()
		fact('workDir', work)
		local want = g_crypt.sha256(g_resources.readFileContents('/init.lua'))
		fact('physfsSha256', want)
		try('fileExistsInWorkDir', function() return g_resources.fileExistsInWorkDir('init.lua') end)
		try('fileSha256InWorkDir', function() return g_resources.fileSha256InWorkDir('init.lua') == want end)
		try('ioOpen', function()
			local f = io.open(work .. 'init.lua', 'rb')
			if f then
				f:close()
			end
			return f ~= nil
		end)
		if LunarisFS then
			try('fsExists', function() return LunarisFS.exists('init.lua') end)
			try('fsRead', function() return LunarisFS.read('init.lua') ~= nil end)
			try('fsSha256', function() return LunarisFS.sha256 and LunarisFS.sha256('init.lua') == want or 'missing' end)
			try('fsWrite', function()
				local ok = LunarisFS.write('.lunaris-update/unicode-test.txt', 'unicode test')
				local back = LunarisFS.read('.lunaris-update/unicode-test.txt')
				LunarisFS.delete('.lunaris-update/unicode-test.txt')
				return ok == true and back == 'unicode test'
			end)
			try('writeToWorkDir', function()
				local ok = g_resources.writeFileContentsToWorkDir('.lunaris-update/unicode-physfs.txt', 'physfs test')
				local exists = LunarisFS.exists('.lunaris-update/unicode-physfs.txt')
				LunarisFS.delete('.lunaris-update/unicode-physfs.txt')
				return ok == true and exists
			end)
		else
			fact('fsExists', 'no LunarisFS')
		end
		fact('done', 1)
		pcall(g_resources.writeFileContents, '/unicode-facts.txt', table.concat(lines, '\n') .. '\n')
		scheduleEvent(function() g_app.exit() end, 300)
	end, 4000)
end
