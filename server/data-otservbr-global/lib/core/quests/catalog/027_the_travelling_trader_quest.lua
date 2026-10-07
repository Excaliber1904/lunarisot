-- LunarisOT (P0-C2, quest lane 2, 2026-10-07): the texts are ours (no source has CipSoft's; truth sheet
-- deploy/quests/truth/the-travelling-trader.md): what to do next, where and on which day, as Rashid's week runs. The
-- missions, storages and ids are OTServBR's. (Real Tibia lists this quest under Friends and Traders: LAUNCH-PLAN
-- finding (72).)
local quest = {
	name = "The Travelling Trader Quest",
	startStorageId = Storage.Quest.U8_1.TheTravellingTrader.Mission01,
	startStorageValue = 1,
	missions = {
		[1] = {
			name = "Mission 1: Trophy",
			storageId = Storage.Quest.U8_1.TheTravellingTrader.Mission01,
			missionId = 10288,
			startValue = 1,
			endValue = 2,
			states = {
				[1] = "Rashid wants to see what you can do before he trades with you. Bring him a deer trophy for his customer while he is in Svargrond, on a Monday.",
				[2] = "You brought Rashid the deer trophy. Ask him for his next mission on a Tuesday, in Liberty Bay.",
			},
		},
		[2] = {
			name = "Mission 2: Delivery",
			storageId = Storage.Quest.U8_1.TheTravellingTrader.Mission02,
			missionId = 10289,
			startValue = 1,
			endValue = 5,
			states = {
				[1] = "Rashid ordered a heavy package from Edron. Ask Willard, the weapon dealer there, about the 'package for Rashid'.",
				[2] = "Willard forgot to pick up the package. Ask Snake Eye in the Outlaw Camp about the 'package for Rashid'.",
				[3] = "Snake Eye lets you take the package from the box behind the sealed door next to his tavern.",
				[4] = "Bring the heavy package to Rashid while he is in Liberty Bay, on a Tuesday.",
				[5] = "You delivered the package. Ask Rashid for his next mission on a Wednesday, in Port Hope.",
			},
		},
		[3] = {
			name = "Mission 3: Cheese",
			storageId = Storage.Quest.U8_1.TheTravellingTrader.Mission03,
			missionId = 10290,
			startValue = 1,
			endValue = 3,
			states = {
				[1] = "Buy scarab cheese from Miraia in Darashia and bring it to Rashid in Port Hope, on a Wednesday. It rots within half an hour, and ships will not carry its smell.",
				[2] = "Bring the scarab cheese to Rashid in Port Hope before it rots. Ships will not carry its smell: go on foot.",
				[3] = "You delivered the cheese. Ask Rashid for his next mission on a Thursday, in Ankrahmun.",
			},
		},
		[4] = {
			name = "Mission 4: Vase",
			storageId = Storage.Quest.U8_1.TheTravellingTrader.Mission04,
			missionId = 10291,
			startValue = 1,
			endValue = 3,
			states = {
				[1] = "Buy the fine vase Rashid ordered from Briasol in Ab'Dendriel. Make room in your backpack first: once you have it, do not touch it.",
				[2] = "Bring the fine vase to Rashid while he is in Ankrahmun, on a Thursday. Do not move it, or it breaks.",
				[3] = "You delivered the vase. Ask Rashid for his next mission on a Friday, in Darashia.",
			},
		},
		[5] = {
			name = "Mission 5: Make a deal",
			storageId = Storage.Quest.U8_1.TheTravellingTrader.Mission05,
			missionId = 10292,
			startValue = 1,
			endValue = 3,
			states = {
				[1] = "Get Uzgod, the smith in Kazordoon, to sell you a crimson sword of good quality for no more than 400 gold.",
				[2] = "Bring the crimson sword to Rashid while he is in Darashia, on a Friday.",
				[3] = "You brought Rashid the sword. Ask him for his next mission on a Saturday, in Edron.",
			},
		},
		[6] = {
			name = "Mission 6: Goldfish",
			storageId = Storage.Quest.U8_1.TheTravellingTrader.Mission06,
			missionId = 10293,
			startValue = 1,
			endValue = 2,
			states = {
				[1] = "Rashid would love a small pet. Bring him a goldfish in a bowl while he is in Edron, on a Saturday.",
				[2] = "Rashid has his goldfish. See him on a Sunday, in Carlin.",
			},
		},
		[7] = {
			name = "Mission 7: Declare",
			storageId = Storage.Quest.U8_1.TheTravellingTrader.Mission07,
			missionId = 10294,
			startValue = 1,
			endValue = 1,
			states = {
				[1] = "Rashid declared you one of his recognised traders. You can trade with him wherever you find him.",
			},
		},
	},
}

return quest
