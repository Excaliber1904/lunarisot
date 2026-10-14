-- LunarisOT (P0-G2, quest lane 1, 2026-10-14): the Roshamuul Quest's Lower Roshamuul in the Quest Log, real Tibia's entry
-- "Roshamuul (Lower Roshamuul)" (TibiaWiki "Quest Log", rev 1114335; it never reads "completed"). The mission names are
-- TibiaWiki's spoiler headings ("The Walls of Roshamuul" with the Never Surrender count, TibiaWiki "Never Surrender";
-- "The First Mate" with the bottles found, TibiaWiki BR), the texts ours (lib/quests/roshamuul.lua, RS.lowerLog;
-- lib/quests/roshamuul_firstmate.lua). Mission ids 59201-59203, module 061. The entry appears with the first deed Sandomo
-- counts or the first message in a bottle (RS.startLower).
local K = Storage.Quest.U10_30.RoshamuulQuest

local quest = {
	name = "Roshamuul (Lower Roshamuul)",
	startStorageId = K.LowerQuestline,
	startStorageValue = 1,
	missions = {
		[1] = {
			name = "The Giant Traverse",
			storageId = K.LowerQuestline,
			missionId = 59201,
			startValue = 1,
			endValue = 2,
			description = function(player)
				return Roshamuul.lowerLog(player, "repairs")
			end,
		},
		[2] = {
			name = "The Walls of Roshamuul",
			storageId = K.LowerQuestline,
			missionId = 59202,
			startValue = 1,
			endValue = 2,
			description = function(player)
				return Roshamuul.lowerLog(player, "walls")
			end,
		},
		[3] = {
			name = "The First Mate",
			storageId = K.FirstMate,
			missionId = 59203,
			startValue = 1,
			endValue = 3,
			description = function(player)
				return Roshamuul.FirstMate.questLog(player)
			end,
		},
	},
}

return quest
