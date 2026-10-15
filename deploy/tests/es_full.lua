-- The Explorer Society Quest end to end (P0-D, quest lane 1, 2026-10-07; truth sheet
-- deploy/quests/truth/the-explorer-society.md). Bot Tester 1 walks the whole quest through its NPCs (each comes to the
-- bot: qw_lib bring mode), the quest's own scripts and the real map items:
--   joining at Angus, Uzgod's pickaxe and the brooch box in Dwacatra, the welcome at Mortimer (the other base);
--   rank I in mixed order, several missions at once: the plant collection, the butterfly hunt and the ice delivery
--   (the icicle melts: its decay runs; the "melted" path gives another chance), Just in Time;
--   rank II in reverse order (TibiaWiki's item ids: the wrinkled parchment 4846, the strange powder 4838), rank III with
--   the hand-in word "elven poetry" (it was "elven book");
--   rank IV in order: the ectoplasm, the Queen of the Banshees and the spectral dress (the achievement Explorer), the
--   spectral stone between the two bases, The Astral Portals (pearls, crown backpack), the portal to Northport;
--   Berenice's Calassa mission (the damaged logbook 6124), Lurik's Frozen Trench (the dive, the frozen human, the
--   achievement Sea Scout), The Island of Dragons, The Ice Music (the Liberty Bay portal);
--   the society's buy-backs (the skull of Ratha, the giant smithhammer, the explorer brooch);
--   the Quest Log at the main steps; the questline other quests read (5 member, 35 relic hunter, 44 explorer, 56).
-- Puts back: the quest's storages, items, gold and bank, the achievements, the quest tracker, every NPC's place.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 420 es_full
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local ES_T = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/es_lib.lua")
local S = Storage.Quest.U7_6.ExplorerSociety
local DIR = "data-otservbr-global/scripts/quests/the_explorer_society/"

local saved
local created = {}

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

local function logIs(t, bot, index, wantText, label)
	local name, text = ES_T.mission(bot, index)
	t.check(text == wantText, string.format("Quest Log #%d %s: %s", index, label, tostring(name) .. ": " .. tostring(text)))
end

-- how many of this item the bot has more than before the test
local function gained(bot, id)
	return bot:getItemCount(id) - (saved.items[id] or 0)
end

-- an item made for the test at the bot's feet (a corpse, a plant), removed at the end
local function make(bot, id)
	local item = Game.createItem(id, 1, bot:getPosition())
	created[#created + 1] = item and item:getUniqueId()
	return item
end

return function(t)
	local H = {}
	for _, name in ipairs({ "actions_findings", "actions_butterfly", "actions_botanist", "actions_icicle", "actions_tracing_paper", "actions_stone", "actions_dragon", "actions_resonance" }) do
		H[name] = t.capture(DIR .. name .. ".lua")[1]
	end
	H.ecto = t.capture("data-otservbr-global/scripts/quests/others/actions_ectoplasm_container.lua")[1]
	H.portal = t.capture(DIR .. "movements_carvingteleport_port_hope.lua")[1]
	H.portalNorth = t.capture(DIR .. "movements_carving_teleport_liberty_bay.lua")[1]
	-- (pcall: the script is new; on the code before it the walkthrough still runs and that step fails)
	local hasTrench, trench = pcall(t.capture, DIR .. "movements_frozen_trench.lua")
	if hasTrench then
		H.dive, H.frozen = trench[1], trench[2]
	end

	local function use(handler, bot, item, target)
		return handler.onUse(bot, item, item:getPosition(), target, target and target:getPosition() or nil, false)
	end
	local function openBox(t, bot, uid)
		local box = ES_T.byUid(ES_T.BOXES[uid], uid)
		if not t.check(box ~= nil, "box " .. uid .. " is on the map") then
			return {}
		end
		return ES_T.messagesOf(bot, function()
			H.actions_findings.onUse(bot, box, box:getPosition(), nil, box:getPosition(), false)
		end)
	end
	local function kit(bot, id)
		return bot:getItemById(id, true)
	end

	QW.run(t, {
		bring = true,
		npcs = ES_T.NPCS,
		setup = function(t, bot)
			saved = ES_T.save(bot)
			saved.spot = bot:getPosition()
			ES_T.reset(bot)
			bot:setStorageValue(Storage.Quest.U8_0.TheIceIslands.Questline, -1)
			bot:setStorageValue(Storage.Quest.U8_1.TheTravellingTrader.Mission03, -1)
			for _, name in ipairs(ES_T.ACHIEVEMENTS) do
				if bot:hasAchievement(name) then
					bot:removeAchievement(name)
				end
			end
			-- Ankrahmun's temple: no NPC within 130 squares (in Thais, Aruda the pickpocket strolled into the bot's talks and took gold)
			local spot = ES_T.quietSpot(Position(33194, 32853, 8))
			t.check(spot ~= nil, "a quiet square in the Ankrahmun temple area (no other NPC within earshot)")
			if spot then
				bot:teleportTo(spot)
			end
		end,
		finish = function(t, bot)
			for _, uid in ipairs(created) do
				local item = Item(uid)
				if item then
					item:remove()
				end
			end
			local fixed = ES_T.restore(bot, saved, AFT.forgetTracker)
			t.log("put back: " .. (fixed ~= "" and fixed or "nothing else"))
			bot:teleportTo(saved.spot)
		end,
		steps = {
			-- joining
			talk("Angus", "hi", "Greetings, what can I do for you?"),
			talk("Angus", "mission", false),
			talk("Angus", "join", "Do you want to join the explorer society?"),
			talk("Angus", "yes", ES_T.exactly("Fine, though it takes more then a mere lip service to join our ranks. To prove your dedication to the cause you will have to acquire an item for us ... The mission should be simple to fulfil. For our excavations we have ordered a sturdy pickaxe in Kazordoon. You would have to seek out this trader Uzgod and get the pickaxe for us ... Simple enough? Are you interested in this task?")),
			talk("Angus", "yes", "We will see if you can handle this simple task. Get the pickaxe from Uzgod in Kazordoon and bring it to one of our bases. Report there about the pickaxe."),
			act("joined, the Quest Log", function(t, bot)
				is(t, bot, S.JoiningTheExplorers, 1, "joining")
				is(t, bot, S.QuestLine, 1, "questline")
				logIs(t, bot, 1, "The mission should be simple to fulfil. You have to seek out Uzgod in Kazordoon and get the pickaxe for us. Or just find dwarven pickaxe on your own...", "joining 1")
			end),
			talk("Angus", "bye", "Good bye."),
			talk("Uzgod", "hi", "Hiho Bot Tester 1! Wanna {weapon}, eh?"),
			talk("Uzgod", "pickaxe", "True dwarven pickaxes having to be maked by true weaponsmith! You wanting to get pickaxe for explorer society?"),
			talk("Uzgod", "yes", "Me order book quite full is. But telling you what: You getting me something me lost and Uzgod seeing that your pickaxe comes first. Jawoll! You interested?"),
			talk("Uzgod", "yes", ES_T.exactly("Good good. You listening: Me was stolen valuable heirloom. Brooch from my family. Good thing is criminal was caught. Bad thing is, criminal now in dwarven prison of Dwacatra is and must have taken brooch with him ... To get into Dwacatra you having to get several keys. Each key opening way to other key until you get key to dwarven prison ... Last key should be in the generals quarter near armory. Only general might have key to enter there, too. But me not knowing how to enter general's private room at barracks. You looking on your own ... When got key, then you going down to dwarven prison and getting me that brooch. Tell me that you got brooch when having it.")),
			act("Dwacatra: the brooch box", function(t, bot)
				is(t, bot, S.DwacatraDoor, 1, "the Dwacatra door")
				local said = openBox(t, bot, 14029)
				t.check(said[1] == "You have found a family brooch.", "box message: " .. tostring(said[1]))
				t.check(gained(bot, 4834) == 1, "the family brooch 4834")
				is(t, bot, S.JoiningTheExplorers, 3, "joining")
				said = openBox(t, bot, 14029)
				t.check(said[1] == "The box is empty." or (said[1] or ""):match("is empty%.$") ~= nil, "opened again: " .. tostring(said[1]))
			end),
			talk("Uzgod", "hi", "Hiho Bot Tester 1! Wanna {weapon}, eh?"),
			talk("Uzgod", "brooch", "You got me brooch?"),
			talk("Uzgod", "yes", "Thanking you for brooch. Me guessing you now want your pickaxe?"),
			talk("Uzgod", "yes", "Here you have it."),
			talk("Uzgod", "pickaxe", "True dwarven pickaxes having to be maked by true weaponsmith! Me order book full though."),
			talk("Uzgod", "bye", "Guut bye. Coming back soon, Bot Tester 1."),
			talk("Mortimer", "hi", "Greetings, what can I do for you?"),
			talk("Mortimer", "pickaxe", "Did you get the requested pickaxe from Uzgod in Kazordoon?"),
			talk("Mortimer", "yes", ES_T.exactly("Excellent, you brought just the tool we need! Of course it was only a simple task. However ... I officially welcome you to the explorer society. From now on you can ask for {missions} to improve your rank.")),
			act("a novice", function(t, bot)
				is(t, bot, S.JoiningTheExplorers, 5, "joining")
				is(t, bot, S.QuestLine, 5, "questline (a member: Wyrdin reads >= 5)")
				t.check(gained(bot, 4845) == 0, "the pickaxe handed over")
				t.check(ExplorerSociety.rank(bot) == 1, "rank: novice")
			end),
			-- rank I, several missions at once and in any order
			talk("Mortimer", "mission", "The missions available for your rank are the {butterfly hunt}, {plant collection} and {ice delivery}."),
			talk("Mortimer", "lizard urn", false),
			talk("Mortimer", "plant collection", "In this mission we require you to get us some plant samples from Tiquandan plants. Would you like to fulfil this mission?"),
			talk("Mortimer", "yes", "Fine! Here take this botanist's container. Use it on a jungle bells plant to collect a sample for us. Report about your plant collection when you have been successful."),
			talk("Mortimer", "butterfly hunt", "The mission asks you to collect some species of butterflies, are you interested?"),
			talk("Mortimer", "yes", ES_T.exactly("This preparation kit will allow you to collect a purple butterfly you have killed ... Just use it on the fresh corpse of a purple butterfly, return the prepared butterfly to me and give me a report of your butterfly hunt.")),
			talk("Mortimer", "ice delivery", ES_T.exactly("Our finest minds came up with the theory that deep beneath the ice island of Folda ice can be found that is ancient. To prove this theory we would need a sample of the aforesaid ice ... Of course the ice melts away quickly so you would need to hurry to bring it here ... Would you like to accept this mission?")),
			talk("Mortimer", "yes", ES_T.exactly("So listen please: Take this ice pick and use it on a block of ice in the caves beneath Folda. Get some ice and bring it here as fast as you can ... Should the ice melt away, report on your ice delivery mission anyway. I will then tell you if the time is right to start another mission.")),
			act("three missions at once; samples on the real plants and fresh corpses", function(t, bot)
				is(t, bot, S.ThePlantCollection, 18, "plants")
				is(t, bot, S.TheButterflyHunt, 9, "butterflies")
				is(t, bot, S.TheIceDelivery, 6, "ice")
				is(t, bot, S.QuestLine, 5, "questline stays at the novice's floor")
				local bells = ES_T.item(ES_T.MAP.bells)
				t.check(bells ~= nil, "a jungle bells plant on the map")
				use(H.actions_botanist, bot, kit(bot, 4867), bells)
				t.check(gained(bot, 4868) == 1, "the jungle bells sample (4868)")
				is(t, bot, S.ThePlantCollection, 19, "plants")
				local wrong = make(bot, 4993) -- a blue corpse: not the purple one asked for
				use(H.actions_butterfly, bot, kit(bot, 4863), wrong)
				is(t, bot, S.TheButterflyHunt, 9, "a blue corpse does not count for the purple kit")
				local purple = make(bot, 4992)
				use(H.actions_butterfly, bot, kit(bot, 4863), purple)
				t.check(gained(bot, 4865) == 1, "the purple kit (4865, TibiaWiki)")
				is(t, bot, S.TheButterflyHunt, 10, "butterflies")
			end),
			talk("Mortimer", "butterfly hunt", "Did you acquire the purple butterfly we are looking for?"),
			talk("Mortimer", "yes", "A little bit battered but it will do. Thank you! If you think you are ready, ask for another butterfly hunt."),
			talk("Mortimer", "plant collection", "Did you acquire the sample of the jungle bells plant we are looking for?"),
			talk("Mortimer", "yes", "I see. It seems you've got some quite useful sample by sheer luck. Thank you! Just tell me when you are ready to continue with the plant collection."),
			talk("Mortimer", "plant collection", "Use this botanist's container on a witches cauldron to collect a sample for us. Bring it here and report about your plant collection."),
			talk("Mortimer", "butterfly hunt", ES_T.exactly("This preparation kit will allow you to collect a blue butterfly you have killed ... Just use it on the fresh corpse of a blue butterfly, return the prepared butterfly to me and give me a report of your butterfly hunt.")),
			act("the ice: the icicle melts; the cauldron; the blue butterfly", function(t, bot)
				local icicles = ES_T.item(ES_T.MAP.icicles)
				t.check(icicles ~= nil, "the sharp icicles beneath Folda")
				use(H.actions_icicle, bot, kit(bot, 4872), icicles)
				is(t, bot, S.TheIceDelivery, 7, "ice")
				local icicle = kit(bot, 4837)
				t.check(icicle ~= nil and icicle:getAttribute(ITEM_ATTRIBUTE_DURATION) > 0, "the icicle is melting (its decay runs)")
				if icicle then
					icicle:remove() -- it melted
				end
				use(H.actions_botanist, bot, kit(bot, 4867), ES_T.item(ES_T.MAP.cauldron))
				t.check(gained(bot, 4870) == 1, "the witches cauldron sample (4870, TibiaWiki)")
				use(H.actions_butterfly, bot, kit(bot, 4863), make(bot, 4993))
				t.check(gained(bot, 4866) == 1, "the blue kit (4866)")
			end),
			talk("Angus", "hi", "Greetings, what can I do for you?"),
			talk("Angus", "ice delivery", "Did you get the ice we are looking for?"),
			talk("Angus", "no", "Did it melt away?"),
			talk("Angus", "yes", "*Sigh* I think the time is right to grant you another chance to get that ice. Hurry up this time."),
			act("the second icicle", function(t, bot)
				is(t, bot, S.TheIceDelivery, 6, "ice: another chance")
				use(H.actions_icicle, bot, kit(bot, 4872), ES_T.item(ES_T.MAP.icicles))
				t.check(gained(bot, 4837) == 1, "a new icicle")
				bot:setStorageValue(Storage.Quest.U8_1.TheTravellingTrader.Mission03, 3) -- Rashid's cheese delivered
			end),
			talk("Angus", "ice delivery", "Did you get the ice we are looking for?"),
			talk("Angus", "yes", "Just in time. Sadly not much ice is left over but it will do. Thank you again."),
			act("Just in Time", function(t, bot)
				is(t, bot, S.TheIceDelivery, 8, "ice done")
				t.check(bot:hasAchievement("Just in Time"), "Just in Time (with The Travelling Trader's Wednesday mission done)")
			end),
			talk("Angus", "butterfly hunt", "Did you acquire the blue butterfly we are looking for?"),
			talk("Angus", "yes", "Again I think it will do. Thank you! If you think you are ready, ask for another butterfly hunt."),
			talk("Angus", "plant collection", "Did you acquire the sample of the witches cauldron we are looking for?"),
			talk("Angus", "yes", "Ah, finally. I started to wonder what took you so long. But thank you! Another fine sample, indeed. Just tell me when you are ready to continue with the plant collection."),
			talk("Angus", "plant collection", "Use this botanist's container on a giant jungle rose to obtain a sample for us. Bring it here and report about your plant collection."),
			talk("Angus", "butterfly hunt", "This preparation kit will allow you to collect a red butterfly you have killed ..."),
			act("the rose and the red butterfly", function(t, bot)
				use(H.actions_botanist, bot, kit(bot, 4867), ES_T.item(ES_T.MAP.rose))
				t.check(gained(bot, 4869) == 1, "the giant jungle rose sample (4869)")
				use(H.actions_butterfly, bot, kit(bot, 4863), make(bot, 4991))
				t.check(gained(bot, 4864) == 1, "the red kit (4864)")
			end),
			talk("Angus", "plant collection", "Did you acquire the sample of the giant jungle rose we are looking for?"),
			talk("Angus", "yes", "What a lovely sample! With that you have finished your plant collection missions."),
			talk("Angus", "mission", "The missions available for your rank are the {butterfly hunt}, {plant collection} and {ice delivery}."),
			talk("Angus", "butterfly hunt", "Did you acquire the red butterfly we are looking for?"),
			talk("Angus", "yes", "That is an extraordinary species you have brought. Thank you! That was the last butterfly we needed."),
			act("a journeyman", function(t, bot)
				t.check(ExplorerSociety.rank(bot) == 2, "rank: journeyman")
				is(t, bot, S.QuestLine, 26, "questline")
			end),
			-- rank II, taken together, handed in the other way round
			talk("Angus", "mission", "The missions available for your rank are {lizard urn}, {bonelord secrets} and {orc powder}."),
			talk("Angus", "orc powder", "It is commonly known that orcs of Uldereks Rock use some sort of powder to increase the fierceness of their war wolves and berserkers ..."),
			talk("Angus", "yes", "You are a brave soul. As far as we can tell, the orcs maintain some sort of training facility in some hill in the north-east of their city ..."),
			talk("Angus", "lizard urn", "The explorer society would like to acquire an ancient urn which is some sort of relic to the lizard people of Tiquanda. Would you like to accept this mission?"),
			talk("Angus", "yes", "You have indeed the spirit of an adventurer! In the south-east of Tiquanda is a small settlement of the lizard people ..."),
			talk("Angus", "bonelord secrets", "We want to learn more about the ancient race of bonelords. We believe the black pyramid north east of Darashia was originally built by them ..."),
			talk("Angus", "yes", "Excellent! So travel to the city of Darashia and then head north-east for the pyramid ..."),
			act("the three boxes", function(t, bot)
				is(t, bot, S.OrcDoor, 1, "the orc door")
				is(t, bot, S.ChorurnDoor, 1, "the Chor door")
				is(t, bot, S.BonelordsDoor, 1, "the pyramid door")
				openBox(t, bot, 14030)
				t.check(gained(bot, 4846) == 1, "the wrinkled parchment (4846)")
				openBox(t, bot, 14031)
				t.check(gained(bot, 4838) == 1, "the strange powder (4838)")
				openBox(t, bot, 40041)
				t.check(gained(bot, 4847) == 1, "the funeral urn (4847)")
				is(t, bot, S.QuestLine, 26, "questline stays at the journeyman's floor")
			end),
			talk("Angus", "bonelord secrets", "Have you found any proof that the pyramid was built by bonelords?"),
			talk("Angus", "yes", "You did it! Excellent! The scientific world will be shaken by this discovery!"),
			talk("Angus", "lizard urn", "Did you manage to get the ancient urn?"),
			talk("Angus", "yes", "Yes, that is the prized relic we have been looking for so long. You did a great job, thank you."),
			talk("Angus", "orc powder", "Did you acquire some of the orcish powder?"),
			talk("Angus", "yes", "You really got it? Amazing! Thank you for your efforts."),
			act("a relic hunter", function(t, bot)
				t.check(ExplorerSociety.rank(bot) == 3, "rank: relic hunter")
				is(t, bot, S.QuestLine, 35, "questline (Berenice and the atlas read >= 35)")
			end),
			-- rank III
			talk("Angus", "mission", "The missions available for your rank are {elven poetry}, {memory stone} and {rune writings}."),
			talk("Angus", "rune writings", "We would like to study some ancient runes that were used by the lizard race. We suspect some relation of the lizards to the founders of Ankrahmun ..."),
			talk("Angus", "yes", "Excellent! Here, take this tracing paper and use it on the object you will find there to create a copy of the ancient runes."),
			talk("Angus", "elven poetry", "Some high ranking members would like to study elven poetry. They want the rare book 'Songs of the Forest' ..."),
			talk("Angus", "yes", "Excellent. This mission is easy but nonetheless vital. Travel to Ab'Dendriel and get the book."),
			talk("Angus", "memory stone", "We acquired some knowledge about special magic stones. Some lost civilisations used it to store knowledge and lore, just like we use books ..."),
			talk("Angus", "yes", "In the ruins of north-western Edron you should be able to find a memory stone. Good luck."),
			act("the runes, the book, the stone", function(t, bot)
				local obelisk = ES_T.byUid(ES_T.MAP.obelisk[1], 3010)
				t.check(obelisk ~= nil, "the atypical structure (uid 3010)")
				use(H.actions_tracing_paper, bot, kit(bot, 4842), obelisk)
				t.check(gained(bot, 4843) == 1, "the traced runes (4843)")
				openBox(t, bot, 14032)
				openBox(t, bot, 14033)
				t.check(gained(bot, 4844) == 1 and gained(bot, 4841) == 1, "the elven poetry book and the memory stone")
			end),
			talk("Angus", "elven poetry", "Did you acquire a copy of 'Songs of the Forest' for us?"),
			talk("Angus", "yes", "Let me have a look! Yes, that's what we wanted. A copy of 'Songs of the Forest'. I won't ask any questions about those bloodstains."),
			talk("Angus", "memory stone", "Were you able to acquire a memory stone for our society?"),
			talk("Angus", "yes", "A flawless memory stone! Incredible! It will take years even to figure out how it works but what an opportunity for science, thank you!"),
			talk("Angus", "rune writings", "Did you create a copy of the ancient runes as requested?"),
			talk("Angus", "yes", "It's a bit wrinkled but it will do. Thanks again."),
			act("an explorer", function(t, bot)
				t.check(ExplorerSociety.rank(bot) == 4, "rank: explorer")
				is(t, bot, S.QuestLine, 44, "questline (Habdel and Ishina read >= 44)")
			end),
			-- rank IV, in order
			talk("Angus", "mission", "The explorer society needs a great deal of help in the research of astral travel. Are you willing to help?"),
			talk("Angus", "yes", "Fine. The society is looking for new means to travel. Some of our most brilliant minds have some theories about astral travel that they want to research further ..."),
			talk("Angus", "yes", ES_T.exactly("Good! Take this container and use it on a ghost that was recently slain. Return with the collected ectoplasm and hand me that container ... Don't lose the container. They are expensive!")),
			act("the ectoplasm", function(t, bot)
				use(H.ecto, bot, kit(bot, 4852), make(bot, 4094))
				t.check(gained(bot, 4853) == 1, "the full container (4853)")
			end),
			talk("Angus", "mission", "Do you have some collected ectoplasm with you?"),
			talk("Angus", "yes", "Phew, I had no idea that ectoplasm would smell that ... oh, it's you, well, sorry. Thank you for the ectoplasm."),
			talk("Angus", "mission", "The research on ectoplasm makes good progress. Now we need some spectral article."),
			talk("Angus", "yes", "That is quite courageous. We know, it's much we are asking for."),
			talk("The Queen Of The Banshees", "hi", nil),
			talk("The Queen Of The Banshees", "spectral dress", "Your wish for a spectral dress is silly. Although I will grant you the permission to take one. My maidens left one in a box in a room, directly south of here."),
			act("the spectral dress", function(t, bot)
				is(t, bot, S.BansheeDoor, 1, "the banshee door")
				openBox(t, bot, 14034)
				t.check(gained(bot, 4836) == 1, "the spectral dress")
			end),
			talk("Angus", "hi", "Greetings, what can I do for you?"),
			talk("Angus", "mission", "Have you acquired the spectral dress we need?"),
			talk("Angus", "yes", "Just in time! With this spectral article we can start the final phase of our research."),
			act("Explorer", function(t, bot)
				t.check(bot:hasAchievement("Explorer"), "the achievement Explorer (TibiaWiki: at The Spectral Dress)")
			end),
			talk("Angus", "mission", "With the objects you've provided our researchers will make steady progress."),
			talk("Angus", "mission", false),
			talk("Mortimer", "hi", "Greetings, what can I do for you?"),
			talk("Mortimer", "mission", "Oh, yes! Tell our fellow explorer that the papers are in the mail already."),
			talk("Angus", "hi", "Greetings, what can I do for you?"),
			talk("Angus", "mission", "The reports from Northport have already arrived here and our progress is astonishing."),
			talk("Angus", "yes", ES_T.exactly("Good, just take this spectral essence and use it on the strange carving in this building as well as on the corresponding tile in our base at Northport ... As soon as you have charged the portal tiles that way, report about the spectral portals.")),
			act("the two carvings, Port Hope first", function(t, bot)
				local here = ES_T.byUid(ES_T.MAP.carvingPortHope[1], 25018)
				local there = ES_T.byUid(ES_T.MAP.carvingNorthport[1], 25019)
				t.check(here ~= nil and there ~= nil, "the carvings in Port Hope (25018) and Northport (25019)")
				use(H.actions_stone, bot, kit(bot, 4840), there)
				is(t, bot, S.TheSpectralStone, 53, "Northport first does nothing")
				use(H.actions_stone, bot, kit(bot, 4840), here)
				use(H.actions_stone, bot, kit(bot, 4840), there)
				is(t, bot, S.TheSpectralStone, 55, "both charged")
				t.check(gained(bot, 4840) == 0, "the spectral stone is used up")
			end),
			talk("Angus", "spectral portals", "Both carvings are now charged and harmonised."),
			act("The Astral Portals", function(t, bot)
				is(t, bot, S.TheAstralPortals, 56, "astral portals")
				is(t, bot, S.QuestLine, 56, "questline")
				t.check(gained(bot, 5021) == 6 and gained(bot, 9605) == 1, "6 orichalcum pearls and a crown backpack")
				logIs(t, bot, 14, "Both carvings are now charged and harmonised. You are able to travel in zero time from one base to the other, but you need to have an orichalcum pearl in your possession to use it as power source.", "astral portals")
				-- the portal: Port Hope -> Northport, one pearl
				local moved
				local realTeleport = rawget(Creature, "teleportTo")
				rawset(Creature, "teleportTo", function(self, pos, ...)
					if self:getId() == bot:getId() then
						moved = pos
						return true
					end
					return Creature.teleportTo(self, pos, ...)
				end)
				local ok, err = pcall(function()
					local tile = ES_T.byUid(ES_T.MAP.carvingPortHope[1], 25018)
					H.portal.onStepIn(bot, tile, tile:getPosition(), bot:getPosition())
				end)
				rawset(Creature, "teleportTo", realTeleport)
				t.check(ok and moved ~= nil and moved.x == 32498 and moved.y == 31622, "the portal to Northport: " .. tostring(err or (moved and (moved.x .. "," .. moved.y))))
				t.check(gained(bot, 5021) == 5, "one pearl used")
			end),
			talk("Angus", "mission", "There are no new missions available right now."),
			talk("Angus", "portals", "The portals should be ready to be used now. If you have an orichalcum pearl with you, enter the portal."),
			talk("Angus", "join", "But you are already a member, |PLAYERNAME|."), -- QW hears the line before the NPC library fills in the name
			-- the society's buy-backs (TibiaWiki: 250 gold once each, 50 for each brooch)
			act("a skull, a hammer, a brooch", function(t, bot)
				bot:addItem(3207, 1)
				bot:addItem(3208, 1)
				bot:addItem(4871, 2)
				saved.moneyBuyback = bot:getMoney()
			end),
			talk("Angus", "ratha", "Ratha was a great explorer and even greater ladies' man. Sadly he never returned from a visit to the amazons. Probably he is dead ..."),
			talk("Angus", "yes", "Poor Ratha. Thank you for returning this skull to the society. We will see to a honourable burial of Ratha."),
			talk("Angus", "ratha", "Ratha was a great explorer and even greater ladies' man. Thank you for returning his remains."),
			talk("Angus", "giant smith hammer", "The explorer society is looking for a genuine giant smith hammer for our collection."),
			talk("Angus", "yes", "Marvellous! You brought a giant smith hammer for the explorer society!"),
			talk("Angus", "giant smith hammer", "The explorer society was looking for a genuine giant smith hammer until you brought us one. Thank you again."),
			talk("Angus", "brooch", "Our members travel to far away places and cross dangerous areas, many fall prey to enemies or the land ..."),
			talk("Angus", "yes", "It's always a sad day when we learn about the death of a member. But at least we learnt about his fate. Thank you, here is your reward."),
			act("the buy-backs paid", function(t, bot)
				t.check(bot:getMoney() - saved.moneyBuyback == 550, "250 + 250 + 50 gold: " .. (bot:getMoney() - saved.moneyBuyback))
				t.check(gained(bot, 3207) == 0 and gained(bot, 3208) == 0 and gained(bot, 4871) == 1, "the skull, the hammer and one brooch taken")
			end),
			talk("Angus", "bye", "Good bye."),
			-- Berenice: The Undersea Kingdom
			talk("Berenice", "hi", "Greetings, what can I do for you? If you're interested in the {explorer society}, just ask {me}."),
			talk("Berenice", "mission", "The most important mission we currently have is an expedition to {Calassa}."),
			talk("Berenice", "calassa", "Ah! So you have heard about our special mission to investigate the Quara race in their natural surrounding! Would you like to know more about it?"),
			talk("Berenice", "yes", "Since you have already proved to be a valuable member of our society, I will happily entrust you with this mission, but there are a few things which you need to know, so listen carefully. ..."),
			talk("Berenice", "yes", "Excellent! I will immediately inform Captain Max to bring you to {Calassa} whenever you are ready. Don't forget to make thorough preparations!"),
			talk("Berenice", "calassa", "Captain Max will bring you to Calassa whenever you are ready. Please try to retrieve the missing logbook which must be in one of the sunken shipwrecks."),
			act("the Calassa logbook", function(t, bot)
				is(t, bot, S.CalassaQuest, 1, "Calassa")
				is(t, bot, S.CalassaDoor, 1, "the Calassa door")
				openBox(t, bot, 14035)
				t.check(gained(bot, 6124) == 1, "the damaged logbook (6124)")
			end),
			talk("Berenice", "mission", "OH! So you have safely returned from Calassa! Congratulations, were you able to retrieve the logbook?"),
			talk("Berenice", "yes", "Yes! That's the logbook! However... it seems that the water has already destroyed many of the pages. This is not your fault though, you did your best. Thank you!"),
			talk("Berenice", "calassa", "An astonishing place. If you ever want to return there, just ask Captain Max."),
			talk("Berenice", "mission", "There are no more missions available right now."),
			talk("Berenice", "rank", "You are an explorer of the explorer society."),
			talk("Berenice", "bye", "Good bye."),
			-- Lurik
			talk("Lurik", "hi", "Welcome to the {explorer society} headquarter of Svargrond, Bot Tester 1!"),
			talk("Lurik", "mission", "Sorry, I have no mission available."),
			act("The Ice Islands up to Formorgar Mines 3", function(t, bot)
				bot:setStorageValue(Storage.Quest.U8_0.TheIceIslands.Questline, 39)
			end),
			talk("Lurik", "mission", "Ah, you've just come in time. An experienced explorer is just what we need here! ..."),
			talk("Lurik", "yes", "Wonderful. I knew that I could count on you. Get old Buddel to bring you to Tyrsung and secretly sneak to the southern coast. ..."),
			act("the Frozen Trench: the dive and the frozen human", function(t, bot)
				is(t, bot, S.TheFrozenTrench, 1, "trench")
				local landed
				local realTeleport = rawget(Creature, "teleportTo")
				rawset(Creature, "teleportTo", function(self, pos, ...)
					if self:getId() == bot:getId() then
						landed = pos
						return true
					end
					return Creature.teleportTo(self, pos, ...)
				end)
				local said
				local ok, err = pcall(function()
					said = ES_T.messagesOf(bot, function()
						H.dive.onStepIn(bot, nil, Position(32366, 31372, 6), bot:getPosition())
					end)
				end)
				rawset(Creature, "teleportTo", realTeleport)
				t.check(ok and said and said[1] == "You must wear an underwater exploration helmet in order to dive.", "no helmet: " .. tostring(err or (said and said[1])))
				t.check(landed == nil or landed.z ~= 11, "no helmet: no dive")
				local square = ES_T.byUid(ES_T.MAP.frozenHuman[1], 15032)
				t.check(square ~= nil, "the square in front of the frozen human (uid 15032)")
				said = ES_T.messagesOf(bot, function()
					H.frozen.onStepIn(bot, square, square:getPosition(), bot:getPosition())
				end)
				t.check(said[1] == "You have found a frozen human. You should report back to Lurik.", "the frozen human: " .. tostring(said[1]))
				is(t, bot, S.TheFrozenTrench, 2, "trench")
			end),
			talk("Lurik", "hi", "Welcome to the {explorer society} headquarter of Svargrond, Bot Tester 1!"),
			talk("Lurik", "mission", "These are horrible news. I wonder if there was a malfunction of the diving helmet ..."),
			talk("Lurik", "badge", "You have been awarded the sea scout badge."),
			act("Sea Scout", function(t, bot)
				t.check(bot:hasAchievement("Sea Scout"), "the achievement Sea Scout")
				is(t, bot, S.QuestLine, 56, "Lurik's missions leave the questline alone")
			end),
			talk("Lurik", "mission", "Ah, you've just come in time. An experienced explorer is just what we need here! Would you like to go on a mission for us?"),
			talk("Lurik", "yes", "Now we're talking! Maybe you've already heard of the island Okolnir south of Hrodmir. ..."),
			act("the frozen dragon lord", function(t, bot)
				local dragon = ES_T.byUid(ES_T.MAP.dragon[1], 40042)
				t.check(dragon ~= nil, "the frozen dragon lord (uid 40042)")
				H.actions_dragon.onUse(bot, dragon, dragon:getPosition(), nil, dragon:getPosition(), false)
				t.check(gained(bot, 7314) == 1, "the scale from a frozen dragon")
				saved.moneyLurik = bot:getMoney()
			end),
			talk("Lurik", "mission", "A frozen dragon lord? This is just the information we needed! And you even brought a scale from it! Take these 5000 gold pieces as a reward. ..."),
			act("5000 gold", function(t, bot)
				t.check(bot:getMoney() - saved.moneyLurik == 5000, "Lurik's reward: " .. (bot:getMoney() - saved.moneyLurik))
			end),
			talk("Lurik", "mission", "Ah, yes, the mission. Let me tell you about something called ice music. ..."),
			act("the ice music", function(t, bot)
				local stalagmites = ES_T.byUid(ES_T.MAP.stalagmites[1], 40043)
				t.check(stalagmites ~= nil, "the stalagmites (uid 40043)")
				use(H.actions_resonance, bot, kit(bot, 7242), stalagmites)
				t.check(gained(bot, 7315) == 1, "the recorded crystal")
			end),
			talk("Lurik", "mission", "Ah! You did it! I can't wait to hear the sound... but I will do that in a silent moment. ..."),
			act("the Liberty Bay portal", function(t, bot)
				is(t, bot, S.TheIceMusic, 62, "ice music")
				is(t, bot, S.IceMusicDoor, 1, "the portal doors")
				local moved
				local realTeleport = rawget(Creature, "teleportTo")
				rawset(Creature, "teleportTo", function(self, pos, ...)
					if self:getId() == bot:getId() then
						moved = pos
						return true
					end
					return Creature.teleportTo(self, pos, ...)
				end)
				local ok, err = pcall(function()
					local tile = ES_T.byUid(ES_T.MAP.carvingLibertyBay[1], 25020)
					H.portalNorth.onStepIn(bot, tile, tile:getPosition(), bot:getPosition())
				end)
				rawset(Creature, "teleportTo", realTeleport)
				t.check(ok and moved ~= nil and moved.x == 32320 and moved.y == 31137, "Liberty Bay -> Svargrond: " .. tostring(err or (moved and (moved.x .. "," .. moved.y))))
			end),
			talk("Lurik", "mission", "I currently have no further missions for you, my friend. But you may use the astral portal in the upper room from now on. ..."),
			talk("Lurik", "rank", "You are an explorer of the explorer's society."),
			talk("Lurik", "bye", "Good bye. Come back soon with exciting stories about your travels."),
			act("the Quest Log at the end", function(t, bot)
				logIs(t, bot, 15, "You have completed The Island of Dragons.", "dragons")
				logIs(t, bot, 16, "Now you may use the Astral Bridge from Liberty Bay to Svargrond.", "ice music")
				logIs(t, bot, 17, "Congratulations, you completed the remaining part of this mission!", "Calassa")
				logIs(t, bot, 18, "You told Lurik about the frozen explorer and were granted the sea scout badge.", "trench")
			end),
		},
	})
end
