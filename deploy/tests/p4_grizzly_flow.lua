-- Phase 3 (#4): Grizzly Adams (Paw and Fur Society, Port Hope) end to end with "Bot Tester 1" talking to him: join,
-- take the Crocodiles task, a real crocodile kill counts, report it (800 exp, 1 point, the Snapper's teleport),
-- and the rank promotions with real Tibia's rewards (TibiaWiki: Huntsman 5,000 exp and achievement, Ranger 8,000,
-- Big Game Hunter 10,000, Trophy Hunter 15,000 and a demon backpack, Elite Hunter 30,000 and achievement; the level
-- of the higher ranks is faked). Everything the test changes on the bot is put back. Needs 1 bot.
local KITNO = Storage.Quest.U8_5.KillingInTheNameOf
local KILLS = KITNO.MonsterKillCount.KillCount
local HUNT_SPOT = Position(32312, 32122, 7) -- outside the Thais temple (no protection zone)
local DEMON_BACKPACK = 9601

local function taskKeys()
	local keys = { KITNO.QuestLogEntry, JOIN_STOR, POINTSSTORAGE, KITNO.PawAndFurRank, KITNO.BossPoints, 34100, KITNO.BossKillCount.SnapperCount }
	for id = 1, #tasks.GrizzlyAdams do
		for _, base in ipairs({ QUESTSTORAGE_BASE, KILLS, REPEATSTORAGE_BASE, KILLSSTORAGE_BASE }) do
			keys[#keys + 1] = base + id
		end
	end
	return keys
end

local function besideGrizzly(bot)
	local npc = Npc("Grizzly Adams")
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

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId = bot:getId()
	local keys = taskKeys()
	local saved, heard = {}, {}
	for _, key in ipairs(keys) do
		saved[key] = bot:getStorageValue(key)
		bot:setStorageValue(key, -1)
	end
	local home, startExp = bot:getPosition(), bot:getExperience()
	local initialExp = startExp
	local fakeLevel
	local realGetLevel, realSay = Player.getLevel, NpcHandler.say
	Player.getLevel = function(p)
		if fakeLevel and p:getId() == botId then
			return fakeLevel
		end
		return realGetLevel(p)
	end
	NpcHandler.say = function(self, message, npc, player, ...)
		if player and Player(player) and Player(player):getId() == botId then
			heard[#heard + 1] = type(message) == "table" and table.concat(message, " ") or tostring(message)
		end
		return realSay(self, message, npc, player, ...)
	end

	local function botOnline()
		return Player(botId)
	end
	local function lastHeard()
		return heard[#heard] or ""
	end
	local steps = {}
	local function step(fn)
		steps[#steps + 1] = fn
	end
	local function say(text, first)
		step(function(b)
			heard = {}
			b:say(text, first and TALKTYPE_SAY or TALKTYPE_PRIVATE_PN)
		end)
	end

	step(function(b)
		t.check(besideGrizzly(b), "the bot stands beside Grizzly Adams in Port Hope")
	end)
	say("hi", true)
	step(function()
		t.check(lastHeard():find("join") ~= nil, "a newcomer is asked to join: " .. lastHeard())
	end)
	say("join")
	step(function(b)
		t.check(b:getStorageValue(JOIN_STOR) == 1 and b:getPawAndFurPoints() == 0, "joined the Paw and Fur Society with 0 points")
	end)
	say("task")
	step(function(b)
		t.check(lastHeard():find("rocodiles") ~= nil, "level " .. realGetLevel(b) .. ": the task list offers crocodiles")
	end)
	say("crocodiles")
	say("yes")
	step(function(b)
		t.check(b:getStorageValue(QUESTSTORAGE_BASE + 1) == 1 and b:getStorageValue(KILLS + 1) == 0, "the Crocodiles task started at 0 kills")
		b:teleportTo(HUNT_SPOT)
	end)
	step(function(b)
		local croc = Game.createMonster("Crocodile", Position(HUNT_SPOT.x + 1, HUNT_SPOT.y, HUNT_SPOT.z), false, true)
		if t.check(croc ~= nil, "a crocodile to hunt") then
			doTargetCombatHealth(b, croc, COMBAT_PHYSICALDAMAGE, -100000, -100000, CONST_ME_NONE)
		end
	end)
	step(function(b)
		t.check(b:getStorageValue(KILLS + 1) == 1, "a real crocodile kill counted (" .. b:getStorageValue(KILLS + 1) .. "/300)")
		b:setStorageValue(KILLS + 1, 300)
		besideGrizzly(b)
		startExp = b:getExperience()
	end)
	say("hi", true)
	say("task")
	step(function(b)
		local gained = b:getExperience() - startExp
		t.check(gained == 800, "reporting 300 crocodiles gives 800 experience (" .. gained .. ")")
		t.check(b:getPawAndFurPoints() == 1, "and 1 Paw and Fur point (" .. b:getPawAndFurPoints() .. ")")
		t.check(b:getStorageValue(34100) == 1 and lastHeard():find("Snapper") ~= nil, "and the Snapper's hideout is open: " .. lastHeard():sub(1, 80))
		t.check(b:getStorageValue(QUESTSTORAGE_BASE + 1) < 1 and #b:getStartedTasks() == 0, "the task is finished")
	end)

	-- promotions with real Tibia's rewards
	local ranks = {
		{ "Huntsman", 10, nil, -1, 0, 5000, "Huntsman" },
		{ "Ranger", 20, nil, 0, 2, 8000 },
		{ "Big Game Hunter", 40, 50, 2, 4, 10000 },
		{ "Trophy Hunter", 70, 80, 4, 6, 15000, nil, DEMON_BACKPACK },
		{ "Elite Hunter", 100, 130, 6, 7, 30000, "Elite Hunter" },
	}
	for _, r in ipairs(ranks) do
		step(function(b)
			fakeLevel = r[3]
			b:setStorageValue(POINTSSTORAGE, r[2])
			b:setStorageValue(KITNO.PawAndFurRank, r[4])
			if r[7] then
				b:removeAchievement(r[7])
			end
			startExp = b:getExperience()
		end)
		say("hi", true)
		say("promotion")
		step(function(b)
			local gained = b:getExperience() - startExp
			local ok = b:getStorageValue(KITNO.PawAndFurRank) == r[5] and gained == r[6]
			if r[7] then
				ok = ok and b:hasAchievement(r[7])
			end
			if r[8] then
				ok = ok and b:getItemCount(r[8]) > 0
			end
			t.check(ok, string.format("promotion to %s: %d experience (got %d)%s%s", r[1], r[6], gained, r[7] and (", achievement " .. r[7]) or "", r[8] and ", demon backpack" or ""))
		end)
	end

	-- run the steps 1.6 s apart (NPC focus, teleport rate limit), then clean up
	local function finish(b)
		Player.getLevel, NpcHandler.say = realGetLevel, realSay
		if b then
			for _, key in ipairs(keys) do
				b:setStorageValue(key, saved[key])
			end
			b:removeAchievement("Huntsman")
			b:removeAchievement("Elite Hunter")
			b:removeItem(DEMON_BACKPACK, b:getItemCount(DEMON_BACKPACK))
			local extra = b:getExperience() - initialExp
			if extra > 0 then
				b:removeExperience(extra)
			end
			b:teleportTo(home)
		end
		t.done()
	end
	local i = 0
	local function nextStep()
		i = i + 1
		local b = botOnline()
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
		t.after(1600, nextStep)
	end
	nextStep()
end
