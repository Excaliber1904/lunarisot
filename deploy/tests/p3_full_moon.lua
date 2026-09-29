-- Phase 3: the Grimvale full moon lasts from the server save of the 12th to the server save of the 15th (real Tibia,
-- TibiaWiki "Grimvale Mini World Change"), with werebadgers, wereboars and werebears on the surface, and Feroxa on
-- the 13th. Canary had the full moon on the 13th only and no werebears. Checks the moon calendar at the edges of the
-- server save, the surface respawn and Feroxa's start, without waiting for real dates.
return function(t)
	dofile("data-otservbr-global/lib/quests/grimvale.lua")
	local moon = GrimvaleMoon
	local function at(month, day, hour, minute)
		return os.time({ year = month == 1 and 2027 or 2026, month = month, day = day, hour = hour, min = minute, sec = 0 })
	end
	for _, case in ipairs({
		{ 12, 12, 5, 59, false, false, "12 Dec 05:59 (before the server save)" },
		{ 12, 12, 6, 0, true, false, "12 Dec 06:00 (server save of the 12th)" },
		{ 12, 13, 10, 0, true, true, "13 Dec 10:00" },
		{ 12, 14, 5, 0, true, true, "14 Dec 05:00 (still the 13th until the save)" },
		{ 12, 14, 23, 0, true, false, "14 Dec 23:00" },
		{ 12, 15, 5, 59, true, false, "15 Dec 05:59 (restart before the save)" },
		{ 12, 15, 6, 0, false, false, "15 Dec 06:00 (server save of the 15th)" },
		{ 1, 1, 3, 0, false, false, "1 Jan 03:00 (still 31 Dec)" },
		{ 1, 12, 7, 0, true, false, "12 Jan 07:00" },
	}) do
		local time = at(case[1], case[2], case[3], case[4])
		t.check(moon.isFull(time) == case[5] and moon.isApex(time) == case[6], string.format("%s: full moon %s, Feroxa's day %s", case[7], tostring(moon.isFull(time)), tostring(moon.isApex(time))))
	end

	local function allExist(list)
		for _, name in ipairs(list) do
			if not MonsterType(name) then
				return false
			end
		end
		return true
	end
	t.check(table.concat(moon.surfaceFullMoon, ", ") == "werebadger, wereboar, werebear" and allExist(moon.surfaceFullMoon), "full moon surface creatures (TibiaWiki): " .. table.concat(moon.surfaceFullMoon, ", "))
	t.check(allExist(moon.surfaceNormal), "normal surface creatures exist: " .. table.concat(moon.surfaceNormal, ", "))

	-- the surface respawn at startup draws only from the list for the moon phase
	local respawn = t.capture("data-otservbr-global/scripts/world_changes/grimvale_respawn_event.lua")[1]
	local realCreate, realRandom, realIsFull = Game.createMonster, math.random, moon.isFull
	local function spawnedWith(full)
		local names = {}
		moon.isFull = function()
			return full
		end
		Game.createMonster = function(name)
			names[#names + 1] = name
			return { setSpawnPosition = function() end, remove = function() end }
		end
		math.random = function(a, b)
			if a == 1000 and not b then
				return 1000
			end
			if not b then
				return realRandom(a)
			end
			return realRandom(a, b)
		end
		local ok, err = pcall(respawn.onStartup)
		Game.createMonster, math.random, moon.isFull = realCreate, realRandom, realIsFull
		assert(ok, err)
		return names
	end
	local function onlyFrom(names, list)
		for _, name in ipairs(names) do
			if not table.contains(list, name) then
				return false
			end
		end
		return #names > 0
	end
	local full, normal = spawnedWith(true), spawnedWith(false)
	t.check(onlyFrom(full, moon.surfaceFullMoon), string.format("full moon startup: %d surface spawns, all were-creatures", #full))
	t.check(onlyFrom(normal, moon.surfaceNormal), string.format("other days: %d surface spawns, bandits, badgers and butterflies", #normal))

	-- Feroxa's start: only on the 13th (server-save day)
	local feroxa = t.capture("data-otservbr-global/scripts/quests/grimvale/globalevents_grimvale_feroxa.lua")[1]
	local savedActive, savedChance = Game.getStorageValue(GlobalStorage.Feroxa.Active), Game.getStorageValue(GlobalStorage.Feroxa.Chance)
	local realAddEvent, realBroadcast, realIsApex = addEvent, Game.broadcastMessage, moon.isApex
	local function startsOn(apex)
		local scheduled, said = 0, nil
		Game.setStorageValue(GlobalStorage.Feroxa.Active, 0)
		Game.setStorageValue(GlobalStorage.Feroxa.Chance, 1)
		moon.isApex = function()
			return apex
		end
		addEvent = function()
			scheduled = scheduled + 1
			return 0
		end
		Game.broadcastMessage = function(text)
			said = text
		end
		local ok, err = pcall(feroxa.onThink, 60000, 0)
		addEvent, Game.broadcastMessage, moon.isApex = realAddEvent, realBroadcast, realIsApex
		local started = Game.getStorageValue(GlobalStorage.Feroxa.Active) == 1
		assert(ok, err)
		return started, scheduled, said
	end
	local ok, err = pcall(function()
		local started, scheduled, said = startsOn(true)
		t.check(started and scheduled == 3 and said ~= nil, "on the 13th Feroxa's full moon starts: " .. tostring(said))
		started, scheduled = startsOn(false)
		t.check(not started and scheduled == 0, "on other days Feroxa does not start")
	end)
	Game.setStorageValue(GlobalStorage.Feroxa.Active, savedActive)
	Game.setStorageValue(GlobalStorage.Feroxa.Chance, savedChance)
	t.check(ok, "Feroxa check ran: " .. tostring(err or "ok"))
	t.done()
end
