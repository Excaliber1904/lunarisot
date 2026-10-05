-- LunarisOT (2026-10-02): the Grimvale Quest in the Quest Log, its An Ancient Feud missions (data-otservbr-global/lib/
-- quests/ancient_feud.lua). "Rhargu's Demand" is a mission of its own (TibiaWiki BR). CipSoft's log text is not known:
-- our own plain words (AncientFeud.questLog / demandLog). The other Grimvale missions come with their quests.
local quest = {
	name = "Grimvale Quest",
	startStorageId = Storage.Quest.U10_80.GrimvaleQuest.Started, -- either mission (The Curse Spreads, D-CS4)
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
		-- LunarisOT (2026-10-04): The Curse Spreads (lib/quests/curse_spreads.lua, our words: D-CS17)
		[3] = {
			name = "The Curse Spreads",
			storageId = Storage.Quest.U10_80.GrimvaleQuest.CurseSpreads.Questline,
			missionId = 54003,
			startValue = 1,
			endValue = 12,
			description = function(player)
				return CurseSpreads.questLog(player)
			end,
		},
	},
}

return quest
