-- LunarisOT's updater (client launch chat, 2026-10-04; brief A and Security 1-9; deploy/CLIENT-LAUNCH-RESEARCH.md 1).
-- The feed is static files signed on the owner's PC (deploy/ltc/release-update.ps1): <channel>/release.json (a signed
-- envelope), lists/<sha256>.json and objects/<sha256>. Nothing is trusted before the signature checks out: the lists by
-- their SHA-256 in the signed payload, each file by its SHA-256 in a list. New files are staged beside the client,
-- checked, then swapped with a journal (lunaris_boot.lua): all or nothing. On any failure the client plays the version
-- it has. The update check sends nothing about the player: it is a plain request for a static file.

LunarisFeed = {}
local F = LunarisFeed

F.MAX_ENVELOPE = 64 * 1024
F.MAX_LIST = 8 * 1024 * 1024
F.MAX_FILE = 64 * 1024 * 1024
F.ROOT = '.lunaris-update/'
local ROOT = F.ROOT
local DOWNLOAD_KEY = 'lunaris-update.bin'
local DOWNLOAD_IDLE_MS = 20000

local function FS()
	return LunarisFS
end

-- which paths an update may touch: the same rules as deploy/ltc/release-update.ps1
local ROOT_FILES = {
	['LunarisClient.exe'] = true, ['LunarisClientDX.exe'] = true, ['OpenAL32.dll'] = true, ['init.lua'] = true,
	['lunaris_boot.lua'] = true, ['otclientrc.lua'] = true, ['cacert.pem'] = true, ['LICENSES.txt'] = true,
	['THIRD-PARTY-NOTICES.txt'] = true
}
local TOP_FOLDERS = { data = true, modules = true, mods = true }
local DEVICE_NAMES = { con = true, prn = true, aux = true, nul = true }
for i = 1, 9 do
	DEVICE_NAMES['com' .. i] = true
	DEVICE_NAMES['lpt' .. i] = true
end

function F.checkPath(p)
	if type(p) ~= 'string' or #p == 0 or #p > 240 then
		return false
	end
	if p:find('[%c\\:%*%?"<>|]') or p:find('[^\32-\126]') or p:sub(1, 1) == '/' then
		return false
	end
	local parts = {}
	for part in (p .. '/'):gmatch('([^/]*)/') do
		parts[#parts + 1] = part
	end
	for _, part in ipairs(parts) do
		if part == '' or part == '.' or part == '..' then
			return false
		end
		if DEVICE_NAMES[(part:lower():match('^([^%.]*)'))] then
			return false
		end
		local last = part:sub(-1)
		if last == '.' or last == ' ' then
			return false
		end
	end
	if #parts == 1 then
		return ROOT_FILES[p] == true
	end
	return TOP_FOLDERS[parts[1]] == true
end

-- files this session has loaded already: a new one needs a restart (the exe, init.lua and the libraries loaded before
-- this module, this module itself, the fonts and styles)
local LOADED_PREFIXES = { 'modules/corelib/', 'modules/gamelib/', 'modules/modulelib/', 'modules/startup/',
	'modules/game_shaders/', 'modules/client_launch/', 'data/fonts/', 'data/styles/' }
function F.loadedAlready(p)
	if not p:find('/') then
		return p ~= 'LICENSES.txt' and p ~= 'THIRD-PARTY-NOTICES.txt'
	end
	for _, prefix in ipairs(LOADED_PREFIXES) do
		if p:sub(1, #prefix) == prefix then
			return true
		end
	end
	return false
end

local function sha256(text)
	return tostring(g_crypt.sha256(text)):lower()
end

-- a signed envelope ({format, key, payload, sig}) checked: its payload, or nil and why
function F.verifyEnvelope(env, channel, trusted)
	if type(env) ~= 'table' or env.format ~= 1 or type(env.payload) ~= 'string' or type(env.sig) ~= 'string' then
		return nil, 'not a signed release'
	end
	local key = trusted[env.key]
	if type(key) ~= 'table' then
		return nil, 'signed with a key this client does not trust (' .. tostring(env.key) .. ')'
	end
	local okp, payloadBytes = pcall(base64.decode, env.payload)
	local oks, sig = pcall(base64.decode, env.sig)
	if not okp or not oks or type(payloadBytes) ~= 'string' or type(sig) ~= 'string' then
		return nil, 'not base64'
	end
	local good, why = LunarisRsa.verify(key, payloadBytes, sig)
	if not good then
		return nil, 'the signature does not check out (' .. tostring(why) .. ')'
	end
	local okj, payload = pcall(json.decode, payloadBytes)
	if not okj or type(payload) ~= 'table' then
		return nil, 'an unreadable payload'
	end
	if payload.channel ~= channel then
		return nil, 'a release of the ' .. tostring(payload.channel) .. ' channel'
	end
	if type(payload.serial) ~= 'number' or type(payload.lists) ~= 'table' then
		return nil, 'an incomplete payload'
	end
	for name, list in pairs(payload.lists) do
		if type(list) ~= 'table' or type(list.sha256) ~= 'string' or not list.sha256:match('^%x+$') or #list.sha256 ~= 64
			or type(list.size) ~= 'number' or list.size < 0 or list.size > F.MAX_LIST then
			return nil, 'the list ' .. tostring(name) .. ' is not pinned'
		end
	end
	return payload
end

-- a list's text checked against its pin: its files ({p, s, h}), or nil and why
function F.parseList(text, pin)
	if type(text) ~= 'string' or #text ~= pin.size or sha256(text) ~= pin.sha256:lower() then
		return nil, 'a list that is not the signed one'
	end
	local ok, list = pcall(json.decode, text)
	if not ok or type(list) ~= 'table' or type(list.files) ~= 'table' then
		return nil, 'an unreadable list'
	end
	local seen = {}
	for _, e in ipairs(list.files) do
		if type(e) ~= 'table' or not F.checkPath(e.p) then
			return nil, 'a path an update may not touch: ' .. tostring(type(e) == 'table' and e.p)
		end
		if type(e.s) ~= 'number' or e.s < 0 or e.s > F.MAX_FILE or type(e.h) ~= 'string' or #e.h ~= 64 or not e.h:match('^%x+$') then
			return nil, 'a file without its size or SHA-256: ' .. e.p
		end
		local lower = e.p:lower()
		if seen[lower] then
			return nil, 'two paths that differ only in case: ' .. e.p
		end
		seen[lower] = true
	end
	return list.files
end

-- the components this client takes: the Lua and data, the Windows exe here, the sounds when it has them
function F.components()
	local wanted = { core = true }
	local okFfi, ffi = pcall(require, 'ffi')
	if okFfi and ffi.os == 'Windows' then
		wanted.windows = true
	end
	if FS().exists('data/sounds') then
		wanted.sounds = true
	end
	return wanted
end

-- what this client holds: the baseline its package or its last update wrote (.lunaris-update/installed.json, its
-- envelope checked again, its lists by their pins). Without one (an older package), nil: every file is then compared
-- by its SHA-256.
function F.readInstalled(channel, trusted)
	local text = FS().read(ROOT .. 'installed.json')
	if not text then
		return nil, 'no baseline'
	end
	local ok, inst = pcall(json.decode, text)
	if not ok or type(inst) ~= 'table' or type(inst.envelope) ~= 'table' then
		return nil, 'an unreadable baseline'
	end
	local payload, why = F.verifyEnvelope(inst.envelope, channel, trusted)
	if not payload then
		return nil, 'the baseline: ' .. tostring(why)
	end
	local files = {}
	for name, pin in pairs(payload.lists) do
		local listText = FS().read(ROOT .. 'lists/' .. pin.sha256 .. '.json')
		local entries = listText and F.parseList(listText, pin)
		if not entries then
			return nil, 'the baseline list ' .. name .. ' is missing or changed'
		end
		for _, e in ipairs(entries) do
			files[e.p] = { h = e.h:lower(), s = e.s, c = name }
		end
	end
	return { payload = payload, envelope = inst.envelope, files = files }
end

-- the map files the minimap reads by name (client chat 3, 2026-10-07; deploy/CLIENT-BETA-CHAT-PROMPT.md part E): for each
-- part of the map it takes the first file by name (SatelliteMap::loadFloors), so a map file an older copy left behind
-- can show the old map there. A zip unpacked over an older folder leaves them (the updater drops only files an earlier
-- signed list put there, and the zip brings the new baseline). Every minimap-* and satellite-* file in a folder that holds
-- the baseline's map files, which the baseline doesn't list, goes. Without a baseline nothing is touched. Returns how many
-- files went
local function isMapFile(name)
	return (name:find('^minimap%-') ~= nil or name:find('^satellite%-') ~= nil) and name:find('%.bmp%.lzma$') ~= nil
end
function F.dropUnlistedMapFiles(installed)
	if not installed or type(installed.files) ~= 'table' then
		return 0
	end
	local listed, folders = {}, {}
	for p in pairs(installed.files) do
		local folder, name = p:match('^(.+)/([^/]+)$')
		if folder and isMapFile(name) then
			listed[p:lower()] = true
			folders[folder] = true
		end
	end
	local dropped = 0
	for folder in pairs(folders) do
		for _, name in ipairs(g_resources.listDirectoryFiles('/' .. folder, false, false, false) or {}) do
			local p = folder .. '/' .. name
			if isMapFile(name) and not listed[p:lower()] and FS().delete(p) then
				dropped = dropped + 1
			end
		end
	end
	return dropped
end

-- one GET with its own timeout and size cap (our own exe stops an answer past maxBytes: deploy/ltc/cxx/c3-size-caps.diff;
-- OTClient's release exe ignores the cap, and the checks after the download still hold), through corelib's HTTP
-- dispatcher: callback(data, err). The timeout covers the whole answer, not only the connection (a connection that went
-- silent held every later request, the login's too, for up to 30 minutes: security review, 2026-10-04).
local function get(url, timeout, maxBytes, callback)
	g_http.setEnableTimeOutOnReadWrite(true)
	local operation = g_http.get(url, timeout, maxBytes)
	g_http.setEnableTimeOutOnReadWrite(HTTP.enableTimeOut == true)
	HTTP.operations[operation] = { type = 'get', url = url, callback = callback }
	return operation
end

-- 1. the check: the signed release, when its serial is above this client's. Returns the request (HTTP.cancel takes it)
function F.check(feedUrl, channel, trusted, installed, timeout, done)
	return get(feedUrl .. channel .. '/release.json', timeout, F.MAX_ENVELOPE, function(data, err)
		if err == 'http_error::too_large' then
			done({ status = 'error', why = 'an answer too big to be a release (stopped while it downloaded)' })
			return
		end
		if err or type(data) ~= 'string' then
			done({ status = 'error', why = 'no answer from the update feed: ' .. tostring(err) })
			return
		end
		if #data > F.MAX_ENVELOPE then
			done({ status = 'error', why = 'an answer too big to be a release' })
			return
		end
		local ok, env = pcall(json.decode, data)
		if not ok or type(env) ~= 'table' then
			done({ status = 'error', why = 'an answer that is not a release (an error page?)' })
			return
		end
		local payload, why = F.verifyEnvelope(env, channel, trusted)
		if not payload then
			done({ status = 'error', why = why })
			return
		end
		local current = installed and installed.payload.serial or 0
		if payload.serial < current then
			done({ status = 'error', why = 'an older release than this client (serial ' .. payload.serial .. ' < ' .. current .. '): refused' })
		elseif payload.serial == current then
			done({ status = 'none', payload = payload, envelope = env })
		else
			done({ status = 'update', payload = payload, envelope = env })
		end
	end)
end

-- 2. the plan: the new lists fetched and checked, then what to download and what the release drops
function F.plan(feedUrl, check, installed, timeout, done)
	local wanted = F.components()
	local names = {}
	for name in pairs(check.payload.lists) do
		if wanted[name] then
			names[#names + 1] = name
		end
	end
	table.sort(names)
	local plan = { downloads = {}, drops = {}, bytes = 0, lists = {}, listTexts = {}, needsRestart = false, kept = 0, oldLists = {} }
	if installed then
		for _, pin in pairs(installed.payload.lists) do
			plan.oldLists[#plan.oldLists + 1] = pin.sha256
		end
	end
	local newFiles = {}
	local i = 0
	local function nextList()
		i = i + 1
		local name = names[i]
		if not name then
			-- what a release drops: only files an earlier signed list put there, of the components this client takes. By the
			-- path in lower case: Windows does not tell "Helpers.lua" from "helpers.lua", so a release that only changes a
			-- name's case must not drop the file it keeps (security review, 2026-10-04)
			if installed then
				for p, inst in pairs(installed.files) do
					if not newFiles[p:lower()] and wanted[inst.c] then
						plan.drops[#plan.drops + 1] = p
						if F.loadedAlready(p) then
							plan.needsRestart = true
						end
					end
				end
				table.sort(plan.drops)
			end
			done(plan)
			return
		end
		local pin = check.payload.lists[name]
		local localText = FS().read(ROOT .. 'lists/' .. pin.sha256 .. '.json')
		local function useList(text)
			local entries, why = F.parseList(text, pin)
			if not entries then
				done(nil, why)
				return
			end
			plan.lists[name] = pin.sha256
			plan.listTexts[pin.sha256] = text
			for _, e in ipairs(entries) do
				local h = e.h:lower()
				newFiles[e.p:lower()] = true
				local inst = installed and installed.files[e.p]
				-- the baseline's word is taken for a file of the right size (an older copy unpacked over the folder, the
				-- baseline left newer, shows here by its size; anything else is compared by its SHA-256)
				if inst and inst.h == h and FS().size(e.p) == e.s then
					plan.kept = plan.kept + 1
				elseif FS().exists(e.p) and FS().sha256(e.p) == h then
					plan.kept = plan.kept + 1
				else
					plan.downloads[#plan.downloads + 1] = { p = e.p, h = h, s = e.s, action = FS().exists(e.p) and 'replace' or 'add' }
					plan.bytes = plan.bytes + e.s
					if F.loadedAlready(e.p) then
						plan.needsRestart = true
					end
				end
			end
			addEvent(nextList)
		end
		if localText then
			useList(localText)
		else
			-- (a list can be a megabyte: its time grows with its size, at least 32 KiB a second)
			get(feedUrl .. 'lists/' .. pin.sha256 .. '.json', math.max(timeout, math.ceil(pin.size / (32 * 1024))), math.max(1, pin.size), function(data, err)
				if err or type(data) ~= 'string' then
					done(nil, 'the list ' .. name .. ' did not download: ' .. tostring(err))
					return
				end
				useList(data)
			end)
		end
	end
	nextList()
end

-- 3. the downloads: each object into staging, checked by its SHA-256 (three tries each)
function F.download(feedUrl, plan, onProgress, done)
	local i = 0
	local doneBytes = 0
	local cancelled = false
	local waits = { 250, 1000, 3000 }
	g_http.setEnableTimeOutOnReadWrite(true)
	local function finish(ok, why)
		g_http.setEnableTimeOutOnReadWrite(HTTP.enableTimeOut == true)
		done(ok, why)
	end
	local nextFileClosure
	local function fetch(e, try)
		local dest = ROOT .. 'staging/' .. e.p
		-- a file staged before (an update cut short) that is already right is kept
		if FS().exists(dest) and FS().sha256(dest) == e.h then
			doneBytes = doneBytes + e.s
			onProgress(doneBytes, plan.bytes, 0)
			addEvent(nextFileClosure)
			return
		end
		local timeout = math.max(20, math.ceil(e.s / (64 * 1024)))
		local function retry(why)
			if try < #waits + 1 then
				scheduleEvent(function() fetch(e, try + 1) end, waits[try])
			else
				finish(false, why)
			end
		end
		-- (the signed size is the cap: a download that grows past it stops)
		local operation = g_http.download(feedUrl .. 'objects/' .. e.h, DOWNLOAD_KEY, timeout, math.max(1, e.s))
		-- a download that stops moving (not 1% further in 20 seconds) is stopped and tried again, not waited out (security
		-- review, 2026-10-04). The percentage, not the callback, is what counts: OTClient calls progressCallback every
		-- 100 ms whether data came or not (IX's read loop reports on every pass)
		local answered = false
		local lastData = g_clock.millis()
		local lastPercent = -1
		local function idleCheck()
			if answered or cancelled then
				return
			end
			if g_clock.millis() - lastData > DOWNLOAD_IDLE_MS then
				answered = true
				HTTP.cancel(operation)
				g_logger.warning('[update] a download made no progress for ' .. (DOWNLOAD_IDLE_MS / 1000) .. ' seconds: tried again (' .. e.p .. ')')
				retry('a download stopped moving: ' .. e.p)
				return
			end
			scheduleEvent(idleCheck, 2000)
		end
		HTTP.operations[operation] = {
			type = 'download', url = feedUrl .. 'objects/' .. e.h, file = DOWNLOAD_KEY,
			callback = function(path, checksum, err)
				if cancelled or answered then
					return
				end
				answered = true
				local good = false
				if not err then
					FS().makeParents(dest)
					g_resources.writeDownloadedFileToWorkDir(DOWNLOAD_KEY, dest, false)
					good = FS().sha256(dest) == e.h
					if not good and FS().exists(dest) then
						FS().delete(dest)
					end
				end
				if good then
					doneBytes = doneBytes + e.s
					onProgress(doneBytes, plan.bytes, 0)
					addEvent(nextFileClosure)
				else
					retry((err and ('a download failed: ' .. tostring(err))) or ('a file is not the signed one: ' .. e.p))
				end
			end,
			progressCallback = function(progress, speed)
				local percent = tonumber(progress) or 0
				if percent ~= lastPercent then
					lastPercent = percent
					lastData = g_clock.millis()
				end
				onProgress(doneBytes + e.s * percent / 100, plan.bytes, tonumber(speed) or 0)
			end
		}
		scheduleEvent(idleCheck, 2000)
	end
	nextFileClosure = function()
		i = i + 1
		local e = plan.downloads[i]
		if not e then
			finish(true)
			return
		end
		fetch(e, 1)
	end
	nextFileClosure()
	return function()
		cancelled = true
	end
end

-- 4. the swap: one journal, then lunaris_boot.lua's applyJournal (all or nothing). The older rollback set goes first
-- (one is kept: the one this update makes).
function F.install(check, plan)
	local fs = FS()
	local last = fs.readTable(ROOT .. 'rollback/last.lua')
	if last and type(last.files) == 'table' and last.serial ~= nil then
		for _, p in ipairs(last.files) do
			fs.delete(ROOT .. 'rollback/' .. tostring(last.serial) .. '/' .. p)
		end
		fs.delete(ROOT .. 'rollback/last.lua')
	end
	for sha, text in pairs(plan.listTexts) do
		if not fs.write(ROOT .. 'lists/' .. sha .. '.json', text) then
			return false, 'could not keep the new lists'
		end
	end
	local journal = {
		serial = check.payload.serial,
		state = 'ready',
		files = {},
		installed = json.encode({ format = 1, envelope = check.envelope })
	}
	local setAside = {}
	-- the programs go in last: a stop part-way leaves the old program, which never needs the new files, while a new
	-- program may need one before it can even start (our own exe loads OpenAL32.dll)
	local programs = {}
	local function add(e)
		journal.files[#journal.files + 1] = { p = e.p, h = e.h, action = e.action }
		if e.action == 'replace' then
			setAside[#setAside + 1] = e.p
		end
	end
	for _, e in ipairs(plan.downloads) do
		if e.p == 'LunarisClient.exe' or e.p == 'LunarisClientDX.exe' then
			programs[#programs + 1] = e
		else
			add(e)
		end
	end
	for _, p in ipairs(plan.drops) do
		journal.files[#journal.files + 1] = { p = p, h = '', action = 'drop' }
		setAside[#setAside + 1] = p
	end
	for _, e in ipairs(programs) do
		add(e)
	end
	if not fs.write(ROOT .. 'journal.lua', 'return ' .. fs.serialize(journal)) then
		return false, 'could not write the journal'
	end
	local ok, why = fs.applyJournal(journal)
	if ok then
		fs.write(ROOT .. 'rollback/last.lua', 'return ' .. fs.serialize({ serial = journal.serial, files = setAside }))
		-- the lists of the replaced baseline go (the new one keeps its own)
		for _, sha in ipairs(plan.oldLists or {}) do
			if not plan.listTexts[sha] then
				fs.delete(ROOT .. 'lists/' .. sha .. '.json')
			end
		end
	end
	return ok, why
end

-- the staging folder's files of a plan, removed (after a failure)
function F.cleanStaging(plan)
	if not plan then
		return
	end
	for _, e in ipairs(plan.downloads) do
		local dest = ROOT .. 'staging/' .. e.p
		if FS().exists(dest) then
			FS().delete(dest)
		end
	end
end
