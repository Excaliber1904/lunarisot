-- NPC plan N2: NPCs that had a script but no spawn, and NPCs far from their place in the 15.11 client.
-- 1) every added or moved spawn stands at the client's place (and Elgar, gone with Travora's 2015 revamp, is gone);
-- 2) "Bot Tester 1" visits the new NPCs and asks them TibiaWiki transcript keywords, opens the new shops, uses
--    Sissek's bank. Everything is put back. Needs 1 bot.
local PLACES = {
	-- added
	{ "Coltrayne", 32056, 31881, 5 }, { "Nicholas", 33640, 31898, 5 }, { "Guide Kunibert", 33493, 31983, 7 },
	{ "Gnomincia", 32979, 31868, 9 }, { "Gnomfurry", 33529, 32902, 14 }, { "Harkath Bloodblade", 32342, 32184, 7 },
	{ "Bambi Bonecrusher", 32341, 31749, 7 }, { "Sylvester", 32897, 32145, 4 }, { "Jean Claude", 33006, 32053, 6 },
	{ "Prisoner", 32315, 32273, 9 }, { "Barney", 32142, 32926, 7 }, { "Eranth", 32121, 32953, 7 }, { "Paolo", 32159, 32965, 7 },
	{ "Eathar", 33536, 31948, 13 }, { "Jossel", 33566, 31948, 13 }, { "Normod", 33550, 31939, 14 }, { "Peremin", 33550, 31963, 14 },
	{ "Hexel", 33558, 31945, 14 }, { "Klesar", 33542, 31947, 14 }, { "Dregor", 33539, 31950, 14 }, { "Mr Brandon", 33548, 31864, 7 },
	{ "Guardian of the Deep Seas", 33547, 31632, 14 }, { "Dr Merlay", 33579, 31864, 12 }, { "Milos", 33259, 31826, 3 },
	{ "Boveas", 32431, 32089, 15 }, { "Dreadeye", 32803, 31572, 14 }, { "Scutty", 32577, 31915, 12 }, { "Cerebrir", 32726, 32738, 11 },
	{ "Sissek", 33794, 32755, 5 }, { "Sessek", 33741, 32769, 5 },
	{ "Gnome Trooper", 32153, 32522, 15 }, { "Gnome Trooper", 32264, 32708, 15 },
	{ "Huntsman", 32648, 31732, 7 }, { "Huntsman", 32608, 31863, 7 }, { "Huntsman", 32674, 31899, 7 },
	-- moved
	{ "Hyacinth", 32137, 32171, 4 }, { "Richard", 32060, 31881, 5 }, { "Captain Tiberius", 32062, 32369, 5 },
	{ "Sharon", 32051, 32368, 6 }, { "Myzzi", 33275, 31701, 7 }, { "Blossom Bonecrusher", 32399, 31763, 7 },
	-- the client has two Lesser Messengers of Heaven (their type is shown as "Messenger of Heaven"): Kazordoon's stays,
	-- Edron's replaces a Messenger of Heaven 6 tiles away
	{ "Messenger of Heaven", 32536, 32026, 7, 1 }, { "Messenger of Heaven", 33189, 31642, 7, 1 },
	{ "Towncryer", 32322, 32227, 7 }, { "Melchior", 33192, 32820, 7 },
	{ "Crowned Tree", 33382, 31334, 8 }, { "Wesley", 33624, 31897, 12 }, { "Ghost Of A Priest", 32717, 32575, 12 },
}

-- an NPC of this name within 4 tiles (they walk) on that floor
local function standsAt(name, x, y, z, range)
	range = range or 4
	for _, c in ipairs(Game.getSpectators(Position(x, y, z), false, false, range, range, range, range)) do
		if c:isNpc() and c:getName() == name then
			return true
		end
	end
	return false
end

local function beside(bot, name)
	local npc = Npc(name)
	if not npc then
		return false
	end
	local p = npc:getPosition()
	for _, d in ipairs({ { 0, 1 }, { 1, 0 }, { -1, 0 }, { 0, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 }, { 0, 2 }, { 2, 0 }, { -2, 0 }, { 0, -2 } }) do
		local pos = Position(p.x + d[1], p.y + d[2], p.z)
		local tile = Tile(pos)
		if tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:getTopCreature() then
			return bot:teleportTo(pos)
		end
	end
	return false
end

return function(t)
	for _, p in ipairs(PLACES) do
		t.check(standsAt(p[1], p[2], p[3], p[4], p[5]), string.format("%s stands at %d,%d,%d", p[1], p[2], p[3], p[4]))
	end
	t.check(Npc("Elgar") == nil, "Elgar (left the game in 2015) is not spawned")
	t.check(not standsAt("Sessek", 33794, 32755, 5), "no second Sessek in Moonfall's bank")

	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId = bot:getId()
	local home, bank = bot:getPosition(), bot:getBankBalance()

	local heard, speakers = {}, {}
	local realSay = NpcHandler.say
	NpcHandler.say = function(self, message, npc, player, ...)
		if player and Player(player) and Player(player):getId() == botId then
			local text = type(message) == "table" and table.concat(message, " ") or tostring(message)
			heard[#heard + 1] = text
			local speaker = npc and Npc(npc)
			speakers[#speakers + 1] = (speaker and speaker:getName() or "?") .. ": " .. text
		end
		return realSay(self, message, npc, player, ...)
	end
	local shopsOpened = {}
	local realOpen = Npc.openShopWindow
	Npc.openShopWindow = function(self, player, ...)
		if player and player:getId() == botId then
			shopsOpened[#shopsOpened + 1] = self:getName()
		end
		return realOpen(self, player, ...)
	end
	local function lastHeard()
		return heard[#heard] or "(nothing)"
	end

	local steps = {}
	local function say(text, first)
		steps[#steps + 1] = function(b)
			heard, speakers = {}, {}
			b:say(text, first and TALKTYPE_SAY or TALKTYPE_PRIVATE_PN)
		end
	end
	local function check(fn)
		steps[#steps + 1] = fn
	end
	-- who said what after the last message: { "King Tibianus: I greet thee..." } (count = how many lines start so)
	local function said(line)
		local n = 0
		for _, s in ipairs(speakers) do
			if s:sub(1, #line) == line then
				n = n + 1
			end
		end
		return n
	end
	local function royal(message, first, wants, label)
		say(message, first)
		check(function()
			local ok = true
			for line, count in pairs(wants) do
				ok = ok and said(line) == count
			end
			t.check(ok, label .. ": " .. (#speakers > 0 and table.concat(speakers, " | ") or "(nothing)"))
		end)
	end
	local function expect(text, answer, first)
		say(text, first)
		check(function()
			local got = lastHeard()
			t.check(got:sub(1, #answer) == answer, "'" .. text .. "': " .. got)
		end)
	end
	local function silent(text, first)
		say(text, first)
		check(function()
			t.check(#heard == 0, "'" .. text .. "' gets no answer: " .. lastHeard())
		end)
	end
	local function visit(name)
		check(function(b)
			t.check(beside(b, name), "the bot stands beside " .. name)
		end)
	end
	local function shop(name)
		visit(name)
		say("hi", true)
		say("trade")
		check(function()
			t.check(shopsOpened[#shopsOpened] == name, name .. "'s trade window opens")
			shopsOpened = {}
		end)
		say("bye")
	end

	-- Harkath: "hi" does not greet (he asks for his title: A2, CipSoft's transcript), "hail general" greets; offering a
	-- bribe burns
	visit("Harkath Bloodblade")
	expect("hi", "Address me with my title, commoner Bot Tester 1!", true)
	expect("hail general", "Salutations, commoner Bot Tester 1!", true)
	expect("general", "It's my duty to lead the armed forces")
	expect("red guards", "They are our special forces.")
	expect("god", "I whorship Banor, the first warrior!")
	expect("sell", "Are you suggesting that I'm bribable?")
	expect("yes", "Take this!")
	check(function(b)
		t.check(b:getCondition(CONDITION_FIRE) ~= nil, "the bribe offer burns")
		b:removeCondition(CONDITION_FIRE)
		b:addHealth(b:getMaxHealth())
	end)
	say("bye")
	-- the king and the queen (TibiaWiki): a plain "hi" is ignored by them and scolded by their guards (the guards'
	-- keyword never answered: onlyUnfocus alone keeps onlyFocus on; Canary turned "hi" into "hail king" for every client)
	local kingRude = "MIND YOUR MANNERS COMMONER! To address the king greet with his title!"
	visit("Harsky")
	royal("hi", true, { ["King Tibianus:"] = 0, ["Harsky: " .. kingRude] = 1, ["Stutch: " .. kingRude] = 1 }, "'hi' near the king")
	royal("this is nice", true, { ["King Tibianus:"] = 0, ["Harsky:"] = 0, ["Stutch:"] = 0 }, "words with 'hi' inside are not a greeting")
	royal("hail to the beloved king", true, { ["King Tibianus: I greet thee, my loyal subject."] = 1, ["Harsky: HAIL TO THE KING!"] = 1, ["Stutch: HAIL TO THE KING!"] = 1 }, "'hail to the beloved king'")
	royal("bye", false, { ["King Tibianus: Good bye, Bot Tester 1!"] = 1, ["Harsky: LONG LIVE THE KING! You may leave now!"] = 1 }, "'bye' to the king")
	royal("hello king", true, { ["King Tibianus: I greet thee, my loyal subject."] = 1, ["Harsky: MIND"] = 0 }, "'hello king'")
	say("bye")
	local queenRude = "MIND YOUR MANNERS COMMONER! To address the queen greet with her title!"
	visit("Barbara")
	royal("hello", true, { ["Queen Eloise:"] = 0, ["Barbara: " .. queenRude] = 1, ["Fenbala: " .. queenRude] = 1 }, "'hello' near the queen")
	royal("hail the queen", true, { ["Queen Eloise: I greet thee, my loyal {subject}."] = 1, ["Barbara: HAIL TO THE QUEEN!"] = 1 }, "'hail the queen'")
	royal("bye", false, { ["Queen Eloise: Farewell, Bot Tester 1!"] = 1 }, "'bye' to the queen")

	visit("Sylvester")
	expect("hi", "LONG LIVE THE {KING}!", true)
	expect("venore", "The harbour is to the north")
	expect("bye", "LONG LIVE THE KING!")

	visit("Eathar")
	expect("hi", "Greetings, I advise you to stay inside the plant", true)
	expect("danger", "It seems our plant causes the some local wildlife")
	expect("huge", "The worst attacker is the occasional tremor worm")
	say("bye")
	visit("Peremin")
	expect("hi", "Hi there. I hope I can help you", true)
	expect("vehicles", "So, you are looking for some kind of vehicle")
	say("bye")

	visit("Guardian of the Deep Seas")
	expect("hi", "Who goes there?", true)
	expect("this", "Hear then what happened.")
	say("bye")

	-- whole words: "i know" is not "now"; the maelstrom directions after "assist"
	visit("Mr Brandon")
	expect("hi", "Hello. Stranded here, like me?", true)
	expect("now", "After what I have seen, there is no going back.")
	silent("i know")
	expect("assist", "I have taken a few... things from down there")
	expect("yes", "Thank you. I ask much, I know.")
	say("bye")

	visit("Dr Merlay")
	expect("hi", "Don't look at me! I'm {hideous}!", true)
	expect("maro", "He was my only friend")
	expect("bye", "Good bye. I envy you.")

	visit("Milos")
	expect("hi", "Oh hello. I hardly noticed you.", true)
	expect("stone of insight", "Ah well. This matter was taken out of our hands for now.")
	silent("human")
	expect("uman", "Uman is the God of Knowledge")
	say("bye")

	visit("Boveas")
	expect("hi", "Hi! I hope you're not going to kill me!", true)
	expect("markwin", "The King of the minotaurs")
	say("bye")
	visit("Dreadeye")
	expect("hi", "Ah, a visitor to {intimidate}. Splendid!", true)
	expect("intimidate", "An amusing question in its own, naive way.")
	say("bye")
	visit("Scutty")
	expect("hi", "Hi there.", true)
	expect("technomancy", "Regardless of what those narrowminded spellcasters claim")
	expect("bye", "Yeah, bye.")
	visit("Cerebrir")
	expect("hi", "Hurry, you fools. Time is short.", true)
	expect("godbreaker", "A weapon that could slay a god.")
	say("bye")

	-- Kunibert: map marks, the escort only below level 10, no world status
	visit("Guide Kunibert")
	expect("hi", "Welcome to {Rathleton}, Bot Tester 1!", true)
	expect("mist", "The mist is a strange phenomenon")
	expect("map", "Would you like me to mark locations")
	expect("yes", "Here you go.")
	check(function(b)
		heard = {}
		b:say("escort", TALKTYPE_PRIVATE_PN)
	end)
	check(function(b)
		local want = b:getLevel() >= 10 and "This service is only for newcomers below level 10." or "Yes, I escort newcomers to the depot."
		t.check(lastHeard():sub(1, #want) == want, "escort at level " .. b:getLevel() .. ": " .. lastHeard())
	end)
	say("no")
	expect("world status", "Sorry, I don't have anything to tell you about this topic.")
	expect("time", "It's ")
	expect("bye", "Good bye and enjoy your stay in Rathleton, Bot Tester 1.")

	-- Moonfall's bank
	visit("Sissek")
	expect("hi", "Yes? What may I do for you, Bot Tester 1? Bank business, perhaps?", true)
	check(function(b)
		b:setBankBalance(1000)
	end)
	expect("balance", "Your account balance is 1000 gold.")
	say("bye")

	-- the new shops and Sharon, who stood on a sea tile before
	shop("Coltrayne")
	shop("Nicholas")
	shop("Gnomincia")
	shop("Gnomfurry")
	visit("Sharon")
	check(function(b)
		local npc = Npc("Sharon")
		t.check(npc ~= nil and b:getPosition():getDistance(npc:getPosition()) <= 2, "the bot reaches Sharon")
	end)

	local function finish(b)
		NpcHandler.say = realSay
		Npc.openShopWindow = realOpen
		if b then
			b:setBankBalance(bank)
			b:removeCondition(CONDITION_FIRE)
			b:addHealth(b:getMaxHealth())
			b:teleportTo(home)
		end
		t.done()
	end
	local i = 0
	local function nextStep()
		i = i + 1
		local b = Player(botId)
		if not b then
			t.check(false, "Bot Tester 1 stayed online")
			return finish(nil)
		end
		if i > #steps then
			return finish(b)
		end
		local ok, err = pcall(steps[i], b)
		if not ok then
			t.check(false, "step " .. i .. ": " .. tostring(err))
		end
		t.after(1300, nextStep)
	end
	nextStep()
end
