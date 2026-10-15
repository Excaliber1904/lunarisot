-- Marina's quest with the answers a player types (P0-C1, quest lane 1, 2026-10-07: a fix after the batch's adversarial
-- review, L2; truth sheet deploy/quests/truth/the-mermaid-marina.md). Her topic words (CipSoft's, N3) are matched before
-- her quest: "yes, you are pretty" got her "pretty" line, "yes, the most beautiful being" her "beautiful" line, "yes, I
-- admire your beauty" her "beauty" line, and her own highlighted "10 pieces of spider silk" her "spider" line ("Eek!
-- Where??"). Now an answer to her open question and her spider silk go to the quest; and (the second review) an answer
-- with her own quest words in it ("yes, here are the honeycombs", "yes, here is the spider silk") is an answer too.
-- Bot Tester 1 and Marina (brought to the bot, qw_lib bring mode).
-- Puts back: the Friends and Traders storages, items, the quest tracker, Marina's place.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 90 ft_marina_answers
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
			if bot:getItemCount(5902) > 0 then
				bot:removeItem(5902, bot:getItemCount(5902)) -- given back at the end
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
			talk("10 pieces of spider silk", DJ.exactly("Spider silk? I used to make yarn from spider silk when I was young - I mean, even younger than I am now, of course!")),
			talk("silk yarn", "Um. You mean, you really want me to touch that gooey spider silk just because you need yarn?"),
			talk("yes, you are pretty", DJ.exactly("Well, everyone would say that in your position. Do you think that I'm really, absolutely the most stunning being that you have ever seen?")),
			talk("yes, the most beautiful being", "<giggles> It's funny how easy it is to get humans to say what you want."),
			act("the honeycombs", function(t, bot)
				t.check(bot:getStorageValue(F.TheMermaidMarina) == 1, "the two answers with her topic words started the quest (TheMermaidMarina 1)")
				bot:addItem(5902, 50)
			end),
			talk("50 honeycombs", DJ.exactly("Did you bring me the 50 honeycombs I requested and do you absolutely admire my beauty?")),
			talk("yes, I admire your beauty", "Oh goodie! Thank you!"),
			act("the deal", function(t, bot)
				t.check(bot:getStorageValue(F.TheMermaidMarina) == 2 and bot:getItemCount(5902) == 0, "\"yes, I admire your beauty\": the honeycombs taken (TheMermaidMarina 2)")
				-- the second review: her own quest words inside an answer
				bot:setStorageValue(F.TheMermaidMarina, 1)
				bot:addItem(5902, 50)
			end),
			talk("50 honeycombs", DJ.exactly("Did you bring me the 50 honeycombs I requested and do you absolutely admire my beauty?")),
			talk("yes, here are the honeycombs", "Oh goodie! Thank you!"),
			act("the spider silk", function(t, bot)
				t.check(bot:getStorageValue(F.TheMermaidMarina) == 2 and bot:getItemCount(5902) == 0, "\"yes, here are the honeycombs\": the honeycombs taken")
				bot:addItem(5879, 10)
				saved.spools = bot:getItemCount(5886)
			end),
			talk("yarn", "Okay... a deal is a deal"),
			talk("yes, here is the spider silk", DJ.exactly("Ew... gooey... there you go.")),
			act("the spool", function(t, bot)
				t.check(bot:getItemCount(5879) == 0 and bot:getItemCount(5886) == saved.spools + 1, "\"yes, here is the spider silk\": a spool of yarn")
			end),
			talk("bye", "Bye for now, Bot Tester 1."),
		},
	})
end
