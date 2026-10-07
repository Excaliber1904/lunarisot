-- LunarisOT's boot step (client launch chat, 2026-10-04; brief Security 6; deploy/CLIENT-LAUNCH-RESEARCH.md 1.5). init.lua
-- runs it first, before the settings and any module: it finishes an update that a crash or a power cut cut short
-- (.lunaris-update/journal.lua), forward when every new file is there and right, back from the previous version's
-- copies when one is not. It also gives the launch module (modules/client_launch) the file work it needs: on Windows
-- through LuaJIT ffi with Unicode paths (MoveFileExW replaces and works on the running exe; reads and writes go through
-- CreateFileW, because io.open and OTClient's g_resources.*InWorkDir read a folder such as C:\Users\Usuário\...
-- wrongly: unicode-path.ps1), io and os elsewhere.
-- No corelib here: g_resources, g_crypt, g_logger, io and ffi only. Every error is caught: the client always starts.

LunarisFS = {}

local work = g_resources.getWorkDir()
LunarisFS.work = work
LunarisFS.root = '.lunaris-update/'

local okFfi, ffi = pcall(require, 'ffi')
local windows = okFfi and ffi.os == 'Windows'
local C
if windows then
	local okDef = pcall(ffi.cdef, [[
		int MultiByteToWideChar(unsigned int cp, uint32_t flags, const char *str, int cb, uint16_t *wstr, int cch);
		int MoveFileExW(const uint16_t *from, const uint16_t *to, uint32_t flags);
		int CreateDirectoryW(const uint16_t *path, void *sa);
		int RemoveDirectoryW(const uint16_t *path);
		int DeleteFileW(const uint16_t *path);
		uint32_t GetFileAttributesW(const uint16_t *path);
		uint32_t GetLastError(void);
		void *OpenProcess(uint32_t access, int inherit, uint32_t pid);
		uint32_t WaitForSingleObject(void *handle, uint32_t ms);
		int CloseHandle(void *handle);
	]])
	-- (a second load of this file in the same Lua state finds the declarations made: that is fine)
	C = ffi.C
	windows = okDef or pcall(function() return C.GetLastError end)
end
-- reads and writes with Unicode paths (declared apart: an older copy of this file may have made the ones above)
local fileApi = false
if windows then
	pcall(ffi.cdef, [[
		void *CreateFileW(const uint16_t *name, uint32_t access, uint32_t share, void *sa, uint32_t disposition,
			uint32_t flags, void *templateFile);
		int GetFileSizeEx(void *file, int64_t *size);
		int ReadFile(void *file, void *buffer, uint32_t toRead, uint32_t *done, void *overlapped);
		int WriteFile(void *file, const void *buffer, uint32_t toWrite, uint32_t *done, void *overlapped);
		int FlushFileBuffers(void *file);
	]])
	fileApi = pcall(function() return C.CreateFileW and C.GetFileSizeEx and C.ReadFile and C.WriteFile and C.FlushFileBuffers end)
end
-- a file's size without opening it (WIN32_FILE_ATTRIBUTE_DATA: attributes, three FILETIMEs, size high, size low)
local sizeApi = false
if windows then
	pcall(ffi.cdef, [[
		typedef struct { uint32_t attributes; uint32_t times[6]; uint32_t sizeHigh; uint32_t sizeLow; } LUNARIS_FILE_DATA;
		int GetFileAttributesExW(const uint16_t *name, int level, LUNARIS_FILE_DATA *data);
	]])
	sizeApi = pcall(function() return C.GetFileAttributesExW and ffi.sizeof('LUNARIS_FILE_DATA') == 36 end)
end

local function wide(s)
	local n = C.MultiByteToWideChar(65001, 0, s, -1, nil, 0)
	local buf = ffi.new('uint16_t[?]', n)
	C.MultiByteToWideChar(65001, 0, s, -1, buf, n)
	return buf
end

local INVALID = 0xFFFFFFFF
local DIRECTORY = 0x10
local INVALID_HANDLE = windows and ffi.cast('void *', -1)
local CHUNK = 16 * 1024 * 1024

-- a whole file through CreateFileW (nil when it cannot be read)
local function readWide(full)
	local GENERIC_READ, SHARE_ALL, OPEN_EXISTING, NORMAL = 0x80000000, 7, 3, 0x80
	local h = C.CreateFileW(wide(full), GENERIC_READ, SHARE_ALL, nil, OPEN_EXISTING, NORMAL, nil)
	if h == INVALID_HANDLE then
		return nil
	end
	local text = nil
	local size = ffi.new('int64_t[1]')
	if C.GetFileSizeEx(h, size) ~= 0 and size[0] >= 0 and size[0] < 0x7FFFFFFF then
		local n = tonumber(size[0])
		local buf = ffi.new('uint8_t[?]', math.max(n, 1))
		local done = ffi.new('uint32_t[1]')
		local at = 0
		while at < n do
			if C.ReadFile(h, buf + at, math.min(n - at, CHUNK), done, nil) == 0 or done[0] == 0 then
				break
			end
			at = at + done[0]
		end
		if at == n then
			text = ffi.string(buf, n)
		end
	end
	C.CloseHandle(h)
	return text
end

-- a whole file written through CreateFileW and flushed to the disk (true on success)
local function writeWide(full, text)
	local GENERIC_WRITE, CREATE_ALWAYS, NORMAL = 0x40000000, 2, 0x80
	local h = C.CreateFileW(wide(full), GENERIC_WRITE, 0, nil, CREATE_ALWAYS, NORMAL, nil)
	if h == INVALID_HANDLE then
		return false
	end
	local n = #text
	local p = ffi.cast('const uint8_t *', text)
	local done = ffi.new('uint32_t[1]')
	local at = 0
	while at < n do
		if C.WriteFile(h, p + at, math.min(n - at, CHUNK), done, nil) == 0 or done[0] == 0 then
			break
		end
		at = at + done[0]
	end
	local ok = at == n and C.FlushFileBuffers(h) ~= 0
	C.CloseHandle(h)
	return ok
end

-- the full path of a work-dir path ("modules/x/y.lua")
function LunarisFS.full(path)
	return work .. path
end

function LunarisFS.exists(path)
	if windows then
		return C.GetFileAttributesW(wide(work .. path)) ~= INVALID
	end
	local f = io.open(work .. path, 'rb')
	if f then
		f:close()
		return true
	end
	return false
end

-- a file's size in bytes (nil when it is missing or a folder)
function LunarisFS.size(path)
	if sizeApi then
		local data = ffi.new('LUNARIS_FILE_DATA')
		if C.GetFileAttributesExW(wide(work .. path), 0, data) == 0 or bit.band(data.attributes, DIRECTORY) ~= 0 then
			return nil
		end
		return data.sizeHigh * 4294967296 + data.sizeLow
	end
	local text = LunarisFS.read(path)
	return text and #text or nil
end

function LunarisFS.isDir(path)
	if windows then
		local a = C.GetFileAttributesW(wide(work .. path))
		return a ~= INVALID and bit.band(a, DIRECTORY) ~= 0
	end
	return false
end

-- every folder of a file's path, made when missing
function LunarisFS.makeParents(path)
	local dir = ''
	for part in path:gmatch('([^/]+)/') do
		dir = dir .. part .. '/'
		if windows then
			C.CreateDirectoryW(wide(work .. dir), nil)
		elseif not LunarisFS.exists(dir) then
			os.execute('mkdir "' .. (work .. dir):gsub('"', '') .. '"')
		end
	end
end

-- moves a file (replacing the target), its folders made first; true on success
function LunarisFS.move(from, to)
	LunarisFS.makeParents(to)
	if windows then
		-- MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH
		return C.MoveFileExW(wide(work .. from), wide(work .. to), 1 + 8) ~= 0
	end
	os.remove(work .. to)
	return os.rename(work .. from, work .. to) == true
end

function LunarisFS.delete(path)
	if windows then
		return C.DeleteFileW(wide(work .. path)) ~= 0
	end
	return os.remove(work .. path) == true
end

function LunarisFS.removeDir(path)
	if windows then
		return C.RemoveDirectoryW(wide(work .. path)) ~= 0
	end
	return os.remove(work .. path) == true
end

function LunarisFS.read(path)
	if fileApi then
		return readWide(work .. path)
	end
	local f = io.open(work .. path, 'rb')
	if not f then
		return nil
	end
	local text = f:read('*a')
	f:close()
	return text
end

-- a file written whole: to a temporary name first, then moved into place (a cut write never leaves half a file)
function LunarisFS.write(path, text)
	LunarisFS.makeParents(path)
	local tmp = path .. '.tmp'
	if fileApi then
		return writeWide(work .. tmp, text) and LunarisFS.move(tmp, path)
	end
	local f = io.open(work .. tmp, 'wb')
	if not f then
		return false
	end
	local ok = f:write(text) ~= nil
	ok = f:close() and ok
	return ok and LunarisFS.move(tmp, path)
end

-- Files in the settings folder (where config.otml is; client chat 3, 2026-10-07: Remember Me's device file and its locks,
-- modules/client_entergame, login-tokens.diff): full paths through the same Unicode functions (the folder is under the
-- Windows user's own folder, which may have letters such as "á" in its name). A lock is a file one process has open
-- alone: another's open fails until the holder closes it, and Windows closes it when the holder ends, a crash too.
local function settingsPath(name)
	local dir = g_resources.getWriteDir()
	-- (OTClient's --user-dir=<path> gives the folder without its last separator)
	if not dir:find('[/\\]$') then
		dir = dir .. '/'
	end
	return dir .. name
end

-- real locks here (Windows' file functions); without them tryLock gives true and nothing is held
LunarisFS.canLock = fileApi

-- a settings file's whole text, or nil and why: 'missing', or 'unreadable' (it is there, but another program holds it
-- now, or reading it failed)
function LunarisFS.readSettings(name)
	local full = settingsPath(name)
	if fileApi then
		local text = readWide(full)
		if text then
			return text
		end
		if C.GetFileAttributesW(wide(full)) == INVALID then
			return nil, 'missing'
		end
		return nil, 'unreadable'
	end
	local f = io.open(full, 'rb')
	if not f then
		return nil, 'missing'
	end
	local text = f:read('*a')
	f:close()
	return text
end

-- a settings file written whole: to a temporary name, flushed, then moved over the old one, so a reader finds the old
-- text or the new, never half of one (true on success)
function LunarisFS.writeSettings(name, text)
	local full = settingsPath(name)
	local tmp = full .. '.tmp'
	if fileApi then
		-- MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH
		return writeWide(tmp, text) and C.MoveFileExW(wide(tmp), wide(full), 1 + 8) ~= 0
	end
	local f = io.open(tmp, 'wb')
	if not f then
		return false
	end
	local ok = f:write(text) ~= nil
	ok = f:close() and ok
	os.remove(full)
	return ok and os.rename(tmp, full) == true
end

-- the lock <name> in the settings folder: its handle when this process holds it now, nil when another process does (or
-- the folder can't be written); true where there are no such locks (LunarisFS.canLock false: not Windows)
function LunarisFS.tryLock(name)
	if not fileApi then
		return true
	end
	-- GENERIC_READ | GENERIC_WRITE, no sharing, OPEN_ALWAYS
	local h = C.CreateFileW(wide(settingsPath(name)), 0xC0000000, 0, nil, 4, 0x80, nil)
	if h == INVALID_HANDLE then
		return nil
	end
	return h
end

function LunarisFS.unlock(handle)
	if handle and handle ~= true and fileApi then
		C.CloseHandle(handle)
	end
end

if windows then
	pcall(ffi.cdef, 'void Sleep(uint32_t ms);')
end
-- waits ms milliseconds in place (only for a lock another process holds a few milliseconds)
function LunarisFS.sleep(ms)
	if windows then
		pcall(function() C.Sleep(ms) end)
	end
end

-- a file's SHA-256 (lower-case hex), '' when it cannot be read
function LunarisFS.sha256(path)
	local text = LunarisFS.read(path)
	if not text then
		return ''
	end
	return tostring(g_crypt.sha256(text)):lower()
end

-- a Lua table file our own update code wrote ("return { ... }"), read without letting it call anything
function LunarisFS.readTable(path)
	local text = LunarisFS.read(path)
	if not text then
		return nil
	end
	local chunk = loadstring(text, '=' .. path)
	if not chunk then
		return nil
	end
	setfenv(chunk, {})
	local ok, value = pcall(chunk)
	if ok and type(value) == 'table' then
		return value
	end
	return nil
end

-- a value as Lua source (strings, numbers, booleans and tables of them)
function LunarisFS.serialize(value, indent)
	indent = indent or ''
	local t = type(value)
	if t == 'string' then
		return string.format('%q', value)
	elseif t == 'number' or t == 'boolean' then
		return tostring(value)
	elseif t == 'table' then
		local out = { '{\n' }
		local inner = indent .. '\t'
		local n = #value
		for i = 1, n do
			out[#out + 1] = inner .. LunarisFS.serialize(value[i], inner) .. ',\n'
		end
		local keys = {}
		for k in pairs(value) do
			if type(k) == 'string' then
				keys[#keys + 1] = k
			end
		end
		table.sort(keys)
		for _, k in ipairs(keys) do
			out[#out + 1] = inner .. '[' .. string.format('%q', k) .. '] = ' .. LunarisFS.serialize(value[k], inner) .. ',\n'
		end
		out[#out + 1] = indent .. '}'
		return table.concat(out)
	end
	return 'nil'
end

-- init.lua runs this step before it sets up the log file: its lines wait in earlyLog until init.lua calls flushLog
LunarisFS.earlyLog = LunarisFS.earlyLog or {}
local function log(text, warning)
	local line = '[update] ' .. text
	if LunarisFS.earlyLog then
		LunarisFS.earlyLog[#LunarisFS.earlyLog + 1] = { line = line, warning = warning }
	elseif g_logger then
		if warning then
			g_logger.warning(line)
		else
			g_logger.info(line)
		end
	end
end

function LunarisFS.flushLog()
	local lines = LunarisFS.earlyLog or {}
	LunarisFS.earlyLog = nil
	for _, entry in ipairs(lines) do
		log(entry.line:sub(#'[update] ' + 1), entry.warning)
	end
end

-- after an update's restart: the new process waits (10 s at most) until the old one has ended, so it never reads the
-- settings, the session marks or the log while the old one still writes them (first of all, before the log is kept:
-- security review, 2026-10-04). The old process ended on purpose: its session mark goes below.
local restartedPid = nil
local okWait, errWait = pcall(function()
	local restart = LunarisFS.readTable(LunarisFS.root .. 'restart.lua')
	if not restart then
		return
	end
	LunarisFS.delete(LunarisFS.root .. 'restart.lua')
	local pid = tonumber(restart.pid)
	if windows and pid and pid > 0 and pid ~= g_platform.getProcessId() then
		restartedPid = pid
		local SYNCHRONIZE = 0x00100000
		local handle = C.OpenProcess(SYNCHRONIZE, 0, pid)
		if handle ~= nil then
			C.WaitForSingleObject(handle, 10000)
			C.CloseHandle(handle)
		end
	end
end)
if not okWait then
	log('waiting for the old process failed: ' .. tostring(errWait), true)
end

-- the last session's log, kept as <name>.previous.log before this session's log starts over it (OTClient empties its
-- log at every start): a report about that session sends it (modules/client_reports). Before the log is set up, so
-- the file is not open yet.
local okKeep, errKeep = pcall(function()
	local name = g_app.getCompactName()
	if name ~= '' and LunarisFS.exists(name .. '.log') then
		LunarisFS.move(name .. '.log', name .. '.previous.log')
	end
end)
if not okKeep then
	log('keeping the last log failed: ' .. tostring(errKeep), true)
end

-- this session, marked in .lunaris-update/sessions.lua until it closes normally (LunarisFS.endSession, called by
-- modules/client_reports when the client closes): a mark left by a session whose process is gone means that session did
-- not close normally (a crash, or a forced stop). One that started before Windows last started is left out (the PC was
-- shut down or lost power). LunarisFS.lastSessions lists them for client_reports, which offers a report.
local SESSIONS = LunarisFS.root .. 'sessions.lua'
LunarisFS.lastSessions = {}
local uptime = nil
if windows then
	pcall(ffi.cdef, 'uint64_t GetTickCount64(void);')
	pcall(function() uptime = tonumber(C.GetTickCount64()) / 1000 end)
end

local function processAlive(pid)
	if not windows then
		return false
	end
	local SYNCHRONIZE, WAIT_TIMEOUT = 0x00100000, 258
	local handle = C.OpenProcess(SYNCHRONIZE, 0, pid)
	if handle == nil then
		return false
	end
	local running = C.WaitForSingleObject(handle, 0) == WAIT_TIMEOUT
	C.CloseHandle(handle)
	return running
end

local okSession, errSession = pcall(function()
	local booted = uptime and (os.time() - uptime - 60) or 0
	local keep = {}
	for _, s in ipairs(LunarisFS.readTable(SESSIONS) or {}) do
		local pid, started = tonumber(type(s) == 'table' and s.pid), tonumber(type(s) == 'table' and s.started)
		if pid and started and pid ~= restartedPid then
			if processAlive(pid) then
				keep[#keep + 1] = s
			elseif started >= booted then
				LunarisFS.lastSessions[#LunarisFS.lastSessions + 1] = { started = started, build = tostring(s.build or '') }
			end
		end
	end
	keep[#keep + 1] = { pid = g_platform.getProcessId(), started = os.time(), build = tostring(LUNARIS_BUILD or '') }
	LunarisFS.write(SESSIONS, 'return ' .. LunarisFS.serialize(keep))
end)
if not okSession then
	log('the session mark failed: ' .. tostring(errSession), true)
end

-- this session closed normally: its mark goes
function LunarisFS.endSession()
	local pid = g_platform.getProcessId()
	local keep = {}
	for _, s in ipairs(LunarisFS.readTable(SESSIONS) or {}) do
		if type(s) == 'table' and tonumber(s.pid) ~= pid then
			keep[#keep + 1] = s
		end
	end
	return LunarisFS.write(SESSIONS, 'return ' .. LunarisFS.serialize(keep))
end

-- the swap a journal describes, forward; on a missing or wrong new file, back. Returns true when the new version is in
-- place. (The launch module calls it after staging; at the start it finishes a cut one.)
-- Each update keeps the files it replaces in rollback/<serial>/ (one rollback: the launch module deletes the older set
-- after a good update), so going back never takes a file from an older update.
function LunarisFS.applyJournal(journal)
	local root = LunarisFS.root
	local backDir = root .. 'rollback/' .. tostring(journal.serial) .. '/'
	local failed = nil
	journal.state = 'swapping'
	LunarisFS.write(root .. 'journal.lua', 'return ' .. LunarisFS.serialize(journal))
	for _, e in ipairs(journal.files) do
		local staged = root .. 'staging/' .. e.p
		local back = backDir .. e.p
		if e.action == 'drop' then
			if LunarisFS.exists(e.p) and not LunarisFS.move(e.p, back) then
				failed = 'could not set aside ' .. e.p
				break
			end
		elseif LunarisFS.exists(staged) then
			if LunarisFS.sha256(staged) ~= e.h then
				failed = 'the new ' .. e.p .. ' is not the signed one'
				break
			end
			if LunarisFS.exists(e.p) and LunarisFS.sha256(e.p) ~= e.h and not LunarisFS.move(e.p, back) then
				failed = 'could not set aside ' .. e.p
				break
			end
			if not LunarisFS.move(staged, e.p) then
				failed = 'could not put ' .. e.p .. ' in place'
				break
			end
		elseif LunarisFS.sha256(e.p) ~= e.h then
			failed = 'the new ' .. e.p .. ' is missing'
			break
		end
	end
	if failed then
		-- back: what this update set aside returns, what it added goes
		for _, e in ipairs(journal.files) do
			local back = backDir .. e.p
			if LunarisFS.exists(back) then
				LunarisFS.move(back, e.p)
			elseif e.action == 'add' and LunarisFS.exists(e.p) and LunarisFS.sha256(e.p) == e.h then
				LunarisFS.delete(e.p)
			end
		end
		LunarisFS.delete(root .. 'journal.lua')
		log('rolled back the update to serial ' .. tostring(journal.serial) .. ': ' .. failed)
		return false, failed
	end
	if journal.installed then
		LunarisFS.write(root .. 'installed.json', journal.installed)
	end
	LunarisFS.delete(root .. 'journal.lua')
	log('update to serial ' .. tostring(journal.serial) .. ' in place (' .. #journal.files .. ' files)')
	return true
end

-- at the start: a journal left behind is finished now
local ok, err = pcall(function()
	local journal = LunarisFS.readTable(LunarisFS.root .. 'journal.lua')
	if not journal then
		if LunarisFS.exists(LunarisFS.root .. 'journal.lua') then
			LunarisFS.delete(LunarisFS.root .. 'journal.lua')
		end
		return
	end
	if type(journal.files) ~= 'table' then
		LunarisFS.delete(LunarisFS.root .. 'journal.lua')
		return
	end
	if journal.state == 'ready' or journal.state == 'swapping' then
		log('finishing an update a stop cut short (serial ' .. tostring(journal.serial) .. ')')
		LunarisFS.applyJournal(journal)
	else
		LunarisFS.delete(LunarisFS.root .. 'journal.lua')
	end
end)
if not ok then
	log('the boot step failed: ' .. tostring(err), true)
end
