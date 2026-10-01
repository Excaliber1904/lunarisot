-- NPC-002: the Blue Valley NPCs (monk spells and gear) and Ambassador Manop are spawned, and Enpa Rudra answers a
-- monk about Swift Jab: with spells coming with the level (D29, SpellTeaching) she explains that and takes no gold;
-- with the old teaching on (toggleLearnSpells) she teaches it. Needs 1 bot (run.ps1 -Bots 1), made a monk for the test (a god always "knows" every spell).
local NPCS = {
	{ "Enpa Rudra", 33604, 31447, 6 }, { "Enpa-Deia Pema", 33603, 31468, 7 }, { "Bodh The Kan", 33573, 31453, 7 },
	{ "Chesa The Guardian", 33606, 31459, 6 }, { "Saih The Guardian", 33601, 31459, 6 }, { "Dajcho The Monk", 33652, 31454, 7 },
	{ "Dhar-Enpa Rahng", 33544, 31447, 5 }, { "Ambassador Manop", 32057, 31898, 4 },
}

return function(t)
	for _, n in ipairs(NPCS) do
		local npc = Npc(n[1])
		local p = npc and npc:getPosition()
		t.check(p and p.z == n[4] and math.abs(p.x - n[2]) <= 2 and math.abs(p.y - n[3]) <= 2, n[1] .. " is at " .. n[2] .. "," .. n[3] .. "," .. n[4])
	end

	local bot = Player("Bot Tester 1")
	local rudra = Npc("Enpa Rudra")
	if not t.check(bot ~= nil and rudra ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId, home, vocation = bot:getId(), bot:getPosition(), bot:getVocation():getId()
	local knew = bot:hasLearnedSpell("swift jab")
	local gold = bot:getMoney() + bot:getBankBalance()
	local heard = {}
	local realSay = NpcHandler.say
	NpcHandler.say = function(self, message, npc, player, ...)
		if player and Player(player) and Player(player):getId() == botId and npc and npc:getName() == "Enpa Rudra" then
			heard[#heard + 1] = type(message) == "table" and table.concat(message, " ") or tostring(message)
		end
		return realSay(self, message, npc, player, ...)
	end
	bot:forgetSpell("swift jab")
	bot:setVocation(Vocation(9)) -- monk
	local p = rudra:getPosition()
	bot:teleportTo(Position(p.x, p.y + 1, p.z))
	for i, line in ipairs({ "hi", "swift jab", "yes" }) do
		t.after(1200 * i, function(t)
			local b = Player(botId)
			if b then
				b:say(line, i == 1 and TALKTYPE_SAY or TALKTYPE_PRIVATE_PN)
			end
		end)
	end
	t.after(1200 * 4 + 1000, function(t)
		local b = Player(botId)
		if t.check(b ~= nil, "bot still online") then
			if SpellTeaching and SpellTeaching.isAutomatic() then
				local said = table.concat(heard, " | ")
				t.check(said:find("Swift Jab", 1, true) ~= nil and (said:find("already know", 1, true) ~= nil or said:find("all by yourself", 1, true) ~= nil), 'Enpa Rudra explains spells come with the level: "' .. said .. '"')
				t.check(b:getMoney() + b:getBankBalance() == gold, "no gold taken")
			else
				t.check(b:hasLearnedSpell("swift jab"), "Enpa Rudra teaches a monk Swift Jab")
			end
			b:say("bye", TALKTYPE_PRIVATE_PN)
			if not knew then
				b:forgetSpell("swift jab")
			end
			b:setVocation(Vocation(vocation))
			b:teleportTo(home)
		end
		NpcHandler.say = realSay
		t.done()
	end)
end
