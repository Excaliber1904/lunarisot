-- TibiaOT: the event calendar (data/json/eventscheduler/events.json, deploy/EVENT-CALENDAR.md) for players: !events and
-- the login message. Dates and hours are read exactly like Canary's EventsScheduler (month/day/year, starthour/endhour
-- or hour, default 00:00 and 23:59:59, server time). Canary loads the file at start-up, so it is read once per start.
EventCalendar = {}

-- a small JSON reader (the calendar is plain JSON: objects, arrays, strings, numbers, true/false/null)
local function decodeJson(text)
	local pos = 1
	local value
	local function skip()
		pos = text:find("[^ \t\r\n]", pos) or #text + 1
	end
	local function fail(what)
		error(string.format("events.json: %s at character %d", what, pos), 0)
	end
	local escapes = { ['"'] = '"', ["\\"] = "\\", ["/"] = "/", b = "\b", f = "\f", n = "\n", r = "\r", t = "\t" }
	local function readString()
		local out = {}
		pos = pos + 1
		while true do
			local c = text:sub(pos, pos)
			if c == "" then
				fail("unterminated string")
			elseif c == '"' then
				pos = pos + 1
				return table.concat(out)
			elseif c == "\\" then
				local e = text:sub(pos + 1, pos + 1)
				if e == "u" then
					local code = tonumber(text:sub(pos + 2, pos + 5), 16) or 63
					out[#out + 1] = code < 128 and string.char(code) or "?"
					pos = pos + 6
				else
					out[#out + 1] = escapes[e] or e
					pos = pos + 2
				end
			else
				out[#out + 1] = c
				pos = pos + 1
			end
		end
	end
	function value()
		skip()
		local c = text:sub(pos, pos)
		if c == "{" then
			local object = {}
			pos = pos + 1
			skip()
			if text:sub(pos, pos) == "}" then
				pos = pos + 1
				return object
			end
			while true do
				skip()
				if text:sub(pos, pos) ~= '"' then
					fail("expected a key")
				end
				local key = readString()
				skip()
				if text:sub(pos, pos) ~= ":" then
					fail("expected ':'")
				end
				pos = pos + 1
				object[key] = value()
				skip()
				local sep = text:sub(pos, pos)
				pos = pos + 1
				if sep == "}" then
					return object
				elseif sep ~= "," then
					fail("expected ',' or '}'")
				end
			end
		elseif c == "[" then
			local array = {}
			pos = pos + 1
			skip()
			if text:sub(pos, pos) == "]" then
				pos = pos + 1
				return array
			end
			while true do
				array[#array + 1] = value()
				skip()
				local sep = text:sub(pos, pos)
				pos = pos + 1
				if sep == "]" then
					return array
				elseif sep ~= "," then
					fail("expected ',' or ']'")
				end
			end
		elseif c == '"' then
			return readString()
		elseif text:sub(pos, pos + 3) == "true" then
			pos = pos + 4
			return true
		elseif text:sub(pos, pos + 4) == "false" then
			pos = pos + 5
			return false
		elseif text:sub(pos, pos + 3) == "null" then
			pos = pos + 4
			return nil
		end
		local number = text:match("^-?%d+%.?%d*[eE]?[-+]?%d*", pos)
		if not number or number == "" then
			fail("unexpected '" .. c .. "'")
		end
		pos = pos + #number
		return tonumber(number)
	end
	local result = value()
	skip()
	if pos <= #text then
		fail("trailing text")
	end
	return result
end
EventCalendar.decodeJson = decodeJson

-- Canary's EventsScheduler::parseDateTime: "%d/%d/%d" month/day/year and "%d:%d[:%d]"; nil when Canary skips it
local function eventTime(date, hour)
	local month, day, year = tostring(date or ""):match("^%s*(%d+)/(%d+)/(%d+)%s*$")
	local h, m, s = tostring(hour or ""):match("^%s*(%d+):(%d+):?(%d*)%s*$")
	if not month or not h then
		return nil
	end
	month, day, year, h, m, s = tonumber(month), tonumber(day), tonumber(year), tonumber(h), tonumber(m), tonumber(s) or 0
	if month < 1 or month > 12 or day < 1 or day > 31 or h > 23 or m > 59 or s > 59 then
		return nil
	end
	local time = os.time({ year = year, month = month, day = day, hour = h, min = m, sec = s })
	if tonumber(os.date("%d", time)) ~= day then
		return nil -- e.g. 30 February
	end
	return time
end
EventCalendar.eventTime = eventTime

-- the event's own sentences: its description without the leading dates and the trailing "See every event" note
local function eventText(description)
	local text = tostring(description or "")
	text = text:gsub("\n\n.*$", "")
	text = text:gsub("^%a%a%a %d+ %a%a%a[^.]-%(US Eastern%)%.%s*", "")
	return text
end
EventCalendar.eventText = eventText

function EventCalendar.parse(text)
	local data = decodeJson(text)
	local events = {}
	for _, e in ipairs(type(data) == "table" and data.events or {}) do
		local start = eventTime(e.startdate, e.starthour or e.hour or "00:00")
		local finish = eventTime(e.enddate, e.endhour or e.hour or "23:59:59")
		if start and finish and finish >= start then
			events[#events + 1] = { order = #events + 1, name = tostring(e.name or ""), start = start, finish = finish, ingame = type(e.ingame) == "table" and e.ingame or {}, text = eventText(e.description) }
		end
	end
	table.sort(events, function(a, b)
		return a.start < b.start or (a.start == b.start and a.order < b.order) -- same start: the calendar's own order
	end)
	return events
end

local cache
function EventCalendar.events()
	if cache then
		return cache
	end
	local path = CORE_DIRECTORY .. "/json/eventscheduler/events.json"
	local file = io.open(path, "r")
	if not file then
		logger.warn("[EventCalendar] {} not found", path)
		cache = {}
		return cache
	end
	local text = file:read("*a")
	file:close()
	local ok, result = pcall(EventCalendar.parse, text)
	if not ok then
		logger.error("[EventCalendar] {}", tostring(result))
		result = {}
	end
	cache = result
	return cache
end

function EventCalendar.active(now, events)
	now = now or os.time()
	local list = {}
	for _, e in ipairs(events or EventCalendar.events()) do
		if e.start <= now and now < e.finish then
			list[#list + 1] = e
		end
	end
	return list
end

function EventCalendar.upcoming(now, count, events)
	now = now or os.time()
	local list = {}
	for _, e in ipairs(events or EventCalendar.events()) do
		if e.start > now then
			list[#list + 1] = e
			if count and #list >= count then
				break
			end
		end
	end
	return list
end

-- "Fri 5 Feb, 06:00"
function EventCalendar.formatTime(time)
	return os.date("%a ", time) .. tonumber(os.date("%d", time)) .. os.date(" %b, %H:%M", time)
end

-- "Fri 5 Feb"
function EventCalendar.formatDay(time)
	return os.date("%a ", time) .. tonumber(os.date("%d", time)) .. os.date(" %b", time)
end

-- short plain phrases for what an event does, from the keys Canary applies (so GM-added events need no text)
function EventCalendar.effects(event)
	local g, list = event.ingame, {}
	local function percent(rate)
		return math.floor(rate - 100 + 0.5)
	end
	if g.exprate and g.exprate ~= 100 then
		list[#list + 1] = string.format("+%d%% experience", percent(g.exprate))
	end
	if g.skillrate and g.skillrate ~= 100 then
		list[#list + 1] = g.skillrate == 200 and "Skills twice as fast" or string.format("Skills +%d%%", percent(g.skillrate))
	end
	if g.lootrate and g.lootrate ~= 100 then
		list[#list + 1] = string.format("+%d%% loot", percent(g.lootrate))
	end
	if g.spawnrate and g.spawnrate ~= 100 then
		local times = g.spawnrate / 100
		if times == 2 then
			list[#list + 1] = "Respawn twice as fast"
		else
			list[#list + 1] = string.format("Respawn %s times faster", times == math.floor(times) and tostring(math.floor(times)) or string.format("%.1f", times))
		end
	end
	if g.doublebestiary then
		list[#list + 1] = "Bestiary kills count double"
	end
	if g.doublebosstiary then
		list[#list + 1] = "Bosstiary kills count double"
	end
	if g.fastexercise then
		list[#list + 1] = "Exercise twice as fast"
	end
	if g.forgechance and g.forgechance ~= 100 then
		local base = configManager.getNumber(configKeys.FORGE_BASE_SUCCESS_RATE)
		list[#list + 1] = string.format("Forge success %d%%", math.max(0, math.min(100, base + g.forgechance - 100)))
	end
	return list
end
