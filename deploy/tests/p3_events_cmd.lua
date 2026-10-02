-- Phase 3 (#2): !events, the login message for events on now, and the raid timetable (EventCalendar in
-- data/libs/systems/event_calendar.lua, talkactions/player/events.lua, RaidSchedule in raids_schedule.lua).
-- Checks the calendar reader against the real events.json, what is on at fixed times, the window's layout (lines of at
-- most 30 letters), the login lines, the website's copy of the raid timetable and !commands. Needs 1 bot.
local function at(y, m, d, h)
	return os.time({ year = y, month = m, day = d, hour = h, min = 0, sec = 0 })
end

local function longest(text)
	local n = 0
	for line in (text .. "\n"):gmatch("(.-)\n") do
		n = math.max(n, #line)
	end
	return n
end

return function(t)
	-- the reader
	local sample = EventCalendar.parse('{"events":[{"name":"A \\"quoted\\" name","startdate":"02/05/2027","enddate":"02/08/2027","starthour":"06:00","endhour":"06:00","ingame":{"exprate":200,"doublebestiary":true},"description":"Fri 5 Feb 06:00 to Mon 8 Feb 06:00 (US Eastern). Line one.\\n\\nSee every event."},{"name":"bad","startdate":"2027-02-05","enddate":"02/08/2027"},{"name":"30 Feb","startdate":"02/30/2027","enddate":"03/01/2027"}]}')
	t.check(#sample == 1 and sample[1].name == 'A "quoted" name' and sample[1].start == at(2027, 2, 5, 6) and sample[1].ingame.exprate == 200 and sample[1].ingame.doublebestiary == true, "the reader: escapes, month/day/year at 06:00, ingame keys; bad dates skipped like Canary")
	t.check(sample[1].text == "Line one.", "an event's own text without its dates and the closing note: '" .. sample[1].text .. "'")
	local broken = pcall(EventCalendar.parse, '{"events": [ {"name": }')
	t.check(not broken, "broken JSON is reported, not read")

	local events = EventCalendar.events()
	local file = io.open(CORE_DIRECTORY .. "/json/eventscheduler/events.json", "r")
	local raw = file:read("*a")
	file:close()
	local _, count = raw:gsub('"name"%s*:', "")
	t.check(#events == count and events[1].name == "LunarisOT Launch" and events[1].start == at(2026, 12, 12, 0), string.format("the real calendar: %d of %d events read, first %s (the launch at 00:00)", #events, count, events[1] and events[1].name or "-"))

	-- what is on
	local jan9 = at(2027, 1, 9, 12)
	local now = EventCalendar.active(jan9)
	t.check(#now == 1 and now[1].name == "Rapid Respawn", "9 Jan 12:00: Rapid Respawn is on")
	local next = EventCalendar.upcoming(jan9, 2)
	t.check(#next == 2 and next[1].name == "Full Moon" and next[2].name == "Feroxa", "then the Full Moon and Feroxa")
	local function byName(name)
		for _, e in ipairs(events) do
			if e.name == name then
				return e
			end
		end
	end
	t.check(table.concat(EventCalendar.effects(byName("Holiday Double XP & Skill")), "|") == "+100% experience|Skills twice as fast", "Double XP & Skill: +100% experience, skills twice as fast")
	t.check(table.concat(EventCalendar.effects(byName("Double Bestiary")), "|") == "Respawn 1.5 times faster|Bestiary kills count double|Bosstiary kills count double", "Double Bestiary: " .. table.concat(EventCalendar.effects(byName("Double Bestiary")), ", "))
	t.check(table.concat(EventCalendar.effects(byName("Forge Time")), "|") == "Forge success 70%", "Forge Time: forge success 70%")

	-- the window
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local text = TibiaOTEventsText(bot, jan9)
	for _, want in ipairs({ "Happening Now\n  Rapid Respawn\n  until Mon 11 Jan, 06:00\n  - Respawn 5 times faster", "Coming Up\n  Full Moon\n  Tue 12 Jan, 06:00\n  to Fri 15 Jan, 06:00\n  - The full moon rises over", "Feroxa\n  Wed 13 Jan, from 06:00", "Today's Boosts\n  Creature: " .. Game.getBoostedCreature(), "Weekly Raids\n  Tue 16:00 Midnight Panther\n    in Tiquanda\n  Wed 12:00 Draptors\n    in Zao (Farmine)", "Every Event\n  Website: Events page." }) do
		t.check(text:find(want, 1, true) ~= nil, "!events on 9 Jan: " .. want:gsub("\n", " / "))
	end
	t.check(longest(text) <= 30, "!events: no line over 30 letters (" .. longest(text) .. ")")
	local today = TibiaOTEventsText(bot)
	t.check(today:find("Happening Now\n  No event right now.", 1, true) ~= nil and today:find("Coming Up\n  LunarisOT Launch", 1, true) ~= nil, "!events before the launch: nothing on, the launch comes first")
	t.check(longest(today) <= 30, "!events today: no line over 30 letters (" .. longest(today) .. ")")
	t.log("!events on 9 Jan 2027:\n" .. text)

	-- the command itself
	local command
	for _, object in ipairs(t.capture("data/scripts/talkactions/player/events.lua")) do
		if object.kind == "TalkAction" then
			command = object
		end
	end
	local shown
	local fake = setmetatable({ showTextDialog = function(_, item, body)
		shown = body
	end }, { __index = function(_, key)
		return function(_, ...)
			return bot[key](bot, ...)
		end
	end })
	command.onSay(fake, "!events", "")
	t.check(shown ~= nil and shown:find(SERVER_NAME .. ": Events", 1, true) == 1, "!events opens the window")
	t.check(TibiaOTEventsPlannedUntil() >= os.time() + TibiaOTEvents.PLAN_AHEAD_DAYS * 86400, "the weekend events are planned at least 6 weeks ahead (until " .. os.date("%d %b %Y", TibiaOTEventsPlannedUntil()) .. ")")

	-- the login message
	local lines = TibiaOTEventsLoginLines(jan9)
	t.check(#lines == 1 and lines[1] == "Event now: Rapid Respawn: respawn 5 times faster, until Mon 11 Jan, 06:00. Say !events.", "login on 9 Jan: " .. tostring(lines[1]))
	lines = TibiaOTEventsLoginLines(at(2027, 2, 13, 12))
	t.check(#lines == 3, string.format("login on 13 Feb: %d lines (Full Moon, Feroxa, Double Bestiary)", #lines))
	t.check(#TibiaOTEventsLoginLines() == 0, "login today: no event line")

	-- the raid timetable: real raids, week order, and the website's copy
	local missing = {}
	for _, raid in ipairs(RaidSchedule) do
		if not Raid.registry[raid.raid] then
			missing[#missing + 1] = raid.raid
		end
	end
	t.check(#RaidSchedule == 6 and #missing == 0, "6 scheduled raids, all real raids" .. (#missing > 0 and (": missing " .. table.concat(missing, ", ")) or ""))
	local sorted, order = RaidSchedule.sorted(), {}
	for _, r in ipairs(sorted) do
		order[#order + 1] = r.day:sub(1, 3) .. " " .. r.time
	end
	t.check(table.concat(order, ", ") == "Tue 16:00, Wed 12:00, Thu 19:00, Sat 20:00, Sun 13:00, Sun 15:00", "in week order: " .. table.concat(order, ", "))
	local rows, result = {}, db.storeQuery("SELECT `day`, `time`, `title` FROM `lunaris_raid_schedule` ORDER BY `position`")
	if result then
		repeat
			rows[#rows + 1] = Result.getString(result, "day"):sub(1, 3) .. " " .. Result.getString(result, "time")
		until not Result.next(result)
		Result.free(result)
	end
	t.check(table.concat(rows, ", ") == table.concat(order, ", "), "the website's copy (lunaris_raid_schedule) matches: " .. table.concat(rows, ", "))

	-- !commands lists it
	local listing = TibiaOTCommandsText and TibiaOTCommandsText(bot) or ""
	t.check(listing:find("\n!events\n  Events, boosts and raids.\n  Now and coming up.\n", 1, true) ~= nil, "!commands lists !events")
	t.done()
end
