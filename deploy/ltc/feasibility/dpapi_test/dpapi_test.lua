-- Windows' DPAPI for the Remember Me token (test only: build-ltc.ps1 -TestMods, never shipped; client launch chat,
-- 2026-10-04; deploy/ltc/cxx/c4-dpapi.diff; deploy/CLIENT-LAUNCH-RESEARCH.md 9: "DPAPI round trip; copying the file to
-- another user fails"). g_crypt.protect/unprotect: a round trip (plain, empty, binary, long), a changed blob, garbage and
-- base64 of nothing all come back as ''; one protected sample is written for deploy/ltc/feasibility/dpapi-test.ps1,
-- which checks that Windows bound it to this user's own key. "<name> <value>" lines in the settings folder's
-- dpapi-results.txt; then the client closes.
DpapiTest = {}

local lines = {}

local function fact(name, value)
	lines[#lines + 1] = name .. ' ' .. tostring(value)
	g_logger.warning('[FACTS] ' .. name .. ' ' .. tostring(value))
end

function DpapiTest.init()
	scheduleEvent(function()
		if not g_crypt.protect or not g_crypt.unprotect then
			fact('api', 'missing')
		else
			fact('api', 'present')
			local token = string.rep('0123456789abcdef', 4)
			local sealed = g_crypt.protect(token)
			fact('sealedLength', #sealed)
			fact('sealedIsBase64', sealed:match('^[A-Za-z0-9+/]+=*$') ~= nil)
			fact('sealedHidesToken', not sealed:find(token, 1, true))
			fact('roundTrip', g_crypt.unprotect(sealed) == token)
			fact('twiceDiffers', g_crypt.protect(token) ~= sealed)
			fact('empty', g_crypt.unprotect(g_crypt.protect('')) == '')
			local binary = '\0\1\2\255' .. string.rep('x', 3) .. '\0'
			fact('binary', g_crypt.unprotect(g_crypt.protect(binary)) == binary)
			local long = string.rep('LunarisOT ', 5000)
			fact('long', g_crypt.unprotect(g_crypt.protect(long)) == long)
			-- one byte of the blob changed: refused (corelib's base64)
			local okRaw, raw = pcall(base64.decode, sealed)
			if okRaw and type(raw) == 'string' and #raw > 80 then
				local at = #raw - 20
				local changed = raw:sub(1, at - 1) .. string.char((raw:byte(at) + 1) % 256) .. raw:sub(at + 1)
				fact('tampered', g_crypt.unprotect(base64.encode(changed)) == '')
			else
				fact('tampered', 'skipped')
			end
			fact('garbage', g_crypt.unprotect('this is not base64!') == '')
			fact('nothing', g_crypt.unprotect('') == '')
			fact('notDpapi', g_crypt.unprotect(g_crypt.encrypt(token)) == '')
			fact('sample', sealed)
		end
		fact('done', 1)
		pcall(g_resources.writeFileContents, '/dpapi-results.txt', table.concat(lines, '\n') .. '\n')
		scheduleEvent(function() g_app.exit() end, 300)
	end, 4000)
end
