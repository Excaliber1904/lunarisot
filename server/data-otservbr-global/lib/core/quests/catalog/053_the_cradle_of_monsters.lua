-- LunarisOT (2026-10-01): The Cradle of Monsters in the Quest Log, mission 1 (Vasko, npc/vasko.lua). CipSoft's log
-- text is not known: our own plain words. The later missions come with the rest of the quest.
local quest = {
	name = "The Cradle of Monsters",
	startStorageId = Storage.Quest.U13_10.CradleOfMonsters.QuestLine,
	startStorageValue = 1,
	missions = {
		[1] = {
			name = "Access to the Laboratory",
			storageId = Storage.Quest.U13_10.CradleOfMonsters.QuestLine,
			missionId = 53001,
			startValue = 1,
			endValue = 2,
			states = {
				[1] = "Vasko guards a door for the doctor below Ingol. He will open it if you bring him the meat of ten bugs and a mushroom pie.",
				[2] = "You brought Vasko his food, and he opened the door to the laboratory south of him.",
			},
		},
	},
}

return quest
