-- The exe's facts (test only: build-ltc.ps1 -TestMods, never shipped; client launch chat, 2026-10-04; D73,
-- deploy/CLIENT-LAUNCH-RESEARCH.md 8.3 "prove the unchanged build first"): at the login screen, the version strings the
-- exe reports, its graphics and platform, and every game feature on at the client's protocol (15.11), as
-- "[FACTS] <name> <value>" lines; then the client closes. deploy/ltc/feasibility/exe-facts.ps1 runs it with the release
-- exe and with ours and compares the lines.
ExeFacts = {}

local function fact(name, value)
	g_logger.warning('[FACTS] ' .. name .. ' ' .. tostring(value))
end

-- the start-up time: the client's clock (0 at its start) when the login screen first shows
local function waitForLogin()
	if LunarisScreen and LunarisScreen.showing and LunarisScreen.showing('login') then
		fact('loginScreenMs', g_clock.millis())
		return
	end
	scheduleEvent(waitForLogin, 20)
end

function ExeFacts.init()
	waitForLogin()
	scheduleEvent(function()
		fact('version', g_app.getVersion())
		fact('buildRevision', g_app.getBuildRevision())
		fact('buildType', g_app.getBuildType and g_app.getBuildType() or '')
		fact('buildArch', g_app.getBuildArch and g_app.getBuildArch() or '')
		fact('os', g_app.getOs and g_app.getOs() or '')
		fact('platformType', g_window.getPlatformType())
		fact('graphics', tostring(g_graphics.getVendor()) .. ' / ' .. tostring(g_graphics.getRenderer()) .. ' / ' .. tostring(g_graphics.getVersion()))
		fact('clientVersion', g_game.getClientVersion())
		fact('protocolVersion', g_game.getProtocolVersion())
		local on = {}
		-- (OTClient 4.1's features end at 136: LastGameFeature is 137, and a number past it breaks the call)
		for id = 0, 136 do
			if g_game.getFeature(id) then
				on[#on + 1] = id
			end
		end
		fact('features', table.concat(on, ','))
		fact('luajit', jit and jit.version or 'none')
		-- sound (OpenAL Soft: in the release exe, or OpenAL32.dll beside ours)
		fact('audio', g_sounds.isAudioEnabled())
		local okFfi, ffi = pcall(require, 'ffi')
		if okFfi and ffi.os == 'Windows' then
			local okAl, where = pcall(function()
				pcall(ffi.cdef, [[
					void *GetModuleHandleW(const uint16_t *name);
					uint32_t GetModuleFileNameW(void *module, uint16_t *path, uint32_t size);
				]])
				local name = ffi.new('uint16_t[13]')
				for i = 1, 12 do name[i - 1] = ('OpenAL32.dll'):byte(i) end
				local module = ffi.C.GetModuleHandleW(name)
				if module == nil then
					return 'none (inside the exe)'
				end
				local path = ffi.new('uint16_t[520]')
				local n = ffi.C.GetModuleFileNameW(module, path, 520)
				local out = {}
				for i = 0, n - 1 do out[#out + 1] = path[i] < 128 and string.char(path[i]) or '?' end
				local text = table.concat(out)
				return text:lower():find(g_resources.getWorkDir():gsub('/', '\\'):lower(), 1, true) and 'beside the exe' or text
			end)
			fact('openal', okAl and where or 'unknown')
		end
		fact('done', 1)
		scheduleEvent(function() g_app.exit() end, 500)
	end, 12000)
end
