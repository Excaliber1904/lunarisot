-- The Travelling Trader Quest end to end (P0-C2, quest lane 2, 2026-10-07; truth sheet
-- deploy/quests/truth/the-travelling-trader.md). Bot Tester 1 walks Rashid's week with every NPC brought to it (qw_lib
-- bring mode, a quiet square near the Thais temple); Rashid's day is set by the test for each mission (his day comes from
-- lib/quests/the_travelling_trader.lua; the test also answers os.date("%A") asked from npc/rashid.lua, so it runs on the
-- code before P0-C2 too). Checked: his trade refused before the end and opened after, his CipSoft topics (Rashid's
-- transcript), "mission" on a day with nothing to do; Monday the deer trophy; Tuesday Willard ("package for Rashid"
-- twice keeps the step), Snake Eye only after Willard and his answer after, the box's heavy package (once); Wednesday
-- Miraia sells no cheese before Rashid asks, then the cheese (it rots: decaying; marked for the buyer), Petros refuses
-- passage with it, a cheese put into a parcel and one carried by a Temple Teleport are refused by Rashid (owner,
-- 2026-10-07: "Captains refuse"; both lines ours), a third one carried here is taken; Thursday no gold from
-- Rashid, Briasol's vase (marked), a moved vase breaks into broken pottery, Briasol sells another; Friday Uzgod's good
-- crimson sword (three iron ores and 250 gold); Saturday the goldfish; Sunday the declaration, the achievement Recognised
-- Trader, the trade window. The Quest Log at each step.
-- Puts back: the quest's storages, items, gold and bank, the achievement, the quest tracker, every NPC's place, the day.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 330 tt_full (lane 2: -Server 2)
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local DJ = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/dj_lib.lua")
local T = Storage.Quest.U8_1.TheTravellingTrader
local Q = "The Travelling Trader Quest"
local DAY = { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }

-- deer trophy, heavy package, scarab cheese, mouldy cheese, fine vase, broken pottery, crimson sword, crimson sword
-- (Uzgod's cheap one), iron ore, goldfish bowl, empty goldfish bowl
local ITEMS = { 7397, 145, 169, 3120, 227, 3113, 7385, 860, 5880, 5929, 5928, 3503, 2853, 25718 }
local KEYS = { T.Mission01, T.Mission02, T.Mission03, T.Mission04, T.Mission05, T.Mission06, T.Mission07 }
if T.OutlawCampDoor then
	KEYS[#KEYS + 1] = T.OutlawCampDoor
end

local saved
local NOT_TODAY = "I'm not in the mood to talk about that right now. Come find me on another day."
local REFUSE = "Sorry, but you do not belong to my exclusive customers. I have to make sure that I can trust in the quality of your wares."

local function act(label, fn)
	return { label = label, act = fn }
end

local function talk(npc, say, expect)
	return { npc = npc, say = say, expect = expect }
end

-- an answer check: some answer contains this text
local function has(text)
	return function(answers)
		for _, a in ipairs(answers) do
			if a:find(text, 1, true) then
				return true, a:sub(1, 120)
			end
		end
		return false, "expected one containing " .. text:sub(1, 80) .. "; got " .. (#answers == 0 and "(nothing)" or table.concat(answers, " | "):sub(1, 300))
	end
end

-- Rashid's day for the next steps (1 = Sunday ... 7 = Saturday)
local function day(wday)
	return act("Rashid's day: " .. DAY[wday], function(t, bot)
		TTFULL_DAY = wday
	end)
end

local function logIs(t, bot, index, wantText, label)
	local name, text = DJ.mission(bot, Q, index)
	t.check(text == wantText, string.format("Quest Log %s #%d %s: %s", Q, index, label, tostring(name) .. ": " .. tostring(text)))
end

local function value(t, bot, key, want, label)
	t.check(bot:getStorageValue(key) == want, string.format("%s (%d, got %d)", label, want, bot:getStorageValue(key)))
end

return function(t)
	local rashid = Npc("Rashid")
	if not t.check(rashid ~= nil, "Rashid is in the world") then
		return t.done()
	end
	local steps = {
		-- before the quest: his trade refused, his topics (CipSoft's transcript), no mission but on a Monday
		day(3),
		talk("Rashid", "hi", nil),
		talk("Rashid", "trade", DJ.exactly(REFUSE)),
		talk("Rashid", "offer", DJ.exactly(REFUSE)),
		talk("Rashid", "job", DJ.exactly("I am a travelling trader. I don't buy everything, though. And not from everyone, for that matter.")),
		talk("Rashid", "customer", DJ.exactly("I am a travelling trader. I don't buy everything, though. And not from everyone, for that matter.")),
		talk("Rashid", "stuff", DJ.exactly("I only buy high quality wares from recognised traders around the world. Becoming such a trader might not be an easy mission though.")),
		talk("Rashid", "buy", DJ.exactly("I don't have anything that you can buy, I only take what my customers sell to me.")),
		talk("Rashid", "ankrahmun", DJ.exactly("My beloved hometown! Ah, the sweet scent of the desert sands, the perfect shape of the pyramids... stunningly beautiful.")),
		talk("Rashid", "folda", DJ.exactly("Um... I don't think so.")),
		talk("Rashid", "mission", DJ.exactly(NOT_TODAY)),

		-- Monday: the deer trophy
		day(2),
		talk("Rashid", "mission", DJ.exactly("Well, you could attempt the mission to become a recognised trader, but it requires a lot of travelling. Are you willing to try?")),
		talk("Rashid", "yes", has("I have a customer here in Svargrond who ordered one, so I'd like you to deliver it to me while I'm in Svargrond. ...")),
		talk("Rashid", "yes", DJ.exactly("Fine. Then get a hold of that deer trophy and bring it to me while I'm in Svargrond. Just ask me about your mission.")),
		act("the first mission taken", function(t, bot)
			value(t, bot, T.Mission01, 1, "Monday: the deer trophy asked for (Mission01)")
			logIs(t, bot, 1, "Rashid wants to see what you can do before he trades with you. Bring him a deer trophy for his customer while he is in Svargrond, on a Monday.", "1")
			bot:addItem(7397, 1)
		end),
		talk("Rashid", "mission", DJ.exactly("Have you managed to obtain a rare deer trophy for my customer?")),
		talk("Rashid", "yes", DJ.exactly("Well done! I'll take that from you. <snags it> Come see me another day, I'll be busy for a while now.")),
		act("the trophy delivered", function(t, bot)
			value(t, bot, T.Mission01, 2, "the trophy delivered (Mission01)")
			t.check(bot:getItemCount(7397) == saved.items[7397], "Rashid took the deer trophy")
			logIs(t, bot, 1, "You brought Rashid the deer trophy. Ask him for his next mission on a Tuesday, in Liberty Bay.", "2")
		end),
		talk("Rashid", "mission", DJ.exactly(NOT_TODAY)),

		-- Tuesday: the heavy package
		day(3),
		talk("Rashid", "mission", DJ.exactly("So, my friend, are you willing to proceed to the next mission to become a recognised trader?")),
		talk("Rashid", "yes", has("Pick it up from Willard and bring it back to me while I'm in Liberty Bay. Everything clear and understood?")),
		talk("Rashid", "yes", DJ.exactly("Fine. Then off you go, just ask Willard about the 'package for Rashid'.")),
		act("the second mission taken", function(t, bot)
			value(t, bot, T.Mission02, 1, "Tuesday: the package (Mission02)")
			logIs(t, bot, 2, "Rashid ordered a heavy package from Edron. Ask Willard, the weapon dealer there, about the 'package for Rashid'.", "1")
		end),
		talk("Snake Eye", "hi", nil),
		talk("Snake Eye", "package for rashid", false),
		talk("Willard", "hi", nil),
		talk("Willard", "package for rashid", has("Oooh, damn, I completely forgot about that. I was supposed to pick it up from the Outlaw Camp. ...")),
		talk("Willard", "yes", DJ.exactly("Thank you, I appreciate it. Don't forget to mention the package to Snake.")),
		act("Willard sends you on", function(t, bot)
			value(t, bot, T.Mission02, 2, "Willard: on to Snake Eye (Mission02)")
		end),
		talk("Willard", "package for rashid", has("Oooh, damn, I completely forgot about that.")),
		talk("Willard", "yes", DJ.exactly("Thank you, I appreciate it. Don't forget to mention the package to Snake.")),
		act("Willard twice", function(t, bot)
			value(t, bot, T.Mission02, 2, "Willard a second time: still Snake Eye's step (Mission02)")
			logIs(t, bot, 2, "Willard forgot to pick up the package. Ask Snake Eye in the Outlaw Camp about the 'package for Rashid'.", "2")
		end),
		talk("Snake Eye", "hi", nil),
		talk("Snake Eye", "package for rashid", DJ.exactly("So you're the delivery boy? Go ahead, but I warn you, it's quite heavy. You can take it from the box over there.")),
		act("Snake Eye lets you in", function(t, bot)
			value(t, bot, T.Mission02, 3, "Snake Eye: the box (Mission02)")
			if T.OutlawCampDoor then
				value(t, bot, T.OutlawCampDoor, 1, "Snake Eye: the sealed door opens for you (OutlawCampDoor)")
			else
				t.check(false, "the sealed door has a key of its own (Storage TheTravellingTrader.OutlawCampDoor)")
			end
			logIs(t, bot, 2, "Snake Eye lets you take the package from the box behind the sealed door next to his tavern.", "3")
		end),
		talk("Snake Eye", "package for rashid", DJ.exactly("I've done my part in this business. Go away.")),
		act("the box", function(t, bot)
			local box = Tile(Position(32661, 32192, 8)):getItemById(2472)
			local handler = t.capture("data-otservbr-global/scripts/actions/other/others/quest_system2.lua")[1]
			t.check(box ~= nil and box:getUniqueId() == 3020, "the box behind the sealed door (unique id 3020)")
			handler.onUse(bot, box, box:getPosition(), nil, box:getPosition(), false)
			t.check(bot:getItemCount(145) == saved.items[145] + 1, "the box: the heavy package (600 oz)")
			value(t, bot, T.Mission02, 4, "the package taken (Mission02)")
			handler.onUse(bot, box, box:getPosition(), nil, box:getPosition(), false)
			t.check(bot:getItemCount(145) == saved.items[145] + 1, "the box gives the package once")
			logIs(t, bot, 2, "Bring the heavy package to Rashid while he is in Liberty Bay, on a Tuesday.", "4")
		end),
		talk("Rashid", "hi", nil),
		talk("Rashid", "mission", DJ.exactly("Did you bring me the package?")),
		talk("Rashid", "yes", DJ.exactly("Great. Just place it over there - yes, thanks, that's it. Come see me another day, I'll be busy for a while now.")),
		act("the package delivered", function(t, bot)
			value(t, bot, T.Mission02, 5, "the package delivered (Mission02)")
			t.check(bot:getItemCount(145) == saved.items[145], "Rashid took the heavy package")
		end),

		-- Wednesday: the scarab cheese
		day(4),
		talk("Miraia", "hi", nil),
		talk("Miraia", "scarab cheese", false),
		talk("Miraia", "yes", false),
		act("no cheese before Rashid asks", function(t, bot)
			t.check(bot:getStorageValue(T.Mission03) < 1 and bot:getItemCount(169) == saved.items[169], "Miraia sells no scarab cheese before Rashid asks for it")
		end),
		talk("Rashid", "hi", nil),
		talk("Rashid", "mission", DJ.exactly("So, my friend, are you willing to proceed to the next mission to become a recognised trader?")),
		talk("Rashid", "yes", has("I'm also afraid that you might not be able to use ships because of the smell of the cheese. ...")),
		talk("Rashid", "yes", DJ.exactly("Okay, then please find Miraia in Darashia and ask her about the {'scarab cheese'}.")),
		act("the third mission taken", function(t, bot)
			value(t, bot, T.Mission03, 1, "Wednesday: the cheese (Mission03)")
			saved.goldBefore = bot:getMoney() + bot:getBankBalance()
		end),
		talk("Miraia", "hi", nil),
		talk("Miraia", "scarab cheese", DJ.exactly("Let me cover my nose before I get this for you... Would you REALLY like to buy scarab cheese for 100 gold?")),
		talk("Miraia", "yes", DJ.exactly("Here it is.")),
		act("the cheese", function(t, bot)
			t.check(bot:getItemCount(169) == saved.items[169] + 1 and saved.goldBefore - (bot:getMoney() + bot:getBankBalance()) == 100, "Miraia: a scarab cheese for 100 gold")
			value(t, bot, T.Mission03, 2, "the cheese bought (Mission03)")
			local cheese = bot:getItemById(169, true)
			local left = cheese and cheese:getAttribute(ITEM_ATTRIBUTE_DURATION) or 0
			t.check(cheese ~= nil and left > 0 and left <= 1800 * 1000, "the cheese rots: 30 minutes left (" .. tostring(left) .. " ms)")
			t.check(TravellingTrader ~= nil and TravellingTrader.goodCheese(bot) ~= nil, "Miraia's cheese is marked for this player")
			saved.goldBefore = bot:getMoney() + bot:getBankBalance()
		end),
		-- no ship takes the cheese (owner, 2026-10-07: "Captains refuse"; the line is ours)
		talk("Petros", "hi", nil),
		talk("Petros", "port hope", has("Port Hope")),
		talk("Petros", "yes", DJ.exactly("Phew! What is that stench? I won't take you anywhere with that cheese!")),
		act("no passage with the cheese", function(t, bot)
			t.check(bot:getPosition() == saved.spot and bot:getMoney() + bot:getBankBalance() == saved.goldBefore, "Petros: no passage and no fare while the bot carries scarab cheese")
			-- a cheese put into a parcel loses its mark (the real callback, called as the engine calls it)
			local handler = t.capture("data-otservbr-global/scripts/quests/the_travelling_trader/moved_items.lua")[1]
			local backpack = bot:getSlotItem(CONST_SLOT_BACKPACK)
			-- straight into a parcel: an extra cheese, marked as Miraia marks hers
			local spare = backpack and backpack:addItem(169, 1)
			TravellingTrader.markCheese(bot, spare)
			local parcel = backpack and backpack:addItem(3503, 1)
			t.check(parcel ~= nil and spare ~= nil, "a parcel and a marked spare cheese in the backpack")
			if parcel and spare then
				local from = spare:getPosition()
				spare:moveTo(parcel)
				handler.playerOnItemMoved(bot, spare, 1, from, spare:getPosition(), backpack, parcel)
				t.check(spare:getCustomAttribute(TravellingTrader.CHEESE_MARK) == nil, "a cheese put straight into a parcel loses its mark")
				spare:remove()
				parcel:remove()
			end
			-- inside a bag that goes into a parcel: Miraia's cheese
			local bag = backpack and backpack:addItem(2853, 1)
			parcel = backpack and backpack:addItem(3503, 1)
			local cheese = bot:getItemById(169, true)
			t.check(bag ~= nil and parcel ~= nil and cheese ~= nil, "a bag, a parcel and the cheese in the backpack")
			if bag and parcel and cheese then
				cheese:moveTo(bag)
				local from = bag:getPosition()
				bag:moveTo(parcel)
				handler.playerOnItemMoved(bot, bag, 1, from, bag:getPosition(), backpack, parcel)
				cheese:moveTo(backpack)
				handler.playerOnItemMoved(bot, cheese, 1, from, cheese:getPosition(), bag, backpack)
				bag:remove()
				parcel:remove()
			end
			t.check(TravellingTrader.goodCheese(bot) == nil and bot:getItemCount(169) == saved.items[169] + 1, "a cheese in a bag put into a parcel is no longer the one Rashid takes")
		end),
		talk("Rashid", "hi", nil),
		talk("Rashid", "mission", DJ.exactly("Have you brought the cheese?")),
		talk("Rashid", "yes", DJ.exactly("This cheese didn't come here the way I asked. Get another one from Miraia and carry it here yourself.")),
		act("the parcel cheese refused", function(t, bot)
			value(t, bot, T.Mission03, 2, "Rashid refuses the parcel's cheese (Mission03 stays)")
		end),
		talk("Miraia", "hi", nil),
		talk("Miraia", "scarab cheese", DJ.exactly("Oh the last cheese molded? Would you like to buy another one for 100 gold?")),
		talk("Miraia", "yes", DJ.exactly("Here it is.")),
		act("a Temple Teleport with the cheese", function(t, bot)
			t.check(TravellingTrader.goodCheese(bot) ~= nil, "the second cheese is marked")
			GameStore.processTempleTeleportPurchase(bot)
			t.check(TravellingTrader.goodCheese(bot) == nil and bot:getItemCount(169) == saved.items[169] + 2, "after a Temple Teleport the cheese is no longer the one Rashid takes")
			bot:teleportTo(saved.spot)
			-- the temple teleport scroll does the same (an extra marked cheese and a scroll; the real action)
			local spare = bot:addItem(169, 1)
			TravellingTrader.markCheese(bot, spare)
			local scroll = bot:addItem(25718, 1)
			t.capture("data-otservbr-global/scripts/actions/other/temple_scroll.lua")[1].onUse(bot, scroll, bot:getPosition(), nil, bot:getPosition(), false)
			t.check(spare:getCustomAttribute(TravellingTrader.CHEESE_MARK) == nil, "after a temple teleport scroll the cheese is no longer the one Rashid takes")
			spare:remove()
			bot:teleportTo(saved.spot)
		end),
		talk("Rashid", "hi", nil),
		talk("Rashid", "mission", DJ.exactly("Have you brought the cheese?")),
		talk("Rashid", "yes", DJ.exactly("This cheese didn't come here the way I asked. Get another one from Miraia and carry it here yourself.")),
		talk("Miraia", "hi", nil),
		talk("Miraia", "scarab cheese", DJ.exactly("Oh the last cheese molded? Would you like to buy another one for 100 gold?")),
		talk("Miraia", "yes", DJ.exactly("Here it is.")),
		talk("Rashid", "hi", nil),
		talk("Rashid", "mission", DJ.exactly("Have you brought the cheese?")),
		talk("Rashid", "yes", DJ.exactly("Mmmhh, the lovely odeur of scarab cheese! I really can't understand why most people can't stand it. Thanks, well done!")),
		act("the cheese delivered", function(t, bot)
			value(t, bot, T.Mission03, 3, "the cheese delivered (Mission03)")
			t.check(bot:getItemCount(169) == saved.items[169] + 2, "Rashid took Miraia's third cheese (the parcel's and the teleported one stay with the bot)")
			t.check(bot:hasAchievement("Just in Time") == saved.justInTime, "no Just in Time without The Ice Delivery")
		end),

		-- Thursday: the fine vase
		day(5),
		talk("Rashid", "mission", DJ.exactly("So, my friend, are you willing to proceed to the next mission to become a recognised trader?")),
		talk("Rashid", "yes", has("I have ordered a special elven vase from Briasol in Ab'Dendriel.")),
		act("gold before", function(t, bot)
			saved.goldBefore = bot:getMoney() + bot:getBankBalance()
		end),
		talk("Rashid", "yes", DJ.exactly("Okay, then please find {Briasol} in {Ab'Dendriel} and ask for a {'fine vase'}.")),
		act("the fourth mission taken", function(t, bot)
			value(t, bot, T.Mission04, 1, "Thursday: the vase (Mission04)")
			t.check(bot:getMoney() + bot:getBankBalance() == saved.goldBefore, "Rashid gives no gold for the vase (TibiaWiki: you need 1,000 gold to buy it)")
		end),
		talk("Briasol", "hi", nil),
		talk("Briasol", "fine vase", has("This vase it not meant to be touched by human hands, so just keep your hands off it. Are you ready to buy that vase for 1000 gold?")),
		talk("Briasol", "yes", DJ.exactly("Here you are.")),
		act("the vase, then moved", function(t, bot)
			t.check(bot:getItemCount(227) == saved.items[227] + 1 and saved.goldBefore - (bot:getMoney() + bot:getBankBalance()) == 1000, "Briasol: the fine vase for 1,000 gold")
			value(t, bot, T.Mission04, 2, "the vase bought (Mission04)")
			local vase = bot:getItemById(227, true)
			t.check(TravellingTrader ~= nil and TravellingTrader.isRashidVase(vase), "Briasol's vase is marked as Rashid's")
			-- the player moves it inside the backpack: it breaks (the real callback, called as the engine calls it)
			local handler = t.capture("data-otservbr-global/scripts/quests/the_travelling_trader/moved_items.lua")[1]
			local from = vase:getPosition()
			local backpack = bot:getSlotItem(CONST_SLOT_BACKPACK)
			vase:moveTo(backpack)
			handler.playerOnItemMoved(bot, vase, 1, from, vase:getPosition(), backpack, backpack)
			t.check(bot:getItemCount(227) == saved.items[227] and bot:getItemCount(3113) == saved.items[3113] + 1, "the moved vase broke into broken pottery")
		end),
		talk("Briasol", "fine vase", has("Rashid sent you, I suppose. Before I sell you that vase, one word of advice. ...")),
		talk("Briasol", "yes", DJ.exactly("Here you are.")),
		act("a second vase", function(t, bot)
			t.check(bot:getItemCount(227) == saved.items[227] + 1, "Briasol sells another vase after the first broke")
			logIs(t, bot, 4, "Bring the fine vase to Rashid while he is in Ankrahmun, on a Thursday. Do not move it, or it breaks.", "2")
			bot:addItem(227, 1) -- The Thieves Guild Quest's vase (the same item, unmarked): Rashid must leave it alone
		end),
		talk("Rashid", "hi", nil),
		talk("Rashid", "mission", DJ.exactly("Have you brought the vase?")),
		talk("Rashid", "yes", DJ.exactly("I'm surprised that you managed to bring this vase without a single crack. That was what I needed to know, thank you.")),
		act("the vase delivered", function(t, bot)
			value(t, bot, T.Mission04, 3, "the vase delivered (Mission04)")
			t.check(bot:getItemCount(227) == saved.items[227] + 1 and TravellingTrader.carriedVase(bot) == nil, "Rashid took Briasol's vase and left the unmarked one")
			bot:addItem(5880, 3) -- three iron ores for Uzgod
		end),

		-- Friday: the crimson sword
		day(6),
		talk("Rashid", "mission", DJ.exactly("So, my friend, are you willing to proceed to the next mission to become a recognised trader?")),
		talk("Rashid", "yes", has("There's one more skill that I need to test and which is crucial for a successful trader. ...")),
		talk("Rashid", "yes", DJ.exactly("Okay, I'm curious how you will do with {Uzgod}. Good luck!")),
		act("the fifth mission taken", function(t, bot)
			value(t, bot, T.Mission05, 1, "Friday: the crimson sword (Mission05)")
			saved.goldBefore = bot:getMoney() + bot:getBankBalance()
		end),
		talk("Uzgod", "hi", nil),
		-- first the cheap one (a mistake: Rashid wants a good one), then haggling again
		talk("Uzgod", "crimson sword", DJ.exactly("Me don't sell crimson sword.")),
		talk("Uzgod", "forge", DJ.exactly("You telling me to forge one?! Especially for you? You making fun of me?")),
		talk("Uzgod", "no", DJ.exactly("Well. Thinking about it, me a smith, so why not. 1000 gold for your personal crimson sword. Ok?")),
		talk("Uzgod", "no", DJ.exactly("Too expensive?! You think me work is cheap? Well, if you want cheap, I can make cheap. Hrmpf. I make cheap sword for 300 gold. Ok?")),
		talk("Uzgod", "yes", DJ.exactly("Uhm. Ok, me do this... cheap just like you wanted it <ploing>... here you have it!")),
		act("the cheap sword", function(t, bot)
			t.check(bot:getItemCount(860) == saved.items[860] + 1 and saved.goldBefore - (bot:getMoney() + bot:getBankBalance()) == 300, "Uzgod: the notchy crimson sword for 300 gold")
			value(t, bot, T.Mission05, 1, "the cheap sword does not count (Mission05)")
			saved.goldBefore = bot:getMoney() + bot:getBankBalance()
		end),
		talk("Uzgod", "crimson sword", DJ.exactly("Me don't sell crimson sword.")),
		talk("Uzgod", "forge", DJ.exactly("You telling me to forge one?! Especially for you? You making fun of me?")),
		talk("Uzgod", "no", DJ.exactly("Well. Thinking about it, me a smith, so why not. 1000 gold for your personal crimson sword. Ok?")),
		talk("Uzgod", "no", DJ.exactly("Too expensive?! You think me work is cheap? Well, if you want cheap, I can make cheap. Hrmpf. I make cheap sword for 300 gold. Ok?")),
		talk("Uzgod", "no", DJ.exactly("Cheap but good quality? Impossible. Unless... you bring material. Three iron ores, 250 gold. Okay?")),
		talk("Uzgod", "yes", DJ.exactly("Ah, that's how me like me customers. Ok, me do this... <pling pling> ... another fine swing of the hammer here and there... <ploing>... here you have it!")),
		act("the good sword", function(t, bot)
			t.check(bot:getItemCount(7385) == saved.items[7385] + 1 and bot:getItemCount(5880) == saved.items[5880] and saved.goldBefore - (bot:getMoney() + bot:getBankBalance()) == 250, "Uzgod: a crimson sword for three iron ores and 250 gold")
			value(t, bot, T.Mission05, 2, "the sword forged (Mission05)")
		end),
		talk("Rashid", "hi", nil),
		talk("Rashid", "mission", DJ.exactly("Have you brought a cheap but good crimson sword?")),
		talk("Rashid", "yes", DJ.exactly("Ha! You are clever indeed, well done! I'll take this from you. Come see me tomorrow, I think we two might get into business after all.")),
		act("the sword delivered", function(t, bot)
			value(t, bot, T.Mission05, 3, "the sword delivered (Mission05)")
			t.check(bot:getItemCount(7385) == saved.items[7385], "Rashid took the crimson sword")
		end),

		-- Saturday: the goldfish
		day(7),
		talk("Rashid", "mission", DJ.exactly("So, my friend, are you willing to proceed to the next mission to become a recognised trader?")),
		talk("Rashid", "yes", has("Could you - just maybe - bring me a small goldfish in a bowl? I know that you would be able to get one, wouldn't you?")),
		talk("Rashid", "yes", DJ.exactly("Thanks so much! I'll be waiting eagerly for your return then.")),
		act("the sixth mission taken", function(t, bot)
			value(t, bot, T.Mission06, 1, "Saturday: the goldfish (Mission06)")
			bot:addItem(5929, 1)
		end),
		talk("Rashid", "mission", DJ.exactly("Have you brought me a gold fish??")),
		talk("Rashid", "yes", DJ.exactly("Thank you!! Ah, this makes my day! I'll take the rest of the day off to get to know this little guy. Come see me tomorrow, if you like.")),
		act("the goldfish delivered", function(t, bot)
			value(t, bot, T.Mission06, 2, "the goldfish delivered (Mission06)")
			t.check(bot:getItemCount(5929) == saved.items[5929], "Rashid took the goldfish bowl")
		end),

		-- Sunday: the declaration
		day(1),
		talk("Rashid", "trade", DJ.exactly(REFUSE)),
		talk("Rashid", "mission", DJ.exactly("Ah, right. <ahem> I hereby declare you - one of my recognised traders! Feel free to offer me your wares!")),
		act("a recognised trader", function(t, bot)
			value(t, bot, T.Mission07, 1, "Sunday: a recognised trader (Mission07)")
			t.check(bot:hasAchievement("Recognised Trader"), "the achievement Recognised Trader")
			logIs(t, bot, 7, "Rashid declared you one of his recognised traders. You can trade with him wherever you find him.", "1")
		end),
		talk("Rashid", "mission", DJ.exactly(NOT_TODAY)),
		talk("Rashid", "trade", DJ.exactly("Of course, old friend. You can also browse only armor, legs, shields, helmets, boots, weapons, jewelry or miscellaneous stuff.")),
		talk("Rashid", "bye", has(", may the winds guide your way.")), -- (the name already filled in by the farewell)
	}

	local realDate = os.date
	QW.run(t, {
		bring = true,
		npcs = {
			Rashid = rashid:getPosition(),
			Willard = Position(33214, 31793, 6),
			["Snake Eye"] = Position(32657, 32189, 8),
			Miraia = Position(33238, 32482, 7),
			Briasol = Position(32636, 31667, 8),
			Uzgod = Position(32664, 31894, 9),
		},
		setup = function(t, bot)
			saved = { keys = {}, items = {}, money = bot:getMoney(), bank = bot:getBankBalance(), trader = bot:hasAchievement("Recognised Trader"), justInTime = bot:hasAchievement("Just in Time") }
			for _, key in ipairs(KEYS) do
				saved.keys[key] = bot:getStorageValue(key)
				bot:setStorageValue(key, -1)
			end
			for _, id in ipairs(ITEMS) do
				saved.items[id] = bot:getItemCount(id)
			end
			if bot:getMoney() < 3500 then
				bot:addMoney(3500 - bot:getMoney()) -- three cheeses, two vases, two swords (put back at the end)
			end
			-- Rashid's day: the library's (P0-C2) and os.date("%A") asked from npc/rashid.lua (the code before it)
			TTFULL_DAY = nil
			os.date = function(...)
				if TTFULL_DAY and select("#", ...) == 1 and select(1, ...) == "%A" then
					local info = debug.getinfo(2, "S")
					if info and info.source and info.source:find("rashid%.lua") then
						return DAY[TTFULL_DAY]
					end
				end
				return realDate(...)
			end
			if TravellingTrader then
				saved.weekday = rawget(TravellingTrader, "weekday")
				rawset(TravellingTrader, "weekday", function(now)
					if TTFULL_DAY and now == nil then
						return TTFULL_DAY
					end
					return saved.weekday(now)
				end)
			end
			t.check(bot:getFreeCapacity() >= 60000 + 1000, string.format("Bot Tester 1 can carry the heavy package (free %d oz)", bot:getFreeCapacity() / 100))
			local spot = DJ.quietSpot(Position(32369, 32241, 7))
			t.check(spot ~= nil, "a quiet square in the Thais temple area (no other NPC within earshot)")
			if spot then
				bot:teleportTo(spot)
				saved.spot = bot:getPosition()
			end
		end,
		finish = function(t, bot)
			os.date = realDate
			if TravellingTrader and saved.weekday then
				rawset(TravellingTrader, "weekday", saved.weekday)
			end
			TTFULL_DAY = nil
			local fixed = {}
			for key, v in pairs(saved.keys) do
				bot:setStorageValue(key, v)
			end
			for id, before in pairs(saved.items) do
				local now = bot:getItemCount(id)
				if now > before then
					bot:removeItem(id, now - before)
					fixed[#fixed + 1] = string.format("-%d x %d", now - before, id)
				elseif now < before then
					bot:addItem(id, before - now)
					fixed[#fixed + 1] = string.format("+%d x %d", before - now, id)
				end
			end
			local money = bot:getMoney()
			if money > saved.money then
				bot:removeMoney(money - saved.money)
			elseif money < saved.money then
				bot:addMoney(saved.money - money)
			end
			if bot:getBankBalance() ~= saved.bank then
				fixed[#fixed + 1] = string.format("bank %+d", saved.bank - bot:getBankBalance())
				bot:setBankBalance(saved.bank)
			end
			if not saved.trader and bot:hasAchievement("Recognised Trader") then
				bot:removeAchievement("Recognised Trader")
				fixed[#fixed + 1] = "achievement Recognised Trader"
			end
			if not saved.justInTime and bot:hasAchievement("Just in Time") then
				bot:removeAchievement("Just in Time")
				fixed[#fixed + 1] = "achievement Just in Time"
			end
			AFT.forgetTracker(bot, Q)
			t.check(os.date == realDate and (not TravellingTrader or rawget(TravellingTrader, "weekday") == saved.weekday), "os.date and Rashid's day are the real ones again")
			t.log("put back: " .. (#fixed == 0 and "nothing else" or table.concat(fixed, ", ")))
		end,
		steps = steps,
	})
end
