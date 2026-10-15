-- The Djinn War - Efreet Faction end to end (P0-C1, quest lane 1, 2026-10-07; truth sheet
-- deploy/quests/truth/the-djinn-war-efreet-faction.md). Bot Tester 1 walks the whole quest through its own NPCs, scripts
-- and map items; every NPC comes to the bot (qw_lib bring mode: the fortress is full of djinns):
--   the word of greeting: Ubaid sends away a human without it, laughs at the word from one who never learned it;
--   Baa'leal burns one who greets him without it (soulfire); Melchior's word (the Factions log);
--   Ubaid's passage and pledge (the Efreet door, the Factions log);
--   Mission 1: Baa'leal sends the human to Thais (not Carlin), Partos, Shauna's old clue answered as a plain topic (it
--   no longer finishes the mission), Baa'leal's 600 gold;
--   Mission 2: Alesar, his Ashta'daramai answers, the fountain on the real map (the tear at the bot's feet), the tear
--   handed over;
--   Mission 3: Malor, the Orc King (his first greeting calls 3 slimes, 2 orc warlords and 3 orc leaders: recorded, not
--   spawned), Fa'hradin's lamp, the exchange on Gabel's counter on the real map, Malor's report (the trade permission,
--   the achievement Efreet Ally), his line after the missions;
--   the trade: Alesar and Yaman refuse a stranger (CipSoft's lines) and open their wares to the ally;
--   "hi" after joining shows the NPC's own greeting only; the quest doors (aid = storage) at their squares.
-- Puts back: the quest's storages, items, gold, the achievement, the quest tracker, the soulfire, every NPC's place.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 180 dj_efreet_full
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local DJ = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/dj_lib.lua")
local S = Storage.Quest.U7_4.DjinnWar
local E = S.EfreetFaction
local Q = "The Djinn War - Efreet Faction"

local FOUNTAIN = Position(33109, 32530, 3) -- Ashta'daramai, the northern fountain (startup table: aid 12105)
local GABEL_LAMP = Position(33094, 32524, 1) -- Gabel's counter (map: uid 2285, aid 2001, the gemmed lamp 3263)
local DOORS = {
	{ S.Faction.EfreetDoor, Position(33047, 32626, 6), "Mal'ouquah's door" },
	{ E.DoorToLamp, Position(33097, 32531, 1), "Gabel's chamber" },
	{ E.DoorToMaridTerritory, Position(33100, 32518, 7), "Ashta'daramai's back door" },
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

-- the item on the square (any of these ids)
local function itemAt(pos, id)
	local tile = Tile(pos)
	return tile and tile:getItemById(id)
end

return function(t)
	local fountainScript = t.capture("data-otservbr-global/scripts/quests/the_djinn_war_quest/action_water_fountain.lua")[1]
	local lampScript = t.capture("data-otservbr-global/scripts/actions/other/others/quest_system2.lua")[1]

	QW.run(t, {
		bring = true,
		npcs = {
			Melchior = Position(33192, 32820, 7),
			Ubaid = Position(33046, 32622, 6),
			["Baa'leal"] = Position(33048, 32620, 4),
			Partos = Position(32323, 32280, 8),
			Shauna = Position(32384, 31778, 7),
			Alesar = Position(33048, 32621, 5),
			Malor = Position(33044, 32621, 1),
			["The Orc King"] = Position(32983, 31728, 9),
			Yaman = Position(33045, 32620, 2),
		},
		setup = function(t, bot)
			saved = DJ.save(bot)
			saved.spot = bot:getPosition()
			DJ.reset(bot)
			bot:setStorageValue(Storage.OrcKingGreeting, -1)
			local spot = DJ.quietSpot(Position(32369, 32241, 7))
			t.check(spot ~= nil, "a quiet square in the Thais temple area (no other NPC within earshot)")
			if spot then
				bot:teleportTo(spot)
			end
			saved.createMonster = rawget(Game, "createMonster") -- the Orc King's guards are recorded, not spawned (below)
			t.check(DJ.mission(bot, "Factions", 1) == nil and DJ.mission(bot, Q, 1) == nil, "before: neither Factions nor the Efreet quest in the Quest Log")
		end,
		finish = function(t, bot)
			if saved.createMonster then
				rawset(Game, "createMonster", saved.createMonster)
			end
			bot:removeCondition(CONDITION_FIRE)
			local fixed = DJ.restore(bot, saved, AFT.forgetTracker)
			t.log("put back: " .. (fixed == "" and "nothing else" or fixed))
		end,
		steps = {
			-- the word of greeting
			talk("Ubaid", "hi", "Shove off, little one! Humans are not welcome here, |PLAYERNAME|!"),
			talk("Ubaid", "djanni'hah", "Hahahaha! ... |PLAYERNAME|, that almost sounded like the word of greeting. Humans - cute they are!"),
			talk("Baa'leal", "hi", "Shove off, little one! Humans are not welcome here, |PLAYERNAME|!"),
			act("Baa'leal's soulfire", function(t, bot)
				local fire = bot:getCondition(CONDITION_FIRE)
				t.check(fire ~= nil, "Baa'leal: a human without the word of greeting burns (soulfire)")
				bot:removeCondition(CONDITION_FIRE)
			end),
			talk("Melchior", "hi", "Greetings, Bot Tester 1. I do not see your face, but I can read a thousand things in your voice!"),
			talk("Melchior", "word of greeting", "The djinns have an ancient code of honour."),
			act("Melchior's word", function(t, bot)
				t.check(bot:getStorageValue(S.Faction.Greeting) == 1 and bot:getStorageValue(S.Factions) == 1, "Melchior: the word of greeting learned (Greeting 1, Factions 1)")
				logIs(t, bot, "Factions", 1, "Melchior told you the word \"Djanni'hah\" which can be used to talk to Djinns. Be aware that once you become an ally of one Djinn race, you cannot switch sides anymore.", "the word")
			end),
			-- Ubaid's passage
			talk("Ubaid", "hi", "Shove off, little one! Humans are not welcome here, |PLAYERNAME|!"),
			talk("Ubaid", "djanni'hah", DJ.exactly("What? You know the word, |PLAYERNAME|? All right then - I won't kill you. At least, not now. What brings you {here}?")),
			talk("Ubaid", "passage", "Only the mighty Efreet, the true djinn of Tibia, may enter Mal'ouquah! ..."),
			talk("Ubaid", "no", "Of cour... Huh!? No!? I can't believe it! ..."),
			talk("Ubaid", "yes", "So you pledge loyalty to king Malor and you are willing to never ever set foot on Marid's territory, unless you want to kill them? Yes?"),
			talk("Ubaid", "yes", "Well then - welcome to Mal'ouquah. ..."),
			act("the pledge", function(t, bot)
				t.check(bot:getStorageValue(S.Faction.EfreetDoor) == 1 and bot:getStorageValue(S.Faction.Greeting) == 0, "Ubaid: the pledge (EfreetDoor 1)")
				local name, text = DJ.mission(bot, "Factions", 3)
				t.check(name and name:find("The Marid and the Efreet - Efreet Faction", 1, true) == 1 and text and text:find("pledged eternal loyalty to King Malor", 1, true) ~= nil, "Quest Log Factions #3: " .. tostring(name))
			end),
			talk("Ubaid", "bye", "Hail King Malor! See you on the battlefield, human worm."),
			-- "hi" works once joined, and shows the NPC's own greeting only
			talk("Ubaid", "hi", DJ.exactly("Still alive, |PLAYERNAME|? What brings you {here}?")),
			-- Mission 1
			talk("Baa'leal", "hi", DJ.exactly("You know the code human! Very well then... What do you want, |PLAYERNAME|?")),
			talk("Baa'leal", "mission", "Each mission and operation is a crucial step towards our victory! ..."),
			talk("Baa'leal", "yes", function(answers)
				local all = table.concat(answers, " ")
				return all:find("fled to the human settlement called Thais", 1, true) ~= nil and all:find("Travel to the northern city Thais!", 1, true) ~= nil and all:find("Carlin", 1, true) == nil, all:sub(1, 200)
			end),
			act("Mission 1 started", function(t, bot)
				t.check(bot:getStorageValue(E.Start) == 1 and bot:getStorageValue(E.Mission01) == 1, "Baa'leal: the mission (Start 1, Mission01 1)")
				logIs(t, bot, Q, 1, "Travel to Thais and keep your eyes open for something that might give you a clue on the supply thief.", "1")
			end),
			talk("Partos", "hi", "Welcome to my little kingdom, Bot Tester 1."),
			talk("Partos", "supplies", "What!? I bet, Baa'leal sent you! ..."),
			act("Partos found", function(t, bot)
				t.check(bot:getStorageValue(E.Mission01) == 2, "Partos: the thief found (Mission01 2)")
				logIs(t, bot, Q, 1, "You have found the potential supply thief - Partos in Thais seemed very suspicious. Baa'leal might be interested in this matter.", "2")
			end),
			-- Shauna's old clue: plain topics now (they finished the mission before, so Baa'leal's reward was lost)
			talk("Shauna", "hi", "Howdy, Bot Tester 1!"),
			talk("Shauna", "job", "What do you think? I am the sheriff of Carlin."),
			talk("Shauna", "water pipe", "Oh, there's a waterpipe in one of my cells? ..."),
			talk("Shauna", "prisoner", "My last prisoner? Hmm. ..."),
			act("Shauna changed nothing", function(t, bot)
				t.check(bot:getStorageValue(E.Mission01) == 2, "Shauna: the mission still waits for Baa'leal (Mission01 2, got " .. bot:getStorageValue(E.Mission01) .. ")")
				saved.moneyBefore = bot:getMoney()
			end),
			talk("Baa'leal", "hi", DJ.exactly("You are still alive, |PLAYERNAME|? Well, what do you want?")),
			talk("Baa'leal", "mission", "Did you find the thief of our supplies?"),
			talk("Baa'leal", "yes", "Finally! What is his name then?"),
			talk("Baa'leal", "partos", "You found the thief! Excellent work, soldier! You are doing well - for a human, that is. Here - take this as a reward. ..."),
			act("Mission 1 done", function(t, bot)
				t.check(bot:getStorageValue(E.Mission01) == 3, "Baa'leal: Mission 1 done (Mission01 3)")
				t.check(bot:getMoney() - saved.moneyBefore == 600, "Baa'leal: 600 gold (got " .. (bot:getMoney() - saved.moneyBefore) .. ")")
				logIs(t, bot, Q, 1, "You have reported the case to Baa'leal. He seemed very satisfied and told you that Alesar might have another mission for you.", "3")
			end),
			talk("Baa'leal", "mission", "Did you already talk to Alesar? He has another mission for you!"),
			talk("Baa'leal", "bye", "Stand down, soldier!"),
			-- Mission 2
			talk("Alesar", "hi", DJ.exactly("What do you want from me, |PLAYERNAME|?")),
			talk("Alesar", "trade", "I won't sell you anything, human. Malor doesn't want me to trade with strangers."),
			talk("Alesar", "permission", "I won't sell you anything, human. Malor doesn't want me to trade with strangers."),
			talk("Alesar", "ashta'daramai", "I used to live in Ashta'daramai. That was before I realised the extent of my blindness."),
			talk("Alesar", "mission", "So Baa'leal thinks you are up to do a mission for us? ..."),
			talk("Alesar", "yes", "All right then, human. Have you ever heard of the {'Tears of Daraman'}? ..."),
			act("Mission 2 started", function(t, bot)
				t.check(bot:getStorageValue(E.Mission02) == 1 and bot:getStorageValue(E.DoorToMaridTerritory) == 1, "Alesar: the mission and Ashta'daramai's back door (Mission02 1, DoorToMaridTerritory 1)")
				logIs(t, bot, Q, 2, "Sneak into Ashta'daramai and steal a \"Tear of Daraman\". For more information about these gems visit the Efreet library.", "1")
			end),
			talk("Alesar", "ashta'daramai", "Ashta'daramai is Gabel's fortress which lies to the north. ..."),
			act("the fountain", function(t, bot)
				local fountain = itemAt(FOUNTAIN, 1928)
				if not t.check(fountain ~= nil and fountain:getActionId() == 12105, "the northern fountain at 33109,32530,3 has action id 12105") then
					return
				end
				local before = itemAt(bot:getPosition(), 3233)
				local got = DJ.messagesOf(bot, function()
					fountainScript.onUse(bot, fountain, FOUNTAIN, nil, FOUNTAIN, false)
				end)
				local tear = itemAt(bot:getPosition(), 3233)
				t.check(before == nil and tear ~= nil and itemAt(FOUNTAIN, 3233) == nil, "the tear of daraman lies at the bot's feet, not on the fountain")
				local found = false
				for _, m in ipairs(got) do
					found = found or m == "You have found a tear of daraman."
				end
				t.check(bot:getStorageValue(E.Mission02) == 2 and found, "the fountain: Mission02 2 and \"" .. table.concat(got, " | ") .. "\"")
				logIs(t, bot, Q, 2, "You have successfully managed to steal a Tear of Daraman from Ashta'daramai. Bring it to Alesar.", "2")
				if tear then
					tear:remove()
					bot:addItem(3233, 1) -- picked up
				end
				got = DJ.messagesOf(bot, function()
					fountainScript.onUse(bot, fountain, FOUNTAIN, nil, FOUNTAIN, false)
				end)
				t.check(#got == 0 and itemAt(bot:getPosition(), 3233) == nil, "the fountain gives one tear only")
			end),
			talk("Alesar", "mission", "Did you find the tear of Daraman?"),
			talk("Alesar", "yes", "So you have made it? You have really managed to steal a Tear of Daraman? ..."),
			act("Mission 2 done", function(t, bot)
				t.check(bot:getStorageValue(E.Mission02) == 3 and bot:getItemCount(3233) == saved.items[3233], "Alesar: the tear taken, Mission 2 done (Mission02 3)")
				logIs(t, bot, Q, 2, "You have delivered Daraman's Tear. Alesar seemed very satisfied and told you that Malor himself might have another mission for you.", "3")
			end),
			-- Mission 3
			talk("Malor", "hi", DJ.exactly("Greetings, human |PLAYERNAME|. My {patience} with your kind is limited, so speak quickly and choose your words well.")),
			talk("Malor", "mission", "I guess this is the first time I entrust a human with a mission. And such an important mission, too. But well, we live in hard times, and I am a bit short of adequate staff. ..."),
			talk("Malor", "yes", "Well, listen. We are trying to acquire the ultimate weapon to defeat Gabel: Fa'hradin's lamp! ..."),
			act("Mission 3 started", function(t, bot)
				t.check(bot:getStorageValue(E.Mission03) == 1, "Malor: the mission (Mission03 1)")
				logIs(t, bot, Q, 3, "Malor asked you to find Fa'hradin's sleeping lamp in the orc fortress at Ulderek's Rock. Then, sneak into Ashta'daramai and exchange Gabel's sleeping lamp with Fa'hradin's lamp.", "1")
				summoned = {}
				rawset(Game, "createMonster", function(name, ...)
					summoned[#summoned + 1] = name
					return nil
				end)
			end),
			talk("The Orc King", "hi", "Arrrrgh! A dirty paleskin! To me my children! Kill them my guards!"),
			act("the Orc King's guards", function(t, bot)
				rawset(Game, "createMonster", saved.createMonster)
				table.sort(summoned)
				t.check(table.concat(summoned, ",") == "Orc Leader,Orc Leader,Orc Leader,Orc Warlord,Orc Warlord,Slime,Slime,Slime", "the Orc King calls 3 orc leaders, 2 orc warlords and 3 slimes (recorded: " .. table.concat(summoned, ",") .. ")")
			end),
			talk("The Orc King", "hi", "Harrrrk! You think you are strong now? You shall never escape my wrath! I am {immortal}!"),
			talk("The Orc King", "lamp", "I can sense your evil intentions to imprison a djinn! You are longing for the lamp, which I still possess. ..."),
			talk("The Orc King", "malor", "I was waiting for this day! Take the lamp and let Malor feel my wrath!"),
			act("Fa'hradin's lamp", function(t, bot)
				t.check(bot:getItemCount(3231) == saved.items[3231] + 1 and bot:getStorageValue(S.RecievedLamp) == 1 and bot:getStorageValue(E.DoorToLamp) == 1, "the Orc King: Fa'hradin's lamp and the way to Gabel's chamber (DoorToLamp 1)")
			end),
			talk("The Orc King", "lamp", "For eons he was trapped in an enchanted lamp by some ancient race."),
			act("the lamps exchanged", function(t, bot)
				local lamp = itemAt(GABEL_LAMP, 3263)
				if not t.check(lamp ~= nil and lamp:getUniqueId() == 2285 and lamp:getActionId() == 2001, "Gabel's sleeping lamp on his counter (33094,32524,1: uid 2285, aid 2001)") then
					return
				end
				local got = DJ.messagesOf(bot, function()
					lampScript.onUse(bot, lamp, GABEL_LAMP, nil, GABEL_LAMP, false)
				end)
				t.check(bot:getItemCount(3231) == saved.items[3231] and bot:getItemCount(3243) == saved.items[3243] + 1, "the exchange: Fa'hradin's lamp left, Gabel's sleeping lamp taken (" .. table.concat(got, " | ") .. ")")
				t.check(bot:getStorageValue(E.Mission03) == 2, "the exchange: Mission03 2")
				logIs(t, bot, Q, 3, "You successfully exchanged the lamps. Malor will be happy to hear about this.", "2")
			end),
			talk("Malor", "hi", DJ.exactly("Greetings, human |PLAYERNAME|. My {patience} with your kind is limited, so speak quickly and choose your words well.")),
			talk("Malor", "mission", DJ.exactly("Have you found Fa'hradin's lamp and placed it in Gabel's personal chambers?")),
			talk("Malor", "yes", "Well, well, human. So you really made it - you have smuggled the modified lamp into Gabel's bedroom! ..."),
			act("the quest done", function(t, bot)
				t.check(bot:getStorageValue(E.Mission03) == 3 and bot:getStorageValue(E.DoorToMaridTerritory) == 1, "Malor: the quest done (Mission03 3)")
				t.check(bot:hasAchievement("Efreet Ally"), "the achievement Efreet Ally")
				logIs(t, bot, Q, 3, "The Efreet are very satisfied with your help. King Malor allowed you to trade with Yaman and Alesar.", "3")
			end),
			talk("Malor", "hi", "Greetings, human |PLAYERNAME|."),
			talk("Malor", "mission", DJ.exactly("We're done with missions, but if you still want to work for us, I might have a task for you.")),
			-- the trade
			talk("Alesar", "hi", "What do you want from me, |PLAYERNAME|?"),
			talk("Alesar", "trade", "At your service, just browse through my wares."),
			talk("Yaman", "hi", DJ.exactly("Well, if it isn't a human. Greetings, |PLAYERNAME|! Are you here for shopping?")),
			talk("Yaman", "trade", "At your service. Just browse through my wares."),
			talk("Yaman", "bye", "Goodbye human Bot Tester 1."),
			act("the quest doors", function(t, bot)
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
