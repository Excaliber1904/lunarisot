-- Shared helpers of The Djinn War tests (P0-C1, quest lane 1, 2026-10-07; truth sheets
-- deploy/quests/truth/the-djinn-war-efreet-faction.md and the-djinn-war-marid-faction.md).
--   local DJ = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/dj_lib.lua")
-- The walkthroughs run through qw_lib.lua with opts.bring: every djinn stands among monsters in its fortress, so each
-- NPC comes to Bot Tester 1 (on a quiet square with no other NPC within earshot) and goes home after its talk.
local DJ = {}
local S = Storage.Quest.U7_4.DjinnWar

-- every storage the quest writes (both factions), the Orc King's first greeting, Killing in the Name of's djinn tasks
DJ.KEYS = {
	S.Factions, S.Faction.Greeting, S.Faction.MaridDoor, S.Faction.EfreetDoor, S.RecievedLamp,
	S.MaridFaction.Start, S.MaridFaction.Mission01, S.MaridFaction.Mission02, S.MaridFaction.RataMari, S.MaridFaction.Mission03,
	S.MaridFaction.DoorToLamp, S.MaridFaction.DoorToEfreetTerritory,
	S.EfreetFaction.Start, S.EfreetFaction.Mission01, S.EfreetFaction.Mission02, S.EfreetFaction.Mission03,
	S.EfreetFaction.DoorToLamp, S.EfreetFaction.DoorToMaridTerritory,
	Storage.OrcKingGreeting, Storage.MaryzaCookbook,
	Storage.Quest.U8_5.KillingInTheNameOf.BlueDjinnTask, Storage.Quest.U8_5.KillingInTheNameOf.GreenDjinnTask,
}
-- quest items: gemmed lamps (Fa'hradin's 3231, the sleeping lamp 3243), spyreport 3232, tear of daraman 3233,
-- cookbook 3234, cheese 3607, small sapphire 3029
DJ.ITEMS = { 3231, 3232, 3233, 3234, 3243, 3607, 3029 }
DJ.ACHIEVEMENTS = { "Efreet Ally", "Marid Ally" }
DJ.QUESTS = { "Factions", "The Djinn War - Efreet Faction", "The Djinn War - Marid Faction" }

function DJ.save(bot)
	local saved = { keys = {}, items = {}, money = bot:getMoney(), bank = bot:getBankBalance(), achievements = {} }
	for _, key in ipairs(DJ.KEYS) do
		saved.keys[key] = bot:getStorageValue(key)
	end
	for _, id in ipairs(DJ.ITEMS) do
		saved.items[id] = bot:getItemCount(id)
	end
	for _, name in ipairs(DJ.ACHIEVEMENTS) do
		saved.achievements[name] = bot:hasAchievement(name)
	end
	return saved
end

-- every quest storage to "never started" (the walkthrough's start)
function DJ.reset(bot)
	for _, key in ipairs(DJ.KEYS) do
		if key ~= Storage.OrcKingGreeting then
			bot:setStorageValue(key, -1)
		end
	end
end

-- puts back what save() recorded; returns a list of what it changed (for the log)
function DJ.restore(bot, saved, forgetTracker)
	local fixed = {}
	for key, value in pairs(saved.keys) do
		if bot:getStorageValue(key) ~= value then
			bot:setStorageValue(key, value)
		end
	end
	for id, before in pairs(saved.items) do
		local now = bot:getItemCount(id)
		if now > before then
			bot:removeItem(id, now - before)
			fixed[#fixed + 1] = string.format("-%d x %d", now - before, id)
		elseif now < before then
			bot:addItem(id, before - now)
			fixed[#fixed + 1] = string.format("+%d x %d", before - now, id)
		end
	end
	local money = bot:getMoney()
	if money > saved.money then
		bot:removeMoney(money - saved.money)
		fixed[#fixed + 1] = string.format("-%d gold", money - saved.money)
	elseif money < saved.money then
		bot:addMoney(saved.money - money)
		fixed[#fixed + 1] = string.format("+%d gold", saved.money - money)
	end
	-- the bank too: a payment the inventory cannot cover takes the rest from it (Player.removeMoneyBank)
	if bot:getBankBalance() ~= saved.bank then
		fixed[#fixed + 1] = string.format("bank %+d", saved.bank - bot:getBankBalance())
		bot:setBankBalance(saved.bank)
	end
	for name, had in pairs(saved.achievements) do
		if not had and bot:hasAchievement(name) then
			bot:removeAchievement(name)
			fixed[#fixed + 1] = "achievement " .. name
		end
	end
	if forgetTracker then
		for _, quest in ipairs(DJ.QUESTS) do
			forgetTracker(bot, quest)
		end
	end
	return table.concat(fixed, ", ")
end

-- a walkable protection-zone square near `center` with no NPC within 8 squares (so only the brought NPC hears the bot)
function DJ.quietSpot(center)
	for radius = 0, 12 do
		for dx = -radius, radius do
			for dy = -radius, radius do
				if math.max(math.abs(dx), math.abs(dy)) == radius then
					local pos = Position(center.x + dx, center.y + dy, center.z)
					local tile = Tile(pos)
					if tile and tile:getGround() and tile:hasFlag(TILESTATE_PROTECTIONZONE) and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:getTopCreature() then
						local npcNear = false
						for _, c in ipairs(Game.getSpectators(pos, false, false, 9, 9, 9, 9)) do
							if c:isNpc() and c:getPosition():getDistance(pos) <= 8 then
								npcNear = true
							end
						end
						if not npcNear then
							return pos
						end
					end
				end
			end
		end
	end
	return nil
end

-- the Quest Log: a mission's name and text as the client shows them (nil when the quest or mission is not started)
function DJ.mission(bot, questName, index)
	local questId = Game.getQuestIdByName(questName)
	if not questId or not bot:questIsStarted(questId) or not bot:missionIsStarted(questId, index) then
		return nil
	end
	return bot:getMissionName(questId, index), bot:getMissionDescription(questId, index)
end

-- the messages the server sent the bot while fn ran
function DJ.messagesOf(bot, fn)
	local got = {}
	local real = rawget(Player, "sendTextMessage")
	rawset(Player, "sendTextMessage", function(self, kind, text, ...)
		if self:getId() == bot:getId() then
			got[#got + 1] = tostring(text)
		end
		return real(self, kind, text, ...)
	end)
	local ok, err = pcall(fn)
	rawset(Player, "sendTextMessage", real)
	if not ok then
		error(err, 2)
	end
	return got
end

-- an answer check for qw_lib: exactly these answers, in this order (no default greeting after the NPC's own)
function DJ.exactly(...)
	local want = { ... }
	return function(answers)
		local ok = #answers == #want
		for i, w in ipairs(want) do
			ok = ok and answers[i] == w
		end
		return ok, (ok and "" or ("expected " .. table.concat(want, " | ") .. "; got ")) .. (#answers == 0 and "(nothing)" or table.concat(answers, " | "))
	end
end

-- an answer check for qw_lib: this text and nothing else (a keyword with reset = true is heard twice: NpcHandler:say is
-- called again by its reset branch; the player sees it once)
function DJ.only(text)
	return function(answers)
		local ok = #answers >= 1
		for _, a in ipairs(answers) do
			ok = ok and a == text
		end
		return ok, (ok and "" or ("expected " .. text:sub(1, 80) .. "; got ")) .. (#answers == 0 and "(nothing)" or table.concat(answers, " | "):sub(1, 300))
	end
end

-- the djinns' plain topics (deploy/tests/dj_n3_<group>.lua, generated with the N3 spec) as qw_lib steps: greet as a
-- member of the side, every topic word for word, goodbye (an N3 answer reaches NpcHandler.say with the player's name
-- already in it: StdModule.say parses it)
function DJ.topicSteps(group, names, farewells)
	local lines = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/dj_n3_" .. group .. ".lua")
	local steps = {}
	for _, name in ipairs(names) do
		steps[#steps + 1] = { npc = name, say = "hi" }
		for _, l in ipairs(lines[name] or {}) do
			steps[#steps + 1] = { npc = name, say = l[1], expect = DJ.only((l[2]:gsub("|PLAYERNAME|", "Bot Tester 1"))) }
		end
		if farewells and farewells[name] then
			steps[#steps + 1] = { npc = name, say = "bye", expect = farewells[name] }
		end
	end
	return steps
end

return DJ
