-- The Mermaid Marina Quest end to end (P0-C1, quest lane 1, 2026-10-07; truth sheet
-- deploy/quests/truth/the-mermaid-marina.md). Bot Tester 1 and Marina (brought to the bot, qw_lib bring mode): "silk"
-- alone gets her own answer (CipSoft) and starts nothing; "silk yarn" (TibiaWiki), her two vain questions, the 50
-- honeycombs refused without them, then given (the Quest Log); the yarn: CipSoft's line without the spider silk, then a
-- spool of yarn for 10 pieces; her honeycomb line once the deal is done.
-- Puts back: the Friends and Traders storages, items, the quest tracker, Marina's place.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 80 ft_marina
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local FT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/ft_lib.lua")
local DJ = FT.DJ
local F = Storage.Quest.U7_8.FriendsAndTraders

local saved

local function act(label, fn)
	return { label = label, act = fn }
end

local function talk(say, expect)
	return { npc = "Marina", say = say, expect = expect }
end

return function(t)
	QW.run(t, {
		bring = true,
		npcs = { Marina = Position(32329, 32528, 7) },
		setup = function(t, bot)
			saved = FT.save(bot)
			FT.reset(bot)
			for _, id in ipairs({ 5902, 5879 }) do
				if bot:getItemCount(id) > 0 then
					bot:removeItem(id, bot:getItemCount(id)) -- given back at the end
				end
			end
			local spot = DJ.quietSpot(Position(32369, 32241, 7))
			t.check(spot ~= nil, "a quiet square in the Thais temple area (no other NPC within earshot)")
			if spot then
				bot:teleportTo(spot)
			end
		end,
		finish = function(t, bot)
			local fixed = FT.restore(bot, saved, AFT.forgetTracker)
			t.log("put back: " .. (fixed == "" and "nothing else" or fixed))
		end,
		steps = {
			talk("hi", "Oh, hello Bot Tester 1. A {visitor}, how nice!"),
			talk("silk", DJ.exactly("Spider silk? I used to make yarn from spider silk when I was young - I mean, even younger than I am now, of course!")),
			act("silk starts nothing", function(t, bot)
				t.check(bot:getStorageValue(F.TheMermaidMarina) == -1, "\"silk\" alone starts nothing")
			end),
			talk("silk yarn", DJ.exactly("Um. You mean, you really want me to touch that gooey spider silk just because you need yarn? Well... do you think that I'm pretty?")),
			talk("yes", DJ.exactly("Well, everyone would say that in your position. Do you think that I'm really, absolutely the most stunning being that you have ever seen?")),
			talk("yes", "<giggles> It's funny how easy it is to get humans to say what you want. Now, proving it will be even more fun! ..."),
			act("the honeycombs wanted", function(t, bot)
				t.check(bot:getStorageValue(F.TheMermaidMarina) == 1 and bot:getStorageValue(F.DefaultStart) == 1, "Marina wants 50 honeycombs (TheMermaidMarina 1)")
				FT.logIs(t, bot, 2, "Marina, the mermaid north of Sabrehaven sends you to bring her 50 honeycombs. After this she will help you create spool of yarn.", "1")
			end),
			talk("50 honeycombs", DJ.exactly("Did you bring me the 50 honeycombs I requested and do you absolutely admire my beauty?")),
			talk("yes", DJ.exactly("You don't have enough honey.")),
			act("the honeycombs", function(t, bot)
				bot:addItem(5902, 50)
			end),
			talk("honeycombs", DJ.exactly("Did you bring me the 50 honeycombs I requested and do you absolutely admire my beauty?")),
			talk("yes", DJ.exactly("Oh goodie! Thank you! Okay... I guess since my fingers are sticky now anyway, I will help you. From now on, if you bring me {10 pieces of spider silk}, I will create one {spool of yarn}.")),
			act("the deal", function(t, bot)
				t.check(bot:getStorageValue(F.TheMermaidMarina) == 2 and bot:getItemCount(5902) == 0, "the honeycombs taken (TheMermaidMarina 2)")
				FT.logIs(t, bot, 2, "Marina, the mermaid north of Sabrehaven will help you to create a spool of yarn from 10 pieces of spider silk. Just ask her if you need something.", "2")
			end),
			talk("yarn", "Okay... a deal is a deal, would you like me to create a {spool of yarn} from {10 pieces of spider silk}?"),
			talk("yes", DJ.exactly("Well, if you want something, you should at least bring the required amount of ingredients.")),
			act("the spider silk", function(t, bot)
				bot:addItem(5879, 10)
				saved.spools = bot:getItemCount(5886)
			end),
			talk("yarn", "Okay... a deal is a deal"),
			talk("yes", DJ.exactly("Ew... gooey... there you go.")),
			act("the spool", function(t, bot)
				t.check(bot:getItemCount(5879) == 0 and bot:getItemCount(5886) == saved.spools + 1, "10 pieces of spider silk made a spool of yarn")
			end),
			talk("honeycomb", DJ.exactly("Yummy. Honey is sweet, just like me. Sometimes wasps or bears carry stolen honeycombs with them. Unfortunately both of them are so aggressive.")),
			talk("bye", "Bye for now, Bot Tester 1."),
		},
	})
end
