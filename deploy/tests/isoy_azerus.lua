-- In Service of Yalahar, end to end on Azerus' side (P0-E, 2026-10-05; the truth sheet
-- deploy/quests/truth/in-service-of-yalahar.md; what both sides share is in isoy_lib.lua): every mission from 3 on done
-- the Yalahari's way (the formulas handed over, Mr. West's front door, warbeasts, the charm to the Yalahari, the three
-- quara leaders slain, the weapon crystal), then his side, the last fight, the yalahari armor and the second addon; at
-- the end the side achievement's other cases (Turncoat, none) through InServiceOfYalahar.sideAchievement.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 280 isoy_azerus
local L = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/isoy_lib.lua")
local QW, S = L.QW, L.S
local talk, act, state, checkState, storage = L.talk, L.act, L.state, L.checkState, L.storage
local frontDoor = Position(32771, 31355, 5) -- Mr. West's front door (uid 3082), past his henchmen

local steps = L.join(L.opening(), {
	-- Mission 03: the formulas to the Yalahari
	talk("Yalahari", "hi", "Greetings."),
	talk("Yalahari", "mission", "So you have killed the plague carriers. Have you also retrieved the research papers?"),
	talk("Yalahari", "yes", "Impressive indeed! Someone with your skills will quickly raise in our ranks of helpers."),
	act("mission 3 done Azerus' way", function(t, bot)
		checkState(t, bot, "mission 3 done Azerus' way", { Questline = 22, BadSide = 1, Mission03 = 6 })
		t.check(bot:getItemCount(8818) == L.saved().items[8818], "the formulas handed over")
	end),

	-- Mission 04: Good to be Kingpin (through Mr. West's men and his front door; P0-E2: killing one of them decides it)
	talk("Yalahari", "mission", "We surely cannot allow some underworld kingpin"),
	talk("Palimuth", "hi", "Greetings."),
	talk("Palimuth", "mission", "Mr. West is a little paranoid."),
	act("one of Mr. West's men dies (a smuggler in the Trade Quarter, the bot in its damage map)", function(t, bot)
		L.killInTradeQuarter(t, bot, "Smuggler")
		t.check(storage(bot, S.MrWestDoor) == 2, "a smuggler killed on mission 4: Mr. West will greet a murderer (MrWestDoor 2)")
	end),
	act("Mr. West's front door", function(t, bot)
		local door = Tile(frontDoor):getItemById(6260)
		if t.check(door ~= nil and door:getUniqueId() == 3082, "the closed front door (uid 3082) is on the map") then
			local handlers = t.capture("data-otservbr-global/scripts/quests/in_service_of_yalahar/actions_mr_west_door.lua")
			local went = L.withoutTeleports(bot, function()
				handlers[1].onUse(bot, door, bot:getPosition(), nil, frontDoor, false)
			end)
			t.check(#went == 1 and went[1] == frontDoor and storage(bot, S.MrWestDoor) == 2, "it lets the bot in (the door decides nothing)")
			local opened = Tile(frontDoor):getItemById(6261)
			if opened then
				opened:transform(6260) -- closed again, as the map has it
			end
		end
	end),
	talk("Mr. West", "hi", "Murderer! But .. I give in, you won! ..."),
	talk("Mr. West", "mission", "Yes, for the sake of my life I'll accept those terms."),
	talk("Yalahari", "hi", "Greetings."),
	talk("Yalahari", "mission", "I hope you gave this criminal a real scare!"),
	state("mission 4 done Azerus' way", { Questline = 27, MrWestStatus = 2, BadSide = 2, Mission04 = 6 }),

	-- Mission 05: Food or Fight (warbeasts)
	talk("Yalahari", "mission", "As you probably noticed, once our city had a park and a zoo around a grand arena."),
	talk("Palimuth", "hi", "Greetings."),
	talk("Palimuth", "mission", "Warbeasts? Is this true? People are already starving."),
	talk("Tamerin", "hi", "Hello, what brings you {here}?"),
	talk("Tamerin", "mission", "Why should I do something for another human being?"),
	talk("Tamerin", "yes", "I ask you for two things!"),
	act("an animal cure and Morik's helmet (Palimuth's walkthrough buys and summons them)", function(t, bot)
		bot:addItem(8819, 1)
	end),
	talk("Tamerin", "animal cure", "Thank you very much."),
	act("Morik's helmet", function(t, bot)
		bot:addItem(8820, 1)
	end),
	talk("Tamerin", "morik", "So he finally got what he deserved."),
	talk("Tamerin", "mission", "You have kept your promise. Now, it's time to fulfil my part of the bargain."),
	talk("Tamerin", "warbeasts", "So be it!"),
	talk("Palimuth", "hi", "Greetings."),
	talk("Palimuth", "mission", "Rumours travel fast in Yalahar."),
	talk("Yalahari", "hi", "Greetings."),
	talk("Yalahari", "mission", "So have you won us a new ally? Excellent."),
	state("mission 5 done Azerus' way", { Questline = 34, TamerinStatus = 2, BadSide = 3, Mission05 = 8 }),

	-- Mission 06: Frightening Fuel (the charm to the Yalahari)
	talk("Yalahari", "mission", "The old cemetery of the city has been abandoned decades ago"),
	talk("Palimuth", "hi", "Greetings."),
	talk("Palimuth", "mission", "What a sick idea to misuse tortured souls to power some device!"),
	L.charm(),
	talk("Yalahari", "hi", "Greetings."),
	talk("Yalahari", "mission", "Ah, what an unexpected sight. I can almost feel the energy of the charm."),
	act("mission 6 done Azerus' way", function(t, bot)
		checkState(t, bot, "mission 6 done Azerus' way", { Questline = 39, QuaraState = 2, BadSide = 4, Mission06 = 5 })
		t.check(bot:getItemCount(8827) == L.saved().items[8827], "the charged charm handed over")
	end),

	-- Mission 07: A Fishy Mission (the three quara leaders)
	talk("Yalahari", "mission", "Recently, our fishermen have been attacked by a maritime race called the quara."),
	talk("Palimuth", "hi", "Greetings."),
	talk("Palimuth", "mission", "The quara are indeed a threat."),
	act("the three quara leaders die (their death handler, the bot in each damage map)", function(t, bot)
		L.killBosses(t, bot, "data-otservbr-global/scripts/quests/in_service_of_yalahar/quara_leader_kill.lua", { "Inky", "Splasher", "Sharptooth" }, COMBAT_ENERGYDAMAGE)
		checkState(t, bot, "the three leaders count", { QuaraInky = 1, QuaraSplasher = 1, QuaraSharptooth = 1, QuaraState = 2, Questline = 41, Mission07 = 4 })
	end),
	talk("Yalahari", "hi", "Greetings."),
	talk("Yalahari", "mission", "This will teach these fishmen who is the ruler of that area."),
	state("mission 7 done Azerus' way", { Questline = 43, BadSide = 5, Mission07 = 5 }),

	-- Mission 08: Dangerous Machinations (the weapon crystal)
	talk("Yalahari", "mission", "In the past, we had many magical factories providing the citizens"),
	talk("Palimuth", "hi", "Greetings."),
	talk("Palimuth", "mission", "The constant unrest in the city is to a great extent caused by the lack of food."),
	L.matrix(8828, Position(32940, 31246, 9), 3085, 2),
	talk("Yalahari", "hi", "Greetings."),
	talk("Yalahari", "mission", "Excellent! This weapons are vital for our cause!"),
	talk("Yalahari", "mission", "I'm impressed by your support for our cause."),
	state("mission 8 done Azerus' way", { Questline = 48, BadSide = 6, Mission08 = 4, Mission09 = 1 }),

	-- Mission 09: Decision (Palimuth's plea first: more missions were done Azerus' way)
	talk("Palimuth", "hi", "Greetings."),
	talk("Palimuth", "mission", "Listen, I know you have worked for Azerus and his friends, but it is not too late to change your mind!"),
	talk("Yalahari", "hi", "Greetings."),
	talk("Yalahari", "mission", "So do you want to side with me |PLAYERNAME|?"), -- the name is filled in when it is sent
	talk("Yalahari", "yes", "I knew that you were smart enough to make the right decision!"),
	act("Azerus' side and the achievement", function(t, bot)
		checkState(t, bot, "mission 9: Azerus' side", { Questline = 50, SideDecision = 2, Mission09 = 2 })
		t.check(bot:hasAchievement("Follower of Azerus") and not bot:hasAchievement("Turncoat") and not bot:hasAchievement("Follower of Palimuth"), "every mission his way: \"Follower of Azerus\"")
	end),

	-- Mission 10: The Final Battle
	talk("Yalahari", "mission", "For your noble deeds, we would like to invite you to a special celebration ceremony."),
	L.lastFight(),
	-- P0-E2: both sides report to Palimuth (OTServBR's Azerus line was on no source); the Yalahari is Tirak now
	talk("Yalahari", "hi", "Greetings."),
	talk("Yalahari", "name", "I'm Tirak, the replacement of the recently vanished Azerus"),
	talk("Yalahari", "farewell", "I'm quite busy getting accustomed to my new duties, so please excuse me."),
	talk("Yalahari", "mission", false),
	talk("Palimuth", "hi", "Greetings."),
	talk("Palimuth", "mission", "So the Yalahari that opposed us are dead or fled from the city."),
	L.treasure(3088, 8862),
})
L.join(steps, L.addon(2, "Yalahari of Power"))
L.join(steps, {
	act("the side achievement's other cases", function(t, bot)
		local ISOY = InServiceOfYalahar
		local good, bad = storage(bot, S.GoodSide), storage(bot, S.BadSide)
		local cases = {
			{ good = 0, bad = 3, side = 2, want = "Turncoat" },
			{ good = 0, bad = -1, side = 1, want = "Follower of Palimuth" },
			{ good = 4, bad = -1, side = 2, want = nil },
			{ good = -1, bad = 4, side = 1, want = nil },
		}
		for _, c in ipairs(cases) do
			bot:setStorageValue(S.GoodSide, c.good)
			bot:setStorageValue(S.BadSide, c.bad)
			local got = ISOY.sideAchievement(bot, c.side)
			t.check(got == c.want, string.format("GoodSide %d, BadSide %d, side %d: %s (got %s)", c.good, c.bad, c.side, tostring(c.want or "none"), tostring(got)))
		end
		bot:setStorageValue(S.GoodSide, good)
		bot:setStorageValue(S.BadSide, bad)
	end),
})

return function(t)
	L.run(t, steps, function(t, bot)
		local opened = Tile(frontDoor):getItemById(6261)
		if opened then
			opened:transform(6260)
		end
	end)
end
