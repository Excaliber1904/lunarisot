-- The Shattered Isles Quest walked through (P0-D, quest lane 1, 2026-10-07; truth sheet
-- deploy/quests/truth/the-shattered-isles.md), Bot Tester 1 (qw_lib bring mode), the NPCs' own lines and the quest's
-- own scripts:
--   Eleonore's ring (150 gold), the errand to Charlotta (200 gold there, 5 back), "peg leg" and Ray's story;
--   Raymond under the mermaid's spell, Marina, Ocelus' date, the love poem, the second date (Matchmaker, the turtles);
--   Raymond free: the town missions in any order (Duncan's atlas, Morgan's letter to Eremo, Ariella's bread and whisper
--   beer from Karl, Chondur's dolls one by one), "Friendly"; Chondur's counterspell (Dragha's spellbook, three corpses);
--   Ray's missions: Fafnar's Fire at Sandra (Nargor opens), the sabotage with a fire bug on the catapult, Duncan's
--   tortoise egg (Animal Activist), the spy mission (Vulturenose lets a dressed pirate in, the three plans), the proof
--   of death (Klaus, the pillow), the model ship, the pirate outfit; the Quest Log along the way.
-- Puts back: the quest's storages, items, gold and bank, capacity, the achievements, the pirate outfit, the quest
-- tracker, every NPC's place.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 480 si_full
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local SI_T = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/si_lib.lua")
local ES_T = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/es_lib.lua")
local S = Storage.Quest.U7_8.TheShatteredIsles

local saved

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

local function gained(bot, id)
	return bot:getItemCount(id) - (saved.items[id] or 0)
end

local function money(bot)
	return bot:getMoney() + bot:getBankBalance()
end

local function logIs(t, bot, index, name, text, label)
	local gotName, gotText = SI_T.mission(bot, index)
	t.check(gotName == name and (text == nil or (gotText and gotText:sub(1, #text) == text)), string.format("Quest Log %s: %s: %s", label, tostring(gotName), tostring(gotText and gotText:sub(1, 90))))
end

return function(t)
	local DIR = "data-otservbr-global/scripts/quests/"
	local fireBug = t.capture(DIR .. "others/actions_fire_bug.lua")[1]
	local plans = t.capture(DIR .. "the_shattered_isles_quest/action_nargor_maps.lua")[1]

	QW.run(t, {
		bring = true,
		npcs = SI_T.NPCS,
		setup = function(t, bot)
			saved = SI_T.save(bot)
			saved.spot = bot:getPosition()
			SI_T.reset(bot)
			bot:addMoney(5000)
			local spot = ES_T.quietSpot(Position(33194, 32853, 8))
			t.check(spot ~= nil, "a quiet square in the Ankrahmun temple area")
			if spot then
				bot:teleportTo(spot)
			end
		end,
		finish = function(t, bot)
			local fixed = SI_T.restore(bot, saved, AFT.forgetTracker)
			t.log("put back: " .. (fixed ~= "" and fixed or "nothing else"))
			bot:teleportTo(saved.spot)
		end,
		steps = {
			-- The Governor's Daughter
			talk("Eleonore", "hi", "Be greeted. What brings you {here}?"),
			talk("Eleonore", "ring", "My ring was stolen by a parrot, directly from my dressing table near the window."),
			act("the rake on the parrot's tree: the crystal ring", function(t, bot)
				is(t, bot, S.TheGovernorDaughter, 1, "the governor's daughter")
				logIs(t, bot, 17, "The Governor's Daughter", "You promised to find Eleonore's lost ring.", "1")
				bot:addItem(6093, 1)
				bot:setStorageValue(S.TheGovernorDaughter, 2)
				saved.before = money(bot) -- the reward and the errand's gold are counted from here
			end),
			talk("Eleonore", "ring", "Oh, my beloved ring! Have you found it and want to return it to me?"),
			talk("Eleonore", "yes", "Oh, thank you so much! Take this gold as a reward."),
			talk("Eleonore", "yes", "Thank you! It is not a difficult matter but a rather urgent one."),
			talk("Eleonore", "yes", "I was hoping that you'd agree. Please deliver these 200 gold pieces to the herbalist Charlotta"),
			act("150 gold, then 200 for Charlotta", function(t, bot)
				t.check(money(bot) - saved.before == 350 and gained(bot, 6093) == 0, "the ring for 150 gold; 200 to deliver: " .. (money(bot) - saved.before))
				is(t, bot, S.TheErrand, 1, "the errand")
			end),
			talk("Charlotta", "hi", "Ah, welcome! Welcome Bot Tester 1!"),
			talk("Charlotta", "errand", "Oh, so you brought some gold from Eleonore to me?"),
			talk("Charlotta", "yes", nil),
			act("the gold delivered", function(t, bot)
				is(t, bot, S.TheErrand, 2, "the errand")
				t.check(money(bot) - saved.before == 150, "the 200 gold delivered")
			end),
			talk("Eleonore", "hi", "Be greeted."),
			talk("Eleonore", "errand", "Great, thank you! As promised, here are your 5 gold pieces."),
			talk("Eleonore", "peg leg", "You have returned my ring and proven yourself as trustworthy."),
			talk("Eleonore", "yes", "I am glad to hear that. So please listen: Due to circumstances too complicated to explain now, I met Captain Ray Striker."),
			act("Access to Meriana", function(t, bot)
				t.check(money(bot) - saved.before == 155, "5 gold for the errand")
				is(t, bot, S.AccessToMeriana, 1, "access to Meriana")
				t.check(SI_T.mission(bot, 16) == nil, "Quest Log: The Errand gone when done")
				logIs(t, bot, 5, "Access to Meriana (completed)", nil, "Meriana")
			end),
			-- A Poem for the Mermaid / A Djinn in Love
			talk("Raymond Striker", "hi", "Be greeted."),
			talk("Raymond Striker", "eleonore", "Eleonore ... Yes, I remember her... vaguely."),
			talk("Raymond Striker", "mermaid", "The mermaid is the most beautiful creature I have ever met."),
			talk("Raymond Striker", "mission", "Don't ask about silly missions. All I can think about is this lovely {mermaid}."),
			talk("Marina", "hi", "Oh, hello Bot Tester 1. A {visitor}, how nice!"),
			talk("Marina", "raymond striker", "<giggles> I think he has a crush on me."),
			talk("Ocelus", "hi", "Greetings, dear {visitor} Bot Tester 1."),
			talk("Ocelus", "eleonore", "I heard the birds sing about her beauty."),
			talk("Ocelus", "mermaid", "Oh yes, I noticed that lovely mermaid."),
			talk("Ocelus", "date", "Will you ask the mermaid Marina if she would date me?"),
			talk("Ocelus", "yes", "Thank you. How ironic, a human granting a djinn a wish."),
			talk("Marina", "hi", "Oh, hello Bot Tester 1."),
			talk("Marina", "date", "Is that the best you can do? A true Djinn would have done something more poetic."),
			talk("Ocelus", "hi", "Greetings, dear {visitor} Bot Tester 1."),
			talk("Ocelus", "mermaid", "Oh my. Its not easy to impress a mermaid I guess. Please get me a {love poem}."),
			act("a love poem from Elvith", function(t, bot)
				bot:addItem(6119, 1)
			end),
			talk("Ocelus", "love poem", "Did you get a love poem from Ab'Dendriel?"),
			talk("Ocelus", "yes", "Excellent. Here, with this little spell I enable you to recite the poem like a true elven poet."),
			talk("Marina", "hi", "Oh, hello Bot Tester 1."),
			talk("Marina", "date", "This lovely, exotic Djinn is a true poet."),
			act("the spell broken", function(t, bot)
				is(t, bot, S.ADjinnInLove, 5, "a djinn in love")
				is(t, bot, S.AccessToLagunaIsland, 1, "the Laguna Islands")
				t.check(bot:hasAchievement("Matchmaker"), "the achievement Matchmaker")
				logIs(t, bot, 4, "Access to Laguna Islands (completed)", nil, "Laguna")
				logIs(t, bot, 1, "A Djinn in Love (completed)", nil, "djinn")
				logIs(t, bot, 2, "A Poem for the Mermaid (completed)", nil, "poem")
			end),
			talk("Ocelus", "hi", "Greetings, dear {visitor} Bot Tester 1."),
			talk("Ocelus", "date", "Marina and I have arranged a date already, I am so excited."),
			-- Sabrehaven's trust, the town missions in any order
			talk("Raymond Striker", "hi", "Be greeted."),
			talk("Raymond Striker", "mermaid", "I am deeply ashamed that I lacked the willpower to resist her spell."),
			talk("Raymond Striker", "mission", "Ask around in the settlement where you can help out."),
			act("an atlas, 100 breads, five dolls", function(t, bot)
				bot:addItem(6108, 1)
				bot:addItem(3600, 100)
				bot:addItem(5810, 5)
			end),
			talk("Duncan", "hi", "Hi Bot Tester 1, come closer."),
			talk("Duncan", "mission", "I need a new quality atlas for our captains."),
			talk("Duncan", "mission", "Did you get an atlas of the explorers society as I requested?"),
			talk("Duncan", "yes", "Indeed, what a fine work... the book I mean."),
			talk("Morgan", "hi", "Hello there, Bot Tester 1."),
			talk("Morgan", "mission", "Hm, if you are that eager to work I have an idea how you could help me out."),
			talk("Morgan", "yes", "Alright, we will see. Here, take this letter and deliver it safely to old Eremo on Cormaya."),
			talk("Eremo", "hi", nil),
			talk("Eremo", "letter", "A letter from that youngster Morgan?"),
			talk("Morgan", "hi", "Hello there, Bot Tester 1."),
			talk("Morgan", "mission", "Thank you for delivering my letter to Eremo. I have no more missions for you."),
			act("two missions", function(t, bot)
				is(t, bot, S.ReputationInSabrehaven, 6, "reputation")
				logIs(t, bot, 11, "Reputation in Sabrehaven: Suspicious", "You have finished two missions.", "rep 6")
			end),
			talk("Ariella", "hi", "Hi there Bot Tester 1, and welcome to my {tavern}."),
			talk("Ariella", "mission", "You know, we have plenty of rum here but we lack some basic food."),
			talk("Ariella", "mission", "Are you here to bring me the 100 pieces of bread that I requested?"),
			talk("Ariella", "yes", "What a joy. At least for a few days adequate supply is ensured."),
			talk("Ariella", "mission", "The sailors always tell tales about the famous beer of Carlin."),
			talk("Karl", "hi", "Pshhhht! Not that loud ... but welcome."),
			talk("Karl", "whisper beer", "Do you want to buy a bottle of our finest whisper beer for 80 gold?"),
			talk("Karl", "yes", "Here. Don't take it into the city though."),
			talk("Ariella", "hi", "Hi there Bot Tester 1, and welcome to my {tavern}."),
			talk("Ariella", "mission", "Did you get a sample of the whisper beer from Carlin?"),
			talk("Ariella", "yes", "Thank you very much. I will test this beauty in privacy."),
			talk("Chondur", "hi", "Be greeted, child. What do you want in an old shaman's hut?"),
			talk("Chondur", "mission", "The evil cult has placed a curse on one of the captains here."),
			talk("Chondur", "mission", "Did you bring one of the required pirate voodoo dolls?"),
			talk("Chondur", "yes", "Now I can weaken that curse a bit. Thank you."),
			talk("Chondur", "mission", "Did you bring one of the required pirate voodoo dolls?"),
			talk("Chondur", "yes", "Now I can weaken that curse a bit. Thank you."),
			talk("Chondur", "mission", "Did you bring one of the required pirate voodoo dolls?"),
			talk("Chondur", "yes", "Now I can weaken that curse a bit. Thank you."),
			talk("Chondur", "mission", "Did you bring one of the required pirate voodoo dolls?"),
			talk("Chondur", "yes", "Now I can weaken that curse a bit. Thank you."),
			talk("Chondur", "mission", "Did you bring the last of the required voodoo dolls?"),
			talk("Chondur", "yes", "Finally I can put an end to that curse. I thank you so much."),
			act("Friendly", function(t, bot)
				is(t, bot, S.ReputationInSabrehaven, 13, "reputation")
				t.check(gained(bot, 6108) == 0 and gained(bot, 3600) == 0 and gained(bot, 5810) == 0 and gained(bot, 6106) == 0 and gained(bot, 6113) == 0, "the atlas, the bread, the beer, the letter, the dolls handed in")
				logIs(t, bot, 12, "Reputation in Sabrehaven: Friendly", "You have finished five missions.", "rep 13")
				t.check(SI_T.mission(bot, 11) == nil, "Quest Log: Suspicious gone")
			end),
			-- the counterspell
			act("Dragha's spellbook and three fresh corpses", function(t, bot)
				bot:addItem(6120, 1)
				bot:addItem(4330, 1)
				bot:addItem(3994, 1)
				bot:addItem(4095, 1)
			end),
			talk("Chondur", "spellbook", "Ah, thank you very much! I will honour his memory."),
			talk("Chondur", "counterspell", "You mean, you are interested in a counterspell to cross the energy barrier on Goroma?"),
			talk("Chondur", "yes", "This is really not advisable."),
			talk("Chondur", "yes", "I guess I cannot stop you then."),
			talk("Chondur", "counterspell", "Did you bring the fresh dead chicken?"),
			talk("Chondur", "yes", "Very good! <mumblemumble> 'Your soul shall be protected!' Now, I need a fresh dead rat."),
			talk("Chondur", "counterspell", "Did you bring the fresh dead rat?"),
			talk("Chondur", "yes", "Very good! <chants and dances> 'You shall face black magic without fear!'"),
			talk("Chondur", "counterspell", "Did you bring the fresh dead black sheep?"),
			talk("Chondur", "yes", "Very good! <stomps staff on ground> 'EVIL POWERS SHALL NOT KEEP YOU ANYMORE! SO BE IT!'"),
			talk("Chondur", "counterspell", "Hm. I don't think you need another one of my counterspells to cross the barrier on Goroma."),
			act("the counterspell", function(t, bot)
				is(t, bot, S.TheCounterspell, 4, "counterspell")
				t.check(gained(bot, 6120) == 0 and gained(bot, 4330) == 0 and gained(bot, 3994) == 0 and gained(bot, 4095) == 0, "the spellbook and the corpses taken")
				logIs(t, bot, 15, "The Counterspell (completed)", "You may pass the energy barrier on Goroma.", "counterspell")
			end),
			-- Ray's missions
			talk("Raymond Striker", "hi", "Be greeted."),
			talk("Raymond Striker", "mission", "Indeed, I could use some help."),
			act("Nargor open", function(t, bot)
				is(t, bot, S.AccessToNargor, 1, "access to Nargor")
			end),
			talk("Sandra", "hi", "Hello Bot Tester 1, welcome to the fluid and potion {shop} of Edron."),
			talk("Sandra", "fafnar's fire", "Pssht, not that loud. So they have sent you to get... the stuff?"),
			talk("Sandra", "yes", "Finally. You have no idea how difficult it is to keep something secret here."),
			talk("Sandra", "your continued existence is payment enough", "What?? How dare you?!"),
			talk("Raymond Striker", "hi", "Be greeted."),
			talk("Raymond Striker", "mission", "I think that means 'mission accomplished'. Hehe."),
			talk("Raymond Striker", "mission", "The mission on which I will send you is vital to our cause. It is a sabotage mission."),
			act("the catapult set on fire", function(t, bot)
				is(t, bot, S.ReputationInSabrehaven, 15, "reputation after Fafnar's Fire")
				local catapult = SI_T.byUid(SI_T.MAP.catapult[1], SI_T.MAP.catapult[2])
				local said = catapult and fireBug.onUse(bot, bot:addItem(5467, 1), bot:getPosition(), catapult, catapult:getPosition(), false)
				t.check(said == true, "the fire bug on the catapult's lever")
				is(t, bot, S.RaysMission2, 2, "the sabotage")
			end),
			talk("Raymond Striker", "mission", "You did it! Excellent!"),
			-- Duncan's tortoise egg (with The Ice Islands' Nibelor 3: Animal Activist)
			act("The Ice Islands up to Nibelor 3", function(t, bot)
				bot:setStorageValue(Storage.Quest.U8_0.TheIceIslands.Questline, 9)
			end),
			talk("Duncan", "hi", "Hi Bot Tester 1, come closer."),
			talk("Duncan", "mission", "You did some impressive things."),
			talk("Duncan", "yes", "I am glad to hear this."),
			act("the egg from the nest", function(t, bot)
				bot:addItem(6125, 1)
			end),
			talk("Duncan", "mission", "Did you rescue one of those poor soon-to-be baby tortoises from Nargor?"),
			talk("Duncan", "yes", "A real tortoise egg"),
			talk("Duncan", "mission", "People here tell the tales of your daring deeds."),
			act("Cordial; Animal Activist", function(t, bot)
				is(t, bot, S.ReputationInSabrehaven, 18, "reputation (the egg changes none)")
				t.check(bot:hasAchievement("Animal Activist"), "the achievement Animal Activist")
				logIs(t, bot, 13, "Reputation in Sabrehaven: Cordial", "You have finished eight missions.", "rep 18")
				t.check(SI_T.mission(bot, 12) == nil, "Quest Log: Friendly gone")
			end),
			talk("Raymond Striker", "hi", "Be greeted."),
			talk("Raymond Striker", "mission", "If you manage to accomplish this vital mission you will prove yourself to be a worthy member of our community."),
			-- the spy mission: Vulturenose lets a pirate in (the four pieces worn: stood in for the bot's real gear)
			act("dressed as a pirate", function(t, bot)
				local realSlot = rawget(Player, "getSlotItem")
				local dress = { [CONST_SLOT_HEAD] = 6096, [CONST_SLOT_ARMOR] = 6095, [CONST_SLOT_LEGS] = 5918, [CONST_SLOT_FEET] = 5461 }
				saved.realSlot = realSlot
				rawset(Player, "getSlotItem", function(self, slot)
					if self:getId() == bot:getId() and dress[slot] then
						return { itemid = dress[slot] }
					end
					return realSlot(self, slot)
				end)
			end),
			talk("Vulturenose", "hi", "Hrrrrm. So what?"),
			talk("Vulturenose", "enter", "Hey, I rarely see a dashing pirate like you! Get in, matey!"),
			act("undressed; the three plans read", function(t, bot)
				rawset(Player, "getSlotItem", saved.realSlot)
				is(t, bot, S.YavernDoor, 1, "the tavern door")
				for _, uid in ipairs({ 40001, 40002, 40003 }) do
					plans.onUse(bot, { uid = uid }, bot:getPosition(), nil, bot:getPosition(), false)
				end
				is(t, bot, S.TavernMap3, 1, "plan C")
			end),
			talk("Raymond Striker", "hi", "Be greeted."),
			talk("Raymond Striker", "mission", "Well done, my friend. That will help us a lot."),
			talk("Klaus", "hi", "Ho matey!"),
			talk("Klaus", "mission", "Hmm, you look like a seasoned seadog. Kill Captain Ray Striker, bring me his lucky pillow as a proof and you are our hero!"),
			talk("Raymond Striker", "hi", "Be greeted."),
			talk("Raymond Striker", "mission", "My pillow?? They know me all too well..."),
			talk("Klaus", "hi", "Ho matey!"),
			talk("Klaus", "mission", "Do you have Striker's pillow?"),
			talk("Klaus", "yes", "You DID it!!! Incredible! Boys, lets have a PAAAAAARTY!!!!"),
			talk("Raymond Striker", "hi", "Be greeted."),
			talk("Raymond Striker", "outfit", "Your outfit?? We have more urgent missions to think about than to improve your looks!"),
			talk("Raymond Striker", "mission", "Incredible! You did what no other did even dare to think about!"),
			talk("Raymond Striker", "outfit", "Ah, right! The pirate outfit! Here you go, now you are truly one of us."),
			talk("Raymond Striker", "outfit", false),
			act("the model ship, the pirate outfit, Loyal", function(t, bot)
				t.check(gained(bot, 2994) == 1 and gained(bot, 6105) == 0, "the model ship; the pillow given to Klaus")
				t.check(bot:hasOutfit(151) or bot:hasOutfit(155), "the pirate outfit")
				is(t, bot, S.ReputationInSabrehaven, 21, "reputation")
				logIs(t, bot, 14, "Reputation in Sabrehaven: Loyal (completed)", "You have finished all missions.", "rep 21")
				t.check(SI_T.mission(bot, 13) == nil, "Quest Log: Cordial gone")
			end),
			-- Eleonore after it all (CipSoft's transcript)
			talk("Eleonore", "hi", "Be greeted."),
			talk("Eleonore", "ring", "Thank you again for returning my ring."),
			talk("Eleonore", "errand", "I knew I could trust you."),
			talk("Eleonore", "peg leg", "Psht! Don't say the secret word that loud."),
			talk("Eleonore", "striker", "<blushes> Oh, he is so wonderful. A very special man with a special place in my heart."),
			talk("Eleonore", "mermaid", "I can't thank you enough for freeing my beloved Ray from that evil spell."),
		},
	})
end
