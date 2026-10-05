-- run.ps1 -Bots 1 -Seconds 40 p0e2_zoltan
-- P0-E2 (2026-10-05), Part B finding (30): Zoltan's award for Myra's tasks ("Female Mage and Male Summoner Addon:
-- Headgear"). Bot Tester 1 with all of Myra's items brought (AddonHatCloak and MissionHatCloak 10) and no tiara asks
-- him about Myra: he gives the tiara, the female mage's and the male summoner's second addon (138 and 133), and NOT the
-- hats of Ferumbras' hat (130, 141), which OTServBR gave with it; the mission ends at 11 ("You got the Headgear
-- Addon!") instead of 0, so it stays in the Quest Log. Puts back both storages and the four looks' addons as saved.
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local S = Storage.Quest.U7_8.MageAndSummonerOutfits
local LOOKS = { 130, 133, 138, 141 } -- mage male/summoner male/mage female/summoner female
local saved

local steps = {
	{ act = function(t, bot)
		bot:setStorageValue(S.AddonHatCloak, 10)
		bot:setStorageValue(S.MissionHatCloak, 10)
		for _, look in ipairs({ 133, 138 }) do
			bot:removeOutfitAddon(look, 2)
		end
	end, label = "Myra's items brought, no tiara" },
	{ npc = "Zoltan", say = "hi" },
	{ npc = "Zoltan", say = "myra", expect = "Bah, I know. I received some sort of 'nomination' from our outpost in Port Hope." },
	{ act = function(t, bot)
		t.check(bot:getStorageValue(S.AddonHatCloak) == 11 and bot:getStorageValue(S.MissionHatCloak) == 11, string.format("the award: AddonHatCloak %d, MissionHatCloak %d (11, 11)", bot:getStorageValue(S.AddonHatCloak), bot:getStorageValue(S.MissionHatCloak)))
		-- hasOutfit sees the bot's own sex's looks only: check the saved list (the engine keeps lookType * 65536 + addons)
		bot:save()
		local stored = {}
		local resultId = db.storeQuery(string.format("SELECT `value` FROM `player_storage` WHERE `player_id` = %d AND `key` > 10001000 AND `key` <= 10001500", bot:getGuid()))
		if resultId then
			repeat
				local value = Result.getNumber(resultId, "value")
				stored[math.floor(value / 65536)] = value % 4
			until not Result.next(resultId)
			Result.free(resultId)
		end
		local function has(look)
			return stored[look] ~= nil and math.floor(stored[look] / 2) % 2 == 1
		end
		t.check(has(138) and has(133), "the tiara: female mage (138) and male summoner (133) addon 2")
		t.check(has(130) == saved.addons[130] and has(141) == saved.addons[141], "no hat: male mage (130) and female summoner (141) addon 2 as before")
		local questId = Game.getQuestIdByName("Outfit and Addon Quests")
		local quest = Game.getQuest(questId)
		local index
		for i, mission in ipairs(quest.missions) do
			if mission.name == "Female Mage and Male Summoner Addon: Headgear" then
				index = i
			end
		end
		t.check(index ~= nil and bot:missionIsStarted(questId, index) and bot:missionIsCompleted(questId, index) and quest.missions[index].states[11] == "You got the Headgear Addon!", "the mission stays in the Quest Log, completed: You got the Headgear Addon!")
	end, label = "the award" },
	{ npc = "Zoltan", say = "myra", expect = "Stop bothering me. I am a far too busy man to be constantly giving out awards." },
}

return function(t)
	QW.run(t, {
		npcs = { Zoltan = Position(33266, 31847, 4) },
		steps = steps,
		setup = function(t, bot)
			saved = { storages = { [S.AddonHatCloak] = bot:getStorageValue(S.AddonHatCloak), [S.MissionHatCloak] = bot:getStorageValue(S.MissionHatCloak) }, addons = {}, outfits = {} }
			-- as last saved (both sexes' looks)
			local resultId = db.storeQuery(string.format("SELECT `value` FROM `player_storage` WHERE `player_id` = %d AND `key` > 10001000 AND `key` <= 10001500", bot:getGuid()))
			if resultId then
				repeat
					local value = Result.getNumber(resultId, "value")
					saved.outfits[math.floor(value / 65536)] = value % 4
				until not Result.next(resultId)
				Result.free(resultId)
			end
			for _, look in ipairs(LOOKS) do
				saved.addons[look] = saved.outfits[look] ~= nil and math.floor(saved.outfits[look] / 2) % 2 == 1
			end
		end,
		finish = function(t, bot)
			for key, value in pairs(saved.storages) do
				bot:setStorageValue(key, value)
			end
			local gone = {}
			for _, look in ipairs(LOOKS) do
				local addons = saved.outfits[look]
				if not addons then
					gone[#gone + 1] = look
				else
					for _, addon in ipairs({ 1, 2 }) do
						if math.floor(addons / addon) % 2 == 0 then
							bot:removeOutfitAddon(look, addon)
						else
							bot:addOutfitAddon(look, addon)
						end
					end
				end
			end
			if #gone > 0 then
				bot:removeOutfitsForever(gone)
			end
		end,
	})
end
