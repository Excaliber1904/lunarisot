-- NPC-015: Eremo answers about Challenge (run with -Bots 1: the GOD knows every spell, so a bot, made an elite knight,
-- asks). Since 2026-10-01 spells come with the level (toggleLearnSpells = false): he takes no gold and says so.
return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local npc = Npc("Eremo")
	if not t.check(npc ~= nil, "Eremo is spawned") then
		return t.done()
	end
	local said = {}
	local originalSay = NpcHandler.say
	NpcHandler.say = function(self, message, ...)
		said[#said + 1] = type(message) == "table" and table.concat(message, " ") or tostring(message)
		return originalSay(self, message, ...)
	end
	local saved = { vocation = bot:getVocation():getId(), pos = bot:getPosition(), bank = bot:getBankBalance() }
	bot:setVocation(Vocation(8))
	if bot:getLevel() < 20 then
		bot:addExperience(Game.getExperienceForLevel(20) - bot:getExperience(), false)
	end
	bot:setBankBalance(10000)
	bot:forgetSpell("challenge")
	local p = npc:getPosition()
	bot:teleportTo(Position(p.x + 1, p.y, p.z))
	local lines = { "hi", "challenge", "yes" }
	local i = 0
	local function nextLine(t)
		i = i + 1
		if lines[i] then
			bot:say(lines[i], i == 1 and TALKTYPE_SAY or TALKTYPE_PRIVATE_PN)
			return t.after(900, nextLine)
		end
		local knows = "You already know 'Challenge'. Every spell of your vocation is yours once you reach its level, no teacher needed."
		t.check(said[#said] == knows or said[#said - 1] == knows, "Eremo: " .. tostring(said[#said - 1]) .. " / " .. tostring(said[#said]))
		t.check(bot:getBankBalance() == 10000, "no gold taken (bank " .. bot:getBankBalance() .. ")")
		bot:say("bye", TALKTYPE_PRIVATE_PN)
		bot:forgetSpell("challenge")
		bot:setVocation(Vocation(saved.vocation))
		bot:setBankBalance(saved.bank)
		NpcHandler.say = originalSay
		t.after(1600, function(t)
			bot:teleportTo(saved.pos)
			t.done()
		end)
	end
	t.after(1600, nextLine)
end
