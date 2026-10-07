-- The Djinn War - Marid Faction end to end (P0-C1, quest lane 1, 2026-10-07; truth sheet
-- deploy/quests/truth/the-djinn-war-marid-faction.md). Bot Tester 1 walks the whole quest through its own NPCs, scripts
-- and map items; every NPC comes to the bot (qw_lib bring mode: the fortresses are full of djinns):
--   Umar sends away a human without the word of greeting; Melchior's word; Umar's gate (CipSoft's "gate"), the pledge
--   (the Marid door, the Factions log), "hi" then shows his own greeting only; Ubaid sees a Marid ("A Marid? Shove off");
--   Mission 1: Bo'ques, Maryza's cookbook (150 gold, once), Bo'ques' 3 small sapphires and his line after;
--   Mission 2: Fa'hradin ("work"), Rata'mari (silent to "hi", the password, "report", the cheese: the side mission leaves
--   the Quest Log when done), the spyreport handed over;
--   Mission 3: Gabel, the Orc King (his guards recorded, not spawned), the exchange on Malor's counter on the real map,
--   Gabel's report (no farewell the player did not ask for; the trade permission, the achievement Marid Ally), his
--   "permission";
--   the trade: Haroun and Nah'bob refuse a stranger (CipSoft's lines) and open their wares to the ally; the quest doors.
-- Puts back: the quest's storages, items, gold, the achievement, the quest tracker, every NPC's place.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 200 dj_marid_full
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local DJ = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/dj_lib.lua")
local S = Storage.Quest.U7_4.DjinnWar
local M = S.MaridFaction
local Q = "The Djinn War - Marid Faction"

local MALOR_LAMP = Position(33048, 32630, 1) -- Malor's counter (map: uid 3024, aid 2001, the gemmed lamp 3263)
local DOORS = {
	{ S.Faction.MaridDoor, Position(33106, 32532, 6), "Ashta'daramai's door" },
	{ M.DoorToLamp, Position(33038, 32632, 1), "Malor's chamber" },
	{ M.DoorToEfreetTerritory, Position(33034, 32620, 6), "Mal'ouquah's back door" },
}

local saved
local summoned = {}

local function act(label, fn)
	return { label = label, act = fn }
end

local function talk(npc, say, expect)
	return { npc = npc, say = say, expect = expect }
end

local function logIs(t, bot, quest, index, wantText, label)
	local name, text = DJ.mission(bot, quest, index)
	t.check(text == wantText, string.format("Quest Log %s #%d %s: %s", quest, index, label, tostring(name) .. ": " .. tostring(text)))
end

local function itemAt(pos, id)
	local tile = Tile(pos)
	return tile and tile:getItemById(id)
end

return function(t)
	local lampScript = t.capture("data-otservbr-global/scripts/actions/other/others/quest_system2.lua")[1]

	QW.run(t, {
		bring = true,
		npcs = {
			Melchior = Position(33192, 32820, 7),
			Umar = Position(33102, 32531, 6),
			Ubaid = Position(33046, 32622, 6),
			["Bo'ques"] = Position(33101, 32520, 5),
			Maryza = Position(32634, 31889, 9),
			["Fa'hradin"] = Position(33106, 32541, 5),
			["Rata'mari"] = Position(33036, 32625, 7),
			Gabel = Position(33102, 32520, 1),
			["The Orc King"] = Position(32983, 31728, 9),
			Haroun = Position(33108, 32525, 4),
			["Nah'bob"] = Position(33104, 32520, 2),
		},
		setup = function(t, bot)
			saved = DJ.save(bot)
			DJ.reset(bot)
			bot:setStorageValue(Storage.OrcKingGreeting, -1)
			saved.createMonster = rawget(Game, "createMonster") -- the Orc King's guards are recorded, not spawned (below)
			if bot:getMoney() < 150 then
				bot:addMoney(150 - bot:getMoney()) -- for Maryza's cookbook (the gold is put back at the end)
			end
			local spot = DJ.quietSpot(Position(32369, 32241, 7))
			t.check(spot ~= nil, "a quiet square in the Thais temple area (no other NPC within earshot)")
			if spot then
				bot:teleportTo(spot)
			end
			t.check(DJ.mission(bot, Q, 1) == nil, "before: the Marid quest is not in the Quest Log")
		end,
		finish = function(t, bot)
			if saved.createMonster then
				rawset(Game, "createMonster", saved.createMonster)
			end
			local fixed = DJ.restore(bot, saved, AFT.forgetTracker)
			t.log("put back: " .. (fixed == "" and "nothing else" or fixed))
		end,
		steps = {
			-- the word of greeting and the pledge
			talk("Umar", "hi", "Whoa! A human! This is no place for you, |PLAYERNAME|. Go and play somewhere else."),
			talk("Melchior", "hi", "Greetings, Bot Tester 1."),
			talk("Melchior", "word of greeting", "The djinns have an ancient code of honour."),
			talk("Umar", "djanni'hah", DJ.exactly("Whoa? You know the word! Amazing, |PLAYERNAME|! ... I should go and tell Fa'hradin. ... Well. Why are you here anyway, |PLAYERNAME|?")),
			talk("Umar", "gate", "If you want to enter our fortress you have to become one of us and fight the Efreet. ..."),
			talk("Umar", "yes", "Are you sure? You pledge loyalty to king Gabel, who is... you know. And you are willing to never ever set foot on Efreets' territory, unless you want to kill them? Yes?"),
			talk("Umar", "yes", "Oh. Ok. Welcome then. You may pass. ..."),
			act("the pledge", function(t, bot)
				t.check(bot:getStorageValue(S.Faction.MaridDoor) == 1 and bot:getStorageValue(S.Faction.Greeting) == 0, "Umar: the pledge (MaridDoor 1)")
				local name, text = DJ.mission(bot, "Factions", 2)
				t.check(name and name:find("The Marid and the Efreet - Marid Faction", 1, true) == 1 and text and text:find("pledged eternal loyalty to King Gabel", 1, true) ~= nil, "Quest Log Factions #2: " .. tostring(name))
			end),
			talk("Umar", "passage", DJ.exactly("You already have the permission to enter Ashta'daramai.")),
			talk("Umar", "bye", "<salutes>Aaaa -tention!"),
			talk("Umar", "hi", DJ.exactly("|PLAYERNAME|! How's it going these days? What brings you {here}?")),
			-- one side only: the Efreet see a Marid
			talk("Ubaid", "djanni'hah", "What? You know the word, |PLAYERNAME|?"),
			talk("Ubaid", "passage", "Only the mighty Efreet, the true djinn of Tibia, may enter Mal'ouquah! ..."),
			talk("Ubaid", "no", DJ.exactly("Who do you think you are? A Marid? Shove off you worm!")),
			-- Mission 1
			talk("Bo'ques", "hi", DJ.exactly("Hey! A human! What are you doing in my kitchen, |PLAYERNAME|?")),
			talk("Bo'ques", "mission", "My collection of recipes is almost complete. There are only but a few that are missing. ..."),
			talk("Bo'ques", "yes", function(answers)
				local all = table.concat(answers, " ")
				return all:find("cookbook of the dwarven kitchen I will reward you well.", 1, true) ~= nil, all
			end),
			act("Mission 1 started", function(t, bot)
				t.check(bot:getStorageValue(M.Start) == 1 and bot:getStorageValue(M.Mission01) == 1, "Bo'ques: the mission (Start 1, Mission01 1)")
				logIs(t, bot, Q, 1, "Bring a cookbook of the dwarven kitchen to Bo'ques.", "1")
				saved.moneyBefore = bot:getMoney()
			end),
			talk("Maryza", "hi maryza", "Welcome to the Jolly Axeman, |PLAYERNAME|. Have a good time and eat some food!"), -- she answers only to her name (CipSoft: "Hi Maryza")
			talk("Maryza", "cookbook", "The cookbook of the famous dwarven kitchen. You're lucky. I have a few copies on sale. Do you like one for 150 gold?"),
			talk("Maryza", "yes", "Here you are. Happy cooking!"),
			act("the cookbook", function(t, bot)
				t.check(bot:getItemCount(3234) == saved.items[3234] + 1 and saved.moneyBefore - bot:getMoney() == 150, "Maryza: the cookbook for 150 gold")
			end),
			talk("Maryza", "cookbook", function(answers)
				local all = table.concat(answers, " ")
				return all:find("150 gold", 1, true) == nil, "a second cookbook is not offered: " .. all
			end),
			talk("Bo'ques", "hi", "Hey! A human!"),
			talk("Bo'ques", "cookbook", "Do you have the cookbook of the dwarven kitchen with you? Can I have it?"),
			talk("Bo'ques", "yes", "The book! You have it! Let me see! <browses the book> ..."),
			act("Mission 1 done", function(t, bot)
				t.check(bot:getStorageValue(M.Mission01) == 2 and bot:getItemCount(3234) == saved.items[3234] and bot:getItemCount(3029) == saved.items[3029] + 3, "Bo'ques: the cookbook taken, 3 small sapphires, Mission01 2")
				logIs(t, bot, Q, 1, "You have delivered the cookbook. Bo'ques seemed very satisfied and told you that Fa'hradin might have another mission for you.", "2")
			end),
			talk("Bo'ques", "recipes", DJ.exactly("Thank you for helping me retrieve the recipes I was missing.")),
			-- Mission 2
			talk("Fa'hradin", "hi", "Aaaah... what have we here. A human - interesting."),
			talk("Fa'hradin", "work", "I have heard some good things about you from Bo'ques. But I don't know. ..."),
			act("Mission 2 started", function(t, bot)
				t.check(bot:getStorageValue(M.Mission02) == 1 and bot:getStorageValue(M.DoorToEfreetTerritory) == 1, "Fa'hradin: the mission and Mal'ouquah's back door (Mission02 1, DoorToEfreetTerritory 1)")
				logIs(t, bot, Q, 2, "Fa'hradin asked you to sneak into the Efreet fortress Mal'ouqhah and find their undercover spy. The codeword is PIEDPIPER.", "1")
			end),
			talk("Rata'mari", "hi", false),
			talk("Rata'mari", "piedpiper", "Meep? I mean - hello! Sorry, Bot Tester 1... Being a {rat} has kind of grown on me."),
			talk("Rata'mari", "report", "You have come for the report? Great! I have been working hard on it during the last months."),
			act("the cheese", function(t, bot)
				t.check(bot:getStorageValue(M.RataMari) == 1, "Rata'mari: the cheese wanted (RataMari 1)")
				logIs(t, bot, Q, 3, "You have promised Rata'mari cheese. Once you deliver some to him, he will hand over his spyreport.", "the cheese")
				bot:addItem(3607, 1)
			end),
			talk("Rata'mari", "report", DJ.exactly("Ok, have you brought me the cheese, I've asked for?")),
			talk("Rata'mari", "yes", DJ.exactly("Meep! Meep! Great! Here is the spyreport for you!")),
			act("the spyreport", function(t, bot)
				t.check(bot:getStorageValue(M.RataMari) == 2 and bot:getItemCount(3232) == saved.items[3232] + 1 and bot:getItemCount(3607) == saved.items[3607], "Rata'mari: the cheese taken, the spyreport given")
				t.check(DJ.mission(bot, Q, 3) == nil, "Quest Log: the side mission with the cheese left once done")
			end),
			talk("Rata'mari", "report", DJ.exactly("I already gave you the report. I'm not going to write another one!")),
			talk("Rata'mari", "bye", "Remember - this conversation never took place!"),
			talk("Fa'hradin", "hi", "Aaaah... what have we here."),
			talk("Fa'hradin", "mission", DJ.exactly("Did you already retrieve the spyreport?")),
			talk("Fa'hradin", "yes", "You really have made it? You have the report? How come you did not get slaughtered?"),
			act("Mission 2 done", function(t, bot)
				t.check(bot:getStorageValue(M.Mission02) == 2 and bot:getItemCount(3232) == saved.items[3232], "Fa'hradin: the spyreport taken, Mission02 2")
				logIs(t, bot, Q, 2, "You have delivered the spyreport. Fa'hradin seemed impressed and told you that Gabel himself might have another mission for you.", "2")
			end),
			-- Mission 3
			talk("Gabel", "hi", DJ.exactly("Welcome, human |PLAYERNAME|, to our humble abode.")),
			talk("Gabel", "mission", "Sooo. Fa'hradin has told me about your extraordinary exploit, and I must say I am impressed. ..."),
			talk("Gabel", "yes", "All right. Listen! Thanks to Rata'mari's report we now know what Malor is up to"),
			act("Mission 3 started", function(t, bot)
				t.check(bot:getStorageValue(M.Mission03) == 1, "Gabel: the mission (Mission03 1)")
				logIs(t, bot, Q, 4, "Gabel asked you to find Fa'hradin's sleeping lamp in the orc fortress at Ulderek's Rock. Then, sneak into Mal'ouqhah and exchange Malor's sleeping lamp with Fa'hradin's lamp.", "1")
				summoned = {}
				rawset(Game, "createMonster", function(name, ...)
					summoned[#summoned + 1] = name
					return nil
				end)
			end),
			talk("The Orc King", "hi", "Arrrrgh! A dirty paleskin! To me my children! Kill them my guards!"),
			act("the Orc King's guards", function(t, bot)
				rawset(Game, "createMonster", saved.createMonster)
				t.check(#summoned == 8, "the Orc King calls his 8 guards (recorded: " .. table.concat(summoned, ",") .. ")")
			end),
			talk("The Orc King", "hi", "Harrrrk!"),
			talk("The Orc King", "lamp", "I can sense your evil intentions to imprison a djinn!"),
			talk("The Orc King", "malor", "I was waiting for this day! Take the lamp and let Malor feel my wrath!"),
			act("Fa'hradin's lamp", function(t, bot)
				t.check(bot:getItemCount(3231) == saved.items[3231] + 1 and bot:getStorageValue(M.DoorToLamp) == 1, "the Orc King: Fa'hradin's lamp and the way to Malor's chamber (DoorToLamp 1)")
			end),
			act("the lamps exchanged", function(t, bot)
				local lamp = itemAt(MALOR_LAMP, 3263)
				if not t.check(lamp ~= nil and lamp:getUniqueId() == 3024 and lamp:getActionId() == 2001, "Malor's sleeping lamp on his counter (33048,32630,1: uid 3024, aid 2001)") then
					return
				end
				lampScript.onUse(bot, lamp, MALOR_LAMP, nil, MALOR_LAMP, false)
				t.check(bot:getItemCount(3231) == saved.items[3231] and bot:getItemCount(3243) == saved.items[3243] + 1 and bot:getStorageValue(M.Mission03) == 2, "the exchange: Fa'hradin's lamp left, Malor's sleeping lamp taken, Mission03 2")
				logIs(t, bot, Q, 4, "You successfully exchanged the lamps. Gabel will be happy to hear about this.", "2")
			end),
			talk("Gabel", "hi", "Welcome, human |PLAYERNAME|"),
			talk("Gabel", "mission", DJ.exactly("Have you found Fa'hradin's lamp and placed it in Malor's personal chambers?")),
			talk("Gabel", "yes", DJ.exactly("Daraman shall bless you and all humans! You have done us all a huge service! Soon, this awful war will be over! ... Know, that from now on you are considered one of us and are welcome to trade with Haroun and Nah'bob whenever you want to!")),
			act("the quest done", function(t, bot)
				t.check(bot:getStorageValue(M.Mission03) == 3 and bot:getStorageValue(M.DoorToEfreetTerritory) == 1, "Gabel: the quest done (Mission03 3)")
				t.check(bot:hasAchievement("Marid Ally"), "the achievement Marid Ally")
				logIs(t, bot, Q, 4, "The Marid deeply appreciate your help. King Gabel allowed you to trade with Haroun and Nah'bob.", "3")
			end),
			talk("Gabel", "permission", DJ.exactly("You are welcome to trade with Haroun and Nah'bob whenever you want to, Bot Tester 1!")),
			talk("Gabel", "bye", "Farewell, stranger. May Uman open your mind and your heart to Daraman's wisdom!"),
			-- the trade
			talk("Haroun", "hi", DJ.exactly("Be greeted, human |PLAYERNAME|. How can a humble djinn be of service?")),
			talk("Haroun", "trade", "At your service. Just browse through my wares."),
			talk("Nah'bob", "hi", DJ.exactly("<Sighs> Another {customer}! I've only just sat down! What is it, |PLAYERNAME|?")),
			talk("Nah'bob", "trade", "Yeah, yeah. Just browse through my wares."),
			talk("Nah'bob", "bye", "Bye now, Bot Tester 1. Visit old Bob again one day!"),
			act("a stranger at the traders", function(t, bot)
				saved.done = bot:getStorageValue(M.Mission03)
				bot:setStorageValue(M.Mission03, 2)
			end),
			talk("Haroun", "hi", "Be greeted, human |PLAYERNAME|."),
			talk("Haroun", "trade", DJ.exactly("I am not allowed to trade with you unless Gabel gave you the permission to trade with us.")),
			talk("Nah'bob", "hi", "<Sighs> Another {customer}!"),
			talk("Nah'bob", "trade", DJ.exactly("I am not allowed to trade with you unless Gabel gave you the permission to trade with us.")),
			act("the quest doors", function(t, bot)
				bot:setStorageValue(M.Mission03, saved.done)
				for _, d in ipairs(DOORS) do
					local tile = Tile(d[2])
					local door
					for _, item in ipairs(tile and tile:getItems() or {}) do
						if item:getActionId() == d[1] then
							door = item
						end
					end
					t.check(door ~= nil and bot:getStorageValue(d[1]) ~= -1, string.format("%s at %d,%d,%d is a quest door for storage %d, and the ally holds it", d[3], d[2].x, d[2].y, d[2].z, d[1]))
				end
			end),
		},
	})
end
