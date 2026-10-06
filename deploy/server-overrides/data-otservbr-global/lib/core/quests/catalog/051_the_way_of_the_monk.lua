-- LunarisOT (P0-B, 2026-10-05): The Way of the Monk in the Quest Log (data-otservbr-global/lib/quests/the_way_of_the_monk.lua).
-- One mission as in real Tibia, its counter "x/11" (TibiaWiki BR: the Dawnport shrines count as one); the texts are ours
-- (no source records CipSoft's), the report to Enpa-Deia Pema a step of its own (D-WM3).
local quest = {
	name = "The Way of the Monk",
	startStorageId = Storage.Quest.U14_15.TheWayOfTheMonk.QuestLine,
	startStorageValue = 1,
	missions = {
		[1] = {
			name = "The Three-Fold Path",
			storageId = Storage.Quest.U14_15.TheWayOfTheMonk.Missions.TreeFoldPath,
			missionId = 10502,
			startValue = 1,
			endValue = 4,
			states = {
				[1] = function(player)
					return TheWayOfTheMonk.logText(player, 1)
				end,
				[2] = function(player)
					return TheWayOfTheMonk.logText(player, 2)
				end,
				[3] = function(player)
					return TheWayOfTheMonk.logText(player, 3)
				end,
				[4] = function(player)
					return TheWayOfTheMonk.logText(player, 4)
				end,
			},
		},
	},
}

return quest
