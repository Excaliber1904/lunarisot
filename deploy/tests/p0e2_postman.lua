-- run.ps1 -Bots 1 -Seconds 150 p0e2_postman
-- P0-E2 (2026-10-05), Part B finding (28): The Postman Missions, Mission 07 (Measurements), as TibiaWiki's spoiler
-- tells it: the six post officers' measurements in any order (lib/quests/the_postman_missions.lua). Bot Tester 1 starts
-- with Lokur and Kroox (OTServBR wanted the five others first), asks Lokur twice (he only refers to Kroox; he counted a
-- step each time), asks Ninos (Issavi's postman, not one of the six; he counted as Benjamin), Benjamin twice, Chrystal,
-- Dove (grapes), Liane (12 arrows), Olrik ("yes" before his offer takes no gold; then the dice, fixed at 6): Mission07
-- counts 1 + measurements and is 8 with all six, and Kevin is satisfied; a character the old counting left at 7 with all
-- six taken is let through too. Puts back: every Postman storage, the grapes, arrows and gold, its place.
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local S = Storage.Quest.U7_24.ThePostmanMissions
local PM = ThePostmanMissions
local KEYS = {}
for _, v in pairs(S) do
	if type(v) == "number" then
		KEYS[#KEYS + 1] = v
	end
end
local saved
local realRandom = math.random

local function act(label, fn)
	return { act = fn, label = label }
end

local function count(t, bot, want, label)
	t.check(bot:getStorageValue(S.Mission07) == want and PM.measured(bot) == (want == PM.ALL and 6 or want - 1), string.format("%s: Mission07 %d (want %d), %d measurement(s)", label, bot:getStorageValue(S.Mission07), want, PM.measured(bot)))
end

local steps = {
	act("Kevin's mission 7 running, no measurement yet", function(t, bot)
		for _, key in ipairs(PM.MEASUREMENTS) do
			bot:setStorageValue(key, -1)
		end
		bot:setStorageValue(S.Mission07, 1)
	end),
	{ npc = "Lokur", say = "hi" },
	{ npc = "Lokur", say = "measurements", expect = "Come on, I have no clue what they are." },
	{ npc = "Lokur", say = "measurements", expect = "Come on, I have no clue what they are." },
	act("Lokur only refers", function(t, bot)
		count(t, bot, 1, "Lokur asked twice, first of all")
	end),
	{ npc = "Kroox", say = "hi" },
	{ npc = "Kroox", say = "Lokurs measurements", expect = "Hm, well I guess its ok to tell you" },
	act("Kroox", function(t, bot)
		count(t, bot, 2, "Kroox (Lokur's) first, capital L")
	end),
	{ npc = "Ninos", say = "hi" },
	{ npc = "Ninos", say = "measurements", expect = false },
	act("Ninos", function(t, bot)
		count(t, bot, 2, "Ninos is not one of the six")
		t.check(bot:getStorageValue(S.MeasurementsBenjamin) ~= 1, "Ninos does not count as Benjamin")
	end),
	{ npc = "Benjamin", say = "hi" },
	{ npc = "Benjamin", say = "measurements", expect = "Oh they don't change that much" },
	{ npc = "Benjamin", say = "measurements", expect = "..." },
	{ npc = "Chrystal", say = "hi" },
	{ npc = "Chrystal", say = "measurements", expect = "If its necessary" },
	act("Benjamin, Chrystal", function(t, bot)
		count(t, bot, 4, "Benjamin (asked twice) and Chrystal")
		bot:addItem(3592, 1) -- grapes for Dove
		bot:addItem(3447, 12) -- arrows for Liane
	end),
	{ npc = "Dove", say = "hi" },
	{ npc = "Dove", say = "measurements", expect = "Oh no! I knew that day would come!" },
	{ npc = "Dove", say = "yes", expect = "Oh thank you! Thank you so much!" },
	{ npc = "Liane", say = "hi" },
	{ npc = "Liane", say = "measurements", expect = "I have more urgent problem to attend then that." },
	{ npc = "Liane", say = "yes", expect = "Great! Now I'll teach them a lesson" },
	act("Dove, Liane", function(t, bot)
		count(t, bot, 6, "Dove and Liane")
		saved.money = bot:getMoney() + bot:getBankBalance()
	end),
	{ npc = "Olrik", say = "hi" },
	{ npc = "Olrik", say = "yes", expect = false },
	act("no gold for a plain yes", function(t, bot)
		t.check(bot:getMoney() + bot:getBankBalance() == saved.money, "a 'yes' before his offer takes no gold")
		-- Olrik's dice (math.random(6)) shows a 6; any other call passes through unchanged
		math.random = function(...)
			if select("#", ...) == 1 and select(1, ...) == 6 then
				return 6
			end
			return realRandom(...)
		end
	end),
	{ npc = "Olrik", say = "measurements", expect = "My measurements? Listen, lets make that a bit more exciting" },
	{ npc = "Olrik", say = "yes", expect = "Ok, here we go ... 6! You have won!" },
	act("Olrik, all six", function(t, bot)
		math.random = realRandom
		count(t, bot, PM.ALL, "Olrik: all six")
		t.check(bot:getMoney() + bot:getBankBalance() == saved.money - 5, "one roll cost 5 gold")
		-- Kevin's earlier missions done, so his answer is about this one (P0-C2: mission 6 and the rank too, as a
		-- character at mission 7 has them: Kevin answers in the quest's order now)
		for key, value in pairs({ Mission01 = 6, Mission02 = 3, Mission03 = 3, Mission04 = 2, Mission05 = 4, Mission06 = 13, Rank = 3 }) do
			bot:setStorageValue(S[key], value)
		end
	end),
	{ npc = "Kevin", say = "hi" },
	{ npc = "Kevin", say = "mission", expect = "Once more you have impressed me! Are you willing to do another job?" },
	{ npc = "Kevin", say = "bye" },
	act("the old counting's 7 with all six", function(t, bot)
		bot:setStorageValue(S.Mission07, 7)
	end),
	{ npc = "Kevin", say = "hi" },
	{ npc = "Kevin", say = "mission", expect = "Once more you have impressed me! Are you willing to do another job?" },
}

return function(t)
	QW.run(t, {
		npcs = {
			Lokur = Position(32647, 31904, 8), Kroox = Position(32651, 31887, 9), Ninos = Position(33904, 31498, 7),
			Benjamin = Position(32349, 32219, 7), Chrystal = Position(33175, 31811, 7), Dove = Position(32918, 32075, 7),
			Liane = Position(32333, 31786, 7), Olrik = Position(32673, 31698, 7), Kevin = Position(32568, 32018, 6),
		},
		steps = steps,
		setup = function(t, bot)
			saved = { storages = {}, items = {} }
			for _, key in ipairs(KEYS) do
				saved.storages[key] = bot:getStorageValue(key)
			end
			for _, id in ipairs({ 3592, 3447 }) do
				saved.items[id] = bot:getItemCount(id)
			end
			saved.gold = { money = bot:getMoney(), bank = bot:getBankBalance() }
			if saved.gold.money + saved.gold.bank < 20 then
				bot:setBankBalance(saved.gold.bank + 20)
			end
		end,
		finish = function(t, bot)
			math.random = realRandom
			for key, value in pairs(saved.storages) do
				bot:setStorageValue(key, value)
			end
			for id, n in pairs(saved.items) do
				local now = bot:getItemCount(id)
				if now > n then
					bot:removeItem(id, now - n)
				end
			end
			-- the gold Olrik won back: from the bank, or as coins when the bank had none to give
			local lost = (saved.gold.money + saved.gold.bank) - (bot:getMoney() + bot:getBankBalance())
			if bot:getBankBalance() ~= saved.gold.bank or lost ~= 0 then
				bot:setBankBalance(saved.gold.bank)
				local missing = saved.gold.money - bot:getMoney()
				if missing > 0 then
					bot:addMoney(missing)
				end
			end
			t.check(bot:getMoney() == saved.gold.money and bot:getBankBalance() == saved.gold.bank, string.format("the bot's gold is back (%d + bank %d)", bot:getMoney(), bot:getBankBalance()))
		end,
	})
end
