-- The Shattered Isles' gates and fixes (P0-D, quest lane 1, 2026-10-07; truth sheet deploy/quests/truth/the-shattered-isles.md):
--   Sebastian sails to Nargor only with access, which Ray's first mission gives; Raymond is free only after Marina's
--   second date, answers "outfit", "pirate" and "task" as CipSoft's transcript; his sabotage report and the catapult
--   read the mission alone (Duncan's egg set the reputation the catapult wanted), a late egg keeps "Loyal"; Chondur's
--   counterspell after a "no", one corpse per question, his dolls one by one; the town missions in any order (Chondur,
--   Duncan, Ariella's beer from Karl, Morgan's letter to Eremo, a lost letter after 7 days), a character from the old
--   fixed order moved to the new steps; Zoltan and the citadel's barrier (once per attuning); the Teleportation Hub's
--   way on only after the way back; the mushrooms burn at every entry; Jack Fate's Goroma for 500; Ocelus' date from
--   "mermaid"; Vulturenose refuses anyone; Eleonore's gold to the bank when the bags are full; the Quest Log's
--   reputation (one line at a time) and the citadel's mission.
-- Puts back: the quest's storages, items, gold and bank, capacity, the achievements, the pirate outfit, the quest
-- tracker, every NPC's place, the mushrooms on the basins.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 420 si_gates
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

local function set(bot, values)
	for key, value in pairs(values) do
		bot:setStorageValue(S[key] or key, value)
	end
end

-- a script of the batch; nil (and a FAIL) when the file is not there (the old code)
local function capture(t, path)
	local ok, got = pcall(t.capture, path)
	t.check(ok and got and got[1] ~= nil, "the script " .. path .. (ok and "" or (": " .. tostring(got))))
	return ok and got and got[1] or nil
end

local function removeMushrooms()
	for _, basin in ipairs(SI_T.MAP.basins) do
		local tile = Tile(basin[1])
		for _, id in ipairs({ 3723, 3725, 3732, 3728 }) do
			local item = tile and tile:getItemById(id)
			while item do
				item:remove()
				item = tile:getItemById(id)
			end
		end
	end
end

return function(t)
	local DIR = "data-otservbr-global/scripts/quests/"
	local fireBug = capture(t, DIR .. "others/actions_fire_bug.lua")
	local mushrooms = capture(t, DIR .. "the_shattered_isles_quest/movement_teleport.lua")
	local hubAndCitadel = { pcall(t.capture, DIR .. "the_shattered_isles_quest/movements_hub_and_citadel.lua") }
	t.check(hubAndCitadel[1] and hubAndCitadel[2] and hubAndCitadel[2][2] ~= nil, "the hub and the citadel's scripts")
	-- the file's handlers in order: the start-up event, the hub's squares, the barrier
	local hub = hubAndCitadel[1] and hubAndCitadel[2] and hubAndCitadel[2][2] or nil
	local barrier = hubAndCitadel[1] and hubAndCitadel[2] and hubAndCitadel[2][3] or nil

	QW.run(t, {
		bring = true,
		npcs = SI_T.NPCS,
		setup = function(t, bot)
			saved = SI_T.save(bot)
			saved.spot = bot:getPosition()
			SI_T.reset(bot)
			bot:setStorageValue(S.DefaultStart, 1) -- the questline in the Quest Log (Eleonore's first talk sets it)
			removeMushrooms()
			bot:addMoney(3000)
			-- Ankrahmun's temple: no NPC within 130 squares (es_lib.lua's quiet square)
			local spot = ES_T.quietSpot(Position(33194, 32853, 8))
			t.check(spot ~= nil, "a quiet square in the Ankrahmun temple area")
			if spot then
				bot:teleportTo(spot)
			end
		end,
		finish = function(t, bot)
			removeMushrooms()
			local fixed = SI_T.restore(bot, saved, AFT.forgetTracker)
			t.log("put back: " .. (fixed ~= "" and fixed or "nothing else"))
			bot:teleportTo(saved.spot)
		end,
		steps = {
			-- Sebastian: Nargor only with access (it had none: anyone sailed)
			talk("Sebastian", "hi", "Ho, Bot Tester 1!"),
			talk("Sebastian", "nargor", false),
			act("Ray's first mission accepted", function(t, bot)
				set(bot, { AccessToNargor = 1 })
			end),
			talk("Sebastian", "nargor", "Ah, I see. Ready to go to Nargor for 50 gold pieces?"),
			talk("Sebastian", "no", nil),
			-- Ocelus: the date from "mermaid" (it needed "eleonore" and Raymond's and Marina's talks first)
			talk("Ocelus", "hi", "Greetings, dear {visitor} Bot Tester 1."),
			talk("Ocelus", "mermaid", "Oh yes, I noticed that lovely mermaid. From afar of course."),
			talk("Ocelus", "date", "Will you ask the mermaid Marina if she would date me?"),
			talk("Ocelus", "yes", "Thank you. How ironic, a human granting a djinn a wish."),
			act("the date asked for", function(t, bot)
				is(t, bot, S.ADjinnInLove, 1, "a djinn in love")
			end),
			-- Raymond: enchanted until Marina's second date
			act("the poem given, the date not yet", function(t, bot)
				set(bot, { ADjinnInLove = 4, APoemForTheMermaid = 3 })
			end),
			talk("Raymond Striker", "hi", "Be greeted."),
			talk("Raymond Striker", "mission", "Don't ask about silly missions. All I can think about is this lovely {mermaid}."),
			talk("Raymond Striker", "outfit", "Your outfit?? We have more urgent missions to think about than to improve your looks!"),
			talk("Raymond Striker", "pirate", "We don't consider ourselves as pirates, but as freedom fighters."),
			talk("Raymond Striker", "task", "You should prove your worth to us first by solving missions."),
			act("Marina's second date", function(t, bot)
				set(bot, { ADjinnInLove = 5 })
			end),
			talk("Raymond Striker", "mermaid", "I am deeply ashamed that I lacked the willpower to resist her spell."),
			talk("Raymond Striker", "mission", "Ask around in the settlement where you can help out."),
			act("sent to ask around", function(t, bot)
				is(t, bot, S.ReputationInSabrehaven, 1, "reputation")
				local name, text = SI_T.mission(bot, 11)
				t.check(name == "Reputation in Sabrehaven: Suspicious" and text and text:find("^Raymond Striker told you to ask around") ~= nil, "Quest Log: " .. tostring(name) .. ": " .. tostring(text))
			end),
			-- the town missions in any order: Chondur first, one doll per question
			act("five pirate voodoo dolls", function(t, bot)
				bot:addItem(5810, 5)
			end),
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
			talk("Chondur", "mission", "At last the curse was lifted."),
			act("one mission done", function(t, bot)
				t.check(gained(bot, 5810) == 0, "the five dolls taken, one by one")
				is(t, bot, S.ReputationInSabrehaven, 3, "reputation after one mission")
			end),
			-- Chondur's counterspell: a "no" no longer locks it; one corpse per question
			act("Dragha's spellbook handed in; two fresh dead chickens", function(t, bot)
				set(bot, { DragahsSpellbook = 1 })
				bot:addItem(4330, 2)
			end),
			talk("Chondur", "counterspell", "You mean, you are interested in a counterspell to cross the energy barrier on Goroma?"),
			talk("Chondur", "no", "Maybe next time."),
			talk("Chondur", "counterspell", "You mean, you are interested in a counterspell to cross the energy barrier on Goroma?"),
			talk("Chondur", "yes", "This is really not advisable."),
			talk("Chondur", "yes", "I guess I cannot stop you then."),
			talk("Chondur", "counterspell", "Did you bring the fresh dead chicken?"),
			talk("Chondur", "yes", "Very good! <mumblemumble> 'Your soul shall be protected!' Now, I need a fresh dead rat."),
			talk("Chondur", "yes", false),
			act("one chicken taken", function(t, bot)
				is(t, bot, S.TheCounterspell, 2, "counterspell")
				t.check(gained(bot, 4330) == 1, "the second chicken kept")
			end),
			-- Duncan's atlas next
			act("an atlas", function(t, bot)
				bot:addItem(6108, 1)
			end),
			talk("Duncan", "hi", "Hi Bot Tester 1, come closer. Have a look at my {wares} and such."),
			talk("Duncan", "mission", "I need a new quality atlas for our captains."),
			talk("Duncan", "mission", "Did you get an atlas of the explorers society as I requested?"),
			talk("Duncan", "yes", "Indeed, what a fine work... the book I mean."),
			act("two missions done", function(t, bot)
				is(t, bot, S.ReputationInSabrehaven, 6, "reputation after two missions")
			end),
			-- Karl sells the whisper beer only to those Ariella sent
			talk("Karl", "hi", "Pshhhht! Not that loud ... but welcome."),
			talk("Karl", "whisper beer", false),
			act("the bread brought, the beer not yet asked for", function(t, bot)
				set(bot, { SabrehavenAriella = 2, ReputationInSabrehaven = 9 }) -- the bread brought: three missions
				is(t, bot, S.ReputationInSabrehaven, 9, "reputation after three missions")
			end),
			talk("Ariella", "hi", "Hi there Bot Tester 1, and welcome to my {tavern}."),
			talk("Ariella", "mission", "The sailors always tell tales about the famous beer of Carlin."),
			talk("Karl", "hi", "Pshhhht! Not that loud ... but welcome."),
			talk("Karl", "whisper beer", "Do you want to buy a bottle of our finest whisper beer for 80 gold?"),
			talk("Karl", "yes", "Here. Don't take it into the city though."),
			talk("Ariella", "hi", "Hi there Bot Tester 1, and welcome to my {tavern}."),
			talk("Ariella", "mission", "Did you get a sample of the whisper beer from Carlin?"),
			talk("Ariella", "yes", "Thank you very much. I will test this beauty in privacy."),
			talk("Ariella", "mission", "I have no further missions for you, sorry."),
			act("four missions done", function(t, bot)
				t.check(gained(bot, 6106) == 0, "the beer handed in")
				is(t, bot, S.ReputationInSabrehaven, 11, "reputation after four missions")
			end),
			-- Morgan's letter (the letter to Eremo, 6113)
			talk("Morgan", "hi", "Hello there, Bot Tester 1. What can I {do for you}?"),
			talk("Morgan", "mission", "Hm, if you are that eager to work I have an idea how you could help me out."),
			talk("Morgan", "yes", "Alright, we will see. Here, take this letter and deliver it safely to old Eremo on Cormaya."),
			act("the letter lost, 8 days ago", function(t, bot)
				t.check(gained(bot, 6113) == 1 and gained(bot, 3506) == 0, "the letter to Eremo (6113)")
				bot:removeItem(6113, 1)
				bot:setStorageValue(S.MorganLetterTime, os.time() - 8 * 24 * 60 * 60)
			end),
			talk("Morgan", "mission", "Have you delivered my letter to Eremo yet?"),
			talk("Morgan", "no", "Did you lose it? Shall I write you another one?"),
			talk("Morgan", "yes", "Alright, we will see. Here, take this letter and deliver it safely to old Eremo on Cormaya."),
			talk("Morgan", "mission", "Have you delivered my letter to Eremo yet?"),
			talk("Morgan", "no", "Then hurry, old Eremo lives on Cormaya, near Edron."),
			talk("Eremo", "hi", nil),
			talk("Eremo", "letter", "A letter from that youngster Morgan? I believed him dead since years."),
			talk("Morgan", "hi", "Hello there, Bot Tester 1. What can I {do for you}?"),
			talk("Morgan", "mission", "Thank you for delivering my letter to Eremo. I have no more missions for you."),
			act("five missions: Friendly", function(t, bot)
				is(t, bot, S.ReputationInSabrehaven, 13, "reputation after five missions")
				t.check(SI_T.mission(bot, 11) == nil, "Quest Log: Suspicious gone")
				local name, text = SI_T.mission(bot, 12)
				t.check(name == "Reputation in Sabrehaven: Friendly" and text and text:find("^You have finished five missions") ~= nil, "Quest Log: " .. tostring(name) .. ": " .. tostring(text))
			end),
			-- Ray's first mission gives Nargor (it came with the second)
			act("Nargor not yet", function(t, bot)
				set(bot, { AccessToNargor = -1 })
			end),
			talk("Raymond Striker", "hi", "Be greeted."),
			talk("Raymond Striker", "mission", "Indeed, I could use some help."),
			act("Nargor with the first mission", function(t, bot)
				is(t, bot, S.AccessToNargor, 1, "access to Nargor")
			end),
			-- the sabotage after Duncan's egg: the catapult and the report read the mission alone
			act("the second mission accepted, the egg delivered first (16)", function(t, bot)
				set(bot, { RaysMission1 = 3, RaysMission2 = 1, ReputationInSabrehaven = 16 })
				local catapult = SI_T.byUid(SI_T.MAP.catapult[1], SI_T.MAP.catapult[2])
				t.check(catapult ~= nil, "the catapult (uid 2273)")
				if fireBug and catapult then
					fireBug.onUse(bot, bot:addItem(5467, 1), bot:getPosition(), catapult, catapult:getPosition(), false)
				end
				is(t, bot, S.RaysMission2, 2, "the catapult burnt")
			end),
			talk("Raymond Striker", "mission", "You did it! Excellent!"),
			act("Cordial", function(t, bot)
				is(t, bot, S.ReputationInSabrehaven, 18, "reputation")
			end),
			-- a late egg keeps Loyal
			act("Loyal, then the egg", function(t, bot)
				set(bot, { ReputationInSabrehaven = 20, TortoiseEggNargorDoor = 1 })
				bot:addItem(6125, 1)
			end),
			talk("Duncan", "hi", "Hi Bot Tester 1, come closer."),
			talk("Duncan", "mission", "Did you rescue one of those poor soon-to-be baby tortoises from Nargor?"),
			talk("Duncan", "yes", "A real tortoise egg"),
			act("still Loyal", function(t, bot)
				is(t, bot, S.ReputationInSabrehaven, 20, "reputation")
			end),
			-- a character from the old fixed order (one counter): Morgan's letter given (7)
			act("the old order: 7 (none of Ray's missions yet)", function(t, bot)
				for _, key in ipairs({ "SabrehavenAriella", "SabrehavenMorgan", "SabrehavenDuncan", "SabrehavenChondur", "VoodooDolls", "RaysMission1", "RaysMission2", "RaysMission3", "RaysMission4" }) do
					set(bot, { [key] = -1 })
				end
				set(bot, { ReputationInSabrehaven = 7 })
			end),
			talk("Morgan", "hi", "Hello there, Bot Tester 1."),
			talk("Morgan", "mission", "Have you delivered my letter to Eremo yet?"),
			-- its old letter was a stamped letter Eremo no longer takes: Morgan writes the right one at once
			talk("Morgan", "no", "Did you lose it? Shall I write you another one?"),
			talk("Morgan", "yes", "Alright, we will see. Here, take this letter and deliver it safely to old Eremo on Cormaya."),
			talk("Morgan", "bye", nil),
			act("moved to the new steps", function(t, bot)
				is(t, bot, S.SabrehavenAriella, 4, "Ariella: the beer brought")
				is(t, bot, S.SabrehavenMorgan, 1, "Morgan: the letter given")
				is(t, bot, S.ReputationInSabrehaven, 6, "reputation: two missions")
				t.check(gained(bot, 6113) == 1, "the letter to Eremo")
				bot:removeItem(6113, 1)
			end),
			-- the old order, Ray's last mission done and a late egg (16): the reputation Ray's missions gave comes back
			act("the old order: 16 after Ray's last mission", function(t, bot)
				for _, key in ipairs({ "SabrehavenAriella", "SabrehavenMorgan", "SabrehavenDuncan", "SabrehavenChondur", "VoodooDolls" }) do
					set(bot, { [key] = -1 })
				end
				set(bot, { ReputationInSabrehaven = 16, RaysMission1 = 3, RaysMission2 = 3, RaysMission3 = 3, RaysMission4 = 5, ADjinnInLove = 4 })
			end),
			talk("Raymond Striker", "hi", "Be greeted."),
			talk("Raymond Striker", "mission", nil),
			act("Loyal again; free though the old rule freed him at the poem", function(t, bot)
				is(t, bot, S.ReputationInSabrehaven, 21, "reputation")
				saved.capacityTask = bot:getCapacity()
			end),
			-- Raymond's pirate task: its gold to the bank when the bags are full (player:addMoney adds only what fits)
			act("3000 pirates killed; no capacity left", function(t, bot)
				t.check(SI_T.TASK_REPEAT ~= nil, "the pirate task's repeat counter (Killing in the Name of)")
				bot:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.PirateTask, 0)
				bot:setStorageValue(Storage.Quest.U8_5.KillingInTheNameOf.MonsterKillCount.PirateCount, 3000)
				if SI_T.TASK_REPEAT then
					bot:setStorageValue(SI_T.TASK_REPEAT, 1)
				end
				bot:setCapacity(0)
				saved.moneyTask, saved.bankTask = bot:getMoney(), bot:getBankBalance()
			end),
			talk("Raymond Striker", "task", "Hey, great. You've done well!"),
			act("5000 gold, in the bank", function(t, bot)
				local toBank, inBag = bot:getBankBalance() - saved.bankTask, bot:getMoney() - saved.moneyTask
				bot:setCapacity(saved.capacityTask)
				t.check(toBank > 0 and toBank + inBag == 5000, string.format("5000 gold with no room for coins: bank %+d, bags %+d", toBank, inBag))
			end),
			-- Chondur's shaman addon: the hand-ins only on their own task
			act("a mandrake and five dworc voodoo dolls, no addon task", function(t, bot)
				bot:setStorageValue(Storage.Quest.U7_8.ShamanOutfits.AddonStaffMask, -1)
				bot:addItem(5014, 1)
				bot:addItem(3002, 5)
			end),
			talk("Chondur", "hi", "Be greeted, child."),
			talk("Chondur", "mandrake", false),
			talk("Chondur", "yes", false),
			act("no addon", function(t, bot)
				t.check(gained(bot, 5014) == 1 and gained(bot, 3002) == 5, "the mandrake and the dolls kept")
				t.check(not bot:hasOutfit(bot:getSex() == PLAYERSEX_FEMALE and 158 or 154, 2) or saved.addons[2] or saved.addons[4], "no staff addon")
			end),
			-- Ferumbras' Citadel
			talk("Zoltan", "hi", nil),
			talk("Zoltan", "ferumbras", "I see no reason to discuss this matter with you."),
			act("the barrier touched from the south", function(t, bot)
				local moved = barrier and SI_T.teleportsOf(bot, function()
					barrier.onStepIn(bot, nil, SI_T.MAP.citadelOuter, SI_T.MAP.citadelSouth)
				end)
				t.check(moved ~= nil and moved == SI_T.MAP.citadelSouth, "pushed back: " .. tostring(moved))
				is(t, bot, S.FerumbrasCitadel, 1, "the barrier seen")
				saved.bankZoltan = bot:getMoney() + bot:getBankBalance()
			end),
			talk("Zoltan", "ferumbras", "I see, you managed to reach Kharos, the harbinger isle"),
			talk("Zoltan", "yes", "So know that destroying the mortal shell of the being called Ferumbras"),
			talk("Zoltan", "permission", "The attuning to our seals is a costly process and it will grant you access to the citadel ONLY ONCE."),
			talk("Zoltan", "yes", "SO BE IT!"),
			act("attuned: one entry", function(t, bot)
				t.check(saved.bankZoltan - (bot:getMoney() + bot:getBankBalance()) == 500, "500 gold")
				local name = SI_T.mission(bot, 18)
				t.check(name == "Access to Ferumbras' Citadel (completed)", "Quest Log: " .. tostring(name))
				local moved = barrier and SI_T.teleportsOf(bot, function()
					barrier.onStepIn(bot, nil, SI_T.MAP.citadelOuter, SI_T.MAP.citadelSouth)
				end)
				t.check(barrier ~= nil and moved == nil, "onto the outer row")
				is(t, bot, S.FerumbrasCitadel, 2, "the attuning kept on the outer row (a push there and back costs nothing)")
				moved = barrier and SI_T.teleportsOf(bot, function()
					barrier.onStepIn(bot, nil, SI_T.MAP.citadelInner, SI_T.MAP.citadelOuter)
				end)
				t.check(barrier ~= nil and moved == nil, "into the inner row: let in")
				is(t, bot, S.FerumbrasCitadel, 1, "the attuning used up")
				moved = barrier and SI_T.teleportsOf(bot, function()
					barrier.onStepIn(bot, nil, Position(SI_T.MAP.citadelInner.x + 1, SI_T.MAP.citadelInner.y, SI_T.MAP.citadelInner.z), SI_T.MAP.citadelInner)
				end)
				t.check(barrier ~= nil and moved == nil, "sideways within a row")
				moved = barrier and SI_T.teleportsOf(bot, function()
					barrier.onStepIn(bot, nil, SI_T.MAP.citadelInner, SI_T.MAP.citadelNorth)
				end)
				t.check(moved ~= nil and moved == SI_T.MAP.citadelNorth, "no way out through the barrier")
				moved = barrier and SI_T.teleportsOf(bot, function()
					barrier.onStepIn(bot, nil, SI_T.MAP.citadelOuter, SI_T.MAP.citadelSouth)
				end)
				t.check(moved ~= nil, "a second entry needs a new attuning")
			end),
			-- the Teleportation Hub
			act("the hub: the way on after the way back", function(t, bot)
				local to = ShatteredIsles and ShatteredIsles.hubTo and ShatteredIsles.hubTo[ShatteredIsles.hubKey(SI_T.MAP.hubGoromaOn)]
				t.check(to ~= nil, "the map's destination kept at start-up: " .. tostring(to))
				local from = Position(SI_T.MAP.hubGoromaOn.x + 1, SI_T.MAP.hubGoromaOn.y, SI_T.MAP.hubGoromaOn.z)
				local moved = hub and SI_T.teleportsOf(bot, function()
					hub.onStepIn(bot, nil, SI_T.MAP.hubGoromaOn, from)
				end)
				t.check(moved ~= nil and moved == from, "Goroma to Ramoa closed: " .. tostring(moved))
				moved = hub and SI_T.teleportsOf(bot, function()
					hub.onStepIn(bot, nil, SI_T.MAP.hubRamoaBack, from)
				end)
				t.check(moved ~= nil and moved ~= from, "Ramoa's way back taken: " .. tostring(moved))
				is(t, bot, S.AccessToRamoa, 1, "access to Ramoa")
				moved = hub and SI_T.teleportsOf(bot, function()
					hub.onStepIn(bot, nil, SI_T.MAP.hubGoromaOn, from)
				end)
				t.check(moved ~= nil and to ~= nil and moved == to, "Goroma to Ramoa open: " .. tostring(moved))
			end),
			-- the mushroom sacrifice: a wrong offering burns too
			act("four white mushrooms on the basins", function(t, bot)
				for _, basin in ipairs(SI_T.MAP.basins) do
					Game.createItem(3723, 1, basin[1])
				end
				local teleporter = Tile(SI_T.MAP.mushroomTeleporter)
				if mushrooms and teleporter then
					SI_T.teleportsOf(bot, function()
						mushrooms.onStepIn(bot, nil, SI_T.MAP.mushroomTeleporter, Position(31919, 32601, 10))
					end)
				end
				local left = 0
				for _, basin in ipairs(SI_T.MAP.basins) do
					local tile = Tile(basin[1])
					left = left + (tile and tile:getItemCountById(3723) or 0)
				end
				t.check(left == 0, "the mushrooms burnt: " .. left .. " left")
			end),
			-- Jack Fate: Goroma for 500
			act("Access to Goroma", function(t, bot)
				set(bot, { AccessToGoroma = 1 })
			end),
			talk("Jack Fate", "hi", "Welcome on board, Sir Bot Tester 1. Where may I sail you today?"),
			talk("Jack Fate", "goroma", SI_T.exactly("Ugh. You really want to go back to Goroma? I'll surely have to repair my ship afterwards, so I have to charge 500 gold pieces. Okay?")),
			talk("Jack Fate", "no", nil),
			-- Vulturenose refuses anyone he does not let in
			talk("Vulturenose", "hi", "Hrrrrm. So what?"),
			talk("Vulturenose", "enter", "YOU WILL NOT PASS! Erm ... I mean you don't look like a true pirate to me. You won't get in."),
			-- Eleonore's reward to the bank when the bags are full
			act("the ring found; no capacity left", function(t, bot)
				set(bot, { TheGovernorDaughter = 2 })
				bot:addItem(6093, 1)
				bot:setCapacity(0)
				saved.moneyFull, saved.bankFull = bot:getMoney(), bot:getBankBalance()
			end),
			talk("Eleonore", "hi", "Be greeted."),
			talk("Eleonore", "ring", "Oh, my beloved ring! Have you found it and want to return it to me?"),
			talk("Eleonore", "yes", "Oh, thank you so much! Take this gold as a reward."),
			talk("Eleonore", "no", nil),
			act("150 gold, in the bank", function(t, bot)
				local toBank, inBag = bot:getBankBalance() - saved.bankFull, bot:getMoney() - saved.moneyFull
				bot:setCapacity(saved.capacity)
				t.check(toBank > 0 and toBank + inBag == 150, string.format("150 gold with no room for coins: bank %+d, bags %+d", toBank, inBag))
				t.check(gained(bot, 6093) == 0, "the ring taken")
			end),
			-- The Errand leaves the Quest Log when done
			act("the errand done", function(t, bot)
				set(bot, { TheErrand = 2 })
				t.check(SI_T.mission(bot, 16) ~= nil, "Quest Log: The Errand under way")
				set(bot, { TheErrand = 3 })
				t.check(SI_T.mission(bot, 16) == nil, "Quest Log: The Errand gone when done")
			end),
		},
	})
end
