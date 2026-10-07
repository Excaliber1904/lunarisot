-- The Postman Missions end to end (P0-C2, quest lane 2, 2026-10-07; truth sheet deploy/quests/truth/the-postman-missions.md).
-- Bot Tester 1 walks the ten missions with every NPC brought to it (qw_lib bring mode, a quiet square near the Thais
-- temple); the passages are real trips (the bot travels and comes back). Checked on the way: a refused trip (the 3
-- seconds between trips) counts no passage, "cormaya" alone counts nothing (Brodrosch); Kevin's answers at every step,
-- "mission" and "yes" again after each item hand no second bill, present, letterbag or letter and take no step back; a
-- goodbye at mission 2's question leaves Kevin answering; A Strange Fellow's greeting, a "yes" before his question keeps
-- the bill, four "hat"s; the bones one at a time and "all" (only 3115, exactly the missing ones); the present behind
-- the lower right door (east chest), the letterbag behind the lower left (west chest); "dress patterns" (plural);
-- Noodles in any order ("sniff ...", "Do you like that?", the hated smell set by the test); the post horn (2957, not the
-- horn of sundering 3252); Karith's Grand Postman fare and his refusal with scarab cheese; Markwin's eight bodyguards
-- (4 archers, 2 guards, 2 mages) and his letter only with the letter; the four ranks, the hat, the achievement
-- Archpostman, the royal mailboxes' key; a post officer's letter 5 and parcel 10 gold for a member (8 and 15 without);
-- the Quest Log at the main steps. The six measurements are p0e2_postman's (here set through the library).
-- Puts back: the quest's storages, items, gold and bank, the achievement and Ship's Kobold's trip count, conditions,
-- the quest tracker, NPC places.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 420 pm_full (lane 2: -Server 2)
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local DJ = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/dj_lib.lua")
local S = Storage.Quest.U7_24.ThePostmanMissions
local Q = "The Postman Missions"
local SEA = Storage.Quest.U8_4.InServiceOfYalahar.SearoutesAroundYalahar

-- bill, letterbag, present, red bag, letter to Markwin, Waldo's posthorn, post horn, horn of sundering, post officer's
-- hat, bone, big bone, crowbar, banana skin, dirty fur, mouldy cheese, scarab cheese, letter, parcel, label
local ITEMS = { 3216, 3217, 3218, 2859, 3220, 3219, 2957, 3252, 3576, 3115, 3116, 3304, 3104, 3105, 3120, 169, 3505, 3503, 3507 }
local KEYS = { S.Mission01, S.Mission02, S.Mission03, S.Mission04, S.Mission05, S.Mission06, S.Mission07, S.Mission08, S.Mission09, S.Mission10, S.Rank, S.Door, S.BonesBrought, S.NoodlesDislikes, S.MeasurementsBenjamin, S.MeasurementsKroox, S.MeasurementsDove, S.MeasurementsLiane, S.MeasurementsChrystal, S.MeasurementsOlrik, Storage.MarkwinGreeting, SEA.Darashia }
local BUSY = "First you need to complete your current mission." -- (Kevin during a mission: OTServBR's line, no source)
local MARKWIN_GUARDS = { ["Minotaur Archer"] = 4, ["Minotaur Guard"] = 2, ["Minotaur Mage"] = 2 }

local saved

local function act(label, fn)
	return { label = label, act = fn }
end

local function talk(npc, say, expect)
	return { npc = npc, say = say, expect = expect }
end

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

local function value(t, bot, key, want, label)
	t.check(bot:getStorageValue(key) == want, string.format("%s (%d, got %d)", label, want, bot:getStorageValue(key)))
end

local function logIs(t, bot, index, wantText, label)
	local name, text = DJ.mission(bot, Q, index)
	t.check(text == wantText, string.format("Quest Log %s #%d %s: %s", Q, index, label, tostring(name) .. ": " .. tostring(text)))
end

local function count(bot, id)
	return bot:getItemCount(id) - (saved.items[id] or 0)
end

local function home(label)
	return act(label or "back to the quiet square", function(t, bot)
		bot:teleportTo(saved.spot)
	end)
end

-- a real trip: the captain's question, "yes", the bot lands at `destination`, the passage counted (Mission01 = want)
local function trip(captain, word, destination, want)
	return {
		home(),
		talk(captain, "hi", nil),
		talk(captain, word, has("for")),
		talk(captain, "yes", nil),
		act(captain .. "'s trip", function(t, bot)
			t.check(bot:getPosition() == destination, string.format("%s: the bot arrived at %s (it is at %s)", captain, destination:toString(), bot:getPosition():toString()))
			value(t, bot, S.Mission01, want, captain .. ": the passage counted (Mission01)")
		end),
	}
end

-- Kevin's chest: the quest_system2 handler on the real chest
local function chest(t, bot, pos, uid)
	local box = Tile(pos):getItemById(2472)
	t.check(box ~= nil and box:getUniqueId() == uid, string.format("the chest at %s (uid %d)", pos:toString(), uid))
	if box then
		t.capture("data-otservbr-global/scripts/actions/other/others/quest_system2.lua")[1].onUse(bot, box, pos, nil, pos, false)
	end
end

return function(t)
	local steps = {}
	local function add(list)
		for _, s in ipairs(list) do
			steps[#steps + 1] = s
		end
	end

	-- mission 1: joining, the four passages
	add({
		talk("Kevin", "hi", nil),
		talk("Kevin", "mission", DJ.exactly("You are not a member of our guild yet! We have high standards for our members. To rise in our guild is a difficult but rewarding task. Are you interested in joining?")),
		talk("Kevin", "yes", has("Hm, I might consider your proposal")),
		talk("Kevin", "yes", has("Excellent! Your first task will be quite simple.")),
		talk("Kevin", "yes", has("First travel with Captain Bluebear's ship from Thais to Carlin, understood?")),
		talk("Kevin", "yes", has("Once you have done that you will travel with Uzon to Edron.")),
		talk("Kevin", "yes", has("Next, travel with Captain Seahorse to the city of Venore.")),
		talk("Kevin", "yes", has("Finally, find the technomancer Brodrosch")),
		talk("Kevin", "yes", DJ.exactly("Ok, remember: the Tibian mail service puts trust in you! Don't fail and report back soon. Just tell me about your {mission}.")),
		act("mission 1 taken", function(t, bot)
			value(t, bot, S.Mission01, 1, "mission 1 taken (Mission01)")
			logIs(t, bot, 1, "Kevin wants you to travel with Captain Bluebear to Carlin.", "1")
		end),
		home(),
		talk("Captain Bluebear", "hi", nil),
		talk("Captain Bluebear", "carlin", has("Carlin")),
		act("the 3 seconds between trips", function(t, bot)
			bot:kv():set("npc-exhaustion", os.time() + 10)
		end),
		talk("Captain Bluebear", "yes", DJ.exactly("Sorry, but you need to wait three seconds before travel again.")),
		act("a refused trip counts nothing", function(t, bot)
			t.check(bot:getPosition() == saved.spot, "the refused trip left the bot where it was")
			value(t, bot, S.Mission01, 1, "a refused trip counts no passage (Mission01)")
			bot:kv():remove("npc-exhaustion")
		end),
	})
	add(trip("Captain Bluebear", "carlin", Position(32387, 31820, 6), 2))
	add(trip("Uzon", "edron", Position(33193, 31783, 3), 3))
	add(trip("Captain Seahorse", "venore", Position(32954, 32022, 6), 4))
	add({
		home(),
		talk("Brodrosch", "hi", nil),
		talk("Brodrosch", "cormaya", has("Cormaya")),
		act("cormaya alone", function(t, bot)
			value(t, bot, S.Mission01, 4, "saying \"cormaya\" counts no passage (Mission01)")
		end),
		talk("Brodrosch", "yes", nil),
		act("Brodrosch's trip", function(t, bot)
			t.check(bot:getPosition() == Position(33311, 31989, 15), "Brodrosch: the bot arrived at Cormaya")
			value(t, bot, S.Mission01, 5, "Brodrosch: the passage counted (Mission01)")
		end),
		home(),
	})

	-- mission 2: the jammed mailbox; a goodbye at Kevin's question; the title and the bill
	add({
		talk("Kevin", "hi", nil),
		talk("Kevin", "mission", has("So you have finally made it!")),
		talk("Kevin", "yes", has("One of our mailboxes was reported to be jammed.")),
		act("the mailbox", function(t, bot)
			value(t, bot, S.Mission02, 1, "mission 2 taken (Mission02)")
			local crowbar = bot:addItem(3304, 1)
			local box = Tile(Position(32013, 31562, 4)):getItemById(3501)
			t.check(box ~= nil and box:getActionId() == 100, "Folda's mailbox (action id 100)")
			onUseCrowbar(bot, crowbar, crowbar:getPosition(), box, box:getPosition(), false)
			value(t, bot, S.Mission02, 2, "the crowbar fixed the mailbox (Mission02)")
		end),
		talk("Kevin", "hi", nil),
		talk("Kevin", "mission", has("Excellent, you got it fixed!")),
		talk("Kevin", "bye", nil),
		act("Kevin's question left", function(t, bot)
			value(t, bot, S.Mission02, 2, "a goodbye at Kevin's question takes no step (Mission02)")
		end),
		talk("Kevin", "hi", nil),
		talk("Kevin", "mission", has("Excellent, you got it fixed!")),
		talk("Kevin", "yes", has("For your noble deeds I grant you the title Assistant Postofficer.")),
		talk("Kevin", "yes", has("I need you to deliver a bill to the stage magician David Brassacres.")),
		act("the bill", function(t, bot)
			value(t, bot, S.Rank, 1, "Assistant Postman (Rank)")
			value(t, bot, S.Mission03, 1, "mission 3 taken (Mission03)")
			t.check(count(bot, 3216) == 1, "Kevin: one bill")
		end),
		talk("Kevin", "mission", DJ.exactly(BUSY)),
		talk("Kevin", "yes", false),
		act("no second bill", function(t, bot)
			t.check(count(bot, 3216) == 1, "\"mission\" and \"yes\" again: still one bill")
		end),
	})

	-- mission 3: A Strange Fellow
	add({
		talk("A Strange Fellow", "hi", has("Uh? What do you want, ")),
		talk("A Strange Fellow", "yes", false),
		act("the bill kept", function(t, bot)
			t.check(count(bot, 3216) == 1, "a \"yes\" before his question keeps the bill")
		end),
		talk("A Strange Fellow", "hat", DJ.exactly("What? My hat?? Theres... nothing special about it!")),
		talk("A Strange Fellow", "hat", DJ.exactly("Stop bugging me about that hat, do you listen?")),
		talk("A Strange Fellow", "hat", DJ.exactly("Hey! Don't touch that hat! Leave it alone!!! Don't do this!!!!")),
		talk("A Strange Fellow", "hat", has("I am David Brassacres, the magnificent")),
		talk("A Strange Fellow", "bill", DJ.exactly("A bill? Oh boy so you are delivering another bill to poor me?")),
		talk("A Strange Fellow", "yes", DJ.exactly("Ok, ok, I'll take it. I guess I have no other choice anyways. And now leave me alone in my misery please.")),
		act("the bill delivered", function(t, bot)
			value(t, bot, S.Mission03, 2, "the bill delivered (Mission03)")
			t.check(count(bot, 3216) == 0, "A Strange Fellow took the bill")
			for _, c in ipairs(Game.getSpectators(bot:getPosition(), false, false, 3, 3, 3, 3)) do
				if c:isMonster() and c:getName() == "Rabbit" then
					c:remove() -- (his rabbits, at the brought NPC's side)
				end
			end
		end),
	})

	-- mission 4: the bones
	add({
		talk("Kevin", "hi", nil),
		talk("Kevin", "mission", has("You truly got him?")),
		talk("Kevin", "yes", has("Collect 20 bones like the one in my room to the left and report here.")),
		act("two bones", function(t, bot)
			value(t, bot, S.Mission04, 1, "mission 4 taken (Mission04)")
			bot:addItem(3115, 2)
		end),
		talk("Kevin", "mission", DJ.exactly("Do you bring a bone for our officers' safety fund?")),
		talk("Kevin", "yes", DJ.exactly("Excellent! You have collected 1 bones. Just report about your mission again if you find more.")),
		act("more bones and a big bone", function(t, bot)
			t.check(count(bot, 3115) == 1, "one bone taken")
			bot:addItem(3115, 25)
			bot:addItem(3116, 1)
		end),
		talk("Kevin", "all", DJ.exactly("Are you sure you have collected all the 20 bones needed?")),
		talk("Kevin", "yes", DJ.exactly("You have collected 20 bones. Excellent! Now let's talk about further missions if you are interested.")),
		act("the bones delivered", function(t, bot)
			value(t, bot, S.Mission04, 2, "20 bones in all (Mission04)")
			t.check(count(bot, 3115) == 7 and count(bot, 3116) == 1, string.format("Kevin took exactly 19 more bones and no big bone (%d bones, %d big bones over)", count(bot, 3115), count(bot, 3116)))
		end),
		talk("Kevin", "mission", has("You have made it! We have enough bones for the fund!")),
		talk("Kevin", "yes", DJ.exactly("Your eagerness is a virtue, young one, but first let's talk about advancement.")),
		talk("Kevin", "advancement", DJ.exactly("You are worthy indeed. Do you want to advance in our guild?")),
		talk("Kevin", "yes", has("I grant you the title of postman.")),
		act("Postman", function(t, bot)
			value(t, bot, S.Rank, 2, "Postman (Rank)")
			t.check(count(bot, 3576) == 1, "the post officer's hat")
		end),
	})

	-- mission 5: the present (behind the lower right door: the east chest)
	add({
		talk("Kevin", "mission", has("You have made it! We have enough bones for the fund!")),
		talk("Kevin", "yes", has("You will find the present behind the door here on the lower right side of this room.")),
		talk("Kevin", "mission", DJ.exactly(BUSY)),
		talk("Kevin", "yes", false),
		act("the present's chest", function(t, bot)
			value(t, bot, S.Mission05, 1, "mission 5 taken, and only once (Mission05)")
			chest(t, bot, Position(32567, 32024, 6), 3120)
			t.check(count(bot, 3218) == 0 and count(bot, 3217) == 0, "the lower left (west) chest gives nothing now (it holds the letterbag)")
			chest(t, bot, Position(32569, 32024, 6), 3116)
			t.check(count(bot, 3218) == 1, "the lower right (east) chest: the present")
			value(t, bot, S.Mission05, 2, "the present taken (Mission05)")
			chest(t, bot, Position(32569, 32024, 6), 3116)
			t.check(count(bot, 3218) == 1, "the chest gives the present once")
		end),
		talk("Kevin", "hi", nil),
		talk("Kevin", "mission", DJ.exactly(BUSY)),
		talk("Dermot", "hi", nil),
		talk("Dermot", "present", has("You have a present for me??")),
		talk("Dermot", "yes", nil),
		act("the present delivered", function(t, bot)
			value(t, bot, S.Mission05, 3, "the present delivered (Mission05)")
			t.check(count(bot, 3218) == 0, "Dermot took the present")
		end),
	})

	-- mission 6: the uniforms
	add({
		talk("Kevin", "hi", nil),
		talk("Kevin", "mission", has("Splendid, I knew we could trust you.")),
		talk("Kevin", "yes", has("Please travel to Venore and negotiate with Hugo Chief a contract for new uniforms.")),
		talk("Hugo", "hi", nil),
		talk("Hugo", "uniforms", has("A new uniform for the post officers?")),
		talk("Hugo", "dress patterns", has("It was ... wonderous beyond wildest imaginations!")),
		talk("Kevin", "hi", nil),
		talk("Kevin", "dress patterns", has("first ask the great technomancer in Kazordoon")),
		talk("Talphion", "hi", nil),
		talk("Talphion", "dress patterns", DJ.exactly("DRESS FLATTEN? WHO WANTS ME TO FLATTEN A DRESS?")),
		talk("Talphion", "dress patterns", DJ.exactly("A PRESS LANTERN? NEVER HEARD ABOUT IT!")),
		talk("Talphion", "dress patterns", DJ.exactly("CHESS? I DONT PLAY CHESS!")),
		talk("Talphion", "dress patterns", DJ.exactly("A PATTERN IN THIS MESS?? HEY DON'T INSULT MY MACHINEHALL!")),
		talk("Talphion", "dress patterns", has("AH YES! I WORKED ON THE DRESS PATTERN FOR THOSE UNIFORMS.")),
		talk("Kevin", "hi", nil),
		talk("Kevin", "dress pattern", has("The mail with Talphion's instructions just arived.")),
		{ npc = "Queen Eloise", say = "hail queen", expect = nil, channel = "say" },
		talk("Queen Eloise", "uniforms", has("I remember about those uniforms")),
		talk("Kevin", "hi", nil),
		talk("Kevin", "dress pattern", has("The queen has sent me the samples we needed.")),
		talk("Kevin", "yes", has("Tell him to SNIFF, then the object.")),
		act("Noodles' smells", function(t, bot)
			value(t, bot, S.Mission06, 7, "to Noodles (Mission06)")
			bot:addItem(3104, 1)
			bot:addItem(3105, 1)
			bot:addItem(3120, 1)
			bot:setStorageValue(S.NoodlesDislikes, 2) -- he hates the fur (the test's choice; the game picks at random)
		end),
		talk("Noodles", "hi", nil),
		talk("Noodles", "sniff banana skin", DJ.exactly("<sniff><sniff>")),
		talk("Noodles", "do you like that?", DJ.exactly("Woof!")),
		talk("Noodles", "sniff moldy cheese", DJ.exactly("<sniff><sniff>")),
		talk("Noodles", "do you like that?", DJ.exactly("Woof!")),
		talk("Noodles", "sniff dirty fur", DJ.exactly("<sniff><sniff>")),
		talk("Noodles", "do you like that?", DJ.exactly("Meeep! Grrrrr! <spits>")),
		act("Noodles spat", function(t, bot)
			value(t, bot, S.Mission06, 10, "Noodles hates the fur (Mission06)")
			bot:setStorageValue(S.NoodlesDislikes, -1)
			bot:setStorageValue(S.Mission06, 7)
		end),
		talk("Noodles", "banana skin", DJ.exactly("<sniff><sniff>")),
		talk("Noodles", "do you like that?", nil),
		act("a smell picked for the character", function(t, bot)
			local hated = bot:getStorageValue(S.NoodlesDislikes)
			t.check(hated >= 1 and hated <= 3, "the first \"Do you like that?\" picks the smell he hates (" .. hated .. ")")
			t.check(bot:getStorageValue(S.Mission06) == (hated == 1 and 10 or 7), "he spits only at that smell")
			bot:setStorageValue(S.Mission06, 10)
		end),
		talk("Kevin", "hi", nil),
		talk("Kevin", "dress pattern", has("Tell Hugo that we order those uniforms.")),
		talk("Kevin", "mission", DJ.exactly("First you need to complete your current mission.")),
		act("no step back", function(t, bot)
			value(t, bot, S.Mission05, 4, "\"mission\" during mission 6 gives no new present (Mission05)")
			t.check(count(bot, 3218) == 0, "no second present")
		end),
		talk("Hugo", "hi", nil),
		talk("Hugo", "dress pattern", has("By the gods of fashion!")),
		talk("Kevin", "hi", nil),
		talk("Kevin", "mission", has("Excellent! Another job well done!")),
		talk("Kevin", "yes", DJ.exactly("Your eagerness is a virtue, young one, but first let's talk about advancement.")),
		talk("Kevin", "advancement", DJ.exactly("You are worthy indeed. Do you want to advance in our guild?")),
		talk("Kevin", "yes", has("From now on it shall be known that you are a grand postman.")),
		act("Grand Postman", function(t, bot)
			value(t, bot, S.Rank, 3, "Grand Postman (Rank)")
			value(t, bot, S.Mission06, 13, "mission 6 done (Mission06)")
		end),
	})

	-- mission 7 (the six measurements: p0e2_postman) and mission 8: Waldo
	add({
		talk("Kevin", "mission", has("Excellent! Another job well done!")),
		talk("Kevin", "yes", has("he needs the measurements of our postofficers")),
		act("the six measurements", function(t, bot)
			for _, key in ipairs(ThePostmanMissions.MEASUREMENTS) do
				ThePostmanMissions.addMeasurement(bot, key)
			end
			value(t, bot, S.Mission07, ThePostmanMissions.ALL, "all six measurements (Mission07)")
		end),
		talk("Kevin", "mission", has("Once more you have impressed me!")),
		talk("Kevin", "yes", has("Our Courier Waldo has been missing for a while.")),
		talk("Kevin", "yes", has("Find out about his whereabouts")),
		act("Waldo", function(t, bot)
			value(t, bot, S.Mission08, 1, "mission 8 taken (Mission08)")
			local body = Tile(Position(32514, 32248, 8)):getItemById(4240)
			t.check(body ~= nil and body:getUniqueId() == 3118, "Waldo's body (uid 3118)")
			t.capture("data-otservbr-global/scripts/quests/the_postman_missions_quest/actions_waldos_posthorn.lua")[1].onUse(bot, body, body:getPosition(), nil, body:getPosition(), false)
			t.check(count(bot, 3219) == 1, "Waldo's posthorn")
			value(t, bot, S.Mission08, 2, "Waldo found (Mission08)")
			logIs(t, bot, 8, "You have found Waldo's posthorn, report back to Kevin!", "2")
		end),
		talk("Kevin", "hi", nil),
		talk("Kevin", "mission", has("So Waldo is dead?")),
		talk("Kevin", "yes", has("Thank you. We will honour this.")),
		talk("Kevin", "yes", DJ.exactly("Your eagerness is a virtue, young one, but first let's talk about advancement.")),
		talk("Kevin", "advancement", DJ.exactly("You are worthy indeed. Do you want to advance in our guild?")),
		talk("Kevin", "yes", has("earned the privilege of your own post horn")),
		act("Grand Postman for Special Operations", function(t, bot)
			value(t, bot, S.Rank, 4, "Grand Postman for Special Operations (Rank)")
			t.check(count(bot, 2957) == 1 and count(bot, 3252) == 0, "the post horn (2957), not the horn of sundering")
			t.check(bot:getStorageValue(S.Mission09) < 1, "mission 9 not given yet (its door stays shut)")
		end),
	})

	-- Karith (Yalahar): the Grand Postman's fare, and no passage with scarab cheese
	add({
		act("Karith's route", function(t, bot)
			bot:setStorageValue(SEA.Darashia, 1)
			saved.goldBefore = bot:getMoney() + bot:getBankBalance()
		end),
		talk("Karith", "hi", nil),
		talk("Karith", "darashia", has("for 200 gold?")),
		act("a scarab cheese", function(t, bot)
			bot:addItem(169, 1)
		end),
		talk("Karith", "yes", DJ.exactly("Phew! What is that stench? I won't take you anywhere with that cheese!")),
		act("no passage with cheese", function(t, bot)
			t.check(bot:getPosition() == saved.spot and bot:getMoney() + bot:getBankBalance() == saved.goldBefore, "Karith: no passage and no fare with scarab cheese")
			bot:removeItem(169, 1)
		end),
		talk("Karith", "darashia", has("for 200 gold?")),
		talk("Karith", "yes", DJ.exactly("Set the sails!")),
		act("Karith's fare", function(t, bot)
			t.check(saved.goldBefore - (bot:getMoney() + bot:getBankBalance()) == 200 and bot:getPosition() == Position(33289, 32480, 6), "Karith: Darashia for 200 gold (210 less the Grand Postman's 10)")
		end),
		home(),
	})

	-- mission 9: the letters for Santa Claus (behind the lower left door: the west chest)
	add({
		talk("Kevin", "hi", nil),
		talk("Kevin", "mission", DJ.exactly("So are you ready for another mission?")),
		talk("Kevin", "yes", has("Behind the lower left door you will find a bag.")),
		talk("Kevin", "mission", DJ.exactly(BUSY)),
		talk("Kevin", "yes", false),
		act("the letterbag", function(t, bot)
			value(t, bot, S.Mission09, 1, "mission 9 taken, and only once (Mission09)")
			t.check(bot:getFreeCapacity() >= 50000, string.format("the bot can carry the letterbag (500 oz; free %d oz)", bot:getFreeCapacity() / 100))
			chest(t, bot, Position(32567, 32024, 6), 3120)
			t.check(count(bot, 3217) == 1, "the lower left (west) chest: the letterbag")
			value(t, bot, S.Mission09, 2, "the letterbag taken (Mission09)")
			local bag = bot:getItemById(3217, true)
			local mailbox = Tile(Position(31948, 31711, 6)):getItemById(3221)
			t.check(mailbox ~= nil and mailbox:getActionId() == 101, "Santa Claus' mailbox (action id 101)")
			t.capture("data-otservbr-global/scripts/quests/the_postman_missions_quest/actions_package.lua")[1].onUse(bot, bag, bag:getPosition(), mailbox, mailbox:getPosition(), false)
			value(t, bot, S.Mission09, 3, "the letters delivered (Mission09)")
			t.check(count(bot, 3217) == 0 and count(bot, 2859) == 1, "the letterbag became a red bag")
		end),
		talk("Kevin", "hi", nil),
		talk("Kevin", "mission", has("You did it? I hope you did not catch a flu in the cold!")),
		talk("Kevin", "yes", has("It's a letter from the mother of Markwin")),
		talk("Kevin", "mission", DJ.exactly(BUSY)),
		talk("Kevin", "yes", false),
		act("the letter", function(t, bot)
			value(t, bot, S.Mission10, 1, "mission 10 taken (Mission10)")
			value(t, bot, S.Mission09, 4, "mission 9 done, and it stays done (Mission09)")
			t.check(count(bot, 3220) == 1, "one letter to Markwin")
		end),
	})

	-- mission 10: Markwin
	add({
		talk("Markwin", "hi", nil),
		act("his bodyguards", function(t, bot)
			local found = {}
			for _, c in ipairs(Game.getSpectators(Position(32418, 32147, 15), false, false, 1, 1, 1, 1)) do
				if c:isMonster() and MARKWIN_GUARDS[c:getName()] then
					found[c:getName()] = (found[c:getName()] or 0) + 1
					c:remove()
				end
			end
			t.check(found["Minotaur Archer"] == 4 and found["Minotaur Guard"] == 2 and found["Minotaur Mage"] == 2, string.format("the first greeting calls 4 archers, 2 guards and 2 mages (%s, %s, %s)", tostring(found["Minotaur Archer"]), tostring(found["Minotaur Guard"]), tostring(found["Minotaur Mage"])))
			bot:teleportTo(Position(32369, 32241, 7)) -- away, so the talk ends (no "bye": his goodbye burns)
		end),
		home("back to Markwin"),
		talk("Markwin", "hi", has("my guards are defeated!")),
		talk("Markwin", "letter", has("A letter from my Moohmy??")),
		act("the letter put aside", function(t, bot)
			bot:removeItem(3220, 1)
		end),
		talk("Markwin", "yes", DJ.exactly("Don't mock the king of the minotaurs or you will regret that!")),
		act("the letter back", function(t, bot)
			value(t, bot, S.Mission10, 1, "no letter, no delivery (Mission10)")
			bot:addItem(3220, 1)
		end),
		talk("Markwin", "letter", has("A letter from my Moohmy??")),
		talk("Markwin", "yes", DJ.exactly("Uhm, well thank you, hornless beeing.")),
		act("the letter delivered", function(t, bot)
			value(t, bot, S.Mission10, 2, "the letter delivered (Mission10)")
			t.check(count(bot, 3220) == 0, "Markwin took the letter")
		end),
		talk("Kevin", "hi", nil),
		talk("Kevin", "mission", has("You have delivered that letter?")),
		talk("Kevin", "advancement", DJ.exactly("You are worthy indeed. Do you want to advance in our guild?")),
		talk("Kevin", "yes", has("I grant you the title of archpostman.")),
		act("Archpostman", function(t, bot)
			value(t, bot, S.Rank, 5, "Archpostman (Rank)")
			value(t, bot, S.Door, 1, "the royal mailboxes' key (Door)")
			t.check(bot:hasAchievement("Archpostman"), "the achievement Archpostman")
		end),
		talk("Kevin", "mission", DJ.exactly("You have mastered all our current missions. There's nothing left to be done ... for now.")),
		talk("Kevin", "advancement", DJ.exactly("Sorry, but you are not yet ready for advancement.")),
		talk("Kevin", "job", DJ.exactly("I am the head of the Tibian Postmaster's Guild.")),
		talk("Kevin", "member", has("You are already a member, ")),

		-- characters OTServBR's Kevin sent back (mission 5 given again during mission 6, mission 9 during mission 10)
		act("an old character sent back to mission 5", function(t, bot)
			bot:setStorageValue(S.Rank, 2)
			bot:setStorageValue(S.Mission05, 1)
		end),
		talk("Kevin", "mission", DJ.exactly("Excellent! Another job well done! Would you accept another mission?")),
		act("mission 5 put right", function(t, bot)
			value(t, bot, S.Mission05, 4, "Kevin puts mission 5 back where mission 6 says it is (Mission05)")
			bot:setStorageValue(S.Rank, 4)
			bot:setStorageValue(S.Mission09, 1)
			bot:setStorageValue(S.Mission10, 1)
		end),
		talk("Kevin", "mission", DJ.exactly(BUSY)),
		act("mission 9 put right", function(t, bot)
			value(t, bot, S.Mission09, 4, "Kevin puts mission 9 back where mission 10 says it is (Mission09)")
			value(t, bot, S.Mission10, 1, "and mission 10 stays (Mission10)")
			bot:setStorageValue(S.Rank, 5)
			bot:setStorageValue(S.Mission10, 3)
		end),
		talk("Kevin", "yes", false),
		act("the doors' keys", function(t, bot)
			local function doorKey(pos)
				local tile = Tile(pos)
				for _, item in ipairs(tile and tile:getItems() or {}) do
					if item:getActionId() > 0 then
						return item:getActionId()
					end
				end
				local ground = tile and tile:getGround()
				return ground and ground:getActionId() or 0
			end
			t.check(doorKey(Position(32569, 32023, 6)) == S.Mission05, "Kevin's lower right door opens with mission 5 (the present)")
			t.check(doorKey(Position(32567, 32023, 6)) == S.Mission09, "Kevin's lower left door opens with mission 9 (the letterbag)")
			t.check(doorKey(Position(33744, 31322, 7)) == S.Door, "Rascacoon's royal mailbox door opens with the Archpostman's key")
		end),
	})

	-- a post officer's prices: 5 and 10 gold for a member, 8 and 15 otherwise
	add({
		talk("Benjamin", "hi", nil),
		talk("Benjamin", "trade", nil),
		act("a member's prices", function(t, bot)
			local benjamin = QW.npcNear("Benjamin", bot:getPosition(), 2)
			local before = bot:getMoney() + bot:getBankBalance()
			benjamin:sellItem(bot, 3505, 1, 0, 0, false, false)
			local letter = before - (bot:getMoney() + bot:getBankBalance())
			benjamin:sellItem(bot, 3503, 1, 0, 0, false, false)
			local parcel = before - letter - (bot:getMoney() + bot:getBankBalance())
			t.check(letter == 5 and parcel == 10, string.format("Benjamin: a letter for 5 and a parcel for 10 gold to a member (%d, %d)", letter, parcel))
			bot:setStorageValue(S.Rank, -1)
		end),
		talk("Benjamin", "trade", nil),
		act("the usual prices", function(t, bot)
			local benjamin = QW.npcNear("Benjamin", bot:getPosition(), 2)
			local before = bot:getMoney() + bot:getBankBalance()
			benjamin:sellItem(bot, 3505, 1, 0, 0, false, false)
			t.check(before - (bot:getMoney() + bot:getBankBalance()) == 8, "Benjamin: a letter for 8 gold to a non-member")
			bot:setStorageValue(S.Rank, 5)
		end),
	})

	QW.run(t, {
		bring = true,
		npcs = {
			Kevin = Position(32568, 32018, 6),
			["Captain Bluebear"] = Position(32310, 32209, 6),
			Uzon = Position(32536, 31836, 4),
			["Captain Seahorse"] = Position(33175, 31763, 6),
			Brodrosch = Position(32659, 31957, 15),
			["A Strange Fellow"] = Position(32909, 32076, 9),
			Dermot = Position(32165, 32437, 7),
			Hugo = Position(32950, 32102, 5),
			Talphion = Position(32564, 31895, 12),
			["Queen Eloise"] = Position(32314, 31754, 7),
			Noodles = Position(32315, 32178, 6),
			Karith = Position(32818, 31278, 5),
			Markwin = Position(32416, 32145, 15),
			Benjamin = Position(32349, 32219, 7),
		},
		setup = function(t, bot)
			saved = { keys = {}, items = {}, money = bot:getMoney(), bank = bot:getBankBalance(), arch = bot:hasAchievement("Archpostman") }
			-- the real trips count toward the achievement Ship's Kobold: its counter is put back too
			saved.kobold = bot:kv():scoped("achievements"):get("Ship's Kobold-progress")
			for _, key in ipairs(KEYS) do
				saved.keys[key] = bot:getStorageValue(key)
				bot:setStorageValue(key, -1)
			end
			for _, id in ipairs(ITEMS) do
				saved.items[id] = bot:getItemCount(id)
			end
			if bot:getMoney() < 2000 then
				bot:addMoney(2000 - bot:getMoney()) -- the fares and the post office (put back at the end)
			end
			bot:kv():remove("npc-exhaustion")
			local spot = DJ.quietSpot(Position(32369, 32241, 7))
			t.check(spot ~= nil, "a quiet square in the Thais temple area (no other NPC within earshot)")
			if spot then
				bot:teleportTo(spot)
				saved.spot = bot:getPosition()
			end
		end,
		finish = function(t, bot)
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
			if not saved.arch and bot:hasAchievement("Archpostman") then
				bot:removeAchievement("Archpostman")
				fixed[#fixed + 1] = "achievement Archpostman"
			end
			bot:removeCondition(CONDITION_FIRE)
			bot:kv():remove("npc-exhaustion")
			local achievements = bot:kv():scoped("achievements")
			if saved.kobold == nil then
				achievements:remove("Ship's Kobold-progress")
			else
				achievements:set("Ship's Kobold-progress", saved.kobold)
			end
			AFT.forgetTracker(bot, Q)
			t.log("put back: " .. (#fixed == 0 and "nothing else" or table.concat(fixed, ", ")))
		end,
		steps = steps,
	})
end
