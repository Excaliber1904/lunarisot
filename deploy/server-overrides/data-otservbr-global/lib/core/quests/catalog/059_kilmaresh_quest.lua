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
			name = "Fafnar's Wrath",
			storageId = Storage.Quest.U12_20.KilmareshQuest.First.Title,
			missionId = 59001,
			startValue = 1,
			endValue = 2,
			-- the step's text (lib/quests/kilmaresh_fafnar.lua): the mission runs over several keys
			description = function(player)
				return Kilmaresh.Fafnar.questLog(player)
			end,
		},
		[2] = {
			name = "Gifts for Moe",
			storageId = Storage.Quest.U12_20.KilmareshQuest.Fourth.Moe,
			missionId = 59002,
			startValue = 2,
			endValue = 4,
			states = {
				[2] = "Moe will steal the Ring of Secret Thoughts back from the Ambassador if you bring him ten sphinx feathers.",
				[3] = "Moe has the feathers and waits for a good moment to steal the ring. Come back to him in an hour.",
				[4] = "Moe stole the Ring of Secret Thoughts back from the Ambassador for you.",
			},
		},
		[3] = {
			name = "Midnight Rituals",
			storageId = Storage.Quest.U12_20.KilmareshQuest.Rituals.Mission,
			missionId = 59003,
			startValue = 1,
			endValue = 3,
			-- the step's text (lib/quests/kilmaresh_rituals.lua): the members helped, the omens seen
			description = function(player)
				return Kilmaresh.Rituals.questLog(player)
			end,
		},
		[4] = {
			name = "The Boards that Mean the World",
			storageId = Storage.Quest.U12_20.KilmareshQuest.Boards.Mission,
			missionId = 59004,
			startValue = 1,
			endValue = 3,
			-- the step's text (lib/quests/kilmaresh_boards.lua): the demons killed, the favours done
			description = function(player)
				return Kilmaresh.Boards.questLog(player)
			end,
		},
		[5] = {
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
		[6] = {
			name = "A Shark in Need",
			storageId = Storage.Quest.U12_20.KilmareshQuest.Shark.Mission,
			missionId = 59006,
			startValue = 1,
			endValue = 2,
			-- the step's text (lib/quests/kilmaresh_shark.lua)
			description = function(player)
				return Kilmaresh.Shark.questLog(player)
			end,
		},
		[7] = {
			name = "Aspiring Oracle",
			storageId = Storage.Quest.U12_20.KilmareshQuest.Oracle.Mission,
			missionId = 59007,
			startValue = 1,
			endValue = 7,
			-- the step's text (lib/quests/kilmaresh_oracle.lua): the sacrifices counted
			description = function(player)
				return Kilmaresh.Oracle.questLog(player)
			end,
		},
		[8] = {
			name = "Wanted",
			storageId = Storage.Quest.U12_20.KilmareshQuest.Wanted.Mission,
			missionId = 59008,
			startValue = 1,
			endValue = 5,
			-- the step's text (lib/quests/kilmaresh_wanted.lua): the outlaws counted
			description = function(player)
				return Kilmaresh.Wanted.questLog(player)
			end,
		},
	},
}

return quest
