-- LunarisOT (2026-10): Child of Destiny, the Isle of Destiny route in the Quest Log (lib/quests/child_of_destiny.lua).
-- Real Tibia has the quest log but nobody recorded its text: our own words (D-IoD18). It completes at Kurt's passage.
local quest = {
	name = "Child of Destiny",
	startStorageId = Storage.Quest.U9_80.ChildOfDestiny.Questline,
	startStorageValue = 1,
	missions = {
		[1] = {
			name = "The Festival of Initiates",
			storageId = Storage.Quest.U9_80.ChildOfDestiny.Questline,
			missionId = 55001,
			startValue = 1,
			endValue = 2,
			description = function(player)
				return ChildOfDestiny.festivalLog(player)
			end,
		},
		[2] = {
			name = "Choose Your Vocation",
			storageId = Storage.Quest.U9_80.ChildOfDestiny.Questline,
			missionId = 55002,
			startValue = 2,
			endValue = 4,
			description = function(player)
				return ChildOfDestiny.vocationLog(player)
			end,
		},
	},
}

return quest
