-- LunarisOT (P0-F, 2026-10-08): the Kilmaresh Quest in the Quest Log (data-otservbr-global/lib/quests/kilmaresh.lua;
-- truth sheet deploy/quests/truth/kilmaresh-quest.md). Real Tibia lists the quest in the Quest Log (TibiaWiki "log =
-- yes"); the mission names are the spoiler's (its mission headings), CipSoft's texts are recorded nowhere: the texts here
-- are ours, short and in the present tense (owner to confirm). Mission ids 59001-59008, module 059 (plan 6.3), in the
-- spoiler's order; the missions are added with their fixes. (Full storage paths: the quest audit follows them.)
local quest = {
	name = "Kilmaresh",
	startStorageId = Storage.Quest.U12_20.KilmareshQuest.Questline,
	startStorageValue = 1,
	missions = {
		[1] = {
			name = "The Revenge of the Ogres",
			storageId = Storage.Quest.U12_20.KilmareshQuest.Ogres.Mission,
			missionId = 59005,
			startValue = 1,
			endValue = 3,
			states = {
				[1] = "Saideh, behind the waterfall in the Kilmaresh Mountains, asked you to visit the grave of the hero Dayyan in the crypt below. Ogres have taken the crypt.",
				[2] = "Dayyan's grave is empty. Tell Saideh what you found.",
				[3] = "You told Saideh that Dayyan's grave had been violated. She gave you the Golden Bijou, one of the four parts of the Regalia of Suon.",
			},
		},
	},
}

return quest
