-- The Travelling Trader Quest (P0-C2, quest lane 2, 2026-10-07; truth sheet deploy/quests/truth/the-travelling-trader.md):
-- Rashid's seven places and his day (lib/quests/the_travelling_trader.lua). Each place is a walkable square with no
-- other creature on it, in the tavern TibiaWiki names (checked by the town's NPC within a few squares); his day changes
-- at the server save (globalServerSaveTime plus its warnings), not at midnight; each day has its mission; Rashid stands
-- at today's place; TravellingTrader.travel() moves him to the day's place and back (the save without a shutdown).
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Seconds 20 tt_places (lane 2: -Server 2)
return function(t)
	local TT = TravellingTrader
	if not t.check(TT ~= nil and TT.places ~= nil, "lib/quests/the_travelling_trader.lua is loaded") then
		return t.done()
	end

	-- the taverns: an NPC of the place stands within 10 squares (Edron: Mirabell's counter is north of the hall Rashid stands in) (TibiaWiki: Dankwart's, Lyonel's, Clyde's, Arito's,
	-- Miraia's, Mirabell's tavern; Carlin's depot one floor up)
	local host = { [1] = nil, [2] = "Dankwart", [3] = "Lyonel", [4] = "Clyde", [5] = "Arito", [6] = "Miraia", [7] = "Mirabell" }
	local cities = { "Carlin", "Svargrond", "Liberty Bay", "Port Hope", "Ankrahmun", "Darashia", "Edron" }
	for wday = 1, 7 do
		local place = TT.places[wday]
		local tile = place and Tile(place.position)
		local ok = tile ~= nil and tile:getGround() ~= nil and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE)
		t.check(ok and place.city == cities[wday], string.format("day %d: %s at %s is a walkable square", wday, place and place.city or "?", place and place.position:toString() or "?"))
		if host[wday] then
			local found = false
			for _, c in ipairs(Game.getSpectators(place.position, false, false, 10, 10, 10, 10)) do
				if c:isNpc() and c:getName() == host[wday] and c:getPosition().z == place.position.z then
					found = true
				end
			end
			t.check(found, string.format("day %d: %s stands within 10 squares (%s's tavern)", wday, host[wday], place.city))
		end
	end

	-- the day changes at the server save: one second before it is still yesterday, one second after it is today
	local save = TT.saveSeconds()
	t.check(save == 6 * 3600 + 5 * 60, string.format("the server save is at 06:05 (globalServerSaveTime 06:00 plus 5 minutes of warnings): %d s", save))
	local monday = os.time({ year = 2026, month = 10, day = 5, hour = 0, min = 0, sec = 0 }) -- a Monday
	t.check(os.date("*t", monday).wday == 2, "2026-10-05 is a Monday")
	t.check(TT.weekday(monday + 3 * 3600) == 1, "Monday 03:00 is still Sunday's day (Carlin)")
	t.check(TT.weekday(monday + save - 1) == 1 and TT.weekday(monday + save + 1) == 2, "the day turns at the server save (06:04:59 Sunday's, 06:05:01 Monday's)")
	t.check(TT.weekday(monday + 23 * 3600) == 2, "Monday 23:00 is Monday's day (it used to turn at midnight)")
	-- the daylight-saving Sundays (the server's clock: US Eastern here and on the VPS): the turn stays at 06:05
	local spring = os.time({ year = 2027, month = 3, day = 14, hour = 6, min = 6, sec = 0, isdst = true })
	local autumn = os.time({ year = 2027, month = 11, day = 7, hour = 5, min = 30, sec = 0 })
	t.check(TT.weekday(spring) == 1, string.format("2027-03-14 06:06 (clocks went forward that night) is Sunday's day (%d)", TT.weekday(spring)))
	t.check(TT.weekday(autumn) == 7, string.format("2027-11-07 05:30 (clocks went back that night) is still Saturday's day (%d)", TT.weekday(autumn)))
	local want = { [1] = 7, [2] = 1, [3] = 2, [4] = 3, [5] = 4, [6] = 5, [7] = 6 }
	local okMissions = true
	for wday = 1, 7 do
		okMissions = okMissions and TT.missionOfDay[wday] == want[wday]
	end
	t.check(okMissions, "Monday the first mission ... Saturday the sixth, Sunday the declaration")

	-- Rashid stands at today's place (walk radius 3)
	local rashid = Npc("Rashid")
	local today = TT.today()
	t.check(rashid ~= nil and rashid:getPosition():getDistance(today.position) <= 3 and rashid:getPosition().z == today.position.z, string.format("Rashid stands in %s today (%s)", today.city, rashid and rashid:getPosition():toString() or "nowhere"))

	-- travel() moves him to the day's place: tried with the next day, then back to today
	if rashid then
		local home = rashid:getPosition()
		local realWeekday = TT.weekday
		local nextDay = realWeekday() % 7 + 1
		local ok, err = pcall(function()
			rawset(TT, "weekday", function(now)
				if now == nil then
					return nextDay
				end
				return realWeekday(now)
			end)
			TT.travel()
		end)
		rawset(TT, "weekday", realWeekday)
		t.check(ok and rashid:getPosition() == TT.places[nextDay].position, string.format("travel(): Rashid goes to %s (%s)", TT.places[nextDay].city, ok and rashid:getPosition():toString() or tostring(err)))
		TT.travel()
		t.check(rashid:getPosition() == today.position, "travel() with today's day: back in " .. today.city)
		if rashid:getPosition() ~= home and rashid:getPosition():getDistance(home) > 3 then
			rashid:teleportTo(home)
		end
	end
	t.done()
end
