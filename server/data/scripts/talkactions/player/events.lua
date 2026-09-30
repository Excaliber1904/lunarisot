-- TibiaOT: !events shows what is on now and coming up (the event calendar, data/libs/systems/event_calendar.lua), the
-- day's boosted creature and boss, and the weekly raid timetable (RaidSchedule). The website's Events page and the
-- client's Event Schedule show the same calendar.
-- Layout as !serverinfo: Title Case headings, a blank line between sections, lines of at most 30 letters.
TibiaOTEvents = { UPCOMING = 5 }

function TibiaOTEventsText(player, now)
	now = now or os.time()
	local wrap = TibiaOTServerInfo.wrap
	local lines = { SERVER_NAME .. ": Events" }
	local function add(text, indent, firstIndent)
		for _, line in ipairs(wrap(text, indent or "    ", firstIndent or "  ")) do
			lines[#lines + 1] = line
		end
	end
	local function section(title)
		lines[#lines + 1] = ""
		lines[#lines + 1] = title
	end
	-- one event: its name, when, and what it does
	local function event(e, active)
		add(e.name)
		if active then
			add("until " .. EventCalendar.formatTime(e.finish))
		elseif e.finish - e.start <= 24 * 60 * 60 then
			add(EventCalendar.formatDay(e.start) .. ", from " .. os.date("%H:%M", e.start))
		else
			add(EventCalendar.formatTime(e.start))
			add("to " .. EventCalendar.formatTime(e.finish))
		end
		local effects = EventCalendar.effects(e)
		if #effects == 0 and e.text ~= "" then
			effects = { e.text }
		end
		for _, effect in ipairs(effects) do
			add(effect, "    ", "  - ")
		end
	end

	section("Happening Now")
	local active = EventCalendar.active(now)
	if #active == 0 then
		add("No event right now.")
	end
	for i, e in ipairs(active) do
		if i > 1 then
			lines[#lines + 1] = ""
		end
		event(e, true)
	end

	section("Coming Up")
	local upcoming = EventCalendar.upcoming(now, TibiaOTEvents.UPCOMING)
	if #upcoming == 0 then
		add("Nothing planned yet.")
	end
	for i, e in ipairs(upcoming) do
		if i > 1 then
			lines[#lines + 1] = ""
		end
		event(e, false)
	end

	section("Today's Boosts")
	add("Creature: " .. Game.getBoostedCreature())
	add("Boss: " .. Game.getBoostedBoss())

	if RaidSchedule and #RaidSchedule > 0 then
		section("Weekly Raids")
		for _, raid in ipairs(RaidSchedule.sorted()) do
			add(string.format("%s %s %s", raid.day:sub(1, 3), raid.time, raid.title))
			add("in " .. raid.place, "    ", "    ")
		end
	end

	section("Times")
	add("Server time (" .. TibiaOTServerInfo.timeZone() .. ").")
	add("Events begin and end at the " .. configManager.getString(configKeys.GLOBAL_SERVER_SAVE_TIME):sub(1, 5) .. " server save.")

	section("Every Event")
	add("Website: Events page.")
	add("Client: Event Schedule, on the login screen.")
	return table.concat(lines, "\n")
end

-- one line per event on now, for the login message
function TibiaOTEventsLoginLines(now)
	local list = {}
	for _, e in ipairs(EventCalendar.active(now)) do
		local effects = {}
		for i, effect in ipairs(EventCalendar.effects(e)) do
			effects[i] = (effect:gsub("^%u", string.lower))
		end
		local what = #effects > 0 and (": " .. table.concat(effects, ", ")) or ""
		list[#list + 1] = string.format("Event now: %s%s, until %s. Say !events.", e.name, what, EventCalendar.formatTime(e.finish))
	end
	return list
end

-- The calendar must stay planned ahead (owner: players always see what is coming): at every start, warn in the log
-- when the weekend events (not the Full Moon/Feroxa entries, which are planned a year ahead) run out within 6 weeks.
-- deploy/tests/p3_event_calendar.ps1 fails in the same case. How to add months: deploy/EVENT-CALENDAR.md.
TibiaOTEvents.PLAN_AHEAD_DAYS = 42

function TibiaOTEventsPlannedUntil()
	local last = 0
	for _, e in ipairs(EventCalendar.events()) do
		if next(e.ingame) ~= nil then
			last = math.max(last, e.finish)
		end
	end
	return last
end

local planCheck = GlobalEvent("TibiaOTEventCalendarCheck")

function planCheck.onStartup()
	local last = TibiaOTEventsPlannedUntil()
	if last < os.time() + TibiaOTEvents.PLAN_AHEAD_DAYS * 24 * 60 * 60 then
		logger.warn("[EventCalendar] weekend events are only planned until {}: add the next months to data/json/eventscheduler/events.json (deploy/EVENT-CALENDAR.md)", last > 0 and os.date("%d %b %Y", last) or "nothing")
	end
	return true
end

planCheck:register()

local events = TalkAction("!events")

function events.onSay(player, words, param)
	player:showTextDialog(34266, TibiaOTEventsText(player))
	return true
end

events:groupType("normal")
events:register()
