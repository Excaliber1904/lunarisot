-- Raid names are those of the Lua raids (Raid.registry): scripts/raids/* and the raids.xml raids of
-- scripts/raids/legacy.lua. (The names used here did not exist, so only "Orc Backpack" ever started; "Titanica" and
-- "Halloween Hare" have no raid at all and were removed.)
local raidSchedule = {
	["Tuesday"] = {
		["16:00"] = { raidName = "tiquanda.midnight-panther" },
	},
	["Wednesday"] = {
		["12:00"] = { raidName = "farmine.draptor" },
	},
	["Thursday"] = {
		["19:00"] = { raidName = "undead-cavebear" },
	},
	["Saturday"] = {
		["20:00"] = { raidName = "farmine.draptor" },
	},
	["Sunday"] = {
		["15:00"] = { raidName = "tiquanda.midnight-panther" },
		["13:00"] = { raidName = "Orc Backpack" },
	},
}

local spawnRaidsEvent = GlobalEvent("SpawnRaidsEvent")

function spawnRaidsEvent.onThink(interval, lastExecution, thinkInterval)
	local currentDayOfWeek, currentDate = os.date("%A"), getRealDate()
	local raidsToSpawn = {}

	if raidSchedule[currentDayOfWeek] then
		raidsToSpawn[#raidsToSpawn + 1] = raidSchedule[currentDayOfWeek]
	end

	if raidSchedule[currentDate] then
		raidsToSpawn[#raidsToSpawn + 1] = raidSchedule[currentDate]
	end

	if #raidsToSpawn > 0 then
		for i = 1, #raidsToSpawn do
			local currentRaidSchedule = raidsToSpawn[i][getRealTime()]
			if currentRaidSchedule and not currentRaidSchedule.alreadyExecuted then
				local raid = Raid.registry[currentRaidSchedule.raidName]
				if raid then
					raid:tryStart(true)
				else
					logger.error("[SpawnRaidsEvent] no raid named {}", currentRaidSchedule.raidName)
				end
				currentRaidSchedule.alreadyExecuted = true
			end
		end
	end
	return true
end

spawnRaidsEvent:interval(60000)
spawnRaidsEvent:register()
