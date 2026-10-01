-- Spells come with the level (owner, 2026-10-01; toggleLearnSpells = false). Part 1 of 3 (needs 1 bot):
--   run.ps1 -Bots 1 pp2_spells_setup     makes "Bot Tester 1" a level 25 druid that learnt no spell from anybody and
--                                         checks the level-up message and the teachers' answers
--   php setup/bot.php @bot1 <password> "Bot Tester 1" 20 "exura gran;utani hur;exura gran mas res;exura ico"
--                                         the bot casts through the real client path: the first two must work
--                                         (no "You need to learn this spell first."), the last two are refused for
--                                         level and vocation
--   run.ps1 -Bots 1 pp2_spells_restore   puts the bot back
local DRUID = 2
local NOT_LEARNT = { "intense healing", "haste", "mass healing", "wound cleansing", "food", "light healing" }

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	t.check(not configManager.getBoolean(configKeys.LEARN_SPELLS), "toggleLearnSpells is off")

	local kv = bot:kv():scoped("tibiaot-test-spells")
	if not kv:get("vocation") then
		kv:set("vocation", bot:getVocation():getId())
		kv:set("experience", bot:getExperience())
		kv:set("magic", bot:getBaseMagicLevel())
	end

	bot:setVocation(Vocation(DRUID))
	for _, name in ipairs(NOT_LEARNT) do
		bot:forgetSpell(name)
	end
	-- level 19, then 20: the level-up message names what a druid can cast from level 20 on; then up to 25
	bot:removeExperience(bot:getExperience() - Game.getExperienceForLevel(19), false)
	t.check(bot:getLevel() == 19, "the bot is level 19 (" .. bot:getLevel() .. ")")
	local messages = {}
	local realSend = Player.sendTextMessage
	Player.sendTextMessage = function(self, kind, text, ...)
		if self:getId() == bot:getId() and type(text) == "string" then
			messages[#messages + 1] = text
		end
		return realSend(self, kind, text, ...)
	end
	local ok, err = pcall(function()
		bot:addExperience(Game.getExperienceForLevel(20) - bot:getExperience(), false)
	end)
	Player.sendTextMessage = realSend
	t.check(ok, "level up: " .. tostring(err))
	t.check(bot:getLevel() == 20, "the bot is level 20 (" .. bot:getLevel() .. ")")
	local newSpells
	for _, text in ipairs(messages) do
		if text:find("^New spells?: ") then
			newSpells = text
		end
	end
	t.check(newSpells ~= nil, "level-up message: " .. tostring(newSpells))
	if newSpells then
		t.check(newSpells:find("Intense Healing (exura gran", 1, true) ~= nil, "it names Intense Healing")
		t.check(newSpells:find("Haste (utani hur", 1, true) == nil, "it does not name a level 14 spell (Haste)")
		t.check(newSpells:find("Mass Healing", 1, true) == nil, "it does not name a level 36 spell")
	end
	bot:addExperience(Game.getExperienceForLevel(25) - bot:getExperience(), false)
	t.check(bot:getLevel() == 25, "the bot is level 25 for the casting check (" .. bot:getLevel() .. ")")
	for _, name in ipairs(NOT_LEARNT) do
		t.check(not bot:hasLearnedSpell(name), "the bot learnt no '" .. name .. "' from anybody")
	end

	-- teachers: no gold for a spell (answer right away, money untouched)
	local heard = {}
	local realSay = NpcHandler.say
	NpcHandler.say = function(self, message, npc, player, ...)
		if player and Player(player) and Player(player):getId() == bot:getId() then
			heard[#heard + 1] = type(message) == "table" and table.concat(message, " ") or tostring(message)
		end
		return realSay(self, message, npc, player, ...)
	end
	bot:addHealth(bot:getMaxHealth())
	bot:addMana(bot:getMaxMana())
	bot:save()

	local npc = Npc("Azalea")
	local home = bot:getPosition()
	local bank = bot:getBankBalance()
	local steps = {
		function(b)
			local p = npc and npc:getPosition()
			t.check(p ~= nil, "Azalea is spawned")
			if p then
				b:teleportTo(Position(p.x + 1, p.y, p.z))
			end
			b:setBankBalance(100000)
			heard = {}
			b:say("hi", TALKTYPE_SAY)
		end,
		function(b)
			heard = {}
			b:say("intense healing", TALKTYPE_PRIVATE_PN)
		end,
		function(b)
			t.check(heard[#heard] == "You already know 'Intense Healing'. Every spell of your vocation is yours once you reach its level, no teacher needed.", "Azalea, intense healing: " .. tostring(heard[#heard]))
			heard = {}
			b:say("ultimate healing", TALKTYPE_PRIVATE_PN)
		end,
		function(b)
			local answer = tostring(heard[#heard])
			t.check(answer == "You will know 'Ultimate Healing' at level 30, all by yourself. Nobody has to buy spells here.", "Azalea, ultimate healing: " .. answer)
			heard = {}
			b:say("yes", TALKTYPE_PRIVATE_PN)
		end,
		function(b)
			t.check(b:getBankBalance() == 100000, "no gold was taken (" .. b:getBankBalance() .. ")")
			b:say("bye", TALKTYPE_PRIVATE_PN)
		end,
	}
	local i = 0
	local function nextStep()
		i = i + 1
		local b = Player("Bot Tester 1")
		if not b or i > #steps then
			NpcHandler.say = realSay
			if b then
				b:setBankBalance(bank)
				b:teleportTo(home)
				b:save()
			end
			return t.done()
		end
		local okStep, errStep = pcall(steps[i], b)
		if not okStep then
			t.check(false, "step " .. i .. ": " .. tostring(errStep))
		end
		t.after(1300, nextStep)
	end
	nextStep()
end
