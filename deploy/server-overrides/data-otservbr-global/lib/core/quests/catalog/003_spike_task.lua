-- The quest log shows the Spike fame points (Spike_Fame_Points, set by Player.addFamePoint). It read QuestLine,
-- Gnomilly and the Gnombold/Gnomargery points, which nothing writes, so the quest never showed up.
local quest = {
	name = "Spike Task",
	startStorageId = Storage.Quest.U10_20.SpikeTaskQuest.Spike_Fame_Points,
	startStorageValue = 0,
	missions = {
		[1] = {
			name = "Fame",
			storageId = Storage.Quest.U10_20.SpikeTaskQuest.Spike_Fame_Points,
			missionId = 1021,
			startValue = 0,
			endValue = 1,
			ignoreendvalue = true,
			description = function(player)
				return string.format("You have %d fame points from Spike tasks. Gnommander trades 100 fame points for the Cave Explorer outfit and for each of its addons.", player:getFamePoints())
			end,
		},
	},
}

return quest