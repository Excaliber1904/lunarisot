-- N1's two traps, live (playtest chat A, part A5; deploy/quest-chats/N1-NPC-TALK-FIXES.md; the library side:
-- deploy/tests/pa5_npc_traps.php). Bot Tester 1 in a quiet corner of the Thais temple, each NPC brought to it (qw_lib
-- bring mode; Menesto, who has no spawn on our map, made there for the test):
--   - a refused greeting starts no talk (trap 1): Vascalir sends a level 48 player away ("too experienced"), and the
--     same player's "yes", "yes" sent at once start no Rookie Guard; Atrad (no fire, no outfit) and Emperor Rehal
--     (a "hi" instead of "hail emperor") refuse, and their quest words sent at once move nothing (their callbacks now
--     check the talk too);
--   - an NPC that greets with its own line keeps it (true made the library's default greeting replace it): Kazzan's
--     welcome; Menesto's four-part tutorial greeting, his talk open ("ready"); Gamel's call to the bandits (no talk, two
--     bandits asked for: Game.createMonster caught, none made); Carlos with nothing left to say sends the player on
--     with his line and no talk, and greets with the player's name, not a character's written in;
--   - a keyword's open question ends at a word no keyword takes (trap 2), except where the NPC asks it again itself:
--     Tom's paws question gets its "yes" (his mission's root "yes" took it on mission 6's first step), any other word
--     drops it ("mission" then gets the offer), and "mission" gets the offer's own answers; Captain Dreadnought's first
--     question stays open after her "clear yes or no" line. (Her donation, Maryza's cookbook and the other refusals:
--     deploy/tests/pa5_npc_files.php, with no gold on the bot.)
-- Everything put back: the storages, the items, every NPC home, Menesto removed. Needs 1 bot
-- (run.ps1 -Bots 1 -Seconds 150 pa5_greet_gates).
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local DJ = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/dj_lib.lua")
local RG = Storage.Quest.U9_1.TheRookieGuard
local BER = Storage.Quest.U8_4.TheHiddenCityOfBeregar
local TB = Storage.Quest.U8_2.TheBeginningQuest

local KEYS = {
	RG.Questline, RG.Mission02, RG.Mission06, RG.Level8Warning,
	Storage.Atrad, Storage.Quest.U7_8.AssassinOutfits.AssassinSecondAddon,
	BER.JusticeForAll, BER.RoyalRescue,
	Storage.Quest.U8_1.TibiaTales.ToAppeaseTheMightyQuest, Storage.Quest.U8_1.TibiaTales.DefaultStart,
	Storage.Quest.U8_1.WhatAFoolishQuest.Questline, Storage.Quest.U8_1.WhatAFoolishQuest.ScaredKazzan,
	Storage.Dawnport.Tutorial,
	Storage.Quest.U8_1.SecretService.AVINMission01,
	TB.CarlosNpcGreetStorage, TB.CarlosQuestLog,
	Storage.Quest.U7_8.DruidOutfitsRook.DruidBodyAddonRook,
}
local ITEMS = { 3577, 3582, 402, 3552, 12740, 5896, 5897 } -- meat, ham, the secret letter, leather boots, war wolf skin, bear and wolf paws

local saved, menesto, realCreateMonster, bandits

local function act(label, fn)
	return { label = label, act = fn }
end

local function talk(npc, say, expect)
	return { npc = npc, say = say, expect = expect }
end

local function set(values)
	return function(t, bot)
		for key, value in pairs(values) do
			bot:setStorageValue(key, value)
		end
	end
end

-- a player's lines, sent at once: the greeting in Default chat, the rest in the NPC channel
local function sayAtOnce(bot, lines)
	bot:say(lines[1], TALKTYPE_SAY)
	for i = 2, #lines do
		bot:say(lines[i], TALKTYPE_PRIVATE_PN)
	end
end

local function inTalk(name, bot)
	local npc = Npc(name)
	return npc ~= nil and npc:isInteractingWithPlayer(bot)
end

local function named(text, bot)
	return (text:gsub("|PLAYERNAME|", bot:getName()))
end

return function(t)
	local spot
	local steps = {
		-- trap 1: Vascalir
		act("a level 48 player who never started The Rookie Guard", set({ [RG.Questline] = -1, [RG.Mission02] = -1 })),
		talk("Vascalir", "hi", "Welcome, adventurer"),
		act("Vascalir: no talk after the refusal", function(t, bot)
			-- ("yes", "yes": his offer and its answer, as a talk would take them)
			sayAtOnce(bot, { "hi", "yes", "yes" })
		end),
		act("Vascalir: nothing started", function(t, bot)
			t.check(bot:getStorageValue(RG.Questline) == -1 and bot:getStorageValue(RG.Mission02) == -1 and not inTalk("Vascalir", bot), "Vascalir: a refused player starts no Rookie Guard (Questline " .. bot:getStorageValue(RG.Questline) .. ", Mission02 " .. bot:getStorageValue(RG.Mission02) .. ")")
		end),
		-- trap 1 and the callback's own check: Atrad
		act("no fire, no assassin outfit, Atrad's task not started", set({ [Storage.Atrad] = -1 })),
		talk("Atrad", "hi", false),
		act("Atrad: quest words at once", function(t, bot)
			sayAtOnce(bot, { "hi", "addon", "yes", "yes" })
		end),
		act("Atrad: nothing started", function(t, bot)
			t.check(bot:getStorageValue(Storage.Atrad) < 1 and not inTalk("Atrad", bot), "Atrad: a refused player gets no task (Atrad " .. bot:getStorageValue(Storage.Atrad) .. ")")
		end),
		-- Emperor Rehal
		act("Justice for All done, Royal Rescue not started", set({ [BER.JusticeForAll] = 5, [BER.RoyalRescue] = -1 })),
		talk("Emperor Rehal", "hi", false),
		act("Emperor Rehal: quest words at once", function(t, bot)
			sayAtOnce(bot, { "hi", "mission", "yes" })
		end),
		act("Emperor Rehal: nothing started", function(t, bot)
			t.check(bot:getStorageValue(BER.RoyalRescue) < 1 and not inTalk("Emperor Rehal", bot), "Emperor Rehal: a player who did not hail him gets no mission (RoyalRescue " .. bot:getStorageValue(BER.RoyalRescue) .. ")")
		end),
		talk("Emperor Rehal", "hail emperor", DJ.exactly("May Fire and Earth bless you, stranger. What leads you to Beregar, the dwarven city?")),
		talk("Emperor Rehal", "bye", nil),
		-- own greetings: Kazzan
		act("not on What a Foolish Quest's scare", set({ [Storage.Quest.U8_1.WhatAFoolishQuest.Questline] = -1 })),
		talk("Kazzan", "hi", function(answers, bot)
			-- (his own say: NpcHandler.say gets the line as written, the name is put in when it is said)
			local want = "Feel welcome in the lands of the children of the enlightened Daraman, |PLAYERNAME|."
			return #answers == 1 and answers[1] == want and inTalk("Kazzan", bot), "his own welcome, the talk on: " .. table.concat(answers, " | ")
		end),
		talk("Kazzan", "bye", nil),
		-- Menesto (no spawn on our map: made in the temple for the test)
		act("Menesto's tutorial not started", set({ [Storage.Dawnport.Tutorial] = -1 })),
		talk("Menesto", "hi", function(answers, bot)
			local ok = #answers == 1 and answers[1]:find("^Finally, reinforcements") ~= nil and answers[1]:find("Tell me when you're {ready}.", 1, true) ~= nil
			return ok and inTalk("Menesto", bot) and bot:getStorageValue(Storage.Dawnport.Tutorial) == 1, "his four parts (not the default greeting), the talk on, the tutorial's first step: " .. table.concat(answers, " | ")
		end),
		talk("Menesto", "ready", "I'll stay here till reinforcements come."),
		talk("Menesto", "bye", nil),
		-- Gamel's call to the bandits (Game.createMonster caught: no bandit is made)
		act("Gamel's first secret service mission, the letter", function(t, bot)
			bot:setStorageValue(Storage.Quest.U8_1.SecretService.AVINMission01, 1)
			bot:addItem(402, 1)
			bandits = 0
			realCreateMonster = rawget(Game, "createMonster")
			local fallback = Game.createMonster
			rawset(Game, "createMonster", function(name, ...)
				if name == "Bandit" then
					bandits = bandits + 1
					return nil
				end
				return fallback(name, ...)
			end)
		end),
		talk("Gamel", "hi", DJ.exactly("I don't like the way you look. Help me boys!")),
		act("Gamel: no talk, two bandits asked for", function(t, bot)
			rawset(Game, "createMonster", realCreateMonster)
			realCreateMonster = nil
			t.check(bandits == 2 and not inTalk("Gamel", bot) and bot:getStorageValue(Storage.Quest.U8_1.SecretService.AVINMission01) == 2, "Gamel: his call to the bandits heard, no talk, two bandits (" .. tostring(bandits) .. ")")
		end),
		-- Carlos
		act("Carlos: the tutorial over", set({ [TB.CarlosNpcGreetStorage] = 8 })),
		talk("Carlos", "hi", function(answers, bot)
			local want = "Hello again, |PLAYERNAME|! What are you still doing here? You should head over the bridge to Rookgaard village now!"
			return #answers == 1 and answers[1] == want and not inTalk("Carlos", bot), "his line, no talk: " .. table.concat(answers, " | ")
		end),
		act("Carlos: meat in the backpack", function(t, bot)
			bot:setStorageValue(TB.CarlosNpcGreetStorage, 6)
			bot:addItem(3577, 1)
		end),
		talk("Carlos", "hi", function(answers, bot)
			-- (the library's greeting: the name already put in)
			local want = named("Welcome back, |PLAYERNAME|! Do you still have that piece of meat or ham? If so, please ask me for a {trade} and I'll give you some gold for it.", bot)
			return #answers == 1 and answers[1] == want and inTalk("Carlos", bot), "his greeting with the player's name, the talk on: " .. table.concat(answers, " | ")
		end),
		talk("Carlos", "bye", nil),
		-- trap 2, Tom: the paws question's "yes" on mission 6's first step (the bot holds fewer than 50 of each paw: checked
		-- in setup, so nothing is handed in)
		act("Tom: the Rookie Guard's mission 6 offered, the paws asked for", set({ [RG.Mission06] = 1, [Storage.Quest.U7_8.DruidOutfitsRook.DruidBodyAddonRook] = 1 })),
		talk("Tom", "hi", "Hey there"),
		talk("Tom", "paws", DJ.exactly("Have you brought 50 bear paws and 50 wolf paws?")),
		talk("Tom", "yes", DJ.exactly("You don't have all items.")),
		-- any other word drops the paws question first: "mission" gets the offer, and its own "no" answers it
		talk("Tom", "paws", DJ.exactly("Have you brought 50 bear paws and 50 wolf paws?")),
		talk("Tom", "mission", "I can help you get boots"),
		talk("Tom", "no", "Well, then walk Rookgaard barefoot."),
		talk("Tom", "bye", nil),
		-- Captain Dreadnought keeps her question open (keepsKeywordQuestion)
		talk("Captain Dreadnought", "hi", "Well, well, a new"),
		talk("Captain Dreadnought", "yes", "Good. Got all you want"),
		talk("Captain Dreadnought", "banana", "Errr... was that a foreign language?"),
		talk("Captain Dreadnought", "yes", "Quick learner"),
		talk("Captain Dreadnought", "bye", nil),
	}

	QW.run(t, {
		bring = true,
		npcs = {
			Vascalir = Position(32104, 32196, 7),
			Atrad = Position(32077, 32533, 9),
			["Emperor Rehal"] = Position(32583, 31402, 8),
			Kazzan = Position(33231, 32389, 6),
			Gamel = Position(32336, 32208, 8),
			Carlos = Position(32082, 32263, 7),
			Tom = Position(32085, 32199, 7),
			["Captain Dreadnought"] = Position(32031, 31872, 6),
			-- (Menesto: made in setup, found by his name)
		},
		setup = function(t, bot)
			saved = { keys = {}, items = {} }
			for _, key in ipairs(KEYS) do
				saved.keys[key] = bot:getStorageValue(key)
			end
			for _, id in ipairs(ITEMS) do
				saved.items[id] = bot:getItemCount(id)
			end
			t.check(saved.items[5896] < 50 or saved.items[5897] < 50, "the bot holds fewer than 50 bear paws or wolf paws (Tom would take 50 of each)")
			spot = DJ.quietSpot(Position(32369, 32241, 7))
			t.check(spot ~= nil, "a quiet square in the Thais temple area (no other NPC within earshot)")
			if spot then
				bot:teleportTo(spot)
				-- out of earshot of the bot's greetings to the others (more than 8 squares away: the quiet square nearest an
				-- offset can come back closer): brought for his steps
				local at
				for _, d in ipairs({ { 12, 0 }, { -12, 0 }, { 0, 12 }, { 0, -12 }, { 16, 0 }, { -16, 0 }, { 0, 16 }, { 0, -16 } }) do
					local candidate = DJ.quietSpot(Position(spot.x + d[1], spot.y + d[2], spot.z))
					if candidate and candidate:getDistance(spot) > 8 then
						at = candidate
						break
					end
				end
				menesto = at and Game.createNpc("Menesto", at, false, true)
				t.check(menesto ~= nil and menesto:getPosition():getDistance(spot) > 8, "Menesto made at " .. (at and at:toString() or "(no square)") .. ", out of earshot")
			end
		end,
		steps = steps,
		finish = function(t, bot)
			-- Menesto first: nothing below may leave him on the map until a restart
			if menesto then
				pcall(function()
					if Npc(menesto:getId()) then
						menesto:remove()
					end
				end)
			end
			if realCreateMonster then
				rawset(Game, "createMonster", realCreateMonster)
				realCreateMonster = nil
			end
			local fixed = {}
			for key, value in pairs(saved.keys) do
				if bot:getStorageValue(key) ~= value then
					bot:setStorageValue(key, value)
					fixed[#fixed + 1] = tostring(key)
				end
			end
			for id, before in pairs(saved.items) do
				local now = bot:getItemCount(id)
				if now > before then
					bot:removeItem(id, now - before)
				elseif now < before then
					bot:addItem(id, before - now)
				end
			end
			t.check(true, "put back: " .. (#fixed == 0 and "nothing to fix" or (#fixed .. " storages")))
		end,
	})
end
