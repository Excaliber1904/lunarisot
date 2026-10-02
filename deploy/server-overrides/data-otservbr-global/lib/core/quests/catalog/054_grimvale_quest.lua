-- LunarisOT (2026-10-02): the Grimvale Quest in the Quest Log, its An Ancient Feud missions (data-otservbr-global/lib/
-- quests/ancient_feud.lua). "Rhargu's Demand" is a mission of its own (TibiaWiki BR). CipSoft's log text is not known:
-- our own plain words (AncientFeud.questLog / demandLog). The other Grimvale missions come with their quests.
local quest = {
	name = "Grimvale Quest",
	startStorageId = Storage.Quest.U10_80.GrimvaleQuest.AncientFeud.Questline,
	startStorageValue = 1,
	missions = {
		[1] = {
			name = "An Ancient Feud",
			storageId = Storage.Quest.U10_80.GrimvaleQuest.AncientFeud.Questline,
			missionId = 54001,
			startValue = 1,
			endValue = 13,
			description = function(player)
				return AncientFeud.questLog(player)
			end,
		},
		[2] = {
			name = "Rhargu's Demand",
			storageId = Storage.Quest.U10_80.GrimvaleQuest.AncientFeud.RhargusDemand,
			missionId = 54002,
			startValue = 1,
			endValue = 2,
			description = function(player)
				return AncientFeud.demandLog(player)
			end,
		},
	},
}

return quest
