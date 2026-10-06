-- The Way of the Monk's words and numbers against their sources (P0-B, quest lane 2, 2026-10-05). No bot.
-- Every CipSoft line the quest's code says (data-otservbr-global/lib/quests/the_way_of_the_monk.lua, Ambassador Manop's
-- file) must stand word for word in the transcripts saved in deploy/n3/src/blue_valley/ (SOURCES.txt there); the lines no
-- source has are marked "ours" in the code and listed here. The ten shrines' levels, experience, items, spells and
-- basic-attack bonus are TibiaWiki's table (the 15.11 revision of the spoiler, 2025-09-23): 847,800 experience in all,
-- the bonus at five shrines. The Quest Log entry, the achievement's points and the objects' names too.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 0 -Seconds 20 wotm_lines (lane 2: -Server 2)
local T = TheWayOfTheMonk
local SRC = os.getenv("TIBIAOT_TEST_DIR") .. "/../n3/src/blue_valley/"

local function read(name)
	local f = io.open(SRC .. name, "rb")
	if not f then
		return nil
	end
	local text = f:read("*a")
	f:close()
	return (text:gsub("\r\n", "\n"))
end

return function(t)
	local ok, err = pcall(function()
		local br, quest, tibiopedia = read("br_transcripts.txt"), read("quest_lines.txt"), read("tibiopedia_lines.txt")
		if not t.check(br and quest and tibiopedia, "the source files are readable (" .. SRC .. ")") then
			return
		end
		local function said(source, speaker, line, what)
			t.check(source:find("\n" .. speaker .. ": " .. line .. "\n", 1, true) ~= nil, what .. ': "' .. line:sub(1, 70) .. '..." is in the source word for word')
		end
		-- Enpa-Deia Pema
		said(quest, "Enpa-Deia Pema", string.format(T.TEXT.initiate, "second", "guidance"), "Pema, the second step")
		said(quest, "Enpa-Deia Pema", string.format(T.TEXT.nextStep, T.SHRINES[2].word, T.SHRINES[2].hint), "Pema, the way to Tranquility")
		said(tibiopedia, "Enpa-Deia Pema", string.format(T.TEXT.initiate, "first", T.DAWNPORT_WORD), "Pema, the first step (Dawnport)")
		said(tibiopedia, "Enpa-Deia Pema", string.format(T.TEXT.nextStep, T.SHRINES[1].word, T.SHRINES[1].hint), "Pema, the way to Guidance")
		said(quest, "Enpa-Deia Pema", T.TEXT.everyone, "Pema, a pilgrim who did not come from Dawnport")
		said(quest, "Enpa-Deia Pema", T.TEXT.monkDone, "Pema, a monk's report")
		said(quest, "Enpa-Deia Pema", T.TEXT.honoured, "Pema, everyone else's report")
		said(br, "Enpa-Deia Pema", T.TEXT.notHurt, "Pema, healing when not hurt")
		said(br, "Enpa-Deia Pema", T.TEXT.equipment, "Pema, equipment")
		-- Ambassador Manop
		said(quest, "Ambassador Manop", T.TEXT.manopSeeker, "Manop greets a seeker")
		said(br, "Ambassador Manop", T.TEXT.manopLevel, "Manop below level 8")
		-- what is ours (no source): marked in the code
		local ours = {}
		for index, shrine in ipairs(T.SHRINES) do
			if shrine.ours then
				ours[#ours + 1] = shrine.word
			end
			t.check((index <= 2) == (not shrine.ours), shrine.name .. ": its way is " .. (shrine.ours and "ours" or "CipSoft's"))
		end
		t.log("ours (to confirm): Pema's way to " .. table.concat(ours, ", ") .. "; her line when she heals; the Quest Log texts")

		-- the ten shrines as TibiaWiki's table
		local want = {
			{ "Guidance", 6, 300, 50267 }, { "Tranquility", 20, 2500, 50271 }, { "Respect", 30, 5000, "Mystic Repulse" }, { "Legacy", 40, 10000, 50269 },
			{ "Empathy", 50, 15000, 50273 }, { "Harmony", 70, 30000, 50274 }, { "Power", 100, 60000, 50272 }, { "Knowledge", 110, 75000, "Forceful Uppercut" },
			{ "Serenity", 150, 150000, 50268 }, { "Eternity", 275, 500000, "Focus Harmony" },
		}
		local total, attack, wrong = 0, {}, {}
		for index, w in ipairs(want) do
			local s = T.SHRINES[index]
			total = total + (s and s.exp or 0)
			if s and s.attack then
				attack[#attack + 1] = s.name
			end
			if not s or s.name ~= w[1] or s.level ~= w[2] or s.exp ~= w[3] or (type(w[4]) == "number" and s.item ~= w[4]) or (type(w[4]) == "string" and s.spell ~= w[4]) then
				wrong[#wrong + 1] = w[1]
			end
		end
		t.check(#T.SHRINES == 10 and #wrong == 0, "the ten shrines: names, levels, experience, a monk's item or spell" .. (#wrong > 0 and (": wrong " .. table.concat(wrong, ", ")) or ""))
		t.check(total == 847800, "847,800 experience in all (" .. total .. ")")
		t.check(table.concat(attack, ",") == "Respect,Legacy,Empathy,Harmony,Power", "the basic-attack bonus at " .. table.concat(attack, ", "))
		local positions = { "32454,32292,7", "32323,32380,6", "32410,31272,3", "32610,31634,7", "32532,31569,13", "32966,32649,8", "32890,32352,15", "33369,31155,8", "32778,31525,9", "33842,31622,3" }
		local placed = 0
		for index, shrine in ipairs(T.SHRINES) do
			local p = shrine.pos
			if string.format("%d,%d,%d", p.x, p.y, p.z) == positions[index] then
				placed = placed + 1
			end
		end
		t.check(placed == 10, "the shrines' places are the map's (" .. placed .. "/10)")
		t.check(TheWayOfTheMonkShrines == T.SHRINES, "the older name TheWayOfTheMonkShrines is the same list")

		-- the Quest Log entry
		local entry = dofile(DATA_DIRECTORY .. "/lib/core/quests/catalog/051_the_way_of_the_monk.lua")
		local mission = entry and entry.missions and entry.missions[1]
		t.check(entry and entry.name == "The Way of the Monk" and mission and mission.name == "The Three-Fold Path" and mission.startValue == 1 and mission.endValue == 4, "the Quest Log: The Way of the Monk, The Three-Fold Path, values 1-4")
		local states = 0
		for value = 1, 4 do
			states = states + (type(mission.states[value]) == "function" and 1 or 0)
		end
		t.check(states == 4, "a text for every value (" .. states .. "/4)")
		local questId = Game.getQuestIdByName("The Way of the Monk")
		t.check(questId ~= nil, "the quest is in the game's Quest Log list (id " .. tostring(questId) .. ")")

		-- the achievement, the config the engine reads
		local achievement = ACHIEVEMENTS and ACHIEVEMENTS[559]
		t.check(achievement and achievement.name == T.ACHIEVEMENT and achievement.points == 2 and achievement.grade == 1, "achievement 559 Hope of the Merudri: grade 1, 2 points (TibiaWiki EN and BR)")
		t.check(configManager.getNumber(configKeys.MONK_QUEST_TOTAL_SHRINES) == T.TOTAL, "the engine's monkQuestTotalShrines is " .. T.TOTAL .. " (the report sets ShrinesCount " .. T.TOTAL .. ")")
	end)
	if not ok then
		t.check(false, "Lua error: " .. tostring(err))
	end
	t.done()
end
