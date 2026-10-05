-- LunarisOT (P0-E2, 2026-10-05): The Postman Missions, Mission 07 (Measurements), shared by the six post officers' NPCs.
-- "Kevin will tell you that Hugo needs the measurements of all of the Post Officers (in any order)": Chrystal (Edron),
-- Liane (Carlin, 12 arrows), Lokur (Kazordoon, who sends the player to his armorer Kroox), Benjamin (Thais), Dove
-- (Venore, grapes), Olrik (Ab'Dendriel, the dice) (TibiaWiki's spoiler, revision 1108605 of 2025-07-05; Kevin's own
-- line: "the measurements of Ben, Lokur, Dove, Liane, Chrystal and Olrik"). Mission07 shows the count in the Quest Log
-- (1 + measurements, 8 = all six: the catalog's states 1-6 and 8). OTServBR counted a running number instead: Lokur
-- needed the other five first (6 or more) and added a step each time he was asked, Kroox needed 7, and Ninos (Issavi's
-- postman, not one of them) counted as Benjamin, so the six could not be fetched in any order.
ThePostmanMissions = {}
local PM = ThePostmanMissions
local S = Storage.Quest.U7_24.ThePostmanMissions

PM.MEASUREMENTS = { S.MeasurementsBenjamin, S.MeasurementsChrystal, S.MeasurementsDove, S.MeasurementsLiane, S.MeasurementsOlrik, S.MeasurementsKroox }
PM.ALL = 8 -- Mission07 once all six are in (Kevin's "report back", the catalog's state 8)

-- the mission is running: Kevin gave it (1) and the six are not all in yet
function PM.measuring(player)
	local value = player:getStorageValue(S.Mission07)
	return value >= 1 and value < PM.ALL
end

function PM.measured(player)
	local count = 0
	for _, key in ipairs(PM.MEASUREMENTS) do
		if player:getStorageValue(key) == 1 then
			count = count + 1
		end
	end
	return count
end

-- one officer's measurements (their flag); returns false when they were already taken or the mission is not running
function PM.addMeasurement(player, key)
	if not PM.measuring(player) or player:getStorageValue(key) == 1 then
		return false
	end
	player:setStorageValue(key, 1)
	local count = PM.measured(player)
	player:setStorageValue(S.Mission07, count >= #PM.MEASUREMENTS and PM.ALL or 1 + count)
	return true
end
