-- In Service of Yalahar, end to end on Palimuth's side (P0-E, 2026-10-05; the truth sheet
-- deploy/quests/truth/in-service-of-yalahar.md; what both sides share is in isoy_lib.lua): every mission from 3 on done
-- his way (the formulas burnt, Mr. West reached through the sewers, cattle, the charm to Palimuth, Maritima instead of
-- the quara leaders, the food crystal), then his side, the last fight, the yalahari mask and the first addon.
-- Maritima stands under water among quara: she is brought beside the bot for the talk and back.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 280 isoy_palimuth
local L = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/isoy_lib.lua")
local QW, S = L.QW, L.S
local talk, act, state, checkState, storage = L.talk, L.act, L.state, L.checkState, L.storage
local maritimaHome

local steps = L.join(L.opening(), {
	act("the formulas burnt in the oven beside their box", function(t, bot)
		local oven = Tile(Position(32696, 31082, 8)):getItemById(2535)
		local formulas = bot:getItemById(8818, true)
		local burn = t.capture("data-otservbr-global/scripts/quests/in_service_of_yalahar/actions_formula.lua")
		burn[1].onUse(bot, formulas, bot:getPosition(), oven, oven:getPosition(), false)
		t.check(bot:getItemCount(8818) == L.saved().items[8818] and storage(bot, S.GoodSide) == 0, "burnt in the oven (GoodSide 0)")
	end),
	talk("Yalahari", "hi", "Greetings."),
	talk("Yalahari", "mission", "So you have killed the plague carriers. Have you also retrieved the research papers?"),
	talk("Yalahari", "no", "Hm, no sign of any notes you say?"),
	state("mission 3 done Palimuth's way", { Questline = 22, GoodSide = 1, Mission03 = 6 }),

	-- Mission 04: Good to be Kingpin (through the sewers)
	talk("Yalahari", "mission", "We surely cannot allow some underworld kingpin"),
	talk("Palimuth", "hi", "Greetings."),
	talk("Palimuth", "mission", "Mr. West is a little paranoid."),
	act("the sewer door to Mr. West", function(t, bot)
		local door = Tile(Position(32786, 31286, 8)):getItemById(5287)
		if t.check(door ~= nil, "the closed sewer door (uid 3081) is on the map") then
			local handlers = t.capture("data-otservbr-global/scripts/quests/in_service_of_yalahar/actions_mr_west_door.lua")
			local went = L.withoutTeleports(bot, function()
				handlers[1].onUse(bot, door, bot:getPosition(), nil, door:getPosition(), false)
			end)
			t.check(#went == 1 and went[1] == Position(32786, 31286, 8) and storage(bot, S.MrWestDoor) ~= 2, "it lets the bot through (P0-E2: the door decides nothing; no man of his killed)")
			local opened = Tile(Position(32786, 31286, 8)):getItemById(5288)
			if opened then
				opened:transform(5287) -- closed again, as the map has it
			end
		end
	end),
	talk("Mr. West", "hi", "Wh .. What? How did you get here? Where are all the guards?"),
	talk("Mr. West", "mission", "Indeed, I can see the benefits of a mutual agreement."),
	talk("Palimuth", "hi", "Greetings."),
	talk("Palimuth", "mission", "You did quite well in gaining a new friend who will work together with us."),
	state("mission 4 done Palimuth's way", { Questline = 26, MrWestStatus = 1, GoodSide = 2, Mission04 = 5 }),

	-- Mission 05: Food or Fight (cattle)
	talk("Yalahari", "hi", "Greetings."),
	talk("Yalahari", "mission", "So he has been too uncooperative for you?"),
	talk("Yalahari", "mission", "As you probably noticed, once our city had a park and a zoo around a grand arena."),
	talk("Palimuth", "hi", "Greetings."),
	talk("Palimuth", "mission", "Warbeasts? Is this true? People are already starving."),
	talk("Tamerin", "hi", "Hello, what brings you {here}?"),
	talk("Tamerin", "mission", "Why should I do something for another human being?"),
	talk("Tamerin", "yes", "I ask you for two things!"),
	act("400 gold for the animal cure", function(t, bot)
		bot:addMoney(400)
	end),
	talk("Siflind", "hi", nil),
	talk("Siflind", "animal cure", "You want to buy animal cure for 400 gold coins?"),
	talk("Siflind", "yes", "Here you go."),
	act("the animal cure bought", function(t, bot)
		t.check(bot:getItemCount(8819) == L.saved().items[8819] + 1, "Siflind sold an animal cure")
	end),
	talk("Tamerin", "hi", "Hello, what brings you {here}?"),
	talk("Tamerin", "animal cure", function(answers)
		local a = answers[1] or ""
		return a == "Thank you very much. As I said, as soon as you have helped me to solve both of my problems, we will talk about your mission.", a
	end),
	act("Morik summoned by his lever, his helmet", function(t, bot)
		local lever = QW.itemByUid(Position(32682, 31242, 6), 1015)
		local handlers = t.capture("data-otservbr-global/scripts/quests/in_service_of_yalahar/actions_morik_summon.lua")
		handlers[1].onUse(bot, lever, lever:getPosition(), nil, lever:getPosition(), false)
		local morik
		for _, c in ipairs(Game.getSpectators(lever:getPosition(), false, false, 3, 3, 3, 3)) do
			if c:isMonster() and c:getName() == "Morik the Gladiator" then
				morik = c
			end
		end
		t.check(morik ~= nil and storage(bot, S.MorikSummon) == 1, "the lever calls Morik the Gladiator (MorikSummon 1)")
		if morik then
			morik:remove()
		end
		local helmet = false
		for _, loot in ipairs(MonsterType("Morik the Gladiator"):getLoot()) do
			helmet = helmet or (loot.itemId == 8820 and loot.chance >= 100000)
		end
		t.check(helmet, "Morik always drops his helmet (MonsterType loot)")
		bot:addItem(8820, 1)
	end),
	talk("Tamerin", "hi", "Hello, what brings you {here}?"),
	talk("Tamerin", "morik", "So he finally got what he deserved."),
	talk("Tamerin", "mission", "You have kept your promise. Now, it's time to fulfil my part of the bargain."),
	talk("Tamerin", "cattle", "So be it!"),
	talk("Palimuth", "hi", "Greetings."),
	talk("Palimuth", "mission", "These are great news indeed."),
	state("mission 5 done Palimuth's way", { Questline = 33, TamerinStatus = 1, GoodSide = 3, Mission05 = 8 }),

	-- Mission 06: Frightening Fuel (the charm to Palimuth)
	talk("Yalahari", "hi", "Greetings."),
	talk("Yalahari", "mission", "This druid dares to affront us?"),
	talk("Yalahari", "mission", "The old cemetery of the city has been abandoned decades ago"),
	talk("Palimuth", "hi", "Greetings."),
	talk("Palimuth", "mission", "What a sick idea to misuse tortured souls to power some device!"),
	L.charm(),
	talk("Palimuth", "hi", "Greetings."),
	talk("Palimuth", "mission", "I thank you also in the name of these poor lost souls."),
	state("mission 6 done Palimuth's way", { Questline = 38, QuaraState = 1, GoodSide = 4, Mission06 = 4 }),
	talk("Yalahari", "hi", "Greetings."),
	talk("Yalahari", "mission", "Destroyed you say? That's impossible!"),

	-- Mission 07: A Fishy Mission (Maritima)
	talk("Yalahari", "mission", "Recently, our fishermen have been attacked by a maritime race called the quara."),
	talk("Palimuth", "hi", "Greetings."),
	talk("Palimuth", "mission", "The quara are indeed a threat."),
	act("Maritima brought beside the bot", function(t, bot)
		local maritima = QW.npcNear("Maritima", L.NPCS.Maritima)
		if t.check(maritima ~= nil, "Maritima is in the Sunken Quarter") then
			maritimaHome = maritima:getPosition()
			maritima:teleportTo(Position(bot:getPosition().x + 1, bot:getPosition().y, bot:getPosition().z))
			L.NPCS.Maritima = maritima:getPosition()
		end
	end),
	talk("Maritima", "hi", nil),
	talk("Maritima", "quara", function(answers)
		local want = "Considering that they are quara, they are rather peaceful as long no one enters their territory. ... However, recently the quara got mad because their area is flooded with toxic sewage from the city."
		local a = answers[1] or ""
		return a:sub(1, #want) == want, a:sub(1, 160)
	end),
	act("Maritima back under water", function(t, bot)
		local maritima = QW.npcNear("Maritima", L.NPCS.Maritima)
		if maritima and maritimaHome then
			maritima:teleportTo(maritimaHome)
			t.check(maritima:getPosition() == maritimaHome, "Maritima is back in her place")
			L.NPCS.Maritima = maritimaHome
			maritimaHome = nil
		end
	end),
	talk("Palimuth", "hi", "Greetings."),
	talk("Palimuth", "mission", "Oh no! So that's the reason for the quara attacks!"),
	state("mission 7 done Palimuth's way", { Questline = 43, QuaraState = 1, GoodSide = 5, Mission07 = 5 }),
	talk("Yalahari", "hi", "Greetings."),
	talk("Yalahari", "mission", "Those cowards have evaded your efforts?"),

	-- Mission 08: Dangerous Machinations (the food crystal)
	talk("Yalahari", "mission", "In the past, we had many magical factories providing the citizens"),
	talk("Palimuth", "hi", "Greetings."),
	talk("Palimuth", "mission", "The constant unrest in the city is to a great extent caused by the lack of food."),
	L.matrix(8829, Position(32869, 31264, 10), 3084, 1),
	talk("Palimuth", "hi", "Greetings."),
	talk("Palimuth", "mission", "You can be proud of your decision, my friend."),
	talk("Yalahari", "hi", "Greetings."),
	talk("Yalahari", "mission", "Your failure is an outrage!"),
	talk("Yalahari", "mission", "I'm quite aware of your connection to this manipulative Palimuth."),
	state("mission 8 done Palimuth's way", { Questline = 48, GoodSide = 6, Mission08 = 4, Mission09 = 1 }),

	-- Mission 09: Decision
	talk("Palimuth", "hi", "Greetings."),
	talk("Palimuth", "mission", "Well, what can I say? You have to make a decision."),
	talk("Palimuth", "mission", "So do you want to side with me?"),
	talk("Palimuth", "yes", "You have no idea how much I hoped to hear that, my friend!"),
	act("Palimuth's side and the achievement", function(t, bot)
		checkState(t, bot, "mission 9: Palimuth's side", { Questline = 50, SideDecision = 1, Mission09 = 2, Mission10 = 1 })
		t.check(bot:hasAchievement("Follower of Palimuth") and not bot:hasAchievement("Turncoat"), "every mission his way: \"Follower of Palimuth\"")
	end),

	-- Mission 10: The Final Battle
	talk("Palimuth", "mission", "I cannot tell you how we acquired this information"),
	L.lastFight(),
	talk("Palimuth", "hi", "Greetings."),
	talk("Palimuth", "mission", "So the Yalahari that opposed us are dead or fled from the city."),
	L.treasure(3089, 8864),
})
L.join(steps, L.addon(1, "Yalahari of Wisdom"))

return function(t)
	L.run(t, steps, function(t, bot)
		if maritimaHome then
			local maritima = QW.npcNear("Maritima", L.NPCS.Maritima, 30)
			if maritima then
				maritima:teleportTo(maritimaHome)
			end
		end
	end)
end
