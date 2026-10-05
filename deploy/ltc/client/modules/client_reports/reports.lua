-- LunarisOT's problem reports (client launch chat, 2026-10-04; owner: "if there are any crashes or errors ... players
-- can report them and they are logged in an effective way ... so we can act fast to fix them"). A player sends a report
-- only by choice:
--   - after a crash (our own exe writes crashes/crash-<time>.txt and .dmp into the settings folder: deploy/ltc/cxx/
--     c6-crash-reports.diff) or a session that did not close normally (lunaris_boot.lua's session marks), the next start
--     asks once, at the login screen;
--   - Options > Help > Report a Problem, at any time (the player's own words).
-- A report holds what went wrong (the crash's text and minidump, or the player's words), the client's recent log (with
-- e-mail addresses and long codes taken out), the client's version, Windows, the processor, the memory, the graphics
-- card and the screen size; never a password. The minidump is the client's state at the crash, kept small: each
-- thread's place, no file paths (they hold the Windows user name) and no memory beyond what finds the place
-- (c6-crash-reports.diff). It goes over HTTPS to our login server (/client-report, kept 90 days) and its number
-- (LR-XXXXXX) is shown for support. One that could not be sent, or that the server could not take then, waits
-- (reports/pending-*.json in the settings folder, three at most) and goes again at the next start.

LunarisReports = {}
local R = LunarisReports

local MAX_LOG = 150 * 1024
local MAX_CRASH = 32 * 1024
local MAX_DUMP = 1024 * 1024
local MAX_TEXT = 1000
local MAX_PENDING = 3
local SEND_TIMEOUT = 30
local PENDING = '/reports/'
local CRASHES = '/crashes/'
local CRASHES_DIR = '/crashes'
local PENDING_DIR = '/reports'

local window
local box
local promptEvent
local sending = false

local function FS()
	return LunarisFS
end

local function closeBox()
	if box and not box:isDestroyed() then
		box:destroy()
	end
	box = nil
end

-- one message box at a time: its buttons ({ text, callback, enter, escape }), right to left
local function say(title, text, buttons)
	closeBox()
	local list, onEnter, onEscape = {}, nil, nil
	for _, b in ipairs(buttons or { { text = tr('Ok'), enter = true, escape = true } }) do
		local function press()
			closeBox()
			if b.callback then
				b.callback()
			end
		end
		list[#list + 1] = { text = b.text, callback = press }
		if b.enter then
			onEnter = press
		end
		if b.escape then
			onEscape = press
		end
	end
	box = displayGeneralBox(title, text, list, onEnter, onEscape)
	return box
end

-- the client's own text is Latin-1 (its fonts); a report is JSON in UTF-8
local function utf8FromLatin1(text)
	return (tostring(text or ''):gsub('[\128-\255]', function(c)
		local b = c:byte()
		return string.char(0xC0 + math.floor(b / 64), 0x80 + b % 64)
	end))
end

-- e-mail addresses and long codes (tokens, keys) never leave the PC
function R.redact(text)
	text = tostring(text or '')
	text = text:gsub('[%w%._%%%+%-]+@[%w%.%-]+%.%a%a+', '[e-mail]')
	text = text:gsub('%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x+', '[code]')
	return text
end

-- the end of a text, whole lines
local function tail(text, max)
	if #text <= max then
		return text
	end
	local cut = text:sub(-max)
	local nl = cut:find('\n', 1, true)
	return nl and cut:sub(nl + 1) or cut
end

local function windowsVersion()
	local okFfi, ffi = pcall(require, 'ffi')
	if not okFfi or ffi.os ~= 'Windows' then
		return g_platform.getOSName()
	end
	local ok, text = pcall(function()
		pcall(ffi.cdef, [[
			typedef struct { uint32_t size, major, minor, build, platform; uint16_t csd[128]; } LunarisOsVersion;
			int RtlGetVersion(LunarisOsVersion *info);
		]])
		local info = ffi.new('LunarisOsVersion')
		info.size = ffi.sizeof(info)
		if ffi.load('ntdll').RtlGetVersion(info) ~= 0 then
			return nil
		end
		return string.format('Windows %d.%d.%d', info.major, info.minor, info.build)
	end)
	return ok and text or g_platform.getOSName()
end

function R.clientInfo()
	local exe = FS() and FS().exists('LunarisClient.exe') and FS().sha256('LunarisClient.exe') or ''
	return {
		version = tostring(LUNARIS_VERSION or ''),
		build = tostring(LUNARIS_BUILD or ''),
		channel = tostring(LUNARIS_CHANNEL or ''),
		exe = exe:sub(1, 16),
		otclient = g_app.getVersion()
	}
end

function R.systemInfo()
	local size = g_window.getDisplaySize()
	local memory = tonumber(g_platform.getTotalSystemMemory()) or 0
	return {
		os = windowsVersion(),
		cpu = g_platform.getCPUName(),
		memory = string.format('%d MB', math.floor(memory / (1024 * 1024))),
		gpu = tostring(g_graphics.getRenderer()),
		gpuVendor = tostring(g_graphics.getVendor()),
		driver = tostring(g_graphics.getVersion()),
		screen = size and string.format('%dx%d', size.width, size.height) or ''
	}
end

-- the client's log: this session's, or the last session's (kept by lunaris_boot.lua as <name>.previous.log)
function R.log(previous)
	local name = g_app.getCompactName() .. (previous and '.previous.log' or '.log')
	local text = FS() and FS().read(name)
	if not text then
		return ''
	end
	return R.redact(tail(text, MAX_LOG))
end

local function forgetCrash(crash)
	for _, ext in ipairs({ '.txt', '.dmp' }) do
		if g_resources.fileExists(CRASHES .. crash.name .. ext) then
			g_resources.deleteFile(CRASHES .. crash.name .. ext)
		end
		-- a crash before the settings folder was set up lands in the client's own folder (c6-crash-reports.diff), where
		-- OTClient can't delete (it deletes in the settings folder only): the real path does (security review, 2026-10-04)
		local own = 'crashes/' .. crash.name .. ext
		if FS() and FS().exists(own) then
			FS().delete(own)
		end
	end
end

-- the crashes our exe wrote and no report has dealt with yet, oldest first: { name, time }. (The settings folder's and
-- the client folder's crashes/ both show here.) A minidump without its text (a crash that cut the writing short) can't
-- be told about: it goes.
function R.crashes()
	local list = {}
	if not g_resources.directoryExists(CRASHES_DIR) then
		return list
	end
	local files = {}
	for _, file in ipairs(g_resources.listDirectoryFiles(CRASHES_DIR)) do
		files[file] = true
	end
	for file in pairs(files) do
		local stamp = file:match('^crash%-(%d+%-%d+)%.txt$')
		if stamp then
			list[#list + 1] = { name = file:sub(1, -5), time = stamp }
		elseif file:match('^crash%-%d+%-%d+%.dmp$') and not files[file:sub(1, -5) .. '.txt'] then
			forgetCrash({ name = file:sub(1, -5) })
		end
	end
	table.sort(list, function(a, b) return a.time < b.time end)
	return list
end

-- a report as the login server takes it
function R.build(kind, fields)
	local report = {
		format = 1,
		kind = kind,
		client = R.clientInfo(),
		system = R.systemInfo(),
		session = fields.session or { reported = os.time() },
		text = fields.text or '',
		crash = fields.crash or '',
		log = fields.log or '',
		dump = fields.dump or ''
	}
	return report
end

-- the player's Windows account names as a minidump may hold them (the settings folder's path, the client's own folder
-- under the user folder): the user folder's name and the user name, in UTF-16, UTF-8 and the ANSI code page
local function accountNames()
	local names = {}
	local okFfi, ffi = pcall(require, 'ffi')
	if not okFfi or ffi.os ~= 'Windows' then
		return names
	end
	pcall(ffi.cdef, [[
		uint32_t GetEnvironmentVariableW(const uint16_t *name, uint16_t *buffer, uint32_t size);
		int WideCharToMultiByte(unsigned int cp, uint32_t flags, const uint16_t *wstr, int cchWide, char *str, int cb, const char *defaultChar, int *usedDefault);
	]])
	for _, variable in ipairs({ 'USERPROFILE', 'USERNAME' }) do
		pcall(function()
			local key = ffi.new('uint16_t[?]', #variable + 1)
			for i = 1, #variable do
				key[i - 1] = variable:byte(i)
			end
			local buffer = ffi.new('uint16_t[1024]')
			local n = ffi.C.GetEnvironmentVariableW(key, buffer, 1024)
			if n == 0 or n >= 1024 then
				return
			end
			-- the last part of a path (the user folder's name)
			local first = 0
			for i = n - 1, 0, -1 do
				if buffer[i] == 92 or buffer[i] == 47 then
					first = i + 1
					break
				end
			end
			local count = n - first
			if count < 2 then
				return
			end
			names[#names + 1] = { text = ffi.string(ffi.cast('const char *', buffer + first), count * 2), wide = true }
			for _, codePage in ipairs({ 65001, 0 }) do
				local size = ffi.C.WideCharToMultiByte(codePage, 0, buffer + first, count, nil, 0, nil, nil)
				if size > 0 then
					local out = ffi.new('char[?]', size)
					ffi.C.WideCharToMultiByte(codePage, 0, buffer + first, count, out, size, nil, nil)
					names[#names + 1] = { text = ffi.string(out, size), wide = false }
				end
			end
		end)
	end
	return names
end

-- a minidump without the player's account name: each of its bytes becomes "x" where a path holds it (the byte length
-- stays, so the file stays readable; security review, 2026-10-04: the module and folder paths named the account)
function R.scrubDump(data)
	for _, name in ipairs(accountNames()) do
		local wide = name.wide
		for _, variant in ipairs({ name.text, name.text:lower(), name.text:upper() }) do
			local from = 1
			while true do
				local at = data:find(variant, from, true)
				if not at then
					break
				end
				local before = at > 1 and data:byte(at - (wide and 2 or 1)) or 0
				local after = data:byte(at + #variant) or 0
				-- only as a whole part of a path ("\name\", "/name/", "\name" at the end of a text)
				if (before == 92 or before == 47) and (after == 92 or after == 47 or after == 0) then
					local mask = wide and string.rep('x\0', #variant / 2) or string.rep('x', #variant)
					data = data:sub(1, at - 1) .. mask .. data:sub(at + #variant)
				end
				from = at + #variant
			end
		end
	end
	return data
end

function R.buildCrash(crash)
	local text = g_resources.readFileContents(CRASHES .. crash.name .. '.txt') or ''
	local dump = ''
	local dumpFile = CRASHES .. crash.name .. '.dmp'
	if g_resources.fileExists(dumpFile) then
		local data = g_resources.readFileContents(dumpFile)
		if data and #data > 4 and #data <= MAX_DUMP and data:sub(1, 4) == 'MDMP' then
			dump = base64.encode(R.scrubDump(data))
		end
	end
	return R.build('crash', { crash = tail(text, MAX_CRASH), dump = dump, log = R.log(true) })
end

function R.buildClosed(session)
	return R.build('closed', { session = { started = tonumber(session.started) or 0, reported = os.time() }, log = R.log(true) })
end

-- sends one report: done(id) on success, done(nil, message, retry) on failure (message: the server's own calm words, or
-- ours; retry: the server could not take it now, so it is worth sending again later)
function R.send(report, done)
	local url = Services and Services.reports or ''
	if url == '' then
		done(nil, tr('Reports cannot be sent from this copy of the client.'))
		return
	end
	local operation = g_http.post(url, json.encode(report), SEND_TIMEOUT, true)
	HTTP.operations[operation] = { type = 'post', json = true, url = url, callback = function(data, err)
		if err or type(data) ~= 'table' then
			g_logger.warning('[reports] not sent: ' .. tostring(err))
			done(nil, nil)
		elseif data.ok and type(data.id) == 'string' then
			g_logger.info('[reports] sent ' .. data.id .. ' (' .. tostring(report.kind) .. ')')
			done(data.id)
		else
			g_logger.warning('[reports] refused: ' .. tostring(data.errorMessage))
			done(nil, tostring(data.errorMessage or ''), data.retry == true)
		end
	end }
end

-- a report that could not be sent waits for the next start (the newest three)
local function keepPending(report)
	if not g_resources.directoryExists(PENDING_DIR) then
		g_resources.makeDir(PENDING_DIR)
	end
	local files = {}
	for _, file in ipairs(g_resources.listDirectoryFiles(PENDING_DIR)) do
		if file:match('^pending%-.*%.json$') then
			files[#files + 1] = file
		end
	end
	table.sort(files)
	while #files >= MAX_PENDING do
		g_resources.deleteFile(PENDING .. table.remove(files, 1))
	end
	g_resources.writeFileContents(PENDING .. 'pending-' .. os.date('!%Y%m%d-%H%M%S') .. '-' .. math.random(1000, 9999) .. '.json',
		json.encode(report))
end

-- the ones waiting go again, quietly (the player said yes already); one the server refuses for good is dropped, one it
-- could not take now waits again
local function sendPending()
	if not g_resources.directoryExists(PENDING_DIR) then
		return
	end
	for _, file in ipairs(g_resources.listDirectoryFiles(PENDING_DIR)) do
		if file:match('^pending%-.*%.json$') then
			local ok, report = pcall(function() return json.decode(g_resources.readFileContents(PENDING .. file)) end)
			if not ok or type(report) ~= 'table' then
				g_resources.deleteFile(PENDING .. file)
			else
				R.send(report, function(id, message, retry)
					if id or (message and not retry) then
						g_resources.deleteFile(PENDING .. file)
					end
				end)
			end
		end
	end
end

local function thanks(id)
	say(tr('Report Sent'), tr('Thank you. Your report number is %s.\n\nIf you contact us about it, please mention this number.', id))
end

local function notSent(message, report, retry)
	if message and message ~= '' and not retry then
		say(tr('Report Not Sent'), message)
	else
		-- (no answer, or the server is busy: a crash's files are gone by now, so the report itself waits)
		keepPending(report)
		say(tr('Report Not Sent'), tr('The report could not be sent now. The client will send it the next time it starts.'))
	end
end

-- after a crash or a close that was not normal: one question, at the login screen
local function offer(crash, closed)
	local text
	if crash then
		text = tr('LunarisOT closed because of an error last time.\n\nSend a report so we can find and fix the cause? It holds what went wrong, a small snapshot of the client at that moment, the client\'s recent log, your client and Windows versions and your graphics card. Never your password.')
	else
		text = tr('LunarisOT did not close normally last time.\n\nIf something went wrong, send a report so we can find and fix the cause. It holds the client\'s recent log, your client and Windows versions and your graphics card. Never your password.')
	end
	local function decided()
		if crash then
			forgetCrash(crash)
		end
	end
	say(tr('Send a Report?'), text, {
		{ text = tr('Send Report'), enter = true, callback = function()
			local report = crash and R.buildCrash(crash) or R.buildClosed(closed)
			decided()
			R.send(report, function(id, message, retry)
				if id then
					thanks(id)
				else
					notSent(message, report, retry)
				end
			end)
		end },
		{ text = tr('Don\'t Send'), escape = true, callback = decided }
	})
end

-- what this start found: the newest crash, else the newest session that did not close normally; older crashes go
-- (one question per start)
function R.pendingQuestion()
	local crashes = R.crashes()
	local crash = crashes[#crashes]
	for i = 1, #crashes - 1 do
		forgetCrash(crashes[i])
	end
	local sessions = FS() and FS().lastSessions or {}
	local closed = sessions[#sessions]
	if crash then
		return crash, nil
	end
	return nil, closed
end

local function askWhenReady(crash, closed, tries)
	promptEvent = nil
	local atLogin = LunarisScreen and LunarisScreen.showing and (LunarisScreen.showing('login') or LunarisScreen.showing('chars'))
	if atLogin or tries >= 60 then
		offer(crash, closed)
	else
		promptEvent = scheduleEvent(function() askWhenReady(crash, closed, tries + 1) end, 500)
	end
end

-- Options > Help > Report a Problem
function R.show()
	if not window then
		window = g_ui.displayUI('reports')
	end
	window:recursiveGetChildById('description'):setText('')
	window:recursiveGetChildById('includeLog'):setChecked(true)
	window:recursiveGetChildById('status'):setText('')
	window:recursiveGetChildById('sendButton'):setEnabled(true)
	window:show()
	window:raise()
	window:focus()
	window:recursiveGetChildById('description'):focus()
end

function R.hide()
	if window then
		window:hide()
	end
end

function R.sendFromWindow()
	if not window or sending then
		return
	end
	local description = window:recursiveGetChildById('description'):getText():gsub('^%s+', ''):gsub('%s+$', '')
	local status = window:recursiveGetChildById('status')
	if #description < 3 then
		status:setText(tr('Please tell us what went wrong.'))
		return
	end
	if #description > MAX_TEXT then
		description = description:sub(1, MAX_TEXT)
	end
	local report = R.build('problem', {
		text = utf8FromLatin1(description),
		log = window:recursiveGetChildById('includeLog'):isChecked() and R.log(false) or ''
	})
	sending = true
	status:setText(tr('Sending...'))
	window:recursiveGetChildById('sendButton'):setEnabled(false)
	R.send(report, function(id, message)
		sending = false
		if window then
			window:recursiveGetChildById('sendButton'):setEnabled(true)
		end
		if id then
			R.hide()
			thanks(id)
		elseif message and message ~= '' then
			status:setText(message)
		else
			status:setText(tr('The report could not be sent. Check your connection, then try again.'))
		end
	end)
end

function R.init()
	sendPending()
	local crash, closed = R.pendingQuestion()
	if crash or closed then
		promptEvent = scheduleEvent(function() askWhenReady(crash, closed, 0) end, 1500)
	end
end

function R.terminate()
	if promptEvent then
		removeEvent(promptEvent)
		promptEvent = nil
	end
	closeBox()
	if window then
		window:destroy()
		window = nil
	end
	-- the client closes normally: this session's mark goes (lunaris_boot.lua)
	if FS() and FS().endSession then
		FS().endSession()
	end
end

-- for the test scripts
function R.question()
	return box
end
