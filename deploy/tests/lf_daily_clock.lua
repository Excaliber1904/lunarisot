-- The Lua fixes chat (2026-10-16, part A; engine chat M's finding (205), engine m20): the datapack's Lua copies of the
-- daily-save arithmetic. GetNextOccurrence (functions.lua) built today's save time with now's daylight-saving flag and
-- added 24 h; GrimvaleMoon.day (grimvale.lua) took the day before as time - 24 h; AntiBot.dayOf (anti_bot.lua, found by
-- this chat's sweep) took it as time - seconds since midnight by the clock. On the two Sundays the clocks change a day
-- has 25 or 23 hours, so each was an hour off: !uptime's next save, Morshabaal's end and the raids' stop said 05:00 on
-- 1 November and 07:00 on 14 March (the engine saves at 06:00 since m20), Grimvale's moon day was the 13th, not the
-- 14th, from 00:00 to 01:00 EDT on 15 March 2027, and the anti-bot booked 01:00-06:00 EST on 1 November to the new day.
-- The dates are those of the engine's own test (deploy/tests/em20_daily_time.cpp, D1-D6, E1-E4) and a few more around
-- each change. The clock is US Eastern (the VPS: America/New_York; lf_daily_clock.php sets TZ=EST5EDT, and the first
-- checks prove the zone). "Now" is stubbed: os.time() with no argument. Outside the server, with LuaJIT. Run by
-- lf_daily_clock.php:
--   luajit lf_daily_clock.lua <functions.lua> <grimvale.lua> <anti_bot.lua>
local functionsFile, grimvaleFile, antiBotFile = assert(arg[1]), assert(arg[2]), assert(arg[3])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

-- seconds since 1970 for a UTC date (days from the civil calendar), independent of the local zone
local function utc(year, month, day, hour, min, sec)
	local y = month <= 2 and year - 1 or year
	local era = math.floor(y / 400)
	local yoe = y - era * 400
	local mp = (month + 9) % 12
	local doy = math.floor((153 * mp + 2) / 5) + day - 1
	local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
	local days = era * 146097 + doe - 719468
	return days * 86400 + hour * 3600 + min * 60 + (sec or 0)
end

local function show(time)
	if type(time) ~= "number" then
		return tostring(time)
	end
	return os.date("!%Y-%m-%d %H:%M:%S UTC", time) .. " (" .. os.date("%Y-%m-%d %H:%M:%S", time) .. (os.date("*t", time).isdst and " EDT)" or " EST)")
end

-- one top-level function's source, from its header to the first "end" at the start of a line
local function extract(path, header)
	local f = assert(io.open(path, "rb"))
	local src = f:read("*a"):gsub("\r\n", "\n")
	f:close()
	local s = src:find(header, 1, true)
	assert(s, "no " .. header .. " in " .. path)
	local e = assert(src:find("\nend\n", s, true), "no end of " .. header)
	return src:sub(s, e + 4)
end

local function load(path, header)
	local chunk = assert(loadstring(extract(path, header), "=" .. header))
	chunk()
end

-- the clock: US Eastern, now stubbed
local realTime = os.time
local now
os.time = function(date)
	if date == nil then
		return now
	end
	return realTime(date)
end

check(os.date("%H:%M", utc(2026, 10, 31, 10, 0)) == "06:00" and os.date("*t", utc(2026, 10, 31, 10, 0)).isdst == true, "the clock is US Eastern: 2026-10-31 10:00 UTC is 06:00 EDT")
check(os.date("%H:%M", utc(2026, 11, 1, 11, 0)) == "06:00" and os.date("*t", utc(2026, 11, 1, 11, 0)).isdst == false, "the clock is US Eastern: 2026-11-01 11:00 UTC is 06:00 EST")
check(os.date("%H:%M", utc(2027, 3, 14, 10, 0)) == "06:00" and os.date("*t", utc(2027, 3, 14, 10, 0)).isdst == true, "the clock is US Eastern: 2027-03-14 10:00 UTC is 06:00 EDT")

configKeys = { GLOBAL_SERVER_SAVE_TIME = "GLOBAL_SERVER_SAVE_TIME" }
local saveTime = "06:00:00"
configManager = {
	getString = function(key)
		assert(key == configKeys.GLOBAL_SERVER_SAVE_TIME, "an unexpected config key")
		return saveTime
	end,
}

-- GetNextOccurrence
load(functionsFile, "function GetNextOccurrence(")

local function next(label, at, timeStr, wanted)
	now = at
	local ok, got = pcall(GetNextOccurrence, timeStr)
	return check(ok and got == wanted, label .. ": got " .. show(ok and got or ("an error: " .. tostring(got))) .. ", wanted " .. show(wanted))
end

-- D1-D4: the two Sundays (the engine's em20 D1-D4)
next("[dst] D1: restarted 2026-10-31 06:05 EDT, the next save", utc(2026, 10, 31, 10, 5), "06:00:00", utc(2026, 11, 1, 11, 0))
next("[dst] D2: restarted 2027-03-13 06:05 EST, the next save", utc(2027, 3, 13, 11, 5), "06:00:00", utc(2027, 3, 14, 10, 0))
next("[dst] D3: after the save of 2026-10-31 06:00 EDT (a second later), the next is 25 hours on", utc(2026, 10, 31, 10, 0, 1), "06:00:00", utc(2026, 11, 1, 11, 0))
next("[dst] D4: after the save of 2027-03-13 06:00 EST (a second later), the next is 23 hours on", utc(2027, 3, 13, 11, 0, 1), "06:00:00", utc(2027, 3, 14, 10, 0))
-- the night of the change, before it: today's save is after the change
next("[dst] 2026-11-01 00:30 EDT (before the clocks go back): today's save at 06:00 EST", utc(2026, 11, 1, 4, 30), "06:00:00", utc(2026, 11, 1, 11, 0))
next("[dst] 2027-03-14 00:30 EST (before the clocks go forward): today's save at 06:00 EDT", utc(2027, 3, 14, 5, 30), "06:00:00", utc(2027, 3, 14, 10, 0))
-- after the change, and the days after
next("2026-11-01 01:30 EST (after the clocks went back): today's save at 06:00 EST", utc(2026, 11, 1, 6, 30), "06:00:00", utc(2026, 11, 1, 11, 0))
next("2026-11-01 06:05 EST: the next save 2026-11-02 06:00 EST", utc(2026, 11, 1, 11, 5), "06:00:00", utc(2026, 11, 2, 11, 0))
next("2027-03-14 06:05 EDT: the next save 2027-03-15 06:00 EDT", utc(2027, 3, 14, 10, 5), "06:00:00", utc(2027, 3, 15, 10, 0))
-- D5, E1-E4: ordinary days, where the old arithmetic was right too
next("D5: at 2026-10-20 05:00 EDT, today's save", utc(2026, 10, 20, 9, 0), "06:00:00", utc(2026, 10, 20, 10, 0))
next("D5: at 2026-10-20 06:05 EDT, tomorrow's save", utc(2026, 10, 20, 10, 5), "06:00:00", utc(2026, 10, 21, 10, 0))
next("E1: at 23:30 EDT, a time of midnight is in half an hour", utc(2026, 10, 21, 3, 30), "00:00:00", utc(2026, 10, 21, 4, 0))
next("E2: at 23:59:00 EDT, 23:59:59 is in 59 seconds", utc(2026, 10, 21, 3, 59), "23:59:59", utc(2026, 10, 21, 3, 59, 59))
next("E3: restarted 2026-12-31 06:05 EST, the next save is in the new year", utc(2026, 12, 31, 11, 5), "06:00:00", utc(2027, 1, 1, 11, 0))
-- E4 differs from the engine on purpose: the engine runs a timer due this very second now, while GetNextOccurrence
-- names the next one after now (its callers count the time left; the save itself is the engine's)
next("E4: at 06:00:00 sharp, the next occurrence is tomorrow's", utc(2026, 10, 20, 10, 0), "06:00:00", utc(2026, 10, 21, 10, 0))
next("a month's end: 2026-11-30 07:00 EST, the next save 2026-12-01 06:00 EST", utc(2026, 11, 30, 12, 0), "06:00:00", utc(2026, 12, 1, 11, 0))
now = utc(2026, 10, 20, 9, 0)
check(not pcall(GetNextOccurrence, "six o'clock"), "a time string that is not HH:MM:SS is an error, as before")

-- GrimvaleMoon.day
GrimvaleMoon = { firstDay = 12, lastDay = 14, apexDay = 13 }
load(grimvaleFile, "function GrimvaleMoon.day(")
load(grimvaleFile, "function GrimvaleMoon.isFull(")
load(grimvaleFile, "function GrimvaleMoon.isApex(")

local function moonDay(label, at, wanted)
	local ok, got = pcall(GrimvaleMoon.day, at)
	return check(ok and got == wanted, label .. ": the moon day of " .. show(at) .. " is " .. tostring(got) .. ", wanted " .. wanted)
end

moonDay("[dst] 2027-03-15 00:30 EDT (the night after the clocks went forward, before the save)", utc(2027, 3, 15, 4, 30), 14)
moonDay("[dst] 2027-03-15 00:00:00 EDT", utc(2027, 3, 15, 4, 0), 14)
moonDay("[dst] 2027-03-15 00:59:59 EDT", utc(2027, 3, 15, 4, 59, 59), 14)
moonDay("2027-03-15 01:00 EDT", utc(2027, 3, 15, 5, 0), 14)
moonDay("2027-03-15 05:59 EDT", utc(2027, 3, 15, 9, 59), 14)
moonDay("2027-03-15 06:00 EDT (the save)", utc(2027, 3, 15, 10, 0), 15)
moonDay("2027-03-14 03:30 EDT (the night of the change)", utc(2027, 3, 14, 7, 30), 13)
moonDay("2026-11-01 01:30 EDT (before the clocks go back)", utc(2026, 11, 1, 5, 30), 31)
moonDay("2026-11-01 01:30 EST (after the clocks went back)", utc(2026, 11, 1, 6, 30), 31)
moonDay("2026-11-01 05:59 EST", utc(2026, 11, 1, 10, 59), 31)
moonDay("2026-11-01 06:00 EST (the save)", utc(2026, 11, 1, 11, 0), 1)
moonDay("2026-11-02 00:30 EST (the night after)", utc(2026, 11, 2, 5, 30), 1)
moonDay("2027-01-01 03:00 EST (a year's turn, before the save)", utc(2027, 1, 1, 8, 0), 31)
moonDay("2027-03-01 03:00 EST (after February, before the save)", utc(2027, 3, 1, 8, 0), 28)
check(GrimvaleMoon.isFull(utc(2027, 3, 15, 4, 30)) == true, "2027-03-15 00:30 EDT is still full moon (the 14th until the save; the old day, the 13th, was full moon too)")
check(GrimvaleMoon.isApex(utc(2026, 10, 13, 11, 0)) == true and GrimvaleMoon.isApex(utc(2026, 10, 14, 9, 59)) == true and GrimvaleMoon.isApex(utc(2026, 10, 14, 10, 0)) == false, "the apex runs from the save of the 13th to the save of the 14th")
check(GrimvaleMoon.isFull(utc(2026, 10, 12, 9, 59)) == false and GrimvaleMoon.isFull(utc(2026, 10, 12, 10, 0)) == true and GrimvaleMoon.isFull(utc(2026, 10, 15, 9, 59)) == true and GrimvaleMoon.isFull(utc(2026, 10, 15, 10, 0)) == false, "the full moon runs from the save of the 12th to the save of the 15th")
now = utc(2027, 3, 15, 4, 30)
check(GrimvaleMoon.day() == 14, "[dst] with no time GrimvaleMoon.day reads now (2027-03-15 00:30 EDT: the 14th)")

-- AntiBot.dayOf
AntiBot = {}
dayStartOffset = 6 * 3600 -- the file's local, set from the save time (06:00)
load(antiBotFile, "function AntiBot.dayOf(")

local function day(label, at, wanted)
	local ok, got = pcall(AntiBot.dayOf, at)
	return check(ok and got == wanted, label .. ": the server day of " .. show(at) .. " is " .. tostring(got) .. ", wanted " .. wanted)
end

day("[dst] 2026-11-01 04:00 EST (after the clocks went back, before the save)", utc(2026, 11, 1, 9, 0), "2026-10-31")
day("[dst] 2026-11-01 01:00 EST (the second 01:00)", utc(2026, 11, 1, 6, 0), "2026-10-31")
day("[dst] 2026-11-01 05:59:59 EST", utc(2026, 11, 1, 10, 59, 59), "2026-10-31")
day("2026-11-01 01:30 EDT (before the clocks go back)", utc(2026, 11, 1, 5, 30), "2026-10-31")
day("2026-11-01 06:00 EST (the save)", utc(2026, 11, 1, 11, 0), "2026-11-01")
day("2027-03-14 05:00 EDT (after the clocks went forward, before the save)", utc(2027, 3, 14, 9, 0), "2027-03-13")
day("2027-03-14 06:00 EDT (the save)", utc(2027, 3, 14, 10, 0), "2027-03-14")
day("2027-03-15 00:30 EDT (the night after)", utc(2027, 3, 15, 4, 30), "2027-03-14")
day("2026-10-20 05:59:59 EDT", utc(2026, 10, 20, 9, 59, 59), "2026-10-19")
day("2026-10-20 06:00 EDT", utc(2026, 10, 20, 10, 0), "2026-10-20")
day("2027-01-01 03:00 EST (a year's turn)", utc(2027, 1, 1, 8, 0), "2026-12-31")
day("the same time asked again (the cache)", utc(2027, 1, 1, 8, 0), "2026-12-31")
day("2027-03-01 00:00 EST (after February)", utc(2027, 3, 1, 5, 0), "2027-02-28")

os.time = realTime
print("DONE")
