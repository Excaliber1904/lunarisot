-- LunarisOT (P0-B, quest lane 2, 2026-10-05): The Way of the Monk as it is at client 15.11 (Monk Vocation Update 15.00).
-- Truth sheet: deploy/quests/truth/the-way-of-the-monk.md. CipSoft's lines come from deploy/n3/src/blue_valley/
-- (SOURCES.txt there); deploy/tests/wotm_lines.lua checks every one of them against those files. Lines no source has are
-- marked "ours" (the owner confirms them at the playtest, deploy/QUESTS-PLAYTEST.md).
--
-- Storages (Storage.Quest.U14_15.TheWayOfTheMonk, 49101-49107):
--   QuestLine 1          the quest is in the Quest Log
--   ShrinesCount         the shrines honoured, the Dawnport shrines counting as the first (the Quest Log's "x/11", as on
--                        TibiaWiki BR); the engine gives the 10 Wheel of Destiny points once it reaches 11
--                        (config monkQuestTotalShrines; engine diff c09: every vocation)
--   Missions.TreeFoldPath 1 Dawnport (Ambassador Manop's invitation), 2 on the path, 3 all eleven honoured (report to
--                        Enpa-Deia Pema), 4 reported. After the tenth shrine ShrinesCount stays at 10 until the report,
--                        so the points come from Pema (owner D-WM3, as TibiaWiki says).
--   Dawnport*Shrine      each Dawnport shrine honoured (1)
-- The monk's basic-attack bonus is the key "monk-basic-atk-bonus" (combat.cpp: +5% each, +10% when Serene): the number
-- of attack shrines honoured (owner D-WM1, as 15.11: Respect, Legacy, Empathy, Harmony and Power).

TheWayOfTheMonk = {}
local T = TheWayOfTheMonk

T.ST = Storage.Quest.U14_15.TheWayOfTheMonk
T.TOTAL = 11 -- the Dawnport shrines (one step) and the ten shrines
T.MISSION = { DAWNPORT = 1, PATH = 2, ALL_HONOURED = 3, DONE = 4 }
T.ACHIEVEMENT = "Hope of the Merudri"
T.TITLE_ID = 95 -- Pensive Wanderer (our engine's title list, engine chat J's j03; addTitle does nothing on an older exe)
T.ATTACK_KV = "monk-basic-atk-bonus"
T.SHRINE_UNLIT, T.SHRINE_LIT = 50242, 50244 -- the ancient shrine; lit for 30 seconds once used (Crystal Server 4.1.7)

-- The ten shrines in their order (TibiaWiki "The Way of the Monk Quest/Spoiler", revision of 2025-09-23; TibiaWiki BR,
-- revid 424059). "word": the shrine as Enpa-Deia Pema names it; "hint": where she says it lies.
T.SHRINES = {
	{ pos = Position(32454, 32292, 7), name = "Guidance", word = "guidance", level = 6, exp = 300, item = 50267, hint = "will lead you near the bustling city of Thais. Travel there by using one of the guardian statues dotting the valley, like the ones just over there." },
	{ pos = Position(32323, 32380, 6), name = "Tranquility", word = "tranquillity", level = 20, exp = 2500, item = 50271, hint = "will lead you to the south of Thais, away from the city." },
	{ pos = Position(32410, 31272, 3), name = "Respect", word = "respect", level = 30, exp = 5000, spell = "Mystic Repulse", attack = true, hint = "will lead you far to the north, onto the icy island of Tyrsung.", ours = true },
	{ pos = Position(32610, 31634, 7), name = "Legacy", word = "legacy", level = 40, exp = 10000, item = 50269, attack = true, hint = "will lead you to the elves of Ab'Dendriel, near the castle of Elvenbane.", ours = true },
	{ pos = Position(32532, 31569, 13), name = "Empathy", word = "empathy", level = 50, exp = 15000, item = 50273, attack = true, hint = "will lead you deep below the land north of Carlin, into the Maze of the Lost Souls.", ours = true },
	{ pos = Position(32966, 32649, 8), name = "Harmony", word = "harmony", level = 70, exp = 30000, item = 50274, attack = true, hint = "will lead you into the jungle near Port Hope, behind a great waterfall.", ours = true },
	{ pos = Position(32890, 32352, 15), name = "Power", word = "power", level = 100, exp = 60000, item = 50272, attack = true, hint = "will lead you down into the fiery Pits of Inferno.", ours = true },
	{ pos = Position(33369, 31155, 8), name = "Knowledge", word = "knowledge", level = 110, exp = 75000, spell = "Forceful Uppercut", hint = "will lead you to Zao, deep below the Corruption Hole.", ours = true },
	{ pos = Position(32778, 31525, 9), name = "Serenity", word = "serenity", level = 150, exp = 150000, item = 50268, hint = "will lead you beneath Ab'Dendriel, into the trial grounds of the Barkless.", ours = true },
	{ pos = Position(33842, 31622, 3), name = "Eternity", word = "eternity", level = 275, exp = 500000, spell = "Focus Harmony", hint = "will lead you to the mountains of Kilmaresh, up to their very peak.", ours = true },
}
TheWayOfTheMonkShrines = T.SHRINES -- the older name (tests, other scripts)

T.DAWNPORT_WORD = "darkness" -- the Dawnport shrines: "the shrine of Darkness" (the test server's screenshots)

T.TEXT = {
	-- the shrine's message (Dawnport: "... at the shrine of Darkness.", tibiaduality.com screenshots, 2025-02-25)
	honour = "You honour the ways of the Merudri at the shrine of %s.",
	-- a shrine out of order or above the player's level (OTServBR's line; no other source has one)
	order = "The Three-Fold Path dictates the order of the shrines to visit and when to do this. This is either not the time for this shrine or you are not yet experienced enough to prepare yourself for the gifts of the Merudri.",
	-- Enpa-Deia Pema (TibiaWiki BR revid 424059; tibiopedia.pl for the first step)
	initiate = "You are an initiate of the Merudri, inducted and on the Three-Fold Path. You have visited the %s of the shrines and embraced '%s'. ...",
	nextStep = "The next step, embracing '%s', %s",
	everyone = "Every warrior monk is taking on the Three-Fold Path at least once. It is difficult and full of deprivation but has to be undergone. Everyone can visit the shrines to honour the legacy of the Merudri.",
	monkDone = "You are a monk of the Merudri, enlightened and beyond the Three-Fold Path. You have visited all of our ancestral shrines and embraced eternity. The Enpa will see you now.",
	honoured = "You have honoured our legacy and the ways of our ancestors. On behalf of all Merudri I want to express my respect and thank you, venerable traveller.",
	notHurt = "You do not need any healing right now.",
	hurt = "You are hurt, friend. Let me heal your wounds.", -- ours: no source records her healing line
	equipment = "Certainly.",
	-- Ambassador Manop (TibiaWiki BR revid 424059 and the "Ambassador Manop" page, revid 423708)
	manopSeeker = "Welcome, fortunate seeker. Let me help you on your path to become a true warrior monk.",
	manopLevel = "Once you have reached level 8, talk to me again and we will see if you are ready to join us on our pilgrimage.",
}

T.ORDINALS = { "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth" }

-- Pema heals as TibiaWiki says: up to 65 health, and any harmful condition
T.HEAL_HEALTH = 65
T.HARMFUL = { CONDITION_POISON, CONDITION_FIRE, CONDITION_ENERGY, CONDITION_BLEEDING, CONDITION_FREEZING, CONDITION_DAZZLED, CONDITION_CURSED, CONDITION_DROWN, CONDITION_PARALYZE }

-- a used shrine lights up for 30 seconds, then goes back to the unlit shrine
function T.lightUp(item, position)
	if item:getId() ~= T.SHRINE_UNLIT then
		return
	end
	item:transform(T.SHRINE_LIT)
	addEvent(function()
		local tile = Tile(position)
		local lit = tile and tile:getItemById(T.SHRINE_LIT)
		if lit then
			lit:transform(T.SHRINE_UNLIT)
		end
	end, 30 * 1000)
end

function T.isMonk(player)
	return player:getVocation():getBaseId() == VOCATION.BASE_ID.MONK
end

function T.count(player)
	return math.max(0, player:getStorageValue(T.ST.ShrinesCount))
end

function T.mission(player)
	return math.max(0, player:getStorageValue(T.ST.Missions.TreeFoldPath))
end

-- the quest enters the Quest Log on the path (a pilgrim who did not come from Dawnport: the first step counts as done)
function T.start(player)
	if player:getStorageValue(T.ST.QuestLine) < 1 then
		player:setStorageValue(T.ST.QuestLine, 1)
	end
	if T.mission(player) < T.MISSION.PATH then
		player:setStorageValue(T.ST.Missions.TreeFoldPath, T.MISSION.PATH)
	end
	if T.count(player) < 1 then
		player:setStorageValue(T.ST.ShrinesCount, 1)
	end
end

-- the attack shrines honoured (the ones before the current count; after the tenth, all five)
function T.attackShrines(player)
	local honoured = T.mission(player) >= T.MISSION.ALL_HONOURED and #T.SHRINES or T.count(player) - 1
	local n = 0
	for index, shrine in ipairs(T.SHRINES) do
		if shrine.attack and index <= honoured then
			n = n + 1
		end
	end
	return n
end

-- a monk's basic-attack bonus is what the shrines gave, no more (D-WM1: the stock login gave every monk 10)
function T.syncAttackBonus(player)
	if not T.isMonk(player) then
		return
	end
	local want = T.attackShrines(player)
	local kv = player:kv()
	-- LunarisOT (cloud T2-01): a monk with no attack shrine had no key, and Canary keeps no "missing" in memory: the
	-- engine reads it at every basic attack (combat.cpp), each read a query on the game thread. A 0 changes no damage.
	if kv:get(T.ATTACK_KV) ~= want then
		kv:set(T.ATTACK_KV, want)
	end
end

-- a shrine used (index 1-10): true when honoured
function T.useShrine(player, index)
	local shrine = T.SHRINES[index]
	-- a character who never started stands at the first shrine: every vocation may walk the path (since 15.00)
	local count = math.max(1, player:getStorageValue(T.ST.ShrinesCount))
	if T.mission(player) >= T.MISSION.ALL_HONOURED or count ~= index or player:getLevel() < shrine.level then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, T.TEXT.order)
		return false
	end
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(T.TEXT.honour, shrine.name))
	if T.isMonk(player) then
		if shrine.item then
			player:addItem(shrine.item, 1)
		end
		if shrine.spell then
			player:learnSpell(shrine.spell)
		end
	end
	player:addExperience(shrine.exp, true)
	T.start(player)
	if index < #T.SHRINES then
		player:setStorageValue(T.ST.ShrinesCount, index + 1)
	else
		-- the tenth: the achievement and the title now, the Wheel of Destiny points from Enpa-Deia Pema
		player:setStorageValue(T.ST.Missions.TreeFoldPath, T.MISSION.ALL_HONOURED)
		player:addAchievement(T.ACHIEVEMENT)
		player:addTitle(T.TITLE_ID)
	end
	T.syncAttackBonus(player)
	return true
end

-- Enpa-Deia Pema's answer to "pilgrimage": her lines, after doing what they say
function T.pilgrimage(player)
	local monk = T.isMonk(player)
	local mission = T.mission(player)
	if mission >= T.MISSION.DONE or T.count(player) >= T.TOTAL then
		return { monk and T.TEXT.monkDone or T.TEXT.honoured }
	end
	if mission == T.MISSION.ALL_HONOURED then
		-- the report: ShrinesCount 11 gives the 10 Wheel of Destiny points (the engine's hasCompletedMonkQuest)
		player:setStorageValue(T.ST.ShrinesCount, T.TOTAL)
		player:setStorageValue(T.ST.Missions.TreeFoldPath, T.MISSION.DONE)
		return { monk and T.TEXT.monkDone or T.TEXT.honoured }
	end
	local first = T.SHRINES[1]
	if player:getStorageValue(T.ST.QuestLine) < 1 or T.count(player) < 1 then
		T.start(player)
		return { T.TEXT.everyone }
	end
	local count = T.count(player)
	if count == 1 and not monk then
		-- a pilgrim who did not come from Dawnport has embraced nothing yet (ours: her welcome again, then the way)
		return { T.TEXT.everyone, string.format(T.TEXT.nextStep, first.word, first.hint) }
	end
	local embraced = count == 1 and T.DAWNPORT_WORD or T.SHRINES[count - 1].word
	local nextShrine = T.SHRINES[count]
	return {
		string.format(T.TEXT.initiate, T.ORDINALS[count] or tostring(count), embraced),
		string.format(T.TEXT.nextStep, nextShrine.word, nextShrine.hint),
	}
end

-- Enpa-Deia Pema's healing: true when she healed (65 health, harmful conditions)
function T.heal(player)
	local cured = false
	for _, condition in ipairs(T.HARMFUL) do
		if player:getCondition(condition) then
			player:removeCondition(condition)
			cured = true
		end
	end
	if player:getHealth() < T.HEAL_HEALTH then
		player:addHealth(T.HEAL_HEALTH - player:getHealth())
		cured = true
	end
	if cured then
		player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
	end
	return cured
end

-- Quest Log texts (ours, D-WM: TibiaWiki BR only records the counter "x/11")
function T.logText(player, value)
	if value <= T.MISSION.DAWNPORT then
		local honoured = 0
		for _, key in ipairs({ T.ST.DawnportFirstShrine, T.ST.DawnportSecondShrine, T.ST.DawnportThirdShrine, T.ST.DawnportFourthShrine }) do
			if player:getStorageValue(key) >= 1 then
				honoured = honoured + 1
			end
		end
		return string.format("Ambassador Manop on Dawnport has told you about the Three-Fold Path of the Merudri. Honour at least one of the four Merudri shrines on Dawnport. Once you have reached level 8, return to Manop.\n\nShrines honoured on Dawnport: %d/4", honoured)
	elseif value == T.MISSION.PATH then
		return string.format("You are a pilgrim on the Three-Fold Path. Honour the eleven shrines of the Merudri, one after another; each asks for more experience than the one before. Enpa-Deia Pema in the Blue Valley can tell you where the next shrine lies.\n\nShrines honoured: %d/%d", math.min(T.count(player), T.TOTAL - 1), T.TOTAL)
	elseif value == T.MISSION.ALL_HONOURED then
		return string.format("You have honoured all eleven shrines of the Merudri. Return to Enpa-Deia Pema in the Blue Valley and tell her about your pilgrimage.\n\nShrines honoured: %d/%d", T.TOTAL, T.TOTAL)
	end
	return "You have walked the Three-Fold Path and honoured all eleven shrines of the Merudri."
end

-- at login: a pilgrim who finished before the report step existed (ShrinesCount 11 from the old script) is done, a pilgrim
-- past the tenth shrine holds its achievement and title, and a monk's bonus follows the shrines. Characters that never started (QuestLine unset) are left alone: test characters whose
-- ShrinesCount a test set directly (the wheel suite) keep their Quest Log as it is.
function T.onLogin(player)
	local started = player:getStorageValue(T.ST.QuestLine) >= 1
	if started and T.count(player) >= T.TOTAL and T.mission(player) < T.MISSION.DONE then
		player:setStorageValue(T.ST.Missions.TreeFoldPath, T.MISSION.DONE)
	end
	-- (P0-B review) a pilgrim past the tenth shrine holds its achievement and title: the old script gave neither, and the
	-- title needs the engine's j03 (an exe without it gave nothing, and the shrine is never used again). Both calls do
	-- nothing for a player who has them; the lists are loaded before the login events (loadPlayerInitializeSystem).
	if started and T.mission(player) >= T.MISSION.ALL_HONOURED then
		player:addAchievement(T.ACHIEVEMENT)
		player:addTitle(T.TITLE_ID)
	end
	T.syncAttackBonus(player)
end
