-- TibiaOT: Moon Hunts (data/libs/systems/moon_hunts.lua) in the Quest Log: the rank and the three hunt slots with
-- their kills. A slot's storage is 0 when free (hidden), 1 while hunting and 2 when all kills are done ("completed":
-- claim at Orion). The kill counter sets the slot's storage again on every kill, which refreshes the quest tracker.
local function slotMission(slot)
	return {
		name = "Moon Hunt " .. slot,
		storageId = Storage.MoonHunts["Slot" .. slot],
		missionId = 52001 + slot,
		startValue = 1,
		endValue = 2,
		description = function(player)
			return MoonHunts.questDescription(player, slot)
		end,
	}
end

local quest = {
	name = "Moon Hunts",
	startStorageId = Storage.MoonHunts.Started,
	startStorageValue = 1,
	missions = {
		[1] = {
			name = "Your Hunter Rank",
			storageId = Storage.MoonHunts.Started,
			missionId = 52001,
			startValue = 1,
			endValue = 2, -- the storage stays 1: never "completed"
			description = function(player)
				return MoonHunts.rankDescription(player)
			end,
		},
		[2] = slotMission(1),
		[3] = slotMission(2),
		[4] = slotMission(3),
	},
}

return quest
