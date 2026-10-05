-- Repair Files (client launch chat, 2026-10-04; owner D70; brief A and Security 9; deploy/CLIENT-LAUNCH-RESEARCH.md 1.7):
-- every file the installed release lists is checked against its SHA-256, a few at each frame; a damaged or missing one
-- is fetched again on the updater's own path (download, stage, check, journal, swap: all or nothing, feed.lua). The
-- settings, hotkeys, minimap and screenshots (the write folder), the log and config.ini are never touched: no release
-- lists them. Options > Repair Files starts it (deploy/ltc/fixes/options-lunaris.diff).

LunarisRepair = {}
local R = LunarisRepair

local box
local running = false

local function closeBox()
	if box and not box:isDestroyed() then
		box:destroy()
	end
	box = nil
end

-- one message box at a time: its buttons ({ text, callback, enter, escape }), right to left
local function say(text, buttons)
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
	box = displayGeneralBox(tr('Repair Files'), text, list, onEnter, onEscape)
end

-- the words of a box shown already (a count going up)
local function update(text)
	if box and not box:isDestroyed() and box.content then
		box.content:setText(text)
	end
end

-- 8819 as "8,819"
local function count(n)
	local s = tostring(math.floor(n)):reverse():gsub('(%d%d%d)', '%1,'):reverse()
	return (s:gsub('^,', ''))
end

-- the fetching line, "1 file is" or "2 files are"
local function fetching(n, percent)
	if n == 1 then
		return tr('1 file is damaged or missing. Fetching it: %d%%', percent)
	end
	return tr('%s files are damaged or missing. Fetching them: %d%%', count(n), percent)
end

-- as the launch screen restarts after an update: the new process waits for this one to end (lunaris_boot.lua)
local function restart()
	LunarisFS.write(LunarisFeed.ROOT .. 'restart.lua', 'return ' .. LunarisFS.serialize({ pid = g_platform.getProcessId() }))
	scheduleEvent(function()
		LunarisFS.endSession() -- a normal close (security review, 2026-10-04)
		g_platform.spawnProcess(LunarisFS.work .. 'LunarisClient.exe', {})
		g_app.exit()
	end, 400)
end

-- 2. the broken files fetched and put in place (the release's own signed hashes: a file that is not the signed one is
-- refused)
local function fix(feed, installed, broken, total)
	if #broken == 0 then
		running = false
		say(tr('All %s files are as they should be.', count(total)))
		return
	end
	if feed == '' then
		running = false
		if #broken == 1 then
			say(tr('1 of the client\'s files is damaged or missing, and this copy has no update address to fetch it from. Get a fresh copy from our website.'))
		else
			say(tr('%s of the client\'s files are damaged or missing, and this copy has no update address to fetch them from. Get a fresh copy from our website.', count(#broken)))
		end
		return
	end
	local plan = { downloads = {}, drops = {}, bytes = 0, lists = {}, listTexts = {}, needsRestart = false, kept = 0, oldLists = {} }
	for _, e in ipairs(broken) do
		plan.downloads[#plan.downloads + 1] = { p = e.p, h = e.h, s = e.s, action = LunarisFS.exists(e.p) and 'replace' or 'add' }
		plan.bytes = plan.bytes + e.s
		if LunarisFeed.loadedAlready(e.p) then
			plan.needsRestart = true
		end
	end
	local cancel
	say(fetching(#broken, 0), { { text = tr('Cancel'), escape = true, callback = function()
		if cancel then
			cancel()
		end
		LunarisFeed.cleanStaging(plan)
		running = false
	end } })
	cancel = LunarisFeed.download(feed, plan, function(done, all)
		update(fetching(#broken, math.floor(100 * (all > 0 and done / all or 1))))
	end, function(ok, why)
		if not ok then
			LunarisFeed.cleanStaging(plan)
			running = false
			g_logger.warning('[repair] ' .. tostring(why))
			say(tr('The files could not be fetched. Try again when you are online.'))
			return
		end
		local placed, whyNot = LunarisFeed.install({ payload = installed.payload, envelope = installed.envelope }, plan)
		running = false
		if not placed then
			g_logger.warning('[repair] ' .. tostring(whyNot))
			say(tr('The files could not be put in place. Try again, or get a fresh copy from our website.'))
			return
		end
		g_logger.info(string.format('[repair] %d files repaired', #broken))
		local one = #broken == 1
		local repaired = one and tr('Repaired: 1 file.') or tr('Repaired: %s files.', count(#broken))
		if not plan.needsRestart then
			say(repaired)
		elseif g_game.isOnline() then
			say(repaired .. ' ' .. (one and tr('It takes effect the next time the client starts.') or tr('Some take effect the next time the client starts.')))
		else
			say(repaired .. ' ' .. (one and tr('It takes effect when the client starts again.') or tr('Some take effect when the client starts again.')),
				{ { text = tr('Later'), escape = true }, { text = tr('Restart Now'), enter = true, callback = restart } })
		end
	end)
end

-- 1. every listed file checked, about 12 ms of each frame (the client stays smooth), then fix
function R.start()
	if running then
		return
	end
	local feed = Services and Services.update or ''
	local channel = LunarisKeys and LunarisKeys.channel
	local trusted = LunarisKeys and LunarisKeys.trusted or {}
	local installed = channel and next(trusted) ~= nil and LunarisFeed.readInstalled(channel, trusted) or nil
	if not installed then
		say(tr('This copy of the client has no signed release to check its files against. Get a fresh copy from our website.'))
		return
	end
	running = true
	local wanted = LunarisFeed.components()
	local list = {}
	for p, inst in pairs(installed.files) do
		if wanted[inst.c] then
			list[#list + 1] = { p = p, h = inst.h, s = inst.s }
		end
	end
	table.sort(list, function(a, b) return a.p < b.p end)
	local broken, i, stopped = {}, 0, false
	say(tr('Checking the client\'s files: %s of %s', count(0), count(#list)), { { text = tr('Cancel'), escape = true, callback = function()
		stopped = true
		running = false
	end } })
	local function step()
		if stopped then
			return
		end
		local untilTime = g_clock.millis() + 12
		while i < #list and g_clock.millis() < untilTime do
			i = i + 1
			local e = list[i]
			if LunarisFS.sha256(e.p) ~= e.h then
				broken[#broken + 1] = e
			end
		end
		update(tr('Checking the client\'s files: %s of %s', count(i), count(#list)))
		if i < #list then
			scheduleEvent(step, 1)
			return
		end
		fix(feed, installed, broken, #list)
	end
	addEvent(step)
end

-- for the test scripts: whether a repair runs, and the words its box shows
function R.running()
	return running
end

function R.text()
	return box and not box:isDestroyed() and box.content and box.content:getText() or ''
end

function R.terminate()
	closeBox()
	running = false
end
