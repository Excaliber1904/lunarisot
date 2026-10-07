-- Who may talk to a djinn, and when (P0-C1, quest lane 1, 2026-10-07: the fixes after the batch's adversarial review;
-- truth sheets deploy/quests/truth/the-djinn-war-efreet-faction.md and the-djinn-war-marid-faction.md). Bot Tester 1,
-- each NPC brought to it (qw_lib bring mode):
--   - a refused greeting starts no talk (review H1): the handler's greet started it anyway, for the second until the
--     refusal ended it, so a human sent away by Ubaid could still say "here", "no", "yes", "yes" and be sworn in, and an
--     Efreet ally could take Bo'ques' mission (each line sent at once, in the NPC channel, as a fast player can);
--   - the free-quests door value (2) counts as joined, as the quest doors read it (review L7; the second review: also in
--     Ubaid's, Umar's and Bo'ques' own checks, which asked a joined human to pledge again or said nothing);
--   - a question from a djinn's topics (N3) ends when the quest answers something else, so its "yes" does not swallow the
--     quest's (review L1: Alesar's "haroun", then the tear; Nah'bob's "melchior", then the cookie);
--   - "permission": the traders' refusal only to whom their leader has not allowed the trade, Gabel's welcome only to an
--     ally (review L3);
--   - an answer to a djinn's question comes before its other words in the same message (review L2: Umar's "yes, let me
--     pass" asked again, Ubaid's "no, I want passage" too; Fa'hradin's "Rata'mari's report" got his Rata'mari topic and
--     "yes, here's the report" asked again; then every later "yes" answered his spyreport question, and "bye, I have
--     work to do" gave his work instead of ending the talk: the second review);
--   - Rata'mari answers the password only to whom Fa'hradin gave it, also inside "hi piedpiper" (review L8).
-- Puts back: the quest's storages, What a Foolish Quest's cookie storages, items, achievements, the quest trackers,
-- every NPC's place.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 200 dj_talk_gates
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local DJ = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/dj_lib.lua")
local S = Storage.Quest.U7_4.DjinnWar
local FOOL = Storage.Quest.U8_1.WhatAFoolishQuest
local COOKIE = 130

local saved

local function act(label, fn)
	return { label = label, act = fn }
end

local function talk(npc, say, expect)
	return { npc = npc, say = say, expect = expect }
end

-- the quest storages as one state (DJ.reset first: "never started")
local function state(values)
	return function(t, bot)
		DJ.reset(bot)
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

return function(t)
	local steps = {
		-- H1: Ubaid sends a human without the word away, and that human cannot talk to him
		act("a human without the word", state({})),
		talk("Ubaid", "hi", "Shove off, little one! Humans are not welcome here"),
		act("Ubaid: no talk after the refusal", function(t, bot)
			sayAtOnce(bot, { "hi", "here", "no", "yes", "yes" })
			t.check(bot:getStorageValue(S.Faction.EfreetDoor) == -1, "Ubaid: a refused human is not sworn in (EfreetDoor " .. bot:getStorageValue(S.Faction.EfreetDoor) .. ")")
		end),
		-- H1: Bo'ques sends an Efreet ally away, and the ally cannot take his mission
		act("an Efreet ally", state({ [S.Faction.EfreetDoor] = 1, [S.Faction.Greeting] = 0, [S.EfreetFaction.Start] = 1 })),
		talk("Bo'ques", "hi", "Whoa! A human! This is no place for you"),
		act("Bo'ques: no talk after the refusal", function(t, bot)
			sayAtOnce(bot, { "hi", "mission", "yes" })
			t.check(bot:getStorageValue(S.MaridFaction.Start) == -1 and bot:getStorageValue(S.MaridFaction.Mission01) == -1, "Bo'ques: a refused Efreet ally gets no Marid mission (Start " .. bot:getStorageValue(S.MaridFaction.Start) .. ", Mission01 " .. bot:getStorageValue(S.MaridFaction.Mission01) .. ")")
		end),
		-- L7: the free-quests door value
		act("door storage 2 (free quests)", state({ [S.Faction.EfreetDoor] = 2, [S.Faction.Greeting] = 0 })),
		talk("Ubaid", "hi", "Still alive, |PLAYERNAME|? What brings you {here}?"),
		talk("Ubaid", "passage", DJ.exactly("You already pledged loyalty to king Malor!")),
		talk("Ubaid", "bye", nil),
		act("a Marid door storage 2", state({ [S.Faction.MaridDoor] = 2, [S.Faction.Greeting] = 0 })),
		talk("Umar", "hi", "|PLAYERNAME|! How's it going these days? What brings you {here}?"),
		talk("Umar", "passage", DJ.exactly("You already have the permission to enter Ashta'daramai.")),
		talk("Umar", "bye", nil),
		talk("Bo'ques", "hi", "Hey! A human! What are you doing in my kitchen"),
		talk("Bo'ques", "bye", nil),
		-- L1: Alesar's question about Haroun, then the tear
		act("an Efreet ally with the tear", function(t, bot)
			state({ [S.Faction.EfreetDoor] = 1, [S.Faction.Greeting] = 0, [S.EfreetFaction.Start] = 1, [S.EfreetFaction.Mission01] = 3, [S.EfreetFaction.Mission02] = 2 })(t, bot)
			bot:addItem(3233, 1)
		end),
		talk("Alesar", "hi", nil),
		talk("Alesar", "haroun", "Haroun? What? You know ... where do you know that name from? Did he send you?"),
		talk("Alesar", "mission", DJ.exactly("Did you find the tear of Daraman?")),
		talk("Alesar", "yes", "So you have made it? You have really managed to steal a Tear of Daraman?"),
		act("Alesar: the tear", function(t, bot)
			t.check(bot:getStorageValue(S.EfreetFaction.Mission02) == 3 and bot:getItemCount(3233) == saved.items[3233], "Alesar: the tear taken after his question about Haroun (Mission02 " .. bot:getStorageValue(S.EfreetFaction.Mission02) .. ")")
		end),
		talk("Alesar", "bye", nil),
		-- L1: Nah'bob's question about Melchior, then the cookie
		act("a Marid ally with a cookie", function(t, bot)
			state({ [S.Faction.MaridDoor] = 1, [S.Faction.Greeting] = 0 })(t, bot)
			bot:setStorageValue(FOOL.Questline, 31)
			bot:setStorageValue(FOOL.CookieDelivery.Djinn, -1)
			bot:addItem(COOKIE, 1)
		end),
		talk("Nah'bob", "hi", nil),
		talk("Nah'bob", "melchior", "Of course I remember old Melchior."),
		talk("Nah'bob", "cookie", DJ.exactly("You brought cookies! How nice of you! Can I have one?")),
		talk("Nah'bob", "yes", "You see, good deeds like this will ... YOU ... YOU SPAWN OF EVIL!"),
		act("Nah'bob: the cookie", function(t, bot)
			t.check(bot:getStorageValue(FOOL.CookieDelivery.Djinn) == 1 and bot:getItemCount(COOKIE) == saved.cookies, "Nah'bob: the cookie eaten after his question about Melchior")
		end),
		-- L3: "permission" (the word known, the side not joined; then an ally)
		act("the word known, no side", state({ [S.Faction.Greeting] = 0 })),
		talk("Yaman", "djanni'hah", "Well, if it isn't a human."),
		talk("Yaman", "permission", DJ.only("I am not allowed to buy anything from you unless Malor gave you the permission to trade with us.")),
		talk("Haroun", "djanni'hah", "Be greeted, human"),
		talk("Haroun", "permission", DJ.only("I am not allowed to trade with you unless Gabel gave you the permission to trade with us.")),
		talk("Nah'bob", "djanni'hah", "<Sighs> Another {customer}!"),
		talk("Nah'bob", "permission", DJ.only("I am not allowed to trade with you unless Gabel gave you the permission to trade with us.")),
		talk("Gabel", "djanni'hah", "Welcome, human"),
		talk("Gabel", "permission", false),
		talk("Gabel", "bye", nil),
		act("an Efreet ally who finished", state({ [S.Faction.EfreetDoor] = 1, [S.Faction.Greeting] = 0, [S.EfreetFaction.Start] = 1, [S.EfreetFaction.Mission01] = 3, [S.EfreetFaction.Mission02] = 3, [S.EfreetFaction.Mission03] = 3 })),
		talk("Yaman", "hi", "Well, if it isn't a human."),
		talk("Yaman", "permission", false),
		talk("Yaman", "bye", nil),
		act("a Marid ally who finished", state({ [S.Faction.MaridDoor] = 1, [S.Faction.Greeting] = 0, [S.MaridFaction.Start] = 1, [S.MaridFaction.Mission01] = 2, [S.MaridFaction.Mission02] = 2, [S.MaridFaction.Mission03] = 3 })),
		talk("Haroun", "hi", "Be greeted, human"),
		talk("Haroun", "permission", false),
		talk("Haroun", "bye", nil),
		talk("Nah'bob", "hi", "<Sighs> Another {customer}!"),
		talk("Nah'bob", "permission", false),
		talk("Nah'bob", "bye", nil),
		talk("Gabel", "hi", "Welcome, human"),
		talk("Gabel", "permission", DJ.only("You are welcome to trade with Haroun and Nah'bob whenever you want to, Bot Tester 1!")),
		talk("Gabel", "bye", nil),
		-- L2: an answer to a djinn's question comes before its other words in the same message
		act("the word known, no side yet", state({ [S.Faction.Greeting] = 1 })),
		talk("Umar", "djanni'hah", nil),
		talk("Umar", "passage", "If you want to enter our fortress you have to become one of us and fight the Efreet."),
		talk("Umar", "yes, let me pass", "Are you sure? You pledge loyalty to king Gabel"),
		talk("Umar", "no", DJ.exactly("This isn't your war anyway, human.")),
		talk("Ubaid", "djanni'hah", nil),
		talk("Ubaid", "passage", "Only the mighty Efreet, the true djinn of Tibia, may enter Mal'ouquah!"),
		talk("Ubaid", "no, I want passage", "Of cour... Huh!? No!?"),
		talk("Ubaid", "no", DJ.exactly("Of course. Then don't waste my time and shove off.")),
		act("neither side joined", function(t, bot)
			t.check(bot:getStorageValue(S.Faction.MaridDoor) == -1 and bot:getStorageValue(S.Faction.EfreetDoor) == -1, "Umar and Ubaid: the answers taken as answers, no side joined")
		end),
		act("a Marid ally with the spyreport", function(t, bot)
			state({ [S.Faction.MaridDoor] = 1, [S.Faction.Greeting] = 0, [S.MaridFaction.Start] = 1, [S.MaridFaction.Mission01] = 2, [S.MaridFaction.Mission02] = 1, [S.MaridFaction.RataMari] = 2 })(t, bot)
			bot:addItem(3232, 1)
		end),
		talk("Fa'hradin", "hi", nil),
		talk("Fa'hradin", "Rata'mari's report", DJ.exactly("Did you already retrieve the spyreport?")),
		talk("Fa'hradin", "yes, here's the report", "You really have made it? You have the report?"),
		act("Fa'hradin: the report", function(t, bot)
			t.check(bot:getStorageValue(S.MaridFaction.Mission02) == 2 and bot:getItemCount(3232) == saved.items[3232], "Fa'hradin: the spyreport taken (Mission02 " .. bot:getStorageValue(S.MaridFaction.Mission02) .. ")")
		end),
		-- (the second review: his question is over once answered, and a goodbye with his quest words still ends the talk)
		talk("Fa'hradin", "yes", false),
		talk("Fa'hradin", "bye, I have work to do", DJ.exactly("Farewell, human. I will always remember you. Unless I forget you, of course.")),
		-- L8: Rata'mari and the password
		act("no password", state({})),
		talk("Rata'mari", "hi piedpiper", false),
		act("the password", state({ [S.MaridFaction.Mission02] = 1 })),
		talk("Rata'mari", "piedpiper", "Meep? I mean - hello!"),
		talk("Rata'mari", "bye", nil),
	}

	QW.run(t, {
		bring = true,
		npcs = {
			Umar = Position(33102, 32531, 6),
			["Fa'hradin"] = Position(33106, 32541, 5),
			Ubaid = Position(33046, 32622, 6),
			Alesar = Position(33048, 32621, 5),
			Yaman = Position(33045, 32620, 2),
			["Bo'ques"] = Position(33101, 32520, 5),
			Gabel = Position(33102, 32520, 1),
			Haroun = Position(33108, 32525, 4),
			["Nah'bob"] = Position(33104, 32520, 2),
			["Rata'mari"] = Position(33036, 32625, 7),
		},
		setup = function(t, bot)
			saved = DJ.save(bot)
			saved.fool = { bot:getStorageValue(FOOL.Questline), bot:getStorageValue(FOOL.CookieDelivery.Djinn) }
			saved.cookies = bot:getItemCount(COOKIE)
			saved.allowCookies = bot:hasAchievement("Allow Cookies?")
			DJ.reset(bot)
			local spot = DJ.quietSpot(Position(32369, 32241, 7))
			t.check(spot ~= nil, "a quiet square in the Thais temple area (no other NPC within earshot)")
			if spot then
				bot:teleportTo(spot)
			end
		end,
		finish = function(t, bot)
			local fixed = DJ.restore(bot, saved, AFT.forgetTracker)
			bot:setStorageValue(FOOL.Questline, saved.fool[1])
			bot:setStorageValue(FOOL.CookieDelivery.Djinn, saved.fool[2])
			local cookies = bot:getItemCount(COOKIE)
			if cookies > saved.cookies then
				bot:removeItem(COOKIE, cookies - saved.cookies)
				fixed = fixed .. string.format(", -%d cookie", cookies - saved.cookies)
			elseif cookies < saved.cookies then
				bot:addItem(COOKIE, saved.cookies - cookies)
				fixed = fixed .. string.format(", +%d cookie", saved.cookies - cookies)
			end
			if not saved.allowCookies and bot:hasAchievement("Allow Cookies?") then
				bot:removeAchievement("Allow Cookies?")
				fixed = fixed .. ", achievement Allow Cookies?"
			end
			AFT.forgetTracker(bot, "What a Foolish Quest")
			t.log("put back: " .. (fixed == "" and "nothing else" or fixed))
		end,
		steps = steps,
	})
end
