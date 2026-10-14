-- Bigfoot's Burden: the recruitment, end to end (P0-H1, quest lane 1, 2026-10-14; truth sheet
-- deploy/quests/truth/bigfoots-burden.md; npc/xelvar.lua, gnomerik.lua, gnominus.lua, gnomespector.lua,
-- doctor_gnomedix.lua, gnomaticus.lua, gnomewart.lua, gnomelvis.lua, scripts/quests/bigfoot_burden/*).
-- The runner reads the run line below from the header's first 25 lines:
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 330 bb1_recruitment
-- (a word in quotes must not begin the next line: the runner would read it as a second test)
-- Bot Tester 1 (level 48) walks it with CipSoft's lines (BigfootsBurdenLines): Xelvar refuses below level 80, then
-- joins it at 80 (the level faked for the bot only) with four teleport crystals, and answers his other words at any time;
-- Gnomerik answers the word he highlights (recruitment), the test is failed (7 points), the beer bought from Gnominus
-- (whose recruitment words no longer end the quest) and drunk, the test passed (112) with result; Gnomespector, the
-- g-ray squares, Gnomedix's greeting and his eight lines on the platform; Gnomaticus' cannon (an innocent resets, five
-- hits say CipSoft's report line at once), the report leaves the count at 5; Gnomewart, the endurance hallway (exactly
-- 20 push-backs, "<gasp>" at the 10th, then through to the finish); Gnomelvis, a wrong note, the melody, the end
-- (Becoming a Bigfoot, Commander Stone marked on the map); the Quest Log's completed texts.
-- Puts back: every Bigfoot's Burden storage, the crystals, beers, money and bank, the achievement, a Strange Slime the
-- test made, the bot's level stub, the message wrappers, the bot's place.
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local BBT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/bb_lib.lua")
local K = BBT.K
local L = BigfootsBurdenLines
local QUEST = "Bigfoot's Burden"

local NPCS = {
	Xelvar = Position(32621, 31860, 11),
	Gnomerik = Position(32775, 31745, 10),
	Gnominus = Position(32804, 31758, 10),
	Gnomespector = Position(32766, 31755, 10),
	["Doctor Gnomedix"] = Position(32768, 31771, 10),
	Gnomaticus = Position(32764, 31789, 10),
	Gnomewart = Position(32759, 31807, 10),
	Gnomelvis = Position(32774, 31808, 10),
}
local CRYSTAL, FRESH_BEER, STALE_BEER = 16167, 15794, 15795
local RIGHT = { "a", "c", "b", "d", "d", "d", "b", "d", "a", "a", "c", "c", "d", "a", "a", "d" }
local WRONG = { a = "b", b = "c", c = "d", d = "a" }
local SLIME_AT = Position(32767, 31772, 10)

local saved

local function act(label, fn, gap)
	return { label = label, act = fn, gap = gap }
end

local function talk(npc, say, expect)
	return { npc = npc, say = say, expect = expect }
end

local function first(lines)
	return lines[1]
end

local function slimes()
	local ids = {}
	for _, c in ipairs(Game.getSpectators(SLIME_AT, false, false, 3, 3, 3, 3)) do
		if c:isMonster() and c:getName() == "Strange Slime" then
			ids[c:getId()] = true
		end
	end
	return ids
end

-- the bot's level, faked for the bot only (BBT.stub: put back once, safely, L06)
local function stubLevel(bot, level)
	local botId = bot:getId()
	BBT.stub("getLevel", function(real)
		return function(self, ...)
			if self:getId() == botId then
				return level
			end
			return real(self, ...)
		end
	end)
end

local function unstubLevel()
	BBT.unstub("getLevel")
end

local steps = {
	-- Xelvar: below level 80 he refuses; his topics answer before joining too; at 80 the join and four crystals
	talk("Xelvar", "hi", first(L.xelvar.greet)),
	talk("Xelvar", "join", first(L.xelvar.joinLow)),
	act("below level 80: not joined", function(t, bot)
		t.check(bot:getStorageValue(K.QuestLine) == -1, "Xelvar's refusal starts nothing (QuestLine " .. bot:getStorageValue(K.QuestLine) .. ")")
		t.check(bot:getItemCount(CRYSTAL) == saved.items[CRYSTAL], "no crystals yet")
	end),
	talk("Xelvar", "adventures", first(L.xelvar.adventures)),
	act("adventures does not join", function(t, bot)
		t.check(bot:getStorageValue(K.QuestLine) == -1, "\"adventures\" is a topic, not the join (QuestLine " .. bot:getStorageValue(K.QuestLine) .. ")")
	end),
	talk("Xelvar", "recruiting", first(L.xelvar.recruiting)),
	talk("Xelvar", "partners", first(L.xelvar.partners)),
	talk("Xelvar", "gnomes", first(L.xelvar.gnomes)),
	talk("Xelvar", "help", first(L.xelvar.help)),
	act("level 80 for the join (faked for the bot)", function(t, bot)
		stubLevel(bot, 80)
	end),
	talk("Xelvar", "join", first(L.xelvar.join)),
	act("joined: QuestLine 1, four crystals", function(t, bot)
		unstubLevel()
		t.check(bot:getStorageValue(K.QuestLine) == 1, "QuestLine 1 (" .. bot:getStorageValue(K.QuestLine) .. ")")
		t.check(bot:getItemCount(CRYSTAL) == saved.items[CRYSTAL] + 4, "four teleport crystals (" .. (bot:getItemCount(CRYSTAL) - saved.items[CRYSTAL]) .. ")")
		local name, text = BBT.mission(bot, QUEST, 1)
		t.check(text and text:find("Xelvar has sent you to meet the gnome Gnomerik", 1, true) ~= nil, "Quest Log: " .. tostring(name))
	end),
	talk("Xelvar", "join", first(L.xelvar.joinDone)),
	talk("Xelvar", "recruiting", first(L.xelvar.recruitingDone)),
	act("joined twice: still four crystals", function(t, bot)
		t.check(bot:getItemCount(CRYSTAL) == saved.items[CRYSTAL] + 4, "the second join gives nothing")
	end),
	talk("Xelvar", "bye", first(L.xelvar.farewell)),

	-- Gnomerik: the greeting moves the quest on, "recruitment" (the word he highlights) is answered
	talk("Gnomerik", "hi", first(L.gnomerik.greet)),
	act("the greeting: QuestLine 3", function(t, bot)
		t.check(bot:getStorageValue(K.QuestLine) == 3, "QuestLine 3 (" .. bot:getStorageValue(K.QuestLine) .. ")")
	end),
	talk("Gnomerik", "recruitment", first(L.gnomerik.recruitment)),
	talk("Gnomerik", "yes", first(L.gnomerik.yes)),
	act("QuestLine 5", function(t, bot)
		t.check(bot:getStorageValue(K.QuestLine) == 5, "QuestLine 5 (" .. bot:getStorageValue(K.QuestLine) .. ")")
	end),
}

-- the failed test: the first answer right, every other wrong (7 points)
for q = 1, 16 do
	steps[#steps + 1] = talk("Gnomerik", "test", first(L.gnomerik["question" .. q]))
	if q == 1 then
		steps[#steps + 1] = talk("Gnomerik", RIGHT[q], first(L.gnomerik.right1))
	elseif q < 16 then
		steps[#steps + 1] = talk("Gnomerik", WRONG[RIGHT[q]], "Wrong answer!")
	else
		steps[#steps + 1] = talk("Gnomerik", WRONG[RIGHT[q]], "Stop it! The test is over, you can ask me for your {result}.")
	end
end

local more = {
	-- "results" too
	talk("Gnomerik", "results", string.format(L.gnomerik.failed[1], 7)),
	act("failed: the beer is needed", function(t, bot)
		t.check(bot:getStorageValue(K.NeedsBeer) == 1, "NeedsBeer 1")
		t.check(bot:getStorageValue(K.QuestLine) == 5, "still QuestLine 5")
	end),
	talk("Gnomerik", "test", "I suggest you relax a bit with a fresh mushroom beer"),

	-- Gnominus: OTServBR's copy of Gnomespector's lines is gone (it set QuestLine 4, a dead end)
	act("QuestLine 3 for Gnominus' old trap", function(t, bot)
		bot:setStorageValue(K.QuestLine, 3)
	end),
	talk("Gnominus", "hi", first(L.gnominus.greet)),
	talk("Gnominus", "recruitment", false),
	talk("Gnominus", "apparatus", false),
	act("Gnominus leaves the recruitment alone", function(t, bot)
		t.check(bot:getStorageValue(K.QuestLine) == 3, "QuestLine still 3 (" .. bot:getStorageValue(K.QuestLine) .. ")")
		bot:setStorageValue(K.QuestLine, 5)
		saved.moneyBefore = bot:getMoney() + bot:getBankBalance()
	end),
	talk("Gnominus", "tavern", first(L.gnominus.tavern)),
	talk("Gnominus", "beer", first(L.gnominus.beer)),
	talk("Gnominus", "yes", first(L.gnominus.beerYes)),
	act("the beer: paid, drunk", function(t, bot)
		t.check(bot:getMoney() + bot:getBankBalance() == saved.moneyBefore - 10, "10 gold paid")
		t.check(bot:getItemCount(FRESH_BEER) == saved.items[FRESH_BEER] + 1, "a fresh mushroom beer")
		local beer = bot:getItemById(FRESH_BEER, true)
		local handler = t.capture("data-otservbr-global/scripts/quests/bigfoot_burden/actions_beer.lua")[1]
		if t.check(beer ~= nil and handler ~= nil, "the beer and its handler") then
			handler.onUse(bot, beer, beer:getPosition(), { uid = 0, itemid = 0, actionid = 0, type = 0 }, beer:getPosition(), false)
		end
		t.check(bot:getStorageValue(K.NeedsBeer) == 0, "the beer clears the errand (NeedsBeer " .. bot:getStorageValue(K.NeedsBeer) .. ")")
	end),
	talk("Gnomerik", "hi", first(L.gnomerik.greet)),
}
for _, s in ipairs(more) do
	steps[#steps + 1] = s
end

-- the passed test: every answer right
for q = 1, 16 do
	steps[#steps + 1] = talk("Gnomerik", "test", first(L.gnomerik["question" .. q]))
	steps[#steps + 1] = talk("Gnomerik", RIGHT[q], first(L.gnomerik["right" .. q]))
end

more = {
	talk("Gnomerik", "result", string.format(L.gnomerik.passed[1], 112)),
	act("passed: QuestLine 6", function(t, bot)
		t.check(bot:getStorageValue(K.QuestLine) == 6, "QuestLine 6 (" .. bot:getStorageValue(K.QuestLine) .. ")")
		local name, text = BBT.mission(bot, QUEST, 3)
		t.check(text and text:find("Talk to Gnomespector", 1, true) ~= nil, "Quest Log: " .. tostring(name) .. ": " .. tostring(text))
	end),

	-- Gnomespector and the g-ray squares
	talk("Gnomespector", "hi", first(L.gnomespector.greet)),
	talk("Gnomespector", "recruit", first(L.gnomespector.recruit)),
	talk("Gnomespector", "apparatus", first(L.gnomespector.apparatus)),
	act("the g-ray apparatus", function(t, bot)
		t.check(bot:getStorageValue(K.QuestLine) == 8, "QuestLine 8")
		saved.heardAt = #BBT.heard + 1
		bot:teleportTo(Position(32765, 31763, 10))
		t.check(bot:getStorageValue(K.QuestLine) == 10, "the end line: QuestLine 10 (" .. bot:getStorageValue(K.QuestLine) .. ")")
		t.check(bot:getCondition(CONDITION_OUTFIT) ~= nil, "a moment as a skeleton")
		t.check(BBT.heardText("You have been successfully g-rayed.", saved.heardAt), "the g-ray message")
		local name, text = BBT.mission(bot, QUEST, 3)
		t.check(name and name:find("completed", 1, true) ~= nil and text == "You have passed the gnomish psychology test.", "Quest Log, the test completed: " .. tostring(name) .. ": " .. tostring(text))
	end),

	-- Doctor Gnomedix greets with CipSoft's line; his platform's eight lines. The bot greets him from the square south of
	-- the platform: the first free square beside him is the platform itself, where the examination would start unheard.
	act("beside Gnomedix, off the platform", function(t, bot)
		bot:teleportTo(SLIME_AT)
		t.check(bot:getPosition() == SLIME_AT and bot:getStorageValue(K.GnomedixMsg) == -1, "beside Gnomedix, no examination yet")
	end),
	talk("Doctor Gnomedix", "hi", "Stand still on the examination platform"),
	talk("Doctor Gnomedix", "bye", nil),
	act("onto the examination platform", function(t, bot)
		saved.slimesBefore = slimes()
		saved.heardAt = #BBT.heard + 1
		bot:teleportTo(Position(32767, 31771, 10))
		t.check(bot:getPosition() == Position(32767, 31771, 10), "on the platform")
	end, 31000),
	act("the ear examination", function(t, bot)
		local want = L.gnomedix.examination
		local idx = saved.heardAt
		local inOrder = true
		for i, line in ipairs(want) do
			local ok, at = BBT.heardText("Gnomedix: " .. line, idx)
			if not ok then
				inOrder = false
				t.log("missing or out of order: Gnomedix: " .. line)
			else
				idx = at + 1
			end
		end
		t.check(inOrder and #want == 8, "the eight lines of CipSoft's server log, in order (\"tickle a little...\" as CipSoft wrote it)")
		t.check(bot:getStorageValue(K.QuestLine) == 11, "QuestLine 11 (" .. bot:getStorageValue(K.QuestLine) .. ")")
	end),

	-- Gnomaticus and the cannon
	talk("Gnomaticus", "hi", first(L.gnomaticus.greet)),
	talk("Gnomaticus", "shooting", first(L.gnomaticus.shooting)),
	act("the cannon", function(t, bot)
		t.check(bot:getStorageValue(K.QuestLine) == 13 and bot:getStorageValue(K.Shooting) == 0, "QuestLine 13, Shooting 0")
		local platform = Position(32751, 31789, 10)
		local target = Position(32751, 31784, 10)
		bot:teleportTo(platform)
		t.check(bot:getPosition() == platform, "on a cannon platform")
		local shoot = t.capture("data-otservbr-global/scripts/quests/bigfoot_burden/actions_shooting.lua")[1]
		local function place(id)
			local tile = Tile(target)
			for _, old in ipairs({ 15710, 15711 }) do
				local it = tile and tile:getItemById(old)
				if it then
					it:remove()
				end
			end
			Game.createItem(id, 1, target)
		end
		local none = { uid = 0, itemid = 0, actionid = 0, type = 0 }
		place(15710)
		shoot.onUse(bot, nil, platform, none, platform, false)
		place(15711)
		shoot.onUse(bot, nil, platform, none, platform, false)
		t.check(bot:getStorageValue(K.Shooting) == 0, "an innocent target resets the hits")
		saved.heardAt = #BBT.heard + 1
		for i = 1, 5 do
			place(15710)
			shoot.onUse(bot, nil, platform, none, platform, false)
		end
		t.check(bot:getStorageValue(K.Shooting) == 5 and bot:getStorageValue(K.QuestLine) == 14, "five hits: QuestLine 14")
		t.check(BBT.heardText(first(L.gnomaticus.enough), saved.heardAt), "CipSoft's \"You have hit enough targets. Report back!\" right after the fifth hit")
		bot:teleportTo(Position(32753, 31791, 10))
		local tile = Tile(target)
		for _, old in ipairs({ 15710, 15711 }) do
			local it = tile and tile:getItemById(old)
			if it then
				it:remove()
			end
		end
	end),
	talk("Gnomaticus", "hi", first(L.gnomaticus.greet)),
	talk("Gnomaticus", "report", first(L.gnomaticus.report)),
	act("reported: QuestLine 15, five hits stay five", function(t, bot)
		t.check(bot:getStorageValue(K.QuestLine) == 15, "QuestLine 15")
		t.check(bot:getStorageValue(K.Shooting) == 5, "Shooting stays 5 (" .. bot:getStorageValue(K.Shooting) .. ")")
		local name, text = BBT.mission(bot, QUEST, 6)
		t.check(text and text:find("5 / 5", 1, true) ~= nil, "Quest Log: " .. tostring(text))
	end),

	-- Gnomewart and the endurance hallway
	talk("Gnomewart", "hi", first(L.gnomewart.greet)),
	talk("Gnomewart", "endurance", first(L.gnomewart.endurance)),
	act("the entrance", function(t, bot)
		t.check(bot:getStorageValue(K.QuestLine) == 17, "QuestLine 17")
		bot:setStorageValue(K.EndurancePushes, 7)
		BBT.stepOnto(bot, Position(32760, 31813, 10), DIRECTION_SOUTH)
		t.check(bot:getPosition() == Position(32759, 31812, 11), "in the hallway (" .. tostring(bot:getPosition()) .. ")")
		t.check(bot:getStorageValue(K.EndurancePushes) == 0, "the entrance starts the count at 0")
		bot:teleportTo(Position(32750, 31795, 11))
		saved.heardAt = #BBT.heard + 1
	end),
}
for _, s in ipairs(more) do
	steps[#steps + 1] = s
end
-- 20 steps north into the hallway's squares, three a step (the engine allows 10 teleports a second, 30 in 10 seconds)
for round = 1, 7 do
	steps[#steps + 1] = act("push-backs, round " .. round, function(t, bot)
		for i = 1, 3 do
			local n = (round - 1) * 3 + i
			if n <= 20 then
				bot:move(DIRECTION_NORTH)
				t.check(bot:getPosition() == Position(32750, 31795, 11) and bot:getStorageValue(K.EndurancePushes) == n, "push-back " .. n .. " (at " .. tostring(bot:getPosition()) .. ", count " .. bot:getStorageValue(K.EndurancePushes) .. ")")
				if n == 10 then
					t.check(BBT.heardText("<gasp>", saved.heardAt), "<gasp> at the 10th")
				elseif n == 9 then
					t.check(not BBT.heardText("<gasp>", saved.heardAt), "no <gasp> before the 10th")
				end
			end
		end
	end, 1500)
end

more = {
	act("after 20: through to the finish", function(t, bot)
		local gasps = 0
		for i = saved.heardAt, #BBT.heard do
			if BBT.heard[i].text == "<gasp>" then
				gasps = gasps + 1
			end
		end
		t.check(gasps == 1, "one <gasp> in 20 (" .. gasps .. ")")
		bot:move(DIRECTION_NORTH)
		t.check(bot:getPosition() == Position(32750, 31794, 11), "the 21st step stays (" .. tostring(bot:getPosition()) .. ")")
		for y = 31793, 31776, -1 do
			bot:move(DIRECTION_NORTH)
		end
		t.check(bot:getPosition() == Position(32750, 31776, 11), "walked the hallway (" .. tostring(bot:getPosition()) .. ")")
		bot:move(DIRECTION_NORTH)
		t.check(bot:getStorageValue(K.QuestLine) == 18, "the finish: QuestLine 18 (" .. bot:getStorageValue(K.QuestLine) .. ")")
		t.check(bot:getPosition() == Position(32760, 31811, 10), "out of the hallway (" .. tostring(bot:getPosition()) .. ")")
	end, 2500),
	talk("Gnomewart", "hi", first(L.gnomewart.greet)),
	talk("Gnomewart", "endurance", first(L.gnomewart.passed)),
	act("QuestLine 19", function(t, bot)
		t.check(bot:getStorageValue(K.QuestLine) == 19, "QuestLine 19")
		local name, text = BBT.mission(bot, QUEST, 8)
		t.check(text and text:find("Gnomelvis", 1, true) ~= nil, "Quest Log: " .. tostring(text))
	end),

	-- Gnomelvis and the soul melody
	talk("Gnomelvis", "hi", first(L.gnomelvis.greet)),
	talk("Gnomelvis", "looking", first(L.gnomelvis.looking)),
	talk("Gnomelvis", "musical", first(L.gnomelvis.musical)),
	act("the soul melody", function(t, bot)
		t.check(bot:getStorageValue(K.QuestLine) == 21, "QuestLine 21")
		local crystals = { Position(32776, 31804, 10), Position(32781, 31807, 10), Position(32777, 31812, 10), Position(32771, 31810, 10) }
		local music = t.capture("data-otservbr-global/scripts/quests/bigfoot_burden/actions_music.lua")[1]
		local function itemAt(pos)
			local tile = Tile(pos)
			for _, id in ipairs({ 15713, 15714, 15715, 15716 }) do
				local it = tile and tile:getItemById(id)
				if it then
					return it
				end
			end
			return tile and tile:getTopVisibleThing()
		end
		local function play(index)
			local it = itemAt(crystals[index])
			music.onUse(bot, it, crystals[index], { uid = 0, itemid = 0, actionid = 0, type = 0 }, crystals[index], false)
		end
		local tone1 = bot:getStorageValue(K.MelodyTone1)
		local tone2 = bot:getStorageValue(K.MelodyTone2)
		play(tone1)
		t.check(bot:getStorageValue(K.MelodyStatus) == 2, "the first note right")
		play(tone2 == 1 and 2 or 1)
		t.check(bot:getStorageValue(K.MelodyStatus) == 1, "a wrong note starts over")
		saved.heardAt = #BBT.heard + 1
		for i = 0, 6 do
			play(bot:getStorageValue(K.MelodyTone1 + i))
		end
		t.check(bot:getStorageValue(K.QuestLine) == 22, "the melody: QuestLine 22 (" .. bot:getStorageValue(K.QuestLine) .. ")")
		t.check(BBT.heardText("That was the correct note! Now you know your soul melody!", saved.heardAt), "the melody's message")
		-- the map mark Gnomelvis promises
		saved.marks = {}
		local botId = bot:getId()
		BBT.stub("addMapMark", function(real)
			return function(self, ...)
				if self:getId() == botId then
					saved.marks[#saved.marks + 1] = { ... }
				end
				return real(self, ...)
			end
		end)
	end),
	talk("Gnomelvis", "musical", first(L.gnomelvis.found)),
	act("a true recruit", function(t, bot)
		BBT.unstub("addMapMark")
		t.check(bot:getStorageValue(K.QuestLine) == 25 and bot:getStorageValue(K.QuestLineComplete) == 2, "QuestLine 25, QuestLineComplete 2")
		t.check(bot:getStorageValue(K.Rank) == 0, "renown 0 (" .. bot:getStorageValue(K.Rank) .. ")")
		t.check(bot:hasAchievement("Becoming a Bigfoot"), "Becoming a Bigfoot")
		local mark = saved.marks[1]
		t.check(mark ~= nil and mark[1] == Position(32805, 31798, 10) and mark[3] == "Commander Stone", "Commander Stone marked on the map")
		local name, text = BBT.mission(bot, QUEST, 9)
		t.check(name and name:find("completed", 1, true) ~= nil and text == "You found your very own soul melody and are now a true recruit of the Bigfoot company.", "Quest Log, the melody completed: " .. tostring(name) .. ": " .. tostring(text))
		name, text = BBT.mission(bot, QUEST, 5)
		t.check(text == "You passed the ear examination. Well, at least most of you did.", "Quest Log, the ear examination completed: " .. tostring(text))
		name, text = BBT.mission(bot, QUEST, 8)
		t.check(text == "You passed the endurance test.", "Quest Log, the endurance test completed: " .. tostring(text))
	end),
}
for _, s in ipairs(more) do
	steps[#steps + 1] = s
end

return function(t)
	QW.run(t, {
		npcs = NPCS,
		steps = steps,
		setup = function(t, bot)
			saved = {
				keys = BBT.saveKeys(bot),
				items = BBT.saveItems(bot, { CRYSTAL, FRESH_BEER, STALE_BEER }),
				money = BBT.saveMoney(bot),
				had = bot:hasAchievement("Becoming a Bigfoot"),
				slimesBefore = slimes(),
			}
			t.check(BigfootsBurdenLines ~= nil and BigfootsBurden ~= nil, "the quest's lines and library are loaded")
			BBT.clearKeys(bot)
			BBT.stubTimer()
			BBT.listen(bot)
		end,
		finish = function(t, bot)
			-- every stub (the level, the map mark, the message wrappers); a second put-back does nothing
			BBT.unstubAll()
			t.check(rawget(Player, "getLevel") ~= nil and rawget(Player, "addMapMark") ~= nil and rawget(Player, "sendTextMessage") ~= nil, "Player's methods are back")
			BBT.restoreKeys(bot, saved.keys)
			local log = BBT.restoreItems(bot, saved.items)
			BBT.restoreMoney(bot, saved.money)
			if not saved.had and bot:hasAchievement("Becoming a Bigfoot") then
				bot:removeAchievement("Becoming a Bigfoot")
			end
			bot:removeCondition(CONDITION_OUTFIT)
			for id in pairs(slimes()) do
				if not saved.slimesBefore[id] then
					local m = Monster(id)
					if m then
						m:remove()
					end
				end
			end
			t.log("put back: " .. (log ~= "" and log or "items as they were"))
		end,
	})
end
