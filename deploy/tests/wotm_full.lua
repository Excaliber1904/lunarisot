-- The Way of the Monk end to end (P0-B, quest lane 2, 2026-10-05; truth sheet deploy/quests/truth/the-way-of-the-monk.md,
-- the quest in data-otservbr-global/lib/quests/the_way_of_the_monk.lua). Bot Tester 1, made a monk for the test, walks the
-- whole Three-Fold Path through the quest's own code and NPCs:
--   Dawnport: Ambassador Manop's gates for a seeker he never invited (level 8, then a Dawnport shrine), a Dawnport shrine
--   before the invitation ("the shrine of Darkness", 50 experience, once, and still honoured after the invitation), the
--   invitation, a "yes" with nothing to answer (the talk goes on), the seeker and the send-off to the Blue Valley (town,
--   the monk's first items, the path at 1/11);
--   the Blue Valley: Enpa-Deia Pema's pilgrimage at every stage (CipSoft's lines: the first step 'darkness' -> 'guidance',
--   the second 'guidance' -> 'tranquillity'), her healing, Enpa Rudra (no pilgrimage of his own), Dahr-Enpa Rahng;
--   the ten shrines in order through the shrine script on the real map items (each refused out of order and below its
--   level; its experience, the monk's items and spells, the basic-attack bonus +1 at Respect, Legacy, Empathy, Harmony and
--   Power); Eternity: the achievement, the title (id 95), the report step; Pema's report: the 10 Wheel of Destiny points
--   (ShrinesCount 11, what the engine reads); the Quest Log at every step; the login: a monk's bonus by his shrines, and
--   an old finisher (the old script's ShrinesCount 11) gets the path's end, the achievement and the title, once;
--   then as a knight: Pema starts the path for someone who did not come from Dawnport, Guidance, the report.
-- Recorded instead of done: the experience (the bot keeps its level), the title (a title cannot be taken back), Manop's
-- teleport to the Blue Valley and his taking of the Dawnport items. Puts back: vocation, town, the quest's storages and
-- keys, the items and spells it got, the achievement, the quest tracker, its place.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 150 wotm_full (lane 2: -Server 2)
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local T = TheWayOfTheMonk
local S = T.ST
local MANOP = Position(32057, 31898, 4)
local PEMA = Position(33603, 31468, 7)
local RUDRA = Position(33604, 31447, 6)
local RAHNG = Position(33544, 31447, 5)
local VALLEY_ARRIVAL = Position(33614, 31494, 7)
local DAWNPORT_SHRINE = Position(32046, 31861, 5)
local KEYS = { S.QuestLine, S.ShrinesCount, S.DawnportFirstShrine, S.DawnportSecondShrine, S.DawnportThirdShrine, S.DawnportFourthShrine, S.Missions.TreeFoldPath, Storage.Dawnport.Mainland }
local ITEMS = { 50267, 50268, 50269, 50271, 50272, 50273, 50274, 50195, 50171, 50257, 3559, 3552 }
local SPELLS = { "Mystic Repulse", "Forceful Uppercut", "Focus Harmony" }
local MONK = 9

local saved
local log = { exp = {}, titles = {}, teleports = {}, smuggling = 0 }

local function questLog(bot)
	local questId = Game.getQuestIdByName("The Way of the Monk")
	if not questId or not bot:questIsStarted(questId) then
		return nil
	end
	return bot:getMissionDescription(questId, 1), bot:missionIsCompleted(questId, 1), bot:getMissionName(questId, 1)
end

-- the messages the bot got while fn ran
local function messagesOf(bot, fn)
	local got = {}
	local real = rawget(Player, "sendTextMessage")
	rawset(Player, "sendTextMessage", function(self, kind, text, ...)
		if self:getId() == bot:getId() then
			got[#got + 1] = tostring(text)
		end
		return real(self, kind, text, ...)
	end)
	local ok, err = pcall(fn)
	rawset(Player, "sendTextMessage", real)
	if not ok then
		error(err, 2)
	end
	return got
end

-- experience and titles recorded for the bot, not given (installed for the whole walkthrough)
local function recordRewards(bot)
	saved.realExp = rawget(Player, "addExperience")
	saved.realTitle = rawget(Player, "addTitle")
	rawset(Player, "addExperience", function(self, amount, ...)
		if self:getId() == bot:getId() then
			log.exp[#log.exp + 1] = amount
			return true
		end
		return saved.realExp(self, amount, ...)
	end)
	rawset(Player, "addTitle", function(self, id, ...)
		if self:getId() == bot:getId() then
			-- held once, as the engine keeps a title (a second call does nothing: PlayerTitle::manage)
			for _, held in ipairs(log.titles) do
				if held == id then
					return true
				end
			end
			log.titles[#log.titles + 1] = id
			return true
		end
		return saved.realTitle(self, id, ...)
	end)
end

local function stopRecording()
	if saved and saved.realExp then
		rawset(Player, "addExperience", saved.realExp)
		rawset(Player, "addTitle", saved.realTitle)
		saved.realExp = nil
	end
end

-- a shrine used through the script (captured once) on its real map item, the bot's level faked to `level`
local shrineScript
local function useShrine(t, bot, index, level)
	shrineScript = shrineScript or t.capture("data-otservbr-global/scripts/quests/the_way_of_the_monk/shrines.lua")[1]
	local shrine = T.SHRINES[index]
	local item = Tile(shrine.pos) and (Tile(shrine.pos):getItemById(T.SHRINE_UNLIT) or Tile(shrine.pos):getItemById(T.SHRINE_LIT))
	if not item then
		t.check(false, string.format("shrine %s: its map item at %d,%d,%d", shrine.name, shrine.pos.x, shrine.pos.y, shrine.pos.z))
		return {}
	end
	local realLevel = rawget(Player, "getLevel")
	rawset(Player, "getLevel", function(self)
		if self:getId() == bot:getId() then
			return level
		end
		return realLevel(self)
	end)
	local got
	local ok, err = pcall(function()
		got = messagesOf(bot, function()
			shrineScript.onUse(bot, item, shrine.pos, nil, shrine.pos, false)
		end)
	end)
	rawset(Player, "getLevel", realLevel)
	if not ok then
		error(err, 2)
	end
	return got
end

local function has(list, text)
	for _, m in ipairs(list) do
		if m:find(text, 1, true) then
			return true
		end
	end
	return false
end

-- an answer sent as one list (QW joins it): every line must be in it
local function contains(lines)
	return function(answers)
		local all = table.concat(answers, " | ")
		local missing = {}
		for _, line in ipairs(lines) do
			if not all:find(line, 1, true) then
				missing[#missing + 1] = line
			end
		end
		return #missing == 0, #missing == 0 and all:sub(1, 160) or ("missing: " .. table.concat(missing, " / ") .. " in: " .. all:sub(1, 400))
	end
end

-- the bot's level faked across NPC steps (Manop's gates); unfakeLevel puts the real method back (also in finish)
local function unfakeLevel()
	if saved and saved.realLevel then
		rawset(Player, "getLevel", saved.realLevel)
		saved.realLevel = nil
	end
end

local function fakeLevel(bot, level)
	unfakeLevel()
	local botId = bot:getId()
	saved.realLevel = rawget(Player, "getLevel")
	local real = saved.realLevel
	rawset(Player, "getLevel", function(self)
		if self:getId() == botId then
			return level
		end
		return real(self)
	end)
end

-- Manop's send-off recorded, not done (the teleport to the Blue Valley, the Dawnport items' removal): from the setup on,
-- so a send-off at any step (an old Manop file) never moves the bot or takes its items. teleportTo is a Creature
-- method (rawget on Player is nil): the flag says whether the wrapper is on.
local function recordSendOff(bot)
	local botId = bot:getId()
	saved.realSmuggling = removeMainlandSmugglingItems
	local realSmuggling = saved.realSmuggling
	removeMainlandSmugglingItems = function(player)
		if player:getId() == botId then
			log.smuggling = log.smuggling + 1
			return
		end
		return realSmuggling(player)
	end
	saved.realTeleport = rawget(Player, "teleportTo")
	saved.teleportWrapped = true
	rawset(Player, "teleportTo", function(self, pos, ...)
		if self:getId() == botId and pos == VALLEY_ARRIVAL then
			log.teleports[#log.teleports + 1] = Position(pos.x, pos.y, pos.z)
			return true
		end
		return Creature.teleportTo(self, pos, ...)
	end)
end

local function stopRecordingSendOff()
	if saved and saved.teleportWrapped then
		rawset(Player, "teleportTo", saved.realTeleport)
		saved.teleportWrapped = false
	end
	if saved and saved.realSmuggling and removeMainlandSmugglingItems ~= saved.realSmuggling then
		removeMainlandSmugglingItems = saved.realSmuggling
	end
end

-- the Dawnport shrines' script, captured once
local dawnportCaptured
local function dawnportScript(t)
	dawnportCaptured = dawnportCaptured or t.capture("data-otservbr-global/scripts/quests/the_way_of_the_monk/shrines_dawnport.lua")[1]
	return dawnportCaptured
end

local steps = {	{ act = function(t, bot)
		t.check(questLog(bot) == nil, "before: The Way of the Monk is not in the Quest Log")
		t.check(bot:getVocation():getBaseId() == VOCATION.BASE_ID.MONK, "the bot is a monk for the test")
		fakeLevel(bot, 7)
	end, label = "start" },
	-- Dawnport: Manop's gates hold for a seeker he never invited (the review: a monk who skipped the invitation could
	-- leave Dawnport at level 2)
	{ npc = "Ambassador Manop", say = "hi", expect = "I welcome you, traveller of fate's unsearchable roads." },
	{ npc = "Ambassador Manop", say = "seeker", expect = T.TEXT.manopLevel },
	{ act = function(t, bot)
		fakeLevel(bot, 8)
	end, label = "level 8" },
	{ npc = "Ambassador Manop", say = "seeker", expect = "If you want to join our pilgrimage and take on the Three-Fold Path, you should visit at least one of our shrines here in the area." },
	{ act = function(t, bot)
		unfakeLevel()
		-- a Dawnport shrine before the invitation
		local item = Tile(DAWNPORT_SHRINE):getItemById(T.SHRINE_UNLIT)
		local before = #log.exp
		local got = messagesOf(bot, function()
			dawnportScript(t).onUse(bot, item, DAWNPORT_SHRINE, nil, DAWNPORT_SHRINE, false)
		end)
		t.check(has(got, "You honour the ways of the Merudri at the shrine of Darkness.") and log.exp[before + 1] == 50 and bot:getStorageValue(S.DawnportFirstShrine) == 1, "a Dawnport shrine: the shrine of Darkness, 50 experience (" .. table.concat(got, " / ") .. ")")
		t.check(Tile(DAWNPORT_SHRINE):getItemById(T.SHRINE_LIT) ~= nil, "the used shrine is lit (it goes back to unlit after 30 seconds)")
		got = messagesOf(bot, function()
			dawnportScript(t).onUse(bot, Tile(DAWNPORT_SHRINE):getItemById(T.SHRINE_LIT), DAWNPORT_SHRINE, nil, DAWNPORT_SHRINE, false)
		end)
		t.check(has(got, "The Three-Fold Path dictates the order") and #log.exp == before + 1, "the same Dawnport shrine again: refused, no experience")
		t.check(questLog(bot) == nil, "a shrine alone does not start the quest (Manop's invitation does)")
	end, label = "Dawnport shrine" },
	{ npc = "Ambassador Manop", say = "invitation", expect = "Your path has led you to an ambassador of the {Merudri}. I am Manop" },
	{ npc = "Ambassador Manop", say = "yes", expect = "I am glad to make your acquaintance, {seeker}." },
	{ act = function(t, bot)
		local text = questLog(bot)
		t.check(bot:getStorageValue(S.QuestLine) == 1 and bot:getStorageValue(S.Missions.TreeFoldPath) == 1 and bot:getStorageValue(S.DawnportFirstShrine) == 1 and text and text:find("Shrines honoured on Dawnport: 1/4", 1, true), "Manop's invitation: the quest in the Quest Log, the shrine honoured before it still counts (" .. tostring(text) .. ")")
		-- (the review: the invitation set the four shrines back to 0, and the same shrine gave its 50 experience again)
		local before = #log.exp
		local shrine = Tile(DAWNPORT_SHRINE):getItemById(T.SHRINE_LIT) or Tile(DAWNPORT_SHRINE):getItemById(T.SHRINE_UNLIT)
		local got = messagesOf(bot, function()
			dawnportScript(t).onUse(bot, shrine, DAWNPORT_SHRINE, nil, DAWNPORT_SHRINE, false)
		end)
		t.check(has(got, "The Three-Fold Path dictates the order") and #log.exp == before, "the same Dawnport shrine after the invitation: refused, no second 50 experience (" .. table.concat(got, " / ") .. ")")
	end, label = "after the invitation" },
	{ npc = "Ambassador Manop", say = "hi", expect = "Welcome, fortunate seeker. Let me help you on your path to become a true warrior monk." },
	-- an invitation already taken: its "yes" has nothing to do, and the talk goes on (the review: it stayed on the
	-- question, and "seeker" went unanswered until a new greeting)
	{ npc = "Ambassador Manop", say = "invitation", expect = "Your path has led you to an ambassador of the {Merudri}." },
	{ npc = "Ambassador Manop", say = "yes", expect = false },
	{ npc = "Ambassador Manop", say = "seeker", expect = contains({ "Like an orphan, fate has put your soul gently on the doorstep of a new world. You will view this reality with different eyes. ...", "You will change your ways and adapt as you follow the Three-Fold Path.", "If you accept, I will send you our temple in the Blue Valley as a MONK." }) },
	{ npc = "Ambassador Manop", say = "yes", expect = "You are now a pilgrim on the Three-Fold Path. Welcome to the Blue Valley, seeker." },
	{ act = function(t, bot)
		stopRecordingSendOff()
		saved.sentOff = true
		t.check(log.teleports[1] == VALLEY_ARRIVAL and log.smuggling == 1 and bot:getTown():getId() == TOWNS_LIST.THAIS, "the send-off: to the Blue Valley, the Dawnport items taken, the town Thais")
		local items = 0
		for _, id in ipairs({ 50195, 50171, 50257 }) do
			items = items + ((bot:getItemCount(id) > (saved.items[id] or 0)) and 1 or 0)
		end
		t.check(items == 3, "the monk's first items: harmony amulet, jo staff, plain monk robe (" .. items .. "/3)")
		local text = questLog(bot)
		t.check(bot:getStorageValue(S.Missions.TreeFoldPath) == 2 and T.count(bot) == 1 and text and text:find("Shrines honoured: 1/11", 1, true), "on the path, the Dawnport shrines the first of eleven (" .. tostring(text) .. ")")
	end, label = "after the send-off" },
	-- the Blue Valley
	{ npc = "Enpa-Deia Pema", say = "hi", expect = "Harmony, friend. Allow me to welcome you in the {Blue Valley}." },
	{ npc = "Enpa-Deia Pema", say = "pilgrimage", expect = contains({ "You are an initiate of the Merudri, inducted and on the Three-Fold Path. You have visited the first of the shrines and embraced 'darkness'. ...", "The next step, embracing 'guidance', will lead you near the bustling city of Thais. Travel there by using one of the guardian statues dotting the valley, like the ones just over there." }) },
	{ npc = "Enpa-Deia Pema", say = "healing", expect = "You do not need any healing right now." },
	{ act = function(t, bot)
		-- the ten shrines, each first out of order or too early
		local attack = {}
		for index, shrine in ipairs(T.SHRINES) do
			local countBefore = T.count(bot)
			if index < #T.SHRINES then
				local got = useShrine(t, bot, index + 1, 1000)
				t.check(has(got, "The Three-Fold Path dictates the order") and T.count(bot) == countBefore, shrine.name .. ": the next shrine (" .. T.SHRINES[index + 1].name .. ") first is refused")
			end
			if shrine.level > 6 then
				local got = useShrine(t, bot, index, shrine.level - 1)
				t.check(has(got, "The Three-Fold Path dictates the order") and T.count(bot) == countBefore, shrine.name .. ": refused at level " .. (shrine.level - 1))
			end
			local items = {}
			for _, id in ipairs(ITEMS) do
				items[id] = bot:getItemCount(id)
			end
			local expBefore = #log.exp
			local got = useShrine(t, bot, index, shrine.level)
			local honoured = has(got, string.format("You honour the ways of the Merudri at the shrine of %s.", shrine.name))
			local item = not shrine.item or bot:getItemCount(shrine.item) == items[shrine.item] + 1
			local spell = not shrine.spell or bot:hasLearnedSpell(shrine.spell)
			local exp = log.exp[expBefore + 1] == shrine.exp
			local count = index < #T.SHRINES and T.count(bot) == index + 1 or (T.count(bot) == 10 and bot:getStorageValue(S.Missions.TreeFoldPath) == T.MISSION.ALL_HONOURED)
			attack[#attack + 1] = tostring(bot:kv():get(T.ATTACK_KV) or 0)
			t.check(honoured and item and spell and exp and count, string.format("%s at level %d: honoured %s, %s %s, %d experience (%s), count %d", shrine.name, shrine.level, tostring(honoured), shrine.item and "item" or "spell", tostring(item and spell), log.exp[expBefore + 1] or -1, tostring(exp), T.count(bot)))
			if index == 1 then
				saved.afterGuidance = true
			end
		end
		t.check(table.concat(attack, ",") == "0,0,1,2,3,4,5,5,5,5", "the basic-attack bonus after each shrine: " .. table.concat(attack, ","))
		local total = 0
		for _, amount in ipairs(log.exp) do
			total = total + amount
		end
		t.check(total == 847800 + 50, "the experience: 50 on Dawnport and 847,800 on the path (" .. total .. ")")
		t.check(bot:hasAchievement(T.ACHIEVEMENT) and log.titles[1] == 95 and #log.titles == 1, "Eternity: the achievement Hope of the Merudri and the title 95, Pensive Wanderer (titles " .. table.concat(log.titles, ",") .. ")")
		local text, completed = questLog(bot)
		t.check(text and text:find("Return to Enpa-Deia Pema in the Blue Valley", 1, true) and text:find("11/11", 1, true) and not completed, "the Quest Log after the tenth: report to Pema, 11/11 (" .. tostring(text) .. ")")
		t.check(bot:getStorageValue(S.ShrinesCount) == 10, "no Wheel of Destiny points before the report (ShrinesCount 10, the engine gives them at 11)")
		local got = useShrine(t, bot, #T.SHRINES, 1000)
		t.check(has(got, "The Three-Fold Path dictates the order") and #log.titles == 1, "Eternity again: refused")
	end, label = "the ten shrines" },
	{ npc = "Enpa-Deia Pema", say = "hi", expect = "Harmony, friend." },
	{ npc = "Enpa-Deia Pema", say = "pilgrimage", expect = "You are a monk of the Merudri, enlightened and beyond the Three-Fold Path. You have visited all of our ancestral shrines and embraced eternity. The Enpa will see you now." },
	{ act = function(t, bot)
		local text, completed, name = questLog(bot)
		t.check(bot:getStorageValue(S.ShrinesCount) == 11 and bot:getStorageValue(S.Missions.TreeFoldPath) == T.MISSION.DONE, "the report: ShrinesCount 11 (the 10 Wheel of Destiny points), the path done")
		t.check(completed and name == "The Three-Fold Path (completed)" and text and text:find("walked the Three-Fold Path", 1, true), "the Quest Log: The Three-Fold Path completed (" .. tostring(text) .. ")")
		-- the login sync: a monk's bonus is his shrines' five, whatever the key held (Canary set 10)
		bot:kv():set(T.ATTACK_KV, 10)
		T.onLogin(bot)
		t.check(bot:kv():get(T.ATTACK_KV) == 5, "at login a monk's basic-attack bonus is his shrines' (10 -> " .. tostring(bot:kv():get(T.ATTACK_KV)) .. ")")
		-- an old finisher (the old script set ShrinesCount 11 at the tenth shrine and gave no achievement or title; the
		-- review): the login finishes the path and gives both, and a second login gives nothing again
		-- (the engine sends "You earned the achievement ..." itself, past the Lua sendTextMessage: the points tell)
		bot:removeAchievement(T.ACHIEVEMENT)
		log.titles = {}
		bot:setStorageValue(S.Missions.TreeFoldPath, T.MISSION.PATH)
		local points = bot:getAchievementPoints()
		T.onLogin(bot)
		t.check(bot:getStorageValue(S.Missions.TreeFoldPath) == T.MISSION.DONE and bot:hasAchievement(T.ACHIEVEMENT) and bot:getAchievementPoints() == points + 2 and log.titles[1] == 95, string.format("an old finisher at login: the path done, Hope of the Merudri (%+d points) and the title 95 (titles %s)", bot:getAchievementPoints() - points, table.concat(log.titles, ",")))
		points = bot:getAchievementPoints()
		T.onLogin(bot)
		t.check(bot:getAchievementPoints() == points and #log.titles == 1, string.format("a second login: nothing given again (achievement points %d -> %d)", points, bot:getAchievementPoints()))
		-- Pema heals: 65 health and harmful conditions
		local hurt = bot:getHealth() - 30
		bot:addHealth(-hurt)
		local healed = T.heal(bot)
		t.check(healed and bot:getHealth() == 65, "Pema's healing: a pilgrim at 30 health is healed to 65 (" .. bot:getHealth() .. ")")
		bot:addHealth(bot:getMaxHealth())
	end, label = "after the report" },
	{ npc = "Enpa-Deia Pema", say = "pilgrimage", expect = "You are a monk of the Merudri, enlightened and beyond the Three-Fold Path." },
	{ npc = "Enpa Rudra", say = "hi", expect = "I welcome you, monk. Now that you have been brought here, tell me what you seek in this most sacred place." },
	{ npc = "Enpa Rudra", say = "pilgrimage", expect = false },
	{ npc = "Enpa Rudra", say = "valley", expect = false },
	{ npc = "Enpa Rudra", say = "dhar-enpa", expect = { "There comes a time when an Enpa reaches the utmost {level} of harmony, enlightenment and control." } },
	{ npc = "Dhar-Enpa Rahng", say = "hi", expect = "Welcome, monk. This is not your place to be." },
	{ npc = "Dhar-Enpa Rahng", say = "blue valley", expect = "This valley has been my home and will be for the foreseeable time." },
	-- a knight's pilgrimage
	{ act = function(t, bot)
		bot:setVocation(saved.vocation)
		for _, key in ipairs({ S.QuestLine, S.ShrinesCount, S.Missions.TreeFoldPath }) do
			bot:setStorageValue(key, -1)
		end
		log.titles = {} -- (the knight's own record from here on)
		t.check(not T.isMonk(bot) and questLog(bot) == nil, "a knight who never started")
	end, label = "the knight" },
	{ npc = "Enpa-Deia Pema", say = "hi", expect = "Harmony, friend." },
	{ npc = "Enpa-Deia Pema", say = "pilgrimage", expect = "Every warrior monk is taking on the Three-Fold Path at least once. It is difficult and full of deprivation but has to be undergone. Everyone can visit the shrines to honour the legacy of the Merudri." },
	{ act = function(t, bot)
		local text = questLog(bot)
		t.check(T.count(bot) == 1 and text and text:find("Shrines honoured: 1/11", 1, true), "Pema started the path: 1/11 (" .. tostring(text) .. ")")
	end, label = "started by Pema" },
	{ npc = "Enpa-Deia Pema", say = "pilgrimage", expect = contains({ "Every warrior monk is taking on the Three-Fold Path at least once.", "The next step, embracing 'guidance', will lead you near the bustling city of Thais." }) },
	{ act = function(t, bot)
		local items = bot:getItemCount(50267)
		local before = #log.exp
		local got = useShrine(t, bot, 1, 6)
		t.check(has(got, "at the shrine of Guidance.") and log.exp[before + 1] == 300 and bot:getItemCount(50267) == items and T.count(bot) == 2, "a knight at Guidance: 300 experience, no boots (a monk's reward), 2/11")
		t.check((bot:kv():get(T.ATTACK_KV) or 0) == 5, "a knight's shrines leave the basic-attack key alone")
	end, label = "the knight at Guidance" },
	{ npc = "Enpa-Deia Pema", say = "pilgrimage", expect = contains({ "You are an initiate of the Merudri, inducted and on the Three-Fold Path. You have visited the second of the shrines and embraced 'guidance'. ...", "The next step, embracing 'tranquillity', will lead you to the south of Thais, away from the city." }) },
	{ act = function(t, bot)
		-- straight to the tenth (the others as before): the knight's report
		bot:setStorageValue(S.ShrinesCount, 10)
		local before = #log.exp
		local got = useShrine(t, bot, 10, 275)
		t.check(has(got, "at the shrine of Eternity.") and log.exp[before + 1] == 500000 and bot:getStorageValue(S.Missions.TreeFoldPath) == T.MISSION.ALL_HONOURED and log.titles[1] == 95 and #log.titles == 1, "a knight at Eternity: 500,000 experience, the title, report to Pema")
	end, label = "the knight at Eternity" },
	{ npc = "Enpa-Deia Pema", say = "pilgrimage", expect = "You have honoured our legacy and the ways of our ancestors. On behalf of all Merudri I want to express my respect and thank you, venerable traveller." },
	{ act = function(t, bot)
		t.check(bot:getStorageValue(S.ShrinesCount) == 11 and bot:getStorageValue(S.Missions.TreeFoldPath) == T.MISSION.DONE, "the knight's report: ShrinesCount 11 (the engine gives every vocation the points, c09)")
	end, label = "the knight's report" },
}

return function(t)
	QW.run(t, {
		npcs = { ["Ambassador Manop"] = MANOP, ["Enpa-Deia Pema"] = PEMA, ["Enpa Rudra"] = RUDRA, ["Dhar-Enpa Rahng"] = RAHNG },
		steps = steps,
		setup = function(t, bot)
			saved = { storages = {}, items = {}, spells = {}, vocation = bot:getVocation():getId(), town = bot:getTown():getId(), kv = {} }
			for _, key in ipairs(KEYS) do
				saved.storages[key] = bot:getStorageValue(key)
				bot:setStorageValue(key, -1)
			end
			for _, id in ipairs(ITEMS) do
				saved.items[id] = bot:getItemCount(id)
			end
			for _, name in ipairs(SPELLS) do
				saved.spells[name] = bot:hasLearnedSpell(name)
			end
			saved.achievement = bot:hasAchievement(T.ACHIEVEMENT)
			for _, key in ipairs({ T.ATTACK_KV, "blue-valley-destination" }) do
				-- false = no key (to remove at the end); not "value == nil and false or value", which is always nil
				local value = bot:kv():get(key)
				if value == nil then
					saved.kv[key] = false
				else
					saved.kv[key] = value
				end
			end
			saved.health = bot:getHealth()
			recordRewards(bot)
			recordSendOff(bot)
			bot:setVocation(MONK)
		end,
		finish = function(t, bot)
			stopRecording()
			unfakeLevel()
			stopRecordingSendOff()
			bot:setVocation(saved.vocation)
			bot:setTown(Town(saved.town))
			for key, value in pairs(saved.storages) do
				bot:setStorageValue(key, value)
			end
			for key, value in pairs(saved.kv) do
				if value == false then
					bot:kv():remove(key)
				else
					bot:kv():set(key, value)
				end
			end
			for id, count in pairs(saved.items) do
				local now = bot:getItemCount(id)
				if now > count then
					bot:removeItem(id, now - count)
				end
			end
			for name, known in pairs(saved.spells) do
				if not known and bot:hasLearnedSpell(name) then
					bot:forgetSpell(name)
				end
			end
			if not saved.achievement and bot:hasAchievement(T.ACHIEVEMENT) then
				bot:removeAchievement(T.ACHIEVEMENT)
			end
			AFT.forgetTracker(bot, "The Way of the Monk")
			bot:addHealth(bot:getMaxHealth())
			local wrong = {}
			for id, count in pairs(saved.items) do
				if bot:getItemCount(id) ~= count then
					wrong[#wrong + 1] = id .. ":" .. bot:getItemCount(id)
				end
			end
			t.check(#wrong == 0 and bot:getVocation():getId() == saved.vocation and bot:getTown():getId() == saved.town, "the bot is as before (vocation, town, items)" .. (#wrong > 0 and (": " .. table.concat(wrong, " ")) or ""))
		end,
	})
end
