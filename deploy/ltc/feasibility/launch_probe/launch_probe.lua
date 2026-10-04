-- Lunaris Client launch probe (test only: build-ltc.ps1 -TestMods, never shipped; client launch chat, 2026-10-04).
-- Measures where the start-up time goes, and checks on this exe what a self-updater can do from Lua: LuaJIT's ffi
-- with Windows' MoveFileExW (replace, Unicode paths, the running exe), the RSA-3072 signature check through OpenSSL
-- (OutputMessage:encryptRsa), hashing every client file (g_resources.fileSha256InWorkDir) and HTTPS through g_http.
-- Results are "[PROBE] ..." warning lines in the client's log (warnings are written at once); the runner
-- deploy/ltc/feasibility/launch-probe.ps1 starts the client, times its window, reads the lines and stops it.
LaunchProbe = {}

local T = g_clock.realMillis
local function log(text)
	g_logger.warning('[PROBE] ' .. text)
end
local function mark(what)
	log(string.format('mark %s %d', what, T()))
end

mark('probe')

-- every module step init.lua takes, and the 15.11 game files (loaded inside client_entergame's init)
for _, name in ipairs({ 'ensureModuleLoaded', 'autoLoadModules' }) do
	local orig = g_modules[name]
	g_modules[name] = function(...)
		local t0 = T()
		local result = orig(...)
		local args = { ... }
		log(string.format('step %s(%s) %d ms, done at %d', name, tostring(args[#args]), T() - t0, T()))
		return result
	end
end
for _, name in ipairs({ 'loadAppearances', 'loadStaticData', 'loadDat' }) do
	local orig = g_things[name]
	if orig then
		g_things[name] = function(...)
			local t0 = T()
			local result = orig(...)
			log(string.format('step g_things.%s %d ms', name, T() - t0))
			return result
		end
	end
end
if g_sounds and g_sounds.loadClientFiles then
	local orig = g_sounds.loadClientFiles
	g_sounds.loadClientFiles = function(...)
		local t0 = T()
		local result = orig(...)
		log(string.format('step g_sounds.loadClientFiles %d ms', T() - t0))
		return result
	end
end

local function hex2bin(h)
	return (h:gsub('..', function(c) return string.char(tonumber(c, 16)) end))
end

-- a < b for two byte strings of the same length (big-endian numbers)
local function lessThan(a, b)
	for i = 1, #a do
		local x, y = a:byte(i), b:byte(i)
		if x ~= y then
			return x < y
		end
	end
	return false
end

-- the PKCS#1 v1.5 check: OpenSSL does s^e mod n (OutputMessage:encryptRsa, no padding), Lua compares the whole block
local DIGEST_INFO = hex2bin('3031300d060960864801650304020105000420')
local function verify(nDec, nBin, message, sig)
	if #sig ~= #nBin or not lessThan(sig, nBin) then
		return false, 'size or s >= n'
	end
	g_crypt.rsaSetPublicKey(nDec, '65537')
	local ok, em = pcall(function()
		if g_crypt.rsaGetSize() ~= #nBin then
			error('key size ' .. g_crypt.rsaGetSize())
		end
		local m = OutputMessage.create()
		m:setBuffer(sig)
		m:encryptRsa()
		return m:getBuffer()
	end)
	-- the game login shares this key: put the game's back at once
	g_crypt.rsaSetPublicKey((G and G.currentRsa) or OTSERV_RSA, '65537')
	if not ok then
		return false, tostring(em)
	end
	local expected = '\0\1' .. string.rep('\255', #nBin - 3 - #DIGEST_INFO - 32) .. '\0' .. DIGEST_INFO .. hex2bin(g_crypt.sha256(message))
	return em == expected, 'compared ' .. #em .. ' bytes'
end

function LaunchProbe.signature()
	local V = LaunchProbeVector
	local nBin = hex2bin(V.n_hex)
	local t0 = T()
	local good, goodWhy = verify(V.n_dec, nBin, V.msg, hex2bin(V.sig_hex))
	local t1 = T()
	local bad, badWhy = verify(V.n_dec, nBin, V.msg, hex2bin(V.bad_hex))
	local other = verify(V.n_dec, nBin, V.msg .. ' ', hex2bin(V.sig_hex))
	local big = verify(V.n_dec, nBin, V.msg, string.rep('\255', 384))
	log(string.format('signature: good=%s (%s, %d ms) flipped-bit=%s (%s) other-message=%s s>=n=%s game-key-restored=%s',
		tostring(good), goodWhy, t1 - t0, tostring(bad), badWhy, tostring(other), tostring(big), tostring(g_crypt.rsaGetSize() == 128)))
end

function LaunchProbe.renames(ffi)
	if not ffi or ffi.os ~= 'Windows' then
		log('renames: skipped (no ffi or not Windows)')
		return
	end
	local okDef, errDef = pcall(ffi.cdef, [[
		int MultiByteToWideChar(unsigned int cp, uint32_t flags, const char *str, int cb, uint16_t *wstr, int cch);
		int MoveFileExW(const uint16_t *from, const uint16_t *to, uint32_t flags);
		int CreateDirectoryW(const uint16_t *path, void *sa);
		int RemoveDirectoryW(const uint16_t *path);
		int DeleteFileW(const uint16_t *path);
		uint32_t GetLastError(void);
	]])
	if not okDef then
		log('renames: cdef failed ' .. tostring(errDef))
		return
	end
	local C = ffi.C
	local function w(s)
		local n = C.MultiByteToWideChar(65001, 0, s, -1, nil, 0)
		local buf = ffi.new('uint16_t[?]', n)
		C.MultiByteToWideChar(65001, 0, s, -1, buf, n)
		return buf
	end
	local REPLACE, THROUGH = 1, 8
	local function move(from, to, flags)
		local r = C.MoveFileExW(w(from), w(to), flags)
		return r ~= 0, r ~= 0 and 0 or C.GetLastError()
	end
	local work = g_resources.getWorkDir()
	local base = work .. '.lunaris-probe/'
	C.CreateDirectoryW(w(base), nil)
	g_resources.writeFileContentsToWorkDir('.lunaris-probe/sub/a.txt', 'AAA')
	g_resources.writeFileContentsToWorkDir('.lunaris-probe/b.txt', 'BBB')
	local nested = g_resources.fileExistsInWorkDir('.lunaris-probe/sub/a.txt')
	local replaced, e1 = move(base .. 'sub/a.txt', base .. 'b.txt', REPLACE + THROUGH)
	local f = io.open(base .. 'b.txt', 'rb')
	local content = f and f:read('*a') or 'unreadable'
	if f then f:close() end
	local unicodeDir = base .. 'Ünïcødé-月光'
	local madeDir = C.CreateDirectoryW(w(unicodeDir), nil) ~= 0
	local intoUnicode, e2 = move(base .. 'b.txt', unicodeDir .. '/b.txt', REPLACE + THROUGH)
	local outOfUnicode, e3 = move(unicodeDir .. '/b.txt', base .. 'b.txt', REPLACE + THROUGH)
	log(string.format('renames: nested write=%s replace=%s(err %d) content=%s unicode dir=%s into=%s(err %d) back=%s(err %d)',
		tostring(nested), tostring(replaced), e1, content, tostring(madeDir), tostring(intoUnicode), e2, tostring(outOfUnicode), e3))
	-- the running exe: rename it away, put a copy at its place (a "new" exe), take the copy away, rename it back
	local exe = work .. 'LunarisClient.exe'
	local aside = base .. 'LunarisClient.old.exe'
	local away, e4 = move(exe, aside, THROUGH)
	local copied = away and g_platform.copyFile(aside, exe)
	local copyThere = g_resources.fileExistsInWorkDir('LunarisClient.exe')
	local back, e5 = false, -1
	if away then
		back, e5 = move(aside, exe, REPLACE + THROUGH)
	end
	log(string.format('renames: running exe away=%s(err %d) copy-in-place=%s/%s back-with-replace=%s(err %d) exe-present=%s',
		tostring(away), e4, tostring(copied), tostring(copyThere), tostring(back), e5, tostring(g_resources.fileExistsInWorkDir('LunarisClient.exe'))))
	C.DeleteFileW(w(base .. 'b.txt'))
	C.RemoveDirectoryW(w(unicodeDir))
	C.RemoveDirectoryW(w(base .. 'sub'))
	C.RemoveDirectoryW(w(base))
end

-- every file of the client hashed in the client (files.txt beside this file: "path<tab>sha256" from the runner)
function LaunchProbe.hashing()
	local list = io.open(g_resources.getWorkDir() .. 'mods/lunaris_launch_probe/files.txt', 'rb')
	if not list then
		log('hashing: no files.txt')
		return
	end
	local entries = {}
	for line in list:lines() do
		local path, sha = line:match('^(.-)\t(%x+)\r?$')
		if path then
			entries[#entries + 1] = { path, sha }
		end
	end
	list:close()
	local t0, wrong, empty = T(), 0, 0
	for _, entry in ipairs(entries) do
		local got = g_resources.fileSha256InWorkDir(entry[1])
		if got == '' then
			empty = empty + 1
		elseif got ~= entry[2] then
			wrong = wrong + 1
		end
	end
	log(string.format('hashing: %d files in %d ms, %d wrong, %d unreadable', #entries, T() - t0, wrong, empty))
end

local URLS = {
	'https://www.google.com/generate_204',
	'https://www.cloudflare.com/cdn-cgi/trace',
	'https://letsencrypt.org/',
	'https://github.com/',
	'http://example.com/',
	-- must all be refused: a self-signed certificate, another host's, an expired one, an unknown root
	'https://self-signed.badssl.com/',
	'https://wrong.host.badssl.com/',
	'https://expired.badssl.com/',
	'https://untrusted-root.badssl.com/',
}
local savedTimeout
function LaunchProbe.https(i)
	if i == 1 then
		savedTimeout = HTTP.timeout
		HTTP.timeout = 10
	end
	local url = URLS[i]
	if not url then
		HTTP.timeout = savedTimeout
		mark('done')
		log('DONE')
		return
	end
	local t0 = T()
	HTTP.get(url, function(data, err)
		log(string.format('https: %s -> %s (%d ms)', url, err and ('error: ' .. tostring(err):sub(1, 160)) or ('ok, ' .. #(data or '') .. ' bytes'), T() - t0))
		addEvent(function() LaunchProbe.https(i + 1) end)
	end)
end

function LaunchProbe.capabilities()
	local okFfi, ffi = pcall(require, 'ffi')
	log(string.format('lua %s, jit %s, ffi %s, io.open %s, os.rename %s, platform %s, os %s',
		tostring(_VERSION), jit and jit.version or 'none', okFfi and (ffi.os .. '/' .. ffi.arch) or ('none: ' .. tostring(ffi)),
		type(io) == 'table' and type(io.open) or 'none', type(os.rename), g_window.getPlatformType(), g_app.getOs()))
	log('dirs: work ' .. g_resources.getWorkDir() .. ' | write ' .. g_resources.getWriteDir())
	for _, step in ipairs({ { 'renames', function() LaunchProbe.renames(okFfi and ffi) end }, { 'signature', LaunchProbe.signature }, { 'hashing', LaunchProbe.hashing } }) do
		local ok, err = pcall(step[2])
		if not ok then
			log(step[1] .. ': ERROR ' .. tostring(err))
		end
	end
	LaunchProbe.https(1)
end

local function waitForLogin(tries)
	local window = g_ui.getRootWidget():recursiveGetChildById('enterGame')
	if window and window:isVisible() then
		mark('login-visible')
		scheduleEvent(LaunchProbe.capabilities, 1500)
		return
	end
	if tries < 3000 then
		addEvent(function() waitForLogin(tries + 1) end)
	else
		log('the login window never showed')
	end
end

function LaunchProbe.init()
	connect(g_app, { onRun = function()
		mark('onRun')
		addEvent(function()
			mark('first-poll')
			waitForLogin(0)
		end)
	end })
end
