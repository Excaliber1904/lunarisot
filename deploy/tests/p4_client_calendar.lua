-- Lunaris Client: the login screen's Event Schedule shows the right events on the right days (owner 2026-10-02: "check
-- if the event calendar is showing everything correct and accurately"). OTClient 4.1 marked every day of this year from
-- an event's month on for an event of next year (January's events showed as "Active" in October) and no day at all for
-- an event from December into January; deploy/ltc/fixes/login-screen-calendar.diff walks the real dates.
-- The client is not in this server: the test runs the client's own bottommenu.lua (every built client found in
-- deploy/out) with stand-in widgets and a chosen "now", and checks the day list and the Active/Upcoming columns.
-- No bots (run.ps1 p4_client_calendar).
local DEPLOY = (os.getenv("TIBIAOT_TEST_DIR"):gsub("/[^/]+$", ""))
local CLIENTS = { "out/LunarisClient", "out/dev/LunarisClient" } -- in deploy/
local FILE = "/modules/client_bottommenu/bottommenu.lua"

local function readFile(path)
	local file = io.open(path, "rb")
	if not file then
		return nil
	end
	local text = file:read("*a")
	file:close()
	return text
end

-- a stand-in widget: every method answers, children are found by id, addScheduleEvent/clearEvents are recorded
local function widget(id)
	local w = { id = id, children = {}, events = {} }
	setmetatable(w, {
		__index = function(self, key)
			if key == "recursiveGetChildById" or key == "getChildById" then
				return function(s, childId)
					s.children[childId] = s.children[childId] or widget(childId)
					return s.children[childId]
				end
			elseif key == "addScheduleEvent" then
				return function(s, event)
					s.events[#s.events + 1] = event.name
				end
			elseif key == "clearEvents" then
				return function(s)
					s.events = {}
				end
			elseif key == "setText" then
				return function(s, text)
					s.text = text
				end
			end
			return function()
				return nil
			end
		end,
	})
	return w
end

local function local_(y, m, d, h)
	return os.time({ year = y, month = m, day = d, hour = h, min = 0, sec = 0 })
end

-- events like the login server sends them (timestamps), server-save times, one across New Year
local EVENTS = {
	{ name = "Launch", start = { 2026, 12, 12, 0 }, finish = { 2026, 12, 13, 6 } },
	{ name = "Full Moon", start = { 2026, 12, 12, 6 }, finish = { 2026, 12, 15, 6 } },
	{ name = "Feroxa", start = { 2026, 12, 13, 6 }, finish = { 2026, 12, 14, 6 } },
	{ name = "New Year", start = { 2026, 12, 31, 6 }, finish = { 2027, 1, 2, 6 } },
	{ name = "Double Bestiary", start = { 2027, 1, 1, 6 }, finish = { 2027, 1, 4, 6 } },
}

local function calendarData()
	local list = {}
	for _, e in ipairs(EVENTS) do
		list[#list + 1] = {
			name = e.name, description = e.name, colorlight = "#112233", colordark = "#001122", displaypriority = 1,
			isseasonal = false, specialevent = 0,
			startdate = local_(e.start[1], e.start[2], e.start[3], e.start[4]),
			enddate = local_(e.finish[1], e.finish[2], e.finish[3], e.finish[4]),
		}
	end
	return list
end

-- loads the client's file with stand-ins and a fake clock; returns its environment after init()
local function loadClient(source, now)
	local realTime = os.time
	local fakeOs = setmetatable({
		time = function(t)
			if t then
				return realTime(t)
			end
			return now
		end,
	}, { __index = os })
	local root = widget("root")
	local env
	env = setmetatable({
		os = fakeOs,
		tr = function(text, ...)
			return select("#", ...) > 0 and string.format(text, ...) or text
		end,
		g_ui = { displayUI = function() return root end, createWidget = function() return widget("w") end, importStyle = function() end },
		g_game = { isOnline = function() return false end, getClientVersion = function() return 1511 end },
		g_platform = { openUrl = function() end },
		g_logger = { warning = function() end, info = function() end },
		scheduleEvent = function() return nil end,
		cycleEvent = function() return nil end,
		removeEvent = function() end,
		addEvent = function() end,
		rootWidget = root,
		modules = { game_things = { isLoaded = function() return true end } },
		Services = {},
		HTTP = {},
		json = {},
	}, { __index = _G })
	-- (Canary's LuaJIT: loadstring + setfenv, as deploy/tests/p4_npc_screen_text.lua does)
	local chunk, err = loadstring(source, "=bottommenu.lua")
	if not chunk then
		return nil, err
	end
	setfenv(chunk, env)
	local ok, runErr = pcall(chunk)
	if not ok then
		return nil, runErr
	end
	ok, runErr = pcall(env.init)
	if not ok then
		return nil, runErr
	end
	return env, root
end

return function(t)
	local found = 0
	for _, client in ipairs(CLIENTS) do
		local source = readFile(DEPLOY .. "/" .. client .. FILE)
		if source then
			found = found + 1
			t.check(source:find("login-screen-calendar.diff", 1, true) ~= nil, client .. ": the client has the calendar fix")

			-- 2 Oct 2026, 16:00: nothing runs; the next events are on 12 Dec
			local env, root = loadClient(source, local_(2026, 10, 2, 16))
			t.check(env ~= nil, client .. ": the client's bottommenu.lua loads (" .. tostring(root) .. ")")
			if env then
				env.setEventsSchedulerCalender(calendarData())
				local active = root:recursiveGetChildById("activeScheduleEvent").events
				local upcoming = root:recursiveGetChildById("upcomingScheduleEvent").events
				t.check(#active == 0, client .. ": 2 Oct: nothing active (" .. table.concat(active, ", ") .. ")")
				local header = root:recursiveGetChildById("upcomingHeader").text
				t.check(table.concat(upcoming, ", ") == "Launch, Full Moon" and header == "Sat 12 Dec", client .. ": 2 Oct: upcoming = the next day's events, the header names the day (" .. table.concat(upcoming, ", ") .. " under " .. tostring(header) .. ")")

				-- the day list of each event
				local function days(e)
					local list = env.getCalendarDays(local_(e.start[1], e.start[2], e.start[3], e.start[4]), local_(e.finish[1], e.finish[2], e.finish[3], e.finish[4]))
					return #list
				end
				t.check(days(EVENTS[2]) == 4, client .. ": Full Moon 12 Dec 06:00 - 15 Dec 06:00 marks 4 days (" .. days(EVENTS[2]) .. ")")
				t.check(days(EVENTS[4]) == 3, client .. ": New Year 31 Dec - 2 Jan marks 3 days across the year (" .. days(EVENTS[4]) .. ")")
				t.check(days(EVENTS[5]) == 4, client .. ": Double Bestiary 1-4 Jan marks 4 days (" .. days(EVENTS[5]) .. ")")
				-- no day of October 2026 holds an event (OTClient 4.1 filled them with next year's events)
				local october = 0
				for _, day in ipairs(env.getCalendarDays(local_(2026, 10, 1, 12), local_(2026, 10, 31, 23))) do
					october = october + #day
				end
				t.check(october == 0, client .. ": no event on any October day (" .. october .. ")")
			end

			-- 12 Dec 2026, 12:00: the launch and the full moon run, Feroxa comes tomorrow
			env, root = loadClient(source, local_(2026, 12, 12, 12))
			if env then
				env.setEventsSchedulerCalender(calendarData())
				local active = table.concat(root:recursiveGetChildById("activeScheduleEvent").events, ", ")
				local upcoming = table.concat(root:recursiveGetChildById("upcomingScheduleEvent").events, ", ")
				t.check(active == "Launch, Full Moon", client .. ": 12 Dec noon: active = Launch, Full Moon (" .. active .. ")")
				local header = root:recursiveGetChildById("upcomingHeader").text
				t.check(upcoming == "Feroxa" and header == "Tomorrow", client .. ": 12 Dec noon: upcoming = Feroxa under Tomorrow (" .. upcoming .. " under " .. tostring(header) .. ")")
			end

			-- 15 Dec 2026, 08:00: the full moon ended at 06:00; nothing tomorrow, so the next event with its date
			env, root = loadClient(source, local_(2026, 12, 15, 8))
			if env then
				env.setEventsSchedulerCalender(calendarData())
				local active = table.concat(root:recursiveGetChildById("activeScheduleEvent").events, ", ")
				local upcoming = table.concat(root:recursiveGetChildById("upcomingScheduleEvent").events, ", ")
				t.check(active == "", client .. ": 15 Dec 08:00: nothing active (" .. active .. ")")
				local header = root:recursiveGetChildById("upcomingHeader").text
				t.check(upcoming == "New Year" and header == "Thu 31 Dec", client .. ": 15 Dec 08:00: upcoming = New Year under Thu 31 Dec (" .. upcoming .. " under " .. tostring(header) .. ")")
			end
		end
	end
	t.check(found > 0, "a built client to test (" .. found .. ")")
	t.done()
end
