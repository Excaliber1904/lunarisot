-- Hector the Mentor (Thais Peninsula, 13.32; Canary never had him). "Bot Tester 1" (a knight) talks to him:
-- his place, the greeting and the transcript keywords, spells per vocation (lists, a spell he doesn't teach you, a free
-- spell learnt, a paid one learnt or refused by the bot's level, the level gate), the trade window per vocation (what he buys from whom), healing (poison
-- and low health), the bank (deposit, withdraw) and transfers to a name that holds a keyword ("Lightbane"), which the
-- bank must read, not the Light spell offer. Everything is put back. Needs 1 bot.
local NPC_NAME = "Hector the Mentor"
local SPAWN = Position(32476, 32286, 7)
local KNIGHT, PALADIN, SORCERER, DRUID, MONK = 4, 3, 1, 2, 9

local function besideHector(bot)
	local npc = Npc(NPC_NAME)
	if not npc then
		return false
	end
	local p = npc:getPosition()
	for _, d in ipairs({ { 0, 1 }, { 1, 0 }, { -1, 0 }, { 0, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
		local pos = Position(p.x + d[1], p.y + d[2], p.z)
		local tile = Tile(pos)
		if tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:getTopCreature() then
			return bot:teleportTo(pos)
		end
	end
	return false
end

local function shopEntry(items, clientId)
	for _, e in ipairs(items or {}) do
		if (e.clientId or e.clientid) == clientId then
			return e
		end
	end
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId = bot:getId()
	local home, vocation, bank = bot:getPosition(), bot:getVocation():getId(), bot:getBankBalance()
	local knewWound, knewCure = bot:hasLearnedSpell("wound cleansing"), bot:hasLearnedSpell("cure poison")
	local carried = bot:getMoney()

	local heard = {}
	local realSay = NpcHandler.say
	NpcHandler.say = function(self, message, npc, player, ...)
		if player and Player(player) and Player(player):getId() == botId then
			heard[#heard + 1] = type(message) == "table" and table.concat(message, " ") or tostring(message)
		end
		return realSay(self, message, npc, player, ...)
	end
	local shops = {}
	local realOpen = Npc.openShopWindowTable
	Npc.openShopWindowTable = function(self, player, items)
		if player and player:getId() == botId then
			shops[#shops + 1] = items
		end
		return realOpen(self, player, items)
	end
	local function lastHeard()
		return heard[#heard] or "(nothing)"
	end

	local steps = {}
	local function say(text, first)
		steps[#steps + 1] = function(b)
			heard = {}
			b:say(text, first and TALKTYPE_SAY or TALKTYPE_PRIVATE_PN)
		end
	end
	local function check(fn)
		steps[#steps + 1] = fn
	end
	local function expect(text, answer, starts)
		say(text)
		check(function()
			local got = lastHeard()
			local ok = starts and got:sub(1, #answer) == answer or got == answer
			t.check(ok, "'" .. text .. "': " .. got)
		end)
	end
	local function asVocation(id)
		check(function(b)
			b:setVocation(id)
			t.check(b:getVocation():getBaseId() == id, "the bot is now vocation " .. id)
		end)
	end
	local function tradeAs(id, size, wants)
		asVocation(id)
		say("trade")
		check(function()
			local items = shops[#shops]
			shops = {}
			t.check(lastHeard() == "Certainly, surely you can make some use of this for a small obolus.", "trade answer: " .. lastHeard())
			t.check(items ~= nil and #items == size, "vocation " .. id .. " sees " .. (items and #items or 0) .. " offers (expected " .. size .. ")")
			for clientId, want in pairs(wants) do
				local e = shopEntry(items, clientId)
				local got = e and string.format("buy %s sell %s", tostring(e.buy), tostring(e.sell)) or "absent"
				t.check(got == want, string.format("vocation %d, item %d: %s (expected %s)", id, clientId, got, want))
			end
		end)
	end

	check(function(b)
		local npc = Npc(NPC_NAME)
		local p = npc and npc:getPosition()
		t.check(p ~= nil and p.z == SPAWN.z and math.max(math.abs(p.x - SPAWN.x), math.abs(p.y - SPAWN.y)) <= 3, "Hector stands at the Thais Peninsula: " .. (p and string.format("%d,%d,%d", p.x, p.y, p.z) or "no NPC"))
		t.check(besideHector(b), "the bot stands beside Hector")
	end)
	say("hi", true)
	check(function()
		t.check(lastHeard() == "Hail, traveller and welcome! I can help you getting {started} or offer various {services}, what shall it be.", "greeting: " .. lastHeard())
	end)

	-- transcript keywords
	expect("started", "Besides all of the {services} I can provide, there are also many fellow adventurers", true)
	expect("services", "I offer what equipment is left from my fellow students for {trade} as well as {banking} services, teach {spells} and provide {healing}.")
	expect("name", "My name is Hector, pleased to meet you, traveller!")
	expect("job", "I am a philosopher from Thais, working both for king Tibianus", true)
	expect("time", "It should be exactly ", true)
	expect("thais", "Thais is the commercial and cultural centre of Tibia. There's a lot to see and do.")
	expect("edron", "I've been teaching and lecturing at Edron's academy for decades.", true)
	expect("spectulus", "A dear friend of mine who I have worked with", true)
	expect("tibianus", "King Tibianus is the righteous and wise ruler I have the honour of working as an advisor for.")
	expect("eclesius", "A troubled mind but he is kind at heart.", true)
	expect("excalibug", "A tall tale, some warriors are quite obsessed with it.")
	expect("temple", "I took my vows to help any adventurer in need, including {healing} and other {services}.")
	expect("banking", "We can {change} money for you. You can also access your {bank account}.")

	-- spells: the knight's list, one he doesn't teach a knight, a free one learnt, a paid one above the bot's level
	expect("spells", "I can teach you these spells: {Brutal Strike}, {Cure Poison}, {Lesser Front Sweep}, {Light}, {Magic Rope} and {Wound Cleansing}.")
	expect("light healing", "Sorry, I can't teach you this spell.")
	check(function(b)
		if knewWound then
			b:forgetSpell("wound cleansing")
		end
	end)
	expect("wound cleansing", "Would you like to learn {wound cleansing} magic spell for free?")
	say("yes")
	check(function(b)
		t.check(lastHeard() == "You have learned 'wound cleansing'." and b:hasLearnedSpell("wound cleansing"), "wound cleansing learnt: " .. lastHeard())
	end)
	-- a paid spell: learnt for its price from level 10 (the spell's own level), refused below it without taking gold
	local money, level
	check(function(b)
		money, level = b:getMoney() + b:getBankBalance(), b:getLevel()
		if knewCure then
			b:forgetSpell("cure poison")
		end
	end)
	expect("cure poison", "Would you like to learn {cure poison} magic spell for 150 gold?")
	say("yes")
	check(function(b)
		local paid = money - (b:getMoney() + b:getBankBalance())
		if level >= 10 then
			t.check(lastHeard() == "You have learned 'cure poison'." and b:hasLearnedSpell("cure poison") and paid == 150, "cure poison learnt for " .. paid .. " gold at level " .. level .. ": " .. lastHeard())
		else
			t.check(lastHeard() == "You cannot learn this spell." and not b:hasLearnedSpell("cure poison") and paid == 0, "cure poison refused at level " .. level .. ", no gold taken: " .. lastHeard())
		end
		money = b:getMoney() + b:getBankBalance()
	end)
	-- the level gate: brutal strike needs level 16 (answered "no" if the bot is already that high)
	expect("brutal strike", "Would you like to learn {brutal strike} magic spell for 1000 gold?")
	steps[#steps + 1] = function(b)
		heard = {}
		b:say(level < 16 and "yes" or "no", TALKTYPE_PRIVATE_PN)
	end
	check(function(b)
		if level < 16 then
			t.check(lastHeard() == "You cannot learn this spell." and not b:hasLearnedSpell("brutal strike") and b:getMoney() + b:getBankBalance() == money, "brutal strike refused at level " .. level .. ", no gold taken: " .. lastHeard())
		else
			t.check(lastHeard() == "Maybe next time.", "level gate not checked (the bot is level " .. level .. "): " .. lastHeard())
		end
	end)
	expect("light", "Would you like to learn {light} magic spell for free?")
	say("no")
	check(function()
		t.check(lastHeard() == "Maybe next time.", "declining: " .. lastHeard())
	end)
	asVocation(SORCERER)
	expect("spells", "I can teach you these spells: {Apprentice's Strike}, {Cure Poison}, {Death Strike}, ", true)
	expect("death strike", "Would you like to learn {death strike} magic spell for 800 gold?")
	say("maybe")
	check(function()
		t.check(lastHeard() == "Maybe next time.", "anything but yes: " .. lastHeard())
	end)
	asVocation(PALADIN)
	expect("light healing", "Sorry, I can't teach you this spell.")
	expect("conjure arrow", "Would you like to learn {conjure arrow} magic spell for 450 gold?")
	say("no")
	asVocation(MONK)
	expect("spells", "I have no spells for your vocation.")

	-- trade window per vocation: all 64 offers, less what he only buys from other vocations
	tradeAs(KNIGHT, 55, { [3350] = "absent", [3359] = "buy nil sell 150", [35562] = "buy 400 sell nil", [3409] = "buy nil sell 30", [3074] = "absent", [266] = "buy 50 sell nil", [3003] = "buy 50 sell 15" })
	tradeAs(PALADIN, 54, { [3350] = "buy nil sell 100", [3359] = "absent", [35562] = "buy 400 sell 100", [3409] = "buy nil sell 30", [8095] = "buy nil sell 36" })
	tradeAs(SORCERER, 53, { [3074] = "buy nil sell 100", [3066] = "absent", [7991] = "buy nil sell 150", [3409] = "absent", [35562] = "buy 400 sell nil" })
	tradeAs(DRUID, 53, { [3066] = "buy nil sell 100", [3074] = "absent", [3059] = "buy nil sell 30" })
	tradeAs(MONK, 49, { [3350] = "absent", [3059] = "absent", [35562] = "buy 400 sell nil", [3274] = "buy nil sell 7", [7644] = "buy 50 sell nil" })
	asVocation(KNIGHT)

	-- healing
	check(function(b)
		b:addHealth(30 - b:getHealth())
		local poison = Condition(CONDITION_POISON)
		poison:setParameter(CONDITION_PARAM_DELAYED, true)
		poison:addDamage(20, 4000, -1)
		b:addCondition(poison)
		t.check(b:getHealth() == 30 and b:getCondition(CONDITION_POISON) ~= nil, "the bot is poisoned at 30 health")
	end)
	say("healing")
	check(function(b)
		t.check(lastHeard() == "You are looking really bad. Let me heal your wounds." and b:getCondition(CONDITION_POISON) == nil and b:getHealth() >= 64, "healed: " .. lastHeard() .. " (health " .. b:getHealth() .. ")")
	end)
	check(function(b)
		b:addHealth(b:getMaxHealth())
	end)
	expect("heal", "You aren't looking really bad. Eat some food to regain strength.")

	-- bank
	check(function(b)
		b:setBankBalance(1000)
		b:addMoney(100)
	end)
	expect("balance", "Your account balance is 1000 gold.")
	expect("deposit 100", "Would you really like to deposit 100 gold?")
	say("yes")
	check(function(b)
		t.check(b:getBankBalance() == 1100, "deposited 100 (balance " .. b:getBankBalance() .. "): " .. lastHeard())
	end)
	expect("withdraw 100", "Are you sure you wish to withdraw 100 gold from your bank account?")
	say("yes")
	check(function(b)
		t.check(b:getBankBalance() == 1000, "withdrew 100 (balance " .. b:getBankBalance() .. ")")
		b:removeMoney(100)
	end)
	-- a name holding a keyword ("light") reaches the bank, in one line and as the answer to "who"
	expect("transfer 1 to Lightbane", "This player does not exist.")
	expect("transfer 1", "Who would you like transfer 1 gold to?")
	expect("Lightbane", "This player does not exist.")
	-- "bye" still works while the bank waits for a name
	expect("transfer 1", "Who would you like transfer 1 gold to?")
	say("bye")
	check(function(b)
		t.check(lastHeard() == "Farewell, traveller and take care!" and b:getBankBalance() == 1000, "bye in the middle of a transfer: " .. lastHeard())
	end)

	local function finish(b)
		NpcHandler.say = realSay
		Npc.openShopWindowTable = realOpen
		if b then
			b:setVocation(vocation)
			b:setBankBalance(bank)
			if not knewWound then
				b:forgetSpell("wound cleansing")
			end
			if knewCure then
				b:learnSpell("cure poison")
			else
				b:forgetSpell("cure poison")
			end
			-- gold a paid spell took from the backpack (the bank balance is set back above)
			if b:getMoney() < carried then
				b:addMoney(carried - b:getMoney())
			end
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
