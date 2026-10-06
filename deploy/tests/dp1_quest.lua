-- The Dawnport Quest end to end (P0-A2 Dawnport start, quest lane 1, 2026-10-05; truth sheet
-- deploy/quests/truth/dawnport-quest.md). Bot Tester 1 does Mr Morris' seven errands through the quest's own code:
--   the amulet: the offer, a dig before it (nothing), the dig on TibiaWiki's square (math.random fixed: the amulet), the
--     report (two messages) and his answer afterwards;
--   the log book: a stray torn log book is "not readable", the book from the trolls' chest (its real handler) is taken;
--   the herb: the Dawnfire herb plant (its real handler, TibiaWiki's message), the report, the answer afterwards;
--   the dorm key: Woblin's precious, reward and Old Nasty (no / yes / not caught), the fishing at his pond (the real
--     fishing handler, math.random fixed), the key on the dormitory door (the real key door handler), the second key in
--     the drawers (the real chest handler), Mr Morris takes every key 0010 the player carries;
--   the three kill tasks: the death events sit on the creature types; a task starts with the first kill (its real
--     handler with the bot as killer, no creature dies: no Bestiary, experience or proficiency change), counts to 20,
--     is paid once, and the answers before, while and after;
--   the legion helmet answer before and after the Sanctuary of the Lizard God.
-- Every CipSoft line is compared with deploy/n3/src/dawnport (the s2ward transcripts and quest-steps.txt); the Quest Log
-- (Game's own mission name and text) is checked at the steps. Mr Morris' raw storages 14898-14900 (the daily reward's)
-- must stay as they were. Puts back: every Dawnport storage, the items, the gold, the fishing skill, the door, the KV,
-- the quest tracker and its place.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 150 dp1_quest
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local SRC = os.getenv("TIBIAOT_TEST_DIR") .. "/../n3/src/dawnport/"

local DP = Storage.Quest.U10_55.Dawnport
local KEY_STORAGE = Storage.Quest.Key.ID0010
local GOLD, AMULET, LOG_BOOK, OLD_NASTY, DORM_KEY, WORM, SHOVEL, ROD = 3031, 21379, 21378, 21402, 21392, 3492, 3457, 3483
local ITEMS = { GOLD, AMULET, LOG_BOOK, OLD_NASTY, DORM_KEY, WORM, SHOVEL, ROD, 21395, 21396, 21397, 3578 }
local KEYS = { KEY_STORAGE }
for _, v in pairs(DP) do
	KEYS[#KEYS + 1] = v
end
local DAILY = { 14897, 14898, 14899, 14900, 14901, 14902, 14903 }

local MORRIS, WOBLIN = Position(32071, 31897, 4), Position(31987, 31883, 8)
local DIG = Position(32089, 31937, 7)
local LOG_CHEST, DRAWERS, DOOR, HERB = Position(32059, 31800, 10), Position(32068, 31895, 3), Position(32067, 31896, 3), Position(32028, 31882, 7)
local POND = Position(31984, 31886, 8)
local SPOT = Position(32312, 32122, 7) -- outside the Thais temple: no protection zone

-- CipSoft's lines from deploy/n3/src/dawnport, compared with the keyword braces ({reward}) taken out
local DPT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/dp_lib.lua")
local src, exact = DPT.src, DPT.exact
local M, W, Q = "Mr_Morris.txt", "Woblin.txt", "quest-steps.txt"
local L = {
	greet = src(M, "Mr Morris", "Welcome, young"),
	mission = src(M, "Mr Morris", "Hm. Well, you look"),
	fetch = src(M, "Mr Morris", "There's three things"),
	kill = src(M, "Mr Morris", "Well, those monsters"),
	amuletOffer = src(Q, "Mr Morris", "One of our ...less"),
	amuletYes = src(Q, "Mr Morris", "Wonderful. I don't"),
	amuletDone = src(Q, "Mr Morris", "Ah, you found the amulet"),
	amuletAfter = src(M, "Mr Morris", "Yes, the engravings"),
	logOffer = src(Q, "Mr Morris", "The first log book"),
	logYes = src(Q, "Mr Morris", "Good. The logbook"),
	logStray = src(Q, "Mr Morris", "Hm, not readable"),
	logDone = src(Q, "Mr Morris", "Ah, yes, that's it!"),
	logAfter = src(M, "Mr Morris", "I have begun retrieving"),
	herbOffer = src(Q, "Mr Morris", "Some of those salamanders"),
	herbYes = src(Q, "Mr Morris", "Splendid. Those Dawnfire"),
	herbDone = src(Q, "Mr Morris", "Ah, wonderful. Freshly"),
	herbAfter = src(M, "Mr Morris", "Thanks, that bushel"),
	keyOffer = src(Q, "Mr Morris", "This is an undercover"),
	keyYes = src(Q, "Mr Morris", "Good. Just chat"),
	keyReport = src(Q, "Mr Morris", "Ah, you're here to report"),
	keyDone = src(Q, "Mr Morris", "The key to the dormitory!"),
	keyAfter = src(M, "Mr Morris", "Well, it's a good thing"),
	goblinOffer = src(Q, "Mr Morris", "Footmen of the muglex"),
	taskYes = src(Q, "Mr Morris", "Good. Killing 20"),
	taskDone = src(Q, "Mr Morris", "Ah, very good job"),
	trollAfter = src(M, "Mr Morris", "You have slain 20"),
	goblinAfter = src(M, "Mr Morris", "Yes, what about them?"),
	minoAfter = src(M, "Mr Morris", "We don't require"),
	legionBefore = src(Q, "Mr Morris", "You ask after a legion"),
	legionAfter = src(M, "Mr Morris", "Ah, you found a legion"),
	woblinGreet = src(W, "Woblin", "Hi there human!"),
	precious = src(Q, "Woblin", "Me not give key!"),
	reward = src(W, "Woblin", "Me good angler"),
	fish = src(W, "Woblin", "Fish good."),
	nasty = src(W, "Woblin", "You bring me Old Nasty?"),
	nastyNo = src(W, "Woblin", "No waste time"),
	nastyYes = src(Q, "Woblin", "You did it!"),
	nastyNot = src(W, "Woblin", "You have not Old Nasty!"),
	lostKey = src(Q, "Woblin", "Lost what? Key?"),
}
-- ours (no source has them; LAUNCH-PLAN: the owner's list of lines to confirm)
L.trollOffer = "Mountain trolls roam all over the island and ambush anyone who strays too far from the outpost. Our scouts can hardly set foot outside anymore! ... I will reward you if you kill 20 mountain trolls. Would you do that?"
L.trollNotYet = "Come back when you have slain 20 mountain trolls!"
L.minoNotYet = "Come back when you have slain 20 minotaur bruisers!"

local saved
local questId = Game.getQuestIdByName("Dawnport")

local function mission(bot, index)
	return Player.getMissionName(bot, questId, index), Player.getMissionDescription(bot, questId, index), Player.missionIsStarted(bot, questId, index)
end
local function logIs(t, bot, index, name, text)
	local n, d, started = mission(bot, index)
	t.check(started and n == name and d == text, string.format('Quest Log mission %d: "%s": "%s" (shown %s)', index, tostring(n), tostring(d), tostring(started)))
end

-- calls fn with math.random(n) answering `value`; every other call goes through unchanged
local function withRandom(value, fn)
	local real = math.random
	math.random = function(...)
		if select("#", ...) == 1 then
			return value
		end
		return real(...)
	end
	local ok, a, b = pcall(fn)
	math.random = real
	if not ok then
		error(a)
	end
	return a, b
end

local function handler(t, path, kind)
	for _, object in ipairs(t.capture(path)) do
		if object.kind == kind then
			return object
		end
	end
end

local capture

local steps = {
	{ npc = "Mr Morris", say = "hi", expect = exact(L.greet) },
	{ npc = "Mr Morris", say = "mission", expect = exact(L.mission) },
	{ npc = "Mr Morris", say = "fetch", expect = exact(L.fetch) },
	{ npc = "Mr Morris", say = "kill", expect = exact(L.kill) },
	-- the amulet
	{
		label = "no amulet before the errand",
		act = function(t, bot)
			local shovel = bot:addItem(SHOVEL, 1)
			local ret = withRandom(1, function()
				return onUseShovel(bot, shovel, bot:getPosition(), Tile(DIG):getGround(), DIG, false)
			end)
			t.check(ret == false and bot:getItemCount(AMULET) == 0, "digging at the amulet's square before the errand finds nothing (" .. tostring(ret) .. ")")
		end,
	},
	{ npc = "Mr Morris", say = "amulet", expect = exact(L.amuletOffer) },
	{ npc = "Mr Morris", say = "yes", expect = exact(L.amuletYes) },
	{
		label = "the amulet",
		act = function(t, bot)
			logIs(t, bot, 2, "The Lost Amulet", "Mr Morris tasked you to find an ancient amulet that was lost somewhere on Dawnport - probably next to a corpse somewhere.")
			local shovel = bot:getItemById(SHOVEL, true)
			capture.clear()
			withRandom(1, function()
				return onUseShovel(bot, shovel, bot:getPosition(), Tile(DIG):getGround(), DIG, false)
			end)
			t.check(bot:getItemCount(AMULET) == 1 and bot:getStorageValue(DP.TheLostAmulet) == 2, string.format("the dig on TibiaWiki's square (32089,31937,7) gives the strange amulet (%d, state %d)", bot:getItemCount(AMULET), bot:getStorageValue(DP.TheLostAmulet)))
			t.check(capture.messages[1] == "You have found an ancient amulet. Strange engravings cover it. Maybe Morris can make them out.", "its message: " .. tostring(capture.messages[1]))
			logIs(t, bot, 2, "The Lost Amulet", "Come back to Mr Morris.")
			saved.gold1 = bot:getItemCount(GOLD)
		end,
	},
	{ npc = "Mr Morris", say = "amulet", expect = exact(L.amuletDone) },
	{
		label = "the amulet's reward",
		act = function(t, bot)
			t.check(bot:getItemCount(GOLD) == saved.gold1 + 50 and bot:getItemCount(AMULET) == 0 and bot:getStorageValue(DP.TheLostAmulet) == 3, string.format("50 gold for the amulet, which he keeps (gold +%d, amulets %d)", bot:getItemCount(GOLD) - saved.gold1, bot:getItemCount(AMULET)))
			logIs(t, bot, 2, "The Lost Amulet (completed)", "Mr Morris thanks you for the help.")
		end,
	},
	{ npc = "Mr Morris", say = "amulet", expect = exact(L.amuletAfter) },
	-- the log book
	{ npc = "Mr Morris", say = "log book", expect = exact(L.logOffer) },
	{ npc = "Mr Morris", say = "yes", expect = exact(L.logYes) },
	{
		label = "a stray torn log book",
		act = function(t, bot)
			logIs(t, bot, 3, "The Stolen Log Book", "Mr Morris urged you to find a log book that was stolen by trolls.")
			bot:addItem(LOG_BOOK, 1)
		end,
	},
	{ npc = "Mr Morris", say = "log book", expect = exact(L.logStray) },
	{
		label = "the trolls' chest",
		act = function(t, bot)
			bot:removeItem(LOG_BOOK, 1)
			local chest = Tile(LOG_CHEST):getItemById(2472)
			t.check(chest and chest:getUniqueId() == 6007, "the trolls' chest (32059,31800,10) carries uid 6007")
			capture.clear()
			handler(t, "data-otservbr-global/scripts/actions/system/quest_reward_common.lua", "Action").onUse(bot, chest, LOG_CHEST, nil, LOG_CHEST, false)
			t.check(bot:getItemCount(LOG_BOOK) == 1 and bot:getStorageValue(DP.TornLogBook) == 1, "the chest gives the torn log book: " .. tostring(capture.messages[1]))
			saved.gold2 = bot:getItemCount(GOLD)
		end,
	},
	{ npc = "Mr Morris", say = "log book", expect = exact(L.logDone) },
	{
		label = "the log book's reward",
		act = function(t, bot)
			t.check(bot:getItemCount(GOLD) == saved.gold2 + 50 and bot:getItemCount(LOG_BOOK) == 0 and bot:getStorageValue(DP.TheStolenLogBook) == 2, "50 gold for the log book, which he keeps")
			logIs(t, bot, 3, "The Stolen Log Book (completed)", "Mr Morris thanks you for the help.")
		end,
	},
	{ npc = "Mr Morris", say = "book", expect = exact(L.logAfter) },
	-- the herb
	{ npc = "Mr Morris", say = "herbs", expect = exact(L.herbOffer) },
	{ npc = "Mr Morris", say = "yes", expect = exact(L.herbYes) },
	{
		label = "the Dawnfire herb plant",
		act = function(t, bot)
			logIs(t, bot, 4, "The Rare Herb", "Mr Morris needs the rare Dawnfire herb harvested and brought to him. It grows on gray sand only, he said.")
			local plant = Tile(HERB):getItemById(21377)
			t.check(plant and plant:getUniqueId() == 40027, "the Dawnfire herb plant (32028,31882,7) carries uid 40027")
			capture.clear()
			handler(t, "data-otservbr-global/scripts/quests/dawnport/actions_the_rare_herb.lua", "Action").onUse(bot, plant, HERB, nil, HERB, false)
			t.check(bot:getStorageValue(DP.TheRareHerb) == 2 and capture.messages[1] == "You harvested some of the herb's flower buds. Bring them to Morris for a reward.", "TibiaWiki's message: " .. tostring(capture.messages[1]))
			logIs(t, bot, 4, "The Rare Herb", "Come back to Mr Morris.")
			saved.gold3 = bot:getItemCount(GOLD)
		end,
	},
	{ npc = "Mr Morris", say = "herb", expect = exact(L.herbDone) },
	{
		label = "the herb's reward",
		act = function(t, bot)
			t.check(bot:getItemCount(GOLD) == saved.gold3 + 50 and bot:getStorageValue(DP.TheRareHerb) == 3, "50 gold for the herbs")
		end,
	},
	{ npc = "Mr Morris", say = "herbs", expect = exact(L.herbAfter) },
	-- the dorm key
	{ npc = "Mr Morris", say = "key", expect = exact(L.keyOffer) },
	{ npc = "Mr Morris", say = "yes", expect = exact(L.keyYes) },
	{
		label = "the dorm key's first state",
		act = function(t, bot)
			logIs(t, bot, 5, "The Dorm Key", "The key to the adventurer's dormitory has disappeared. Maybe you can find it. Ask around to find out who was the last to have seen it.")
		end,
	},
	{ npc = "Woblin", say = "hi", expect = exact(L.woblinGreet) },
	{ npc = "Woblin", say = "key", expect = exact(L.precious) },
	{ npc = "Woblin", say = "precious", expect = exact(L.precious) },
	{ npc = "Woblin", say = "reward", expect = exact(L.reward) },
	{ npc = "Woblin", say = "fish", expect = exact(L.fish) },
	{ npc = "Woblin", say = "old nasty", expect = exact(L.nasty) },
	{ npc = "Woblin", say = "yes", expect = exact(L.nastyNot) },
	{
		label = "Old Nasty",
		act = function(t, bot)
			logIs(t, bot, 5, "The Dorm Key", "Use the fishing rod in the nearby lake to fish Old Nasty.")
			local rod = bot:addItem(ROD, 1)
			bot:addItem(WORM, 2)
			local water = Tile(POND):getGround()
			t.check(water and water:getId() == 21414, "Woblin's pond (31984,31886,8) is shallow water 21414")
			capture.clear()
			withRandom(100, function()
				handler(t, "data-otservbr-global/scripts/actions/other/fishing.lua", "Action").onUse(bot, rod, bot:getPosition(), water, POND, false)
			end)
			t.check(bot:getItemCount(OLD_NASTY) == 1 and bot:getStorageValue(DP.TheDormKey) == 3 and bot:getItemCount(WORM) == 1, "a worm on the pond catches Old Nasty")
			t.check(capture.messages[1] == "With a giant splash, you heave an enormous fish out of the water.", "its message first: " .. tostring(capture.messages[1]))
			logIs(t, bot, 5, "The Dorm Key", "Come back to Woblin with Old Nasty.")
		end,
	},
	{ npc = "Woblin", say = "hi", expect = exact(L.woblinGreet) },
	{ npc = "Woblin", say = "old nasty", expect = exact(L.nasty) },
	{ npc = "Woblin", say = "no", expect = exact(L.nastyNo) },
	{ npc = "Woblin", say = "old nasty", expect = exact(L.nasty) },
	{ npc = "Woblin", say = "yes", expect = exact(L.nastyYes) },
	{
		label = "Woblin's key",
		act = function(t, bot)
			local key = bot:getItemById(DORM_KEY, true)
			t.check(key and key:getActionId() == KEY_STORAGE and bot:getItemCount(OLD_NASTY) == 0 and bot:getStorageValue(DP.TheDormKey) == 4, "Old Nasty for the key 0010 (action id " .. tostring(key and key:getActionId()) .. ")")
			logIs(t, bot, 5, "The Dorm Key", "Come back to Mr Morris with Key 0010.")
		end,
	},
	{ npc = "Woblin", say = "key", expect = exact(L.lostKey) },
	{ npc = "Woblin", say = "precious", expect = false },
	{ npc = "Woblin", say = "old nasty", expect = exact(L.nasty) },
	{ npc = "Woblin", say = "yes", expect = exact(L.nastyNot) },
	{
		label = "the dormitory",
		act = function(t, bot)
			local door = Tile(DOOR):getItemById(9560)
			t.check(door and door:getActionId() == KEY_STORAGE, "the dormitory door (32067,31896,3) is locked with action id 103")
			local key = bot:getItemById(DORM_KEY, true)
			handler(t, "data/scripts/actions/doors/key_door.lua", "Action").onUse(bot, key, bot:getPosition(), door, DOOR, false)
			local open = Tile(DOOR):getItemById(9562)
			t.check(open ~= nil and open:getActionId() == KEY_STORAGE, "Woblin's key opens it")
			local drawers = Tile(DRAWERS):getItemById(2434)
			t.check(drawers and drawers:getUniqueId() == 5027, "the drawers (32068,31895,3) carry uid 5027")
			capture.clear()
			handler(t, "data-otservbr-global/scripts/actions/system/quest_reward_common.lua", "Action").onUse(bot, drawers, DRAWERS, nil, DRAWERS, false)
			t.check(bot:getItemCount(DORM_KEY) == 2 and bot:getStorageValue(KEY_STORAGE) == 1, "the drawers hold a second key 0010: " .. tostring(capture.messages[1]))
			saved.gold4 = bot:getItemCount(GOLD)
		end,
	},
	{ npc = "Mr Morris", say = "hi", expect = exact(L.greet) },
	{ npc = "Mr Morris", say = "key", expect = exact(L.keyReport) },
	{ npc = "Mr Morris", say = "yes", expect = exact(L.keyDone) },
	{
		label = "the key's reward",
		act = function(t, bot)
			t.check(bot:getItemCount(GOLD) == saved.gold4 + 50 and bot:getItemCount(DORM_KEY) == 0 and bot:getStorageValue(DP.TheDormKey) == 5, "50 gold; he takes both keys (TibiaWiki), keys left " .. bot:getItemCount(DORM_KEY))
			logIs(t, bot, 5, "The Dorm Key (completed)", "Mr Morris thanks you for the help.")
		end,
	},
	{ npc = "Mr Morris", say = "key", expect = exact(L.keyAfter) },
	-- the kill tasks
	{ npc = "Mr Morris", say = "trolls", expect = exact(L.trollOffer) },
	{ npc = "Mr Morris", say = "no", expect = false },
	{ npc = "Mr Morris", say = "goblins", expect = exact(L.goblinOffer) },
	{ npc = "Mr Morris", say = "yes", expect = exact(L.taskYes) },
	{
		label = "the kills",
		act = function(t, bot)
			t.check(bot:getStorageValue(DP.MorrisGoblin) == 1 and bot:getStorageValue(DP.MorrisGoblinCount) == 0, "the goblin task taken")
			logIs(t, bot, 7, "Task: The Goblin Slayer", "You already hunted 0/20 Muglex Clan Footmen.")
			local scripts = {
				{ "Mountain Troll", "MorrisTrollDeath", "creaturescripts_troll_kill.lua" },
				{ "Muglex Clan Footman", "MorrisGoblinDeath", "creaturescripts_goblin_kill.lua" },
				{ "Minotaur Bruiser", "MorrisMinotaurDeath", "creaturescripts_minotaur_kill.lua" },
			}
			local kill = {}
			for _, s in ipairs(scripts) do
				local monster = Game.createMonster(s[1], Position(SPOT.x + 1, SPOT.y, SPOT.z), false, true)
				local has = false
				for _, name in ipairs(monster and monster:getEvents(CREATURE_EVENT_DEATH) or {}) do
					has = has or name == s[2]
				end
				if monster then
					monster:remove()
				end
				t.check(has, string.format('a %s carries the death event "%s"', s[1], s[2]))
				kill[s[1]] = handler(t, "data-otservbr-global/scripts/quests/dawnport/" .. s[3], "CreatureEvent")
			end
			-- the bot as the killer of a stand-in (no creature dies)
			kill["Mountain Troll"].onDeath({}, nil, bot, bot)
			t.check(bot:getStorageValue(DP.MorriskTroll) == 1 and bot:getStorageValue(DP.MorrisTrollCount) == 1, "the first mountain troll starts the troll task without Mr Morris (count 1)")
			logIs(t, bot, 6, "Task: A Toll on Trolls", "You already hunted 1/20 Mountain Trolls.")
			kill["Muglex Clan Footman"].onDeath({}, nil, bot, bot)
			t.check(bot:getStorageValue(DP.MorrisGoblinCount) == 1, "a footman counts")
			bot:setStorageValue(DP.MorrisGoblinCount, 19)
			kill["Muglex Clan Footman"].onDeath({}, nil, bot, bot)
			kill["Muglex Clan Footman"].onDeath({}, nil, bot, bot)
			t.check(bot:getStorageValue(DP.MorrisGoblinCount) == 20, "the count stops at 20 (" .. bot:getStorageValue(DP.MorrisGoblinCount) .. ")")
			logIs(t, bot, 7, "Task: The Goblin Slayer", "You already hunted 20/20 Muglex Clan Footmen.")
			kill["Minotaur Bruiser"].onDeath({}, nil, bot, bot)
			t.check(bot:getStorageValue(DP.MorrisMinos) == 1 and bot:getStorageValue(DP.MorrisMinosCount) == 1, "the first minotaur bruiser starts its task too")
			saved.gold5 = bot:getItemCount(GOLD)
		end,
	},
	{ npc = "Mr Morris", say = "goblins", expect = exact(L.taskDone) },
	{
		label = "the goblin task's reward",
		act = function(t, bot)
			t.check(bot:getItemCount(GOLD) == saved.gold5 + 50 and bot:getStorageValue(DP.MorrisGoblin) == 2, "50 gold for the goblins")
			logIs(t, bot, 7, "Task: The Goblin Slayer (completed)", "Mr Morris thanks you for the help.")
		end,
	},
	{ npc = "Mr Morris", say = "goblin", expect = exact(L.goblinAfter) },
	{ npc = "Mr Morris", say = "trolls", expect = exact(L.trollNotYet) },
	{
		label = "twenty trolls",
		act = function(t, bot)
			bot:setStorageValue(DP.MorrisTrollCount, 20)
			saved.gold6 = bot:getItemCount(GOLD)
		end,
	},
	{ npc = "Mr Morris", say = "trolls", expect = exact(L.taskDone) },
	{ npc = "Mr Morris", say = "troll", expect = exact(L.trollAfter) },
	{ npc = "Mr Morris", say = "minotaur", expect = exact(L.minoNotYet) },
	{
		label = "twenty minotaurs",
		act = function(t, bot)
			t.check(bot:getItemCount(GOLD) == saved.gold6 + 50 and bot:getStorageValue(DP.MorriskTroll) == 2, "50 gold for the trolls")
			bot:setStorageValue(DP.MorrisMinosCount, 20)
			saved.gold7 = bot:getItemCount(GOLD)
		end,
	},
	{ npc = "Mr Morris", say = "minotaurs", expect = exact(L.taskDone) },
	{ npc = "Mr Morris", say = "mino", expect = exact(L.minoAfter) },
	-- the legion helmet (the Sanctuary of the Lizard God)
	{ npc = "Mr Morris", say = "legion", expect = exact(L.legionBefore) },
	{
		label = "the sanctuary found",
		act = function(t, bot)
			t.check(bot:getItemCount(GOLD) == saved.gold7 + 50 and bot:getStorageValue(DP.MorrisMinos) == 2, "50 gold for the minotaurs")
			bot:questKV("legiondawnport"):set("completed", true)
		end,
	},
	{ npc = "Mr Morris", say = "helmet", expect = exact(L.legionAfter) },
	{
		label = "the whole Quest Log",
		act = function(t, bot)
			local names = { "The Lost Amulet", "The Stolen Log Book", "The Rare Herb", "The Dorm Key", "Task: A Toll on Trolls", "Task: The Goblin Slayer", "Task: Plus Minos a Few" }
			local all = true
			for i, name in ipairs(names) do
				local n, d = mission(bot, i + 1)
				all = all and n == name .. " (completed)" and d == "Mr Morris thanks you for the help."
			end
			t.check(all, "all seven errands show (completed) with Mr Morris' thanks")
			for _, key in ipairs(DAILY) do
				t.check(bot:getStorageValue(key) == saved.daily[key], string.format("storage %d (the daily reward's) is unchanged: %d", key, bot:getStorageValue(key)))
			end
		end,
	},
	{ npc = "Mr Morris", say = "bye", expect = exact(src(M, "Mr Morris", "Watch your back")) },
}

return function(t)
	QW.run(t, {
		npcs = { ["Mr Morris"] = MORRIS, Woblin = WOBLIN },
		setup = function(t, bot)
			saved = { storages = {}, daily = {}, items = AFT.snapshot(bot, ITEMS), fishing = { bot:getSkillLevel(SKILL_FISHING), bot:getSkillTries(SKILL_FISHING) }, legion = bot:questKV("legiondawnport"):get("completed") or false }
			for _, key in ipairs(KEYS) do
				saved.storages[key] = bot:getStorageValue(key)
				bot:setStorageValue(key, -1)
			end
			for _, key in ipairs(DAILY) do
				saved.daily[key] = bot:getStorageValue(key)
			end
			local known = bot:kv():scoped("quest-tracker"):get("known-quests")
			saved.knewDawnport = false
			for _, k in ipairs(type(known) == "table" and known or {}) do
				saved.knewDawnport = saved.knewDawnport or tostring(k):match("^(%d+):") == tostring(questId)
			end
			bot:questKV("legiondawnport"):remove("completed")
			-- the Quest Log entry: as the outpost's stairs start it (dawnport_tiles.lua)
			bot:setStorageValue(DP.Questline, 1)
			bot:setStorageValue(DP.GoMain, 1)
			capture = AFT.captureMessages(bot)
		end,
		steps = steps,
		finish = function(t, bot)
			if capture then
				capture.stop()
			end
			for key, value in pairs(saved.storages) do
				bot:setStorageValue(key, value)
			end
			if saved.legion then
				bot:questKV("legiondawnport"):set("completed", saved.legion)
			else
				bot:questKV("legiondawnport"):remove("completed")
			end
			local items = AFT.restoreItems(bot, saved.items)
			if bot:getSkillLevel(SKILL_FISHING) ~= saved.fishing[1] or bot:getSkillTries(SKILL_FISHING) ~= saved.fishing[2] then
				bot:setSkillLevel(SKILL_FISHING, saved.fishing[1], saved.fishing[2])
			end
			local open = Tile(DOOR):getItemById(9562) or Tile(DOOR):getItemById(9561)
			if open then
				open:transform(9560)
			end
			local door = Tile(DOOR):getItemById(9560)
			if not saved.knewDawnport then
				AFT.forgetTracker(bot, "Dawnport")
			end
			local ok = door ~= nil and door:getActionId() == KEY_STORAGE
			for key, value in pairs(saved.storages) do
				ok = ok and bot:getStorageValue(key) == value
			end
			t.check(ok and AFT.restoreItems(bot, saved.items) == "", "the bot, the door and the storages are as before (items put back: " .. (items == "" and "none" or items) .. ")")
		end,
	})
end
