-- Q2-023: on every weekday the Dream Scar lever spawns the boss whose arena map is loaded that day.
local mapBoss = { Monday = "Alptramun", Tuesday = "Izcandar The Banished", Wednesday = "Malofur Mangrinder", Thursday = "Maxxenius", Friday = "Izcandar The Banished", Saturday = "Plagueroot", Sunday = "Maxxenius" }

local function leverFor(day)
	local captured
	local originalLever, originalDate = BossLever, os.date
	BossLever = function(config)
		captured = config
		return setmetatable({}, { __index = function() return function() end end })
	end
	os.date = function(format, ...)
		if format == "%A" then
			return day
		end
		return originalDate(format, ...)
	end
	pcall(dofile, DATA_DIRECTORY .. "/scripts/quests/the_dream_courts_quest/actions_dreamscarLevers.lua")
	BossLever, os.date = originalLever, originalDate
	return captured
end

return function(t)
	for day, boss in pairs(mapBoss) do
		local config = leverFor(day)
		t.check(config and config.boss.name:lower() == boss:lower() and config.monsters ~= nil, day .. ": " .. tostring(config and config.boss.name))
		if boss == "Alptramun" then
			t.check(config and config.onUseExtra ~= nil, day .. ": Alptramun's summon count is reset")
		end
	end
	t.done()
end
