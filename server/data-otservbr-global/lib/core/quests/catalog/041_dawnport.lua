-- LunarisOT (P0-A2 Dawnport start, 2026-10-05; truth sheet deploy/quests/truth/dawnport-quest.md): no source has
-- CipSoft's Quest Log texts for Dawnport, so these are OTServBR's, with their slips fixed ("thanks for you the help",
-- "Minotaurs Bruisers"). The kill tasks follow the task (1 hunting, 2 rewarded): before, they followed the kill count
-- and showed "(completed)" at 20 kills, before Mr Morris had paid.
local DP = Storage.Quest.U10_55.Dawnport

local function killTask(state, count, creatures)
	return function(player)
		if player:getStorageValue(state) >= 2 then
			return "Mr Morris thanks you for the help."
		end
		return string.format("You already hunted %d/20 %s.", math.max(player:getStorageValue(count), 0), creatures)
	end
end

local quest = {
	name = "Dawnport",
	startStorageId = DP.Questline,
	startStorageValue = 1,
	missions = {
		[1] = {
			name = "In the Adventures Outpost",
			storageId = DP.GoMain,
			missionId = 10389,
			startValue = 1,
			endValue = 2,
			description = "You have reached the Outpost, where young heroes are trained in combat and hunting. \z
			When you have reached level 8 at least, you can leave for the Mainland. Talk to Inigo if you have questions.",
		},
		[2] = {
			name = "The Lost Amulet",
			storageId = DP.TheLostAmulet,
			missionId = 10390,
			startValue = 1,
			endValue = 3,
			states = {
				[1] = "Mr Morris tasked you to find an ancient amulet that was lost somewhere on Dawnport - probably next to a corpse somewhere.",
				[2] = "Come back to Mr Morris.",
				[3] = "Mr Morris thanks you for the help.",
			},
		},
		[3] = {
			name = "The Stolen Log Book",
			storageId = DP.TheStolenLogBook,
			missionId = 10391,
			startValue = 1,
			endValue = 2,
			states = {
				[1] = "Mr Morris urged you to find a log book that was stolen by trolls.",
				[2] = "Mr Morris thanks you for the help.",
			},
		},
		[4] = {
			name = "The Rare Herb",
			storageId = DP.TheRareHerb,
			missionId = 10392,
			startValue = 1,
			endValue = 3,
			states = {
				[1] = "Mr Morris needs the rare Dawnfire herb harvested and brought to him. It grows on gray sand only, he said.",
				[2] = "Come back to Mr Morris.",
				[3] = "Mr Morris thanks you for the help.",
			},
		},
		[5] = {
			name = "The Dorm Key",
			storageId = DP.TheDormKey,
			missionId = 10393,
			startValue = 1,
			endValue = 5,
			states = {
				[1] = "The key to the adventurer's dormitory has disappeared. Maybe you can find it. Ask around to find out who was the last to have seen it.",
				[2] = "Use the fishing rod in the nearby lake to fish Old Nasty.",
				[3] = "Come back to Woblin with Old Nasty.",
				[4] = "Come back to Mr Morris with Key 0010.",
				[5] = "Mr Morris thanks you for the help.",
			},
		},
		[6] = {
			name = "Task: A Toll on Trolls",
			storageId = DP.MorriskTroll,
			missionId = 10394,
			startValue = 1,
			endValue = 2,
			description = killTask(DP.MorriskTroll, DP.MorrisTrollCount, "Mountain Trolls"),
		},
		[7] = {
			name = "Task: The Goblin Slayer",
			storageId = DP.MorrisGoblin,
			missionId = 10395,
			startValue = 1,
			endValue = 2,
			description = killTask(DP.MorrisGoblin, DP.MorrisGoblinCount, "Muglex Clan Footmen"),
		},
		[8] = {
			name = "Task: Plus Minos a Few",
			storageId = DP.MorrisMinos,
			missionId = 10396,
			startValue = 1,
			endValue = 2,
			description = killTask(DP.MorrisMinos, DP.MorrisMinosCount, "Minotaur Bruisers"),
		},
	},
}

return quest
