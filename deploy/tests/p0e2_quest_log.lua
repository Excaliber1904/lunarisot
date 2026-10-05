-- P0-E known-bug sweep, part 2: the Quest Log lint (deploy/quest-chats/batches/P0-E.md; tracker finding (3), Q1-024).
-- No bot and no database change: a stand-in player answers getStorageValue with the value under test, and the
-- server's own Quest Log code (data/libs/functions/quests.lua: missionIsStarted, getMissionDescription) builds the text
-- the client would get. Checks, for every value a script sets that showed "nil", an empty line, "ASD" or
-- "INTERNAL MESSAGE": the mission shows and its text is real; the missions whose start moved no longer show at the
-- value that had no text; no XML entity (&quot; &amp;) is left anywhere in the catalog.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Seconds 15 p0e2_quest_log
local function standIn(key, value)
	return setmetatable({}, {
		__index = {
			getStorageValue = function(_, k)
				if k == key then
					return value
				end
				return 0
			end,
			getId = function()
				return 0
			end,
		},
	})
end

local function findMission(questName, missionName)
	local questId = Game.getQuestIdByName(questName)
	local quest = questId and Game.getQuest(questId)
	if not quest then
		return nil
	end
	for index, mission in ipairs(quest.missions or {}) do
		if mission.name == missionName then
			return questId, index, mission
		end
	end
	return questId, nil, nil
end

local BAD = { "^%s*$", "ASD", "INTERNAL MESSAGE", "&quot;", "&amp;", "^nil$" }

local function badText(text)
	if type(text) ~= "string" then
		return "not a string (" .. type(text) .. ")"
	end
	for _, pattern in ipairs(BAD) do
		if text:find(pattern) then
			return "matches " .. pattern
		end
	end
	return nil
end

-- quest, mission, value, expected start of the text (nil = any real text)
local SHOWS = {
	{ "Factions", "The Marid and the Efreet - Djinn Greeting", 1, 'Melchior told you the word "Djanni\'hah"' },
	{ "Factions", "The Marid and the Efreet - Marid Faction", 1, "You have joined the Marid." },
	{ "Factions", "The Efreet and the Efreet - Efreet Faction", 1, "You have joined the Efreet." },
	{ "Outfit and Addon Quests", "Shaman Addon: Staff", 2, "You have received the second shaman addon, the shamanic staff." },
	{ "Outfit and Addon Quests", "Shaman Addon: Mask", 2, "You have received the first shaman addon, the shamanic mask." },
	{ "Outfit and Addon Quests", "Assassin Addon: The Red Death", 1, nil },
	{ "Outfit and Addon Quests", "Beggar Outfit: The Newest Fashion", 5, nil },
	{ "Outfit and Addon Quests", "Mage & Summoner Outfit Quest (Wand)", 1, nil },
	{ "The Beginning", "Collecting Wood", 2, "You know that the branches Zirella needs" },
	{ "The Beginning", "Collecting Wood", 3, "You know that you have to 'Use' a dead tree" },
	{ "The Beginning", "Collecting Wood", 4, nil },
	{ "The Djinn War - Efreet Faction", "Efreet Mission 2: The Tear of Daraman", 1, 'Sneak into Ashta\'daramai and steal a "Tear of Daraman".' },
	{ "The Shattered Isles", "Reputation in Sabrehaven: Suspicious", 4, "Ariella asked you to bring a sample of whisper beer" },
	{ "The Shattered Isles", "Reputation in Sabrehaven: Suspicious", 5, "Take the sample of whisper beer to Ariella." },
	{ "The Shattered Isles", "Reputation in Sabrehaven: Suspicious", 7, "Morgan asked you to deliver a letter" },
	{ "The Shattered Isles", "Reputation in Sabrehaven: Suspicious", 8, "You delivered the letter safely to old Eremo." },
	{ "The Shattered Isles", "Reputation in Sabrehaven: Suspicious", 10, "Duncan requested an atlas" },
	{ "The Shattered Isles", "Reputation in Sabrehaven: Suspicious", 12, "Chondur asked at least five pirate voodoo dolls" },
	{ "The Shattered Isles", "Reputation in Sabrehaven: Suspicious", 13, "You have finished five missions." },
	{ "The Shattered Isles", "Reputation in Sabrehaven: Friendly", 15, "You have finished six missions." },
	{ "The Shattered Isles", "Reputation in Sabrehaven: Friendly", 16, "You have finished seven missions." },
	{ "The Shattered Isles", "Reputation in Sabrehaven: Loyal", 21, "You have finished all missions." },
	{ "The Explorer Society", "The Ectoplasm", 47, "You have completed The Ectoplasm." },
	{ "The Explorer Society", "The Spectral Dress", 50, "You have completed The Spectral Dress." },
	{ "The Explorer Society", "The Spectral Stone", 55, "You have completed The Spectral Stone." },
	{ "The Explorer Society", "The Island of Dragons", 59, "You have completed The Island of Dragons." },
	{ "The White Raven Monastery", "Access to the Isle of Kings", 1, "You are a friend of Dalbrect." },
	{ "Tibia Tales", "The hunt for the Sea Serpent", 1, "Captain Haba took you out to sea" },
	{ "Tibia Tales", "To Appease the Mighty", 1, "Kazzan sent you" },
	{ "Tibia Tales", "To Outfox a Fox", 1, "Budrik asked you" },
	{ "Tibia Tales", "To Outfox a Fox", 2, "You successfully helped Budrik in stealing back his old mining helmet." },
	{ "Forgotten Knowledge", "Circle of the Black Sphinx", 1, "You defeated the rogue Lady Tenebris." },
	{ "Forgotten Knowledge", "Circle of the Black Sphinx", 1700000000, "You defeated the rogue Lady Tenebris." },
	{ "Cults of Tibia", "Patron of Arts", 13, "The lever on the patrons' floor has moved three stones." },
	{ "Cults of Tibia", "Misguided", 1, "Gerimor told you that people go missing" },
	{ "Cults of Tibia", "The Orc Idol", 1, "Gerimor told you that several Edron orcs" },
	{ "Cults of Tibia", "The Orc Idol", 2, "You faced the being the orcs worshipped" },
	{ "Cults of Tibia", "The Secret of the Sandy Cave", 1, "Gerimor told you about a cult" },
	{ "Cults of Tibia", "The Secret of the Sandy Cave", 2, "Angelo's workers have not returned" },
	{ "Cults of Tibia", "Zathroth Remmants", 2, "You defeated the Essence of Malice" },
	{ "Spirithunters Quest", "Method", 2, "You have used these item in the tombstones." },
	{ "Spirithunters Quest", "First Mission", 3, "Talk to Sinclair and take the ghost residue." },
	{ "Spirithunters Quest", "Second Mission", 5, "You need to get more samples of ghosts." },
	{ "Blood Brothers", "Mission 01: Gaining Trust", 2, "Julius wants another proof" },
	{ "Blood Brothers", "Mission 01: Gaining Trust", 3, "Bake a garlic bread" },
	{ "Blood Brothers", "Mission 03: His True Face", 2, "Armenius showed his true face" },
	{ "Grave Danger", "* Grave Danger - The Lich Knights", 2, "The Shiron'Fal cultists want to raise King Zelos" },
}

-- values that had no text and must not show the mission any more (the next mission or none shows instead)
local HIDDEN = {
	{ "Spirithunters Quest", "First Mission", 2 },
	{ "Spirithunters Quest", "Second Mission", 4 },
	{ "Tibia Tales", "To Appease the Mighty", 0 },
	{ "Forgotten Knowledge", "Circle of the Black Sphinx", 0 },
	{ "The Shattered Isles", "Reputation in Sabrehaven: Friendly", 13 },
}

return function(t)
	for _, case in ipairs(SHOWS) do
		local questName, missionName, value, expected = case[1], case[2], case[3], case[4]
		local questId, index, mission = findMission(questName, missionName)
		local label = string.format("%s / %s at %d", questName, missionName, value)
		if t.check(mission ~= nil, label .. ": the mission exists") then
			local p = standIn(mission.storageId, value)
			local started = Player.missionIsStarted(p, questId, index)
			local ok, text = pcall(Player.getMissionDescription, p, questId, index)
			local bad
			if ok then
				bad = badText(text)
			else
				bad = tostring(text)
			end
			local match = expected == nil or (ok and type(text) == "string" and text:sub(1, #expected) == expected)
			t.check(started and ok and not bad and match, string.format("%s: shows \"%s\"%s", label, ok and tostring(text):sub(1, 70) or "error", (not started and " (NOT SHOWN)" or "") .. (bad and (" (" .. bad .. ")") or "") .. (match and "" or " (expected: " .. tostring(expected) .. ")")))
		end
	end
	for _, case in ipairs(HIDDEN) do
		local questName, missionName, value = case[1], case[2], case[3]
		local questId, index, mission = findMission(questName, missionName)
		if t.check(mission ~= nil, string.format("%s / %s exists", questName, missionName)) then
			t.check(not Player.missionIsStarted(standIn(mission.storageId, value), questId, index), string.format("%s / %s does not show at %d (it had no text there)", questName, missionName, value))
		end
	end

	-- no mission in the whole catalog keeps an XML entity or a placeholder in its name or plain texts
	local found = {}
	for questId, quest in pairs(Quests) do
		for _, mission in ipairs(quest.missions or {}) do
			local texts = { mission.name }
			if type(mission.description) == "string" then
				texts[#texts + 1] = mission.description
			end
			for _, state in pairs(mission.states or {}) do
				if type(state) == "string" then
					texts[#texts + 1] = state
				end
			end
			for _, text in ipairs(texts) do
				if text:find("&quot;") or text:find("&amp;") or text:find("ASD") or text:find("INTERNAL MESSAGE") then
					found[#found + 1] = quest.name .. " / " .. tostring(mission.name)
				end
			end
		end
	end
	t.check(#found == 0, string.format("no XML entity or placeholder left in the catalog (%d%s)", #found, #found > 0 and (": " .. table.concat(found, "; ", 1, math.min(#found, 5))) or ""))
	t.done()
end
