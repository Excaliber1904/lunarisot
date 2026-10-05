-- run.ps1 -Seconds 40 p0e2_clock   (best right after a restart, and again after the server has run for hours)
-- P0-E2 (2026-10-05), engine finding (9) / D3 (`i03-tibian-clock`): the Tibian clock follows the real clock. One Tibian
-- day lasts one real hour, 00:00 at the full hour: Tibian minutes = (real minutes * 60 + seconds) * 1440 / 3600. The
-- engine reads it every 10 seconds (checkLight), so the world time may trail the clock by up to 4 Tibian minutes (10
-- real seconds), never more; before i03 it started from the minute alone (up to 23 Tibian minutes behind) and fell
-- further behind by about 10 real seconds an hour. The world light must fit the time from the start: night (40) before
-- 06:00 and after the sunset, day (250) between the sunrise and 17:30, a step every 10 seconds in between.
local SUNRISE, SUNSET, NIGHT, DAY = 360, 1050, 40, 250
local RAMP = 120 -- 30 steps of 7 light every 10 seconds = 300 real seconds = 120 Tibian minutes

local function clockNow()
	local d = os.date("*t")
	return math.floor(((d.min * 60 + d.sec) * 1440) / 3600)
end

local function behind(clock, world)
	return (clock - world) % 1440
end

local function expectedLight(h)
	if h >= SUNRISE + RAMP and h < SUNSET then
		return "day", DAY, DAY
	elseif h >= SUNSET + RAMP or h < SUNRISE - 8 then
		return "night", NIGHT, NIGHT
	elseif h >= SUNRISE - 8 and h < SUNRISE + RAMP then
		return "sunrise", NIGHT, DAY
	end
	return "sunset", NIGHT, DAY
end

return function(t)
	local samples, worst = {}, 0
	local function sample(t)
		local clock, world = clockNow(), getWorldTime()
		local light = getWorldLight()
		local late = behind(clock, world)
		worst = math.max(worst, late)
		local period, low, high = expectedLight(world)
		local lightOk = light >= low and light <= high
		table.insert(samples, string.format("%02d:%02d (clock %02d:%02d, %d behind, light %d %s)", math.floor(world / 60), world % 60, math.floor(clock / 60), clock % 60, late, light, period))
		t.check(late <= 5, string.format("the world time %s is at most 5 Tibian minutes behind the real clock (%d)", getFormattedWorldTime(), late))
		t.check(lightOk, string.format("the world light %d fits the time %s (%s: %d to %d)", light, getFormattedWorldTime(), period, low, high))
	end
	for i = 0, 4 do
		t.after(i * 6000, sample)
	end
	t.after(26000, function(t)
		t.log("samples: " .. table.concat(samples, "; "))
		t.check(#samples == 5 and worst <= 5, "five samples over 24 seconds, the worst " .. worst .. " Tibian minutes behind")
		t.done()
	end)
end
