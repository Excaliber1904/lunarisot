-- The Blessed Stake Quest end to end (P0-C1, quest lane 1, 2026-10-07; truth sheet
-- deploy/quests/truth/the-blessed-stake.md). Bot Tester 1 and the ten priests, Gamon and Chondur (each brought to the
-- bot, qw_lib bring mode): Ninev and Iptar-Sin (Issavi) do not start it (they copied Quentin's lines); Quentin, Gamon's
-- stake for 5,000 gold, the ten lines of the prayer in TibiaWiki's order (the Quest Log at each), Brewster's line as
-- TibiaWiki's, Tyrias' blessed stake and his answer after Chondur; Chondur: the achievement Blessed!, his question
-- before he blesses, "yes" without a stake, the blessing, his week of rest.
-- Puts back: the Friends and Traders storages, items, gold, the achievement, the quest tracker, every NPC's place.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 150 ft_stake
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local FT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/ft_lib.lua")
local DJ = FT.DJ
local F = Storage.Quest.U7_8.FriendsAndTraders

local saved

local function act(label, fn)
	return { label = label, act = fn }
end

local function talk(npc, say, expect)
	return { npc = npc, say = say, expect = expect }
end

-- each priest: his line of the prayer (TibiaWiki, The Blessed Stake Quest/Spoiler) and the Quest Log text after it
local PRIESTS = {
	{ "Tibra", "So receive my prayer: 'Hope may fill your heart - doubt shall be banned'. Now, bring your stake to Maealil in the elven settlement for the next line of the prayer. I will inform him what to do.", 3 },
	{ "Maealil", "So receive my prayer: 'Peace may fill your soul - evil shall be cleansed'. Now, bring your stake to Yberius in the Venore temple for the next line of the prayer. I will inform him what to do.", 4 },
	{ "Yberius", "So receive my prayer: 'Protection will be granted - from dangers at hand'. Now, bring your stake to Isimov in the dwarven settlement for the next line of the prayer. I will inform him what to do.", 5 },
	{ "Isimov", "So receive my prayer: 'Unclean spirits shall be repelled'. Now, bring your stake to Amanda in Edron for the next line of the prayer. I will inform her what to do.", 6 },
	{ "Amanda", "So receive my prayer: 'Wicked curses shall be broken'. Now, bring your stake to Kasmir in Darashia for the next line of the prayer. I will inform him what to do.", 7 },
	{ "Kasmir", "So receive my prayer: 'Let there be honour and humility'. Now, bring your stake to Rahkem in Ankrahmun for the next line of the prayer. I will inform him what to do.", 8 },
	{ "Rahkem", "So receive my prayer: 'Let there be power and compassion'. Now, bring your stake to Brewster in Port Hope for the next line of the prayer. I will inform him what to do.", 9 },
	{ "Brewster", "So receive my prayer: 'Your hand shall be guided - your feet shall walk in <hicks> harmony'. Now, bring your stake to Tyrias in <hicks> Liberty Bay for the next line of the prayer. I will inform him what to do.", 10 },
}
local ASK = {
	Tibra = "Yes, I was informed what to do. Are you prepared to receive my line of the prayer?",
	Maealil = "Yes, I was informed what to do. Are you prepared to receive my line of the prayer?",
	Yberius = "Yes, I was informed what to do. Are you prepared to receive my line of the prayer?",
	Isimov = "Yes, I was informed what to do. Are you prepared to receive my line of the prayer?",
	Amanda = "Yes, I was informed what to do. Are you prepared to receive my line of the prayer?",
	Kasmir = "Yes, I was informed what to do. Are you prepared to receive my line of the prayer?",
	Rahkem = "Yes, I was informed what to do. Are you prepared to receive my line of the prayer?",
	Brewster = "Yes, I have been informed and haven't yet drunk enough to forget, so you can count yourself lucky. Are you prepared to <hicks> receive my line of the prayer?",
}

return function(t)
	local steps = {
		talk("Ninev", "hi", nil),
		talk("Ninev", "wooden stake", false),
		talk("Iptar-Sin", "hi", nil),
		talk("Iptar-Sin", "wooden stake", false),
		act("Issavi starts nothing", function(t, bot)
			t.check(bot:getStorageValue(F.TheBlessedStake) == -1, "Ninev and Iptar-Sin do not start the Blessed Stake")
		end),
		talk("Quentin", "hi", nil),
		talk("Quentin", "wooden stake", "A blessed stake to defeat evil spirits? I do know an old prayer which is said to grant sacred power and to be able to bind this power to someone, or something. ..."),
		talk("Quentin", "yes", "Alright, I guess you need a stake first. Maybe Gamon can help you, the leg of a chair or something could just do. Try asking him for a stake, and if you have one, bring it back to me."),
		act("the quest started", function(t, bot)
			t.check(bot:getStorageValue(F.TheBlessedStake) == 1 and bot:getStorageValue(F.DefaultStart) == 1, "Quentin: the prayer (TheBlessedStake 1)")
			FT.logIs(t, bot, 3, "Quentin told you about an old prayer which can bind holy energy to an object. Each of its ten lines has to be recited by a different priest though. Bring Quentin a wooden stake from Gamon to start.", "1")
			saved.moneyBefore = bot:getMoney()
		end),
		talk("Gamon", "hi", nil),
		talk("Gamon", "wooden stake", "Making a stake from a chair? Are you insane??! I won't waste my chairs on you for free! You will have to pay for it, but since I consider your plan a blasphemy, it will cost 5000 gold pieces. Okay?"),
		talk("Gamon", "yes", "Argh... my heart aches! Alright... a promise is a promise. Here - take this wooden stake, and now get lost."),
		act("the stake", function(t, bot)
			t.check(bot:getItemCount(5941) == saved.items[5941] + 1 and saved.moneyBefore - bot:getMoney() == 5000, "Gamon: a wooden stake for 5,000 gold")
		end),
		talk("Quentin", "hi", nil),
		talk("Quentin", "wooden stake", "Ah, I see you brought a stake with you. Are you ready to receive my line of the prayer then?"),
		talk("Quentin", "yes", "So receive my prayer: 'Light shall be near - and darkness afar'. Now, bring your stake to Tibra in the Carlin church for the next line of the prayer. I will inform her what to do."),
		act("line 1", function(t, bot)
			t.check(bot:getStorageValue(F.TheBlessedStake) == 2, "Quentin's line (TheBlessedStake 2)")
		end),
	}
	for _, p in ipairs(PRIESTS) do
		local name, line, value = p[1], p[2], p[3]
		steps[#steps + 1] = talk(name, "hi", nil)
		steps[#steps + 1] = talk(name, "wooden stake", ASK[name])
		steps[#steps + 1] = talk(name, "yes", DJ.only(line)) -- (a reset = true answer: heard twice by the test, once by the player)
		steps[#steps + 1] = act(name .. "'s line", function(t, bot)
			t.check(bot:getStorageValue(F.TheBlessedStake) == value, string.format("%s's line (TheBlessedStake %d, got %d)", name, value, bot:getStorageValue(F.TheBlessedStake)))
		end)
	end
	local tail = {
		act("the Quest Log before Tyrias", function(t, bot)
			FT.logIs(t, bot, 3, "You received Brewster's prayer: \"Your hand shall be guided - your feet shall walk in harmony\". Now, bring your stake to Tyrias in Liberty Bay for the next line of the prayer.", "10")
		end),
		talk("Tyrias", "hi", nil),
		talk("Tyrias", "wooden stake", "Brewster sent me a strange message about some strange hocus-pocus. I think it's nonsense, but since you have come that far, I'll play along. Are you ready?"),
		talk("Tyrias", "yes", "So receive my prayer: 'Your mind shall be a vessel for joy, light and wisdom' - uh, wow, something happened. Well, I guess that's it, but next time if you need some mumbo jumbo rather go to Chondur."),
		act("the blessed stake", function(t, bot)
			t.check(bot:getStorageValue(F.TheBlessedStake) == 11 and bot:getItemCount(5941) == saved.items[5941] and bot:getItemCount(5942) == saved.items[5942] + 1, "Tyrias: the stake blessed (TheBlessedStake 11)")
		end),
		talk("Tyrias", "wooden stake", DJ.exactly("I won't do that rubbish again. Go pester Chondur with your hocus-pocus.")),
		talk("Chondur", "hi", nil),
		talk("Chondur", "wooden stake", DJ.exactly("Ten prayers for a blessed stake? Don't tell me they made you travel whole Tibia for it! Listen, child, if you bring me a wooden stake, I'll bless it for you. <chuckles>")),
		act("Chondur's achievement", function(t, bot)
			t.check(bot:getStorageValue(F.TheBlessedStake) == 12 and bot:hasAchievement("Blessed!"), "Chondur: TheBlessedStake 12 and the achievement Blessed!")
			FT.logIs(t, bot, 3, "Chondur was surprised to hear that you had to travel through all of Tibia to have your wooden stake blessed. He offered you help with the blessing if you should need one again in the future.", "12")
		end),
		talk("Chondur", "wooden stake", DJ.exactly("Would you like to receive a spiritual prayer to bless your stake?")),
		talk("Chondur", "yes", DJ.exactly("You don't have a wooden stake.")),
		act("a second stake", function(t, bot)
			bot:addItem(5941, 1)
			saved.blessedNow = bot:getItemCount(5942)
		end),
		talk("Chondur", "wooden stake", DJ.exactly("Would you like to receive a spiritual prayer to bless your stake?")),
		talk("Chondur", "yes", DJ.exactly("<mumbles> Sha Kesh Mar!")),
		act("Chondur's blessing", function(t, bot)
			local wait = bot:getStorageValue(F.TheBlessedStakeWaitTime) - os.time()
			t.check(bot:getItemCount(5942) == saved.blessedNow + 1 and wait > 6 * 86400 and wait <= 7 * 86400, "Chondur: the stake blessed, a week of rest (" .. wait .. " s)")
		end),
		talk("Chondur", "wooden stake", DJ.exactly("Sorry, I'm still exhausted from the last ritual. Come back later and try again.")),
		talk("Tyrias", "hi", nil),
		talk("Tyrias", "wooden stake", DJ.exactly("I won't do that rubbish again. Go pester Chondur with your hocus-pocus.")),
	}
	for _, s in ipairs(tail) do
		steps[#steps + 1] = s
	end

	QW.run(t, {
		bring = true,
		npcs = {
			Ninev = Position(33868, 31527, 7),
			["Iptar-Sin"] = Position(33919, 31476, 5),
			Quentin = Position(32369, 32239, 7),
			Gamon = Position(32408, 32170, 7),
			Tibra = Position(32318, 31783, 7),
			Maealil = Position(32732, 31631, 7),
			Yberius = Position(32961, 32076, 7),
			Isimov = Position(32653, 31925, 11),
			Amanda = Position(33222, 31814, 8),
			Kasmir = Position(33212, 32452, 1),
			Rahkem = Position(33194, 32848, 7),
			Brewster = Position(32595, 32744, 7),
			Tyrias = Position(32317, 32823, 7),
			Chondur = Position(32360, 32549, 7),
		},
		setup = function(t, bot)
			saved = FT.save(bot)
			FT.reset(bot)
			if bot:getMoney() < 5000 then
				bot:addMoney(5000 - bot:getMoney()) -- for Gamon's stake (the gold is put back at the end)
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
		steps = steps,
	})
end
