-- The Explorer Society's gates and failure paths (P0-D, quest lane 1, 2026-10-07; truth sheet
-- deploy/quests/truth/the-explorer-society.md): what must NOT happen.
--   a non-member gets no mission (Angus, Lurik, Berenice); a novice gets no journeyman's mission; a box opens only on
--   its mission's step; a hand-in without the item, or with a bought copy before the box (the memory stone), does
--   nothing; the old hand-in word "elven book" is gone; the questline stays at the rank's floor until the rank is done;
--   The New Frontier's "farmine" topics no longer answer the society's questions (Mortimer's "yes" swore a stranger into
--   the spectral dress mission, Angus' "yes" started the joining); the spectral stone from Mortimer's side; the portals
--   without a pearl or before The Astral Portals; The Astral Portals' reward once; Lurik: The Ice Islands Quest first, a
--   mission under way, The Island of Dragons without the scale (no gold); Berenice below relic hunter; Uzgod's
--   excalibug question (N3) does not answer the pickaxe's "yes"; the skull of Ratha paid once. From the adversarial
--   review: a buy-back with no room for coins pays to the bank; Uzgod asks again for the pickaxe after a talk cut short;
--   the society's words with nothing to say never reach Angus' The New Frontier ("Wrong Word."); the ectoplasm
--   container used on nothing.
-- Puts back: the quest's storages, The New Frontier's, items, gold and bank, the achievements, the quest tracker.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 300 es_gates
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local ES_T = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/es_lib.lua")
local S = Storage.Quest.U7_6.ExplorerSociety
local NF = Storage.Quest.U8_54.TheNewFrontier
local DIR = "data-otservbr-global/scripts/quests/the_explorer_society/"

local saved, savedNF
-- (every key checked: a nil in this list would end ipairs early and leave a key unrestored)
local NF_KEYS = { NF.Questline, NF.Mission05.Angus, NF.Mission05.AngusKeyword }
assert(#NF_KEYS == 3, "The New Frontier's storage keys")

local function act(label, fn)
	return { label = label, act = fn }
end

local function talk(npc, say, expect)
	return { npc = npc, say = say, expect = expect }
end

local function is(t, bot, key, want, label)
	local got = bot:getStorageValue(key)
	t.check(got == want, string.format("%s: %s (want %s)", label, tostring(got), tostring(want)))
end

-- how many of this item the bot has more than before the test
local function gained(bot, id)
	return bot:getItemCount(id) - (saved.items[id] or 0)
end

-- sets these mission values (names of S) on the bot
local function set(bot, values)
	for key, value in pairs(values) do
		bot:setStorageValue(S[key] or key, value)
	end
end

local RANKS_DONE = { JoiningTheExplorers = 5, TheIceDelivery = 8, TheButterflyHunt = 17, ThePlantCollection = 26, TheLizardUrn = 29, TheBonelordSecret = 32, TheOrcPowder = 35, TheElvenPoetry = 38, TheMemoryStone = 41, TheRuneWritings = 44 }

return function(t)
	local findings = t.capture(DIR .. "actions_findings.lua")[1]
	local stone = t.capture(DIR .. "actions_stone.lua")[1]
	local portal = t.capture(DIR .. "movements_carvingteleport_port_hope.lua")[1]
	local dragonScript = t.capture(DIR .. "actions_dragon.lua")[1]
	local ectoplasm = t.capture("data-otservbr-global/scripts/quests/others/actions_ectoplasm_container.lua")[1]

	local function openBox(bot, uid)
		local box = ES_T.byUid(ES_T.BOXES[uid], uid)
		return ES_T.messagesOf(bot, function()
			findings.onUse(bot, box, box:getPosition(), nil, box:getPosition(), false)
		end)
	end
	local function teleportsOf(bot, fn)
		local moved
		local real = rawget(Creature, "teleportTo")
		rawset(Creature, "teleportTo", function(self, pos, ...)
			if self:getId() == bot:getId() then
				moved = pos
				return true
			end
			return Creature.teleportTo(self, pos, ...)
		end)
		local ok, err = pcall(fn)
		rawset(Creature, "teleportTo", real)
		if not ok then
			error(err, 2)
		end
		return moved
	end

	QW.run(t, {
		bring = true,
		npcs = ES_T.NPCS,
		setup = function(t, bot)
			saved = ES_T.save(bot)
			saved.spot = bot:getPosition()
			savedNF = {}
			for _, key in ipairs(NF_KEYS) do
				savedNF[key] = bot:getStorageValue(key)
			end
			ES_T.reset(bot)
			bot:setStorageValue(Storage.Quest.U8_0.TheIceIslands.Questline, -1)
			-- Ankrahmun's temple: no NPC within 130 squares (in Thais, Aruda the pickpocket strolled into the bot's talks and took gold)
			local spot = ES_T.quietSpot(Position(33194, 32853, 8))
			t.check(spot ~= nil, "a quiet square in the Ankrahmun temple area")
			if spot then
				bot:teleportTo(spot)
			end
		end,
		finish = function(t, bot)
			for key, value in pairs(savedNF) do
				bot:setStorageValue(key, value)
			end
			local fixed = ES_T.restore(bot, saved, AFT.forgetTracker)
			t.log("put back: " .. (fixed ~= "" and fixed or "nothing else"))
			bot:teleportTo(saved.spot)
		end,
		steps = {
			-- a stranger
			talk("Angus", "hi", "Greetings, what can I do for you?"),
			talk("Angus", "mission", false),
			talk("Angus", "butterfly hunt", false),
			talk("Angus", "pickaxe", false),
			talk("Berenice", "hi", nil),
			talk("Berenice", "mission", false),
			talk("Berenice", "calassa", false),
			act("a stranger who finished The Ice Islands up to Formorgar Mines 3", function(t, bot)
				bot:setStorageValue(Storage.Quest.U8_0.TheIceIslands.Questline, 39)
			end),
			talk("Lurik", "hi", nil),
			talk("Lurik", "mission", "Sorry, I have no mission available."),
			talk("Lurik", "rank", false),
			act("the ectoplasm container used on nothing", function(t, bot)
				local container = bot:addItem(4852, 1)
				local ok, err = pcall(ectoplasm.onUse, bot, container, bot:getPosition(), nil, bot:getPosition(), false)
				t.check(ok, "no Lua error without a target: " .. tostring(err))
			end),
			-- The New Frontier's topics (they shared numbers with the society's questions)
			act("The New Frontier at Mortimer and Angus", function(t, bot)
				bot:setStorageValue(NF.Questline, 14)
				bot:setStorageValue(NF.Mission05.Angus, 1)
			end),
			talk("Mortimer", "hi", "Greetings, what can I do for you?"),
			talk("Mortimer", "farmine", "Oh yes, an interesting topic. We had vivid discussions about this discovery. But what is it that you want?"),
			talk("Mortimer", "yes", false),
			act("no spectral dress mission for a stranger", function(t, bot)
				is(t, bot, S.TheSpectralDress, -1, "spectral dress")
				is(t, bot, S.QuestLine, -1, "questline")
			end),
			talk("Angus", "hi", "Greetings, what can I do for you?"),
			talk("Angus", "farmine", "Oh yes, an interesting topic. We had vivid discussions about this discovery. But what is it that you want?"),
			talk("Angus", "yes", false),
			act("no joining from The New Frontier's yes", function(t, bot)
				is(t, bot, S.JoiningTheExplorers, -1, "joining")
				for key, value in pairs(savedNF) do
					bot:setStorageValue(key, value)
				end
			end),
			-- a novice
			act("a novice", function(t, bot)
				set(bot, { JoiningTheExplorers = 5, QuestLine = 5 })
			end),
			talk("Angus", "bye", nil),
			talk("Angus", "hi", "Greetings, what can I do for you?"),
			talk("Angus", "lizard urn", false),
			talk("Angus", "orc powder", false),
			talk("Angus", "join", "But you are already a member, |PLAYERNAME|."), -- QW hears the line before the NPC library fills in the name
			-- The New Frontier at Angus takes any word it does not know as a "Wrong Word.": the society's words with nothing
			-- to say stay the society's (P0-D's adversarial review)
			act("The New Frontier's Mission 5 at Angus", function(t, bot)
				bot:setStorageValue(NF.Questline, 14)
				bot:setStorageValue(NF.Mission05.Angus, 1)
			end),
			talk("Angus", "pickaxe", false),
			talk("Angus", "portals", false),
			talk("Angus", "lizard urn", false),
			act("no wrong word", function(t, bot)
				is(t, bot, NF.Mission05.Angus, 1, "The New Frontier at Angus")
				for key, value in pairs(savedNF) do
					bot:setStorageValue(key, value)
				end
			end),
			act("a box off its step; the plant collection done alone keeps the novice's floor", function(t, bot)
				local said = openBox(bot, 14030)
				t.check(#said == 0 and gained(bot, 4846) == 0, "the pyramid box gives nothing to a novice")
				set(bot, { ThePlantCollection = 26 })
				ExplorerSociety.syncQuestLine(bot)
				is(t, bot, S.QuestLine, 5, "questline")
				t.check(ExplorerSociety.rank(bot) == 1, "still a novice")
			end),
			-- a journeyman: hand-ins without the item
			act("a journeyman whose urn was found and lost", function(t, bot)
				set(bot, { TheIceDelivery = 8, TheButterflyHunt = 17, ThePlantCollection = 26, TheLizardUrn = 28 })
				ExplorerSociety.syncQuestLine(bot)
				is(t, bot, S.QuestLine, 26, "questline")
			end),
			talk("Angus", "lizard urn", "Did you manage to get the ancient urn?"),
			talk("Angus", "yes", false),
			act("still on the urn's step", function(t, bot)
				is(t, bot, S.TheLizardUrn, 28, "urn")
				set(bot, { TheLizardUrn = 29, TheBonelordSecret = 32, TheOrcPowder = 35, TheMemoryStone = 39, TheElvenPoetry = 37 })
				bot:addItem(4841, 1) -- a memory stone bought from Black Bert, before the box
				bot:addItem(4844, 1)
				ExplorerSociety.syncQuestLine(bot)
			end),
			talk("Angus", "memory stone", false),
			talk("Angus", "elven book", false),
			talk("Angus", "elven poetry", "Did you acquire a copy of 'Songs of the Forest' for us?"),
			talk("Angus", "no", nil),
			act("the bought memory stone was refused", function(t, bot)
				is(t, bot, S.TheMemoryStone, 39, "memory stone")
				t.check(gained(bot, 4841) == 1, "the bought stone kept")
				local said = openBox(bot, 14033)
				t.check(gained(bot, 4841) == 2, "the box gives the mission's stone")
				said = openBox(bot, 14033)
				t.check(said[1] == "The box is empty.", "the box opened again: " .. tostring(said[1]))
			end),
			talk("Berenice", "hi", nil),
			talk("Berenice", "mission", "The most important mission we currently have is an expedition to {Calassa}."),
			talk("Berenice", "rank", "You are a relic hunter of the explorer society."),
			act("a journeyman again (for Berenice)", function(t, bot)
				set(bot, { TheOrcPowder = 34 })
			end),
			talk("Berenice", "mission", false),
			-- the spectral stone from Mortimer's side, the portals
			act("an explorer at the spectral stone, from Northport", function(t, bot)
				set(bot, RANKS_DONE)
				set(bot, { TheEctoplasm = 47, TheSpectralDress = 50 })
				ExplorerSociety.syncQuestLine(bot)
			end),
			talk("Mortimer", "hi", "Greetings, what can I do for you?"),
			talk("Mortimer", "mission", "With the objects you've provided our researchers will make steady progress."),
			talk("Angus", "hi", "Greetings, what can I do for you?"),
			talk("Angus", "mission", "Oh, yes! Tell our fellow explorer that the papers are in the mail already."),
			talk("Angus", "mission", false),
			talk("Mortimer", "hi", "Greetings, what can I do for you?"),
			talk("Mortimer", "mission", "The reports from Port Hope have already arrived here and our progress is astonishing."),
			talk("Mortimer", "yes", "Good, just take this spectral essence and use it on the strange carving in this building as well as on the corresponding tile in our base at Port Hope ..."),
			act("Northport's carving first, then Port Hope's", function(t, bot)
				local ph = ES_T.byUid(ES_T.MAP.carvingPortHope[1], 25018)
				local np = ES_T.byUid(ES_T.MAP.carvingNorthport[1], 25019)
				stone.onUse(bot, bot:getItemById(4840, true), bot:getPosition(), ph, ph:getPosition(), false)
				is(t, bot, S.TheSpectralStone, 53, "Port Hope first does nothing")
				stone.onUse(bot, bot:getItemById(4840, true), bot:getPosition(), np, np:getPosition(), false)
				stone.onUse(bot, bot:getItemById(4840, true), bot:getPosition(), ph, ph:getPosition(), false)
				is(t, bot, S.TheSpectralStone, 55, "both charged")
				local moved = teleportsOf(bot, function()
					portal.onStepIn(bot, ph, ph:getPosition(), bot:getPosition())
				end)
				t.check(moved == nil or moved.x ~= 32498, "no portal before The Astral Portals")
			end),
			talk("Mortimer", "mission", "Both carvings are now charged and harmonised."),
			talk("Mortimer", "mission", "There are no new missions available right now."),
			act("the reward once; no pearl, no portal", function(t, bot)
				t.check(gained(bot, 5021) == 6 and gained(bot, 9605) == 1, "6 pearls and one crown backpack, once")
				bot:removeItem(5021, gained(bot, 5021))
				local ph = ES_T.byUid(ES_T.MAP.carvingPortHope[1], 25018)
				local moved = teleportsOf(bot, function()
					portal.onStepIn(bot, ph, ph:getPosition(), bot:getPosition())
				end)
				t.check(moved == nil or moved.x ~= 32498, "no portal without a pearl")
			end),
			-- Lurik
			act("Lurik: The Ice Islands not far enough", function(t, bot)
				bot:setStorageValue(Storage.Quest.U8_0.TheIceIslands.Questline, 38)
			end),
			talk("Lurik", "hi", nil),
			talk("Lurik", "mission", "Sorry, I have no mission available."),
			act("Formorgar Mines 3 done; The Island of Dragons under way", function(t, bot)
				bot:setStorageValue(Storage.Quest.U8_0.TheIceIslands.Questline, 39)
				set(bot, { TheIslandofDragons = 57 })
			end),
			talk("Lurik", "mission", false),
			act("the frozen dragon lord found, the scale lost", function(t, bot)
				local dragon = ES_T.byUid(ES_T.MAP.dragon[1], 40042)
				dragonScript.onUse(bot, dragon, dragon:getPosition(), nil, dragon:getPosition(), false)
				bot:removeItem(7314, 1)
				saved.moneyLurik = bot:getMoney()
			end),
			talk("Lurik", "mission", "A frozen dragon lord? This is just the information we needed! I just wish there was any proof ..."),
			act("no gold without the scale", function(t, bot)
				t.check(bot:getMoney() == saved.moneyLurik, "no gold")
				is(t, bot, S.TheIslandofDragons, 59, "dragons done")
				is(t, bot, S.QuestLine, 56, "the questline left alone")
			end),
			-- Uzgod: his excalibug question does not take the pickaxe's yes
			act("on the pickaxe mission", function(t, bot)
				set(bot, { JoiningTheExplorers = 1 })
			end),
			talk("Uzgod", "hi", nil),
			talk("Uzgod", "excalibug", "You want sell me excalibug for 1,000 platinum coins and an enchanted {armor}?"),
			talk("Uzgod", "pickaxe", "True dwarven pickaxes having to be maked by true weaponsmith! You wanting to get pickaxe for explorer society?"),
			talk("Uzgod", "yes", "Me order book quite full is."),
			-- the brooch handed in, the talk cut short before the pickaxe: he asks again (the brooch was gone, the pickaxe
			-- out of reach: P0-D's adversarial review)
			act("the family brooch found", function(t, bot)
				set(bot, { JoiningTheExplorers = 3 })
				bot:addItem(4834, 1)
			end),
			talk("Uzgod", "brooch", "You got me brooch?"),
			talk("Uzgod", "yes", "Thanking you for brooch. Me guessing you now want your pickaxe?"),
			talk("Uzgod", "bye", nil),
			talk("Uzgod", "hi", nil),
			talk("Uzgod", "pickaxe", "Thanking you for brooch. Me guessing you now want your pickaxe?"),
			talk("Uzgod", "yes", "Here you have it."),
			act("the pickaxe after all", function(t, bot)
				t.check(gained(bot, 4845) == 1 and gained(bot, 4834) == 0, "the brooch taken, the pickaxe given")
				is(t, bot, S.JoiningTheExplorers, 4, "joining")
			end),
			talk("Uzgod", "brooch", false),
			-- the skull of Ratha once
			act("two skulls", function(t, bot)
				bot:addItem(3207, 2)
				saved.moneySkull = bot:getMoney()
			end),
			talk("Angus", "hi", "Greetings, what can I do for you?"),
			talk("Angus", "ratha", "Ratha was a great explorer and even greater ladies' man. Sadly he never returned from a visit to the amazons."),
			talk("Angus", "yes", "Poor Ratha."),
			talk("Angus", "ratha", "Ratha was a great explorer and even greater ladies' man. Thank you for returning his remains."),
			talk("Angus", "yes", false),
			act("paid once", function(t, bot)
				t.check(bot:getMoney() - saved.moneySkull == 250 and gained(bot, 3207) == 1, "250 gold for one skull, the second kept: " .. (bot:getMoney() - saved.moneySkull))
			end),
			-- no room for coins: the pay goes to the bank (player:addMoney adds only what fits; the hammer was taken and
			-- its gold lost: P0-D's adversarial review)
			act("a giant smithhammer, an explorer brooch and no capacity left", function(t, bot)
				bot:addItem(3208, 1)
				bot:addItem(4871, 1)
				bot:setCapacity(0)
				saved.moneyFull, saved.bankFull = bot:getMoney(), bot:getBankBalance()
			end),
			talk("Angus", "giant smithhammer", "The explorer society is looking for a genuine giant smith hammer for our collection."),
			talk("Angus", "yes", "Marvellous! You brought a giant smith hammer for the explorer society!"),
			talk("Angus", "brooch", "Our members travel to far away places and cross dangerous areas, many fall prey to enemies or the land ..."),
			talk("Angus", "yes", "It's always a sad day when we learn about the death of a member."),
			act("paid to the bank", function(t, bot)
				local toBank, inBag = bot:getBankBalance() - saved.bankFull, bot:getMoney() - saved.moneyFull
				bot:setCapacity(saved.capacity)
				t.check(toBank > 0 and toBank + inBag == 300, string.format("300 gold paid with no room for coins: bank %+d, bags %+d", toBank, inBag))
				t.check(gained(bot, 3208) == 0 and gained(bot, 4871) == 0, "the hammer and the brooch taken")
				is(t, bot, S.HammerReturned, 1, "hammer")
			end),
		},
	})
end
