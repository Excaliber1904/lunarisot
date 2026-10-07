-- Killing in the Name of... (P0-C2, quest lane 2, 2026-10-07; truth sheet deploy/quests/truth/killing-in-the-name-of.md):
-- Grizzly Adams' bosses, with Bot Tester 1 talking to him in Port Hope (its level faked where a rule needs one).
-- Checked: CipSoft's "mission" and no-boss-point answers; the Crocodiles task gives the Snapper (and clears its own
-- count); a real visit to the Snapper's room and a real kill count it (Canary #2730), the report gives the achievement
-- once; a boss costs one point and ends the talk about bosses, so a second name spends nothing (it took points it did
-- not have, #2730); a Snapper killed by the bot's summon counts for the bot (Canary gives a summon's kill to its owner:
-- a guard for the review's worry that nobody got it and Grizzly opened the room again without a point); below level 130 a boss of a lower range costs a point; a level 130 hunter with 100 points gets it
-- free once; a hunter at the most points of the level range gets a boss point per task instead of points (a task with
-- no boss of its own too), an Elite Hunter no more points; the special tasks need the Trophy Hunter rank and level
-- 90 (Tiquanda's Revenge), 100 (Demodras), and CipSoft's lines once both are done and at the highest rank.
-- Puts back: every key of the society, the achievement, the experience, the level stand-in, the bot's place.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 240 kn_grizzly_boss (lane 2: -Server 2)
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local DJ = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/dj_lib.lua")
local K = Storage.Quest.U8_5.KillingInTheNameOf
local KILLS = K.MonsterKillCount.KillCount
local SNAPPER_TP, SNAPPER_COUNT, HIDE_TP, DEATHBINE_TP = 34100, K.BossKillCount.SnapperCount, 34101, 34102
local SNAPPER_TELEPORT = Position(32608, 32714, 8)
local SNAPPER_ARRIVAL = Position(32610, 32723, 8)
local SNAPPER_ROOM = Position(32613, 32727, 8) -- its box: 5 squares each way
local ACHIEVEMENT = "Blood-Red Snapper"

local saved, fakeLevel, realGetLevel

local function keys()
	local list = { K.QuestLogEntry, JOIN_STOR, POINTSSTORAGE, K.PawAndFurRank, K.BossPoints, K.MissionTiquandasRevenge, K.MissionDemodras }
	for key = 34100, 34127 do
		list[#list + 1] = key
	end
	for key = K.BossKillCount.SnapperCount, K.BossKillCount.DemodrasCount do
		list[#list + 1] = key
	end
	for id = 1, #tasks.GrizzlyAdams do
		for _, base in ipairs({ QUESTSTORAGE_BASE, KILLS, REPEATSTORAGE_BASE, KILLSSTORAGE_BASE }) do
			list[#list + 1] = base + id
		end
	end
	return list
end

local function act(label, fn)
	return { label = label, act = fn }
end

local function talk(say, expect)
	return { npc = "Grizzly Adams", say = say, expect = expect }
end

local function has(text)
	return function(answers)
		for _, a in ipairs(answers) do
			if a:find(text, 1, true) then
				return true, a:sub(1, 100)
			end
		end
		return false, "expected one containing " .. text .. "; got " .. (#answers == 0 and "(nothing)" or table.concat(answers, " | "):sub(1, 300))
	end
end

local function value(t, bot, key, want, label)
	t.check(bot:getStorageValue(key) == want, string.format("%s (%d, got %d)", label, want, bot:getStorageValue(key)))
end

local function set(bot, list)
	for key, v in pairs(list) do
		bot:setStorageValue(key, v)
	end
end

-- onto `target` by one step from a free square beside it, as a player walks onto a teleport: a teleport straight onto
-- it makes the room script's own teleport a recursive one, which the engine refuses ("Blocked recursive teleport")
local function stepOnto(bot, target)
	for _, d in ipairs({ { 0, 1, DIRECTION_NORTH }, { 0, -1, DIRECTION_SOUTH }, { 1, 0, DIRECTION_WEST }, { -1, 0, DIRECTION_EAST } }) do
		local from = Position(target.x + d[1], target.y + d[2], target.z)
		local tile = Tile(from)
		if tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:hasFlag(TILESTATE_TELEPORT) and not tile:getTopCreature() then
			bot:teleportTo(from)
			if bot:getPosition() == from then
				bot:move(d[3])
				return true
			end
		end
	end
	return false
end

local function snappers()
	local found = {}
	for _, c in ipairs(Game.getSpectators(SNAPPER_ROOM, false, false, 5, 5, 5, 5)) do
		if c:isMonster() and c:getName():lower() == "the snapper" then
			found[#found + 1] = c
		end
	end
	return found
end

return function(t)
	local grizzly = Npc("Grizzly Adams")
	if not t.check(grizzly ~= nil, "Grizzly Adams is on the map") then
		return t.done()
	end
	local steps = {
		talk("hi", nil),
		talk("mission", DJ.exactly("Please ask me for a task if you want to work for our society.")),
		talk("boss", DJ.exactly("Do tasks for our society to earn the right to kill a boss.")),

		-- the Crocodiles task, the Snapper's room, a real kill, the report
		act("300 crocodiles", function(t, bot)
			set(bot, { [QUESTSTORAGE_BASE + 1] = 1, [KILLS + 1] = 300, [KILLSSTORAGE_BASE + 1] = 0 })
		end),
		talk("task", has("Hunt down and kill that evil man-eating beast.")),
		act("the Snapper given", function(t, bot)
			value(t, bot, SNAPPER_TP, 1, "the Snapper's room is open")
			value(t, bot, SNAPPER_COUNT, 0, "the Snapper not killed yet")
			value(t, bot, KILLS + 1, 0, "the reported task's count starts again (it cleared the base key)")
			value(t, bot, K.BossPoints, 0, "no boss point: the task gave its own boss")
			value(t, bot, POINTSSTORAGE, 1, "one Paw and Fur point")
			stepOnto(bot, SNAPPER_TELEPORT)
			local inside = bot:getPosition() == SNAPPER_ARRIVAL
			local boss = snappers()[1]
			t.check(inside and boss ~= nil, "the teleport takes the bot into the Snapper's room and the Snapper is there (" .. bot:getPosition():toString() .. ")")
			value(t, bot, SNAPPER_TP, 2, "the room's step is spent")
			if boss then
				doTargetCombatHealth(bot, boss, COMBAT_PHYSICALDAMAGE, -1000000, -1000000, CONST_ME_NONE)
			end
			bot:teleportTo(saved.spot)
		end),
		act("the kill counted", function(t, bot)
			value(t, bot, SNAPPER_COUNT, 1, "the Snapper's death counted for the bot (Canary #2730)")
			t.check(#snappers() == 0, "no Snapper left in the room")
		end),
		talk("hi", nil),
		talk("report", DJ.exactly("You've killed Snapper! Let's continue with your normal {tasks}.")),
		act("reported", function(t, bot)
			value(t, bot, SNAPPER_TP, 3, "the Snapper reported")
			t.check(bot:hasAchievement(ACHIEVEMENT), "the achievement " .. ACHIEVEMENT)
		end),
		talk("report", DJ.exactly("You have nothing to report.")),

		-- one boss point, one boss; the next name spends nothing (level 40)
		act("one boss point", function(t, bot)
			bot:setStorageValue(K.BossPoints, 1)
		end),
		talk("boss", DJ.exactly("You can choose between the {Snapper}, {Hide}, {Deathbine} and the {Bloodtusk}.")),
		talk("snapper", DJ.exactly("Okay. Go forth and kill him.")),
		act("the Snapper again", function(t, bot)
			value(t, bot, SNAPPER_TP, 1, "the Snapper's room open again")
			value(t, bot, SNAPPER_COUNT, 0, "its count reset")
			value(t, bot, K.BossPoints, 0, "the boss point spent")
		end),
		talk("hide", false),
		act("no second boss", function(t, bot)
			value(t, bot, HIDE_TP, -1, "a second name after the choice opens nothing")
			value(t, bot, K.BossPoints, 0, "and spends nothing: no negative boss points (Canary #2730)")
		end),

		-- the bot's summon kills the Snapper: the kill is the bot's (TibiaWiki: a summon's damage counts as its owner's;
		-- Canary does so already: this step passes on the old code too and guards it)
		act("the Snapper's room, a summon", function(t, bot)
			stepOnto(bot, SNAPPER_TELEPORT)
			local boss = snappers()[1]
			t.check(bot:getPosition() == SNAPPER_ARRIVAL and boss ~= nil, "in the Snapper's room again, the Snapper there")
			local summon = Game.createMonster("Rat", SNAPPER_ARRIVAL, true, true)
			if t.check(summon ~= nil and boss ~= nil, "a summoned rat beside the bot") then
				summon:setMaster(bot)
				saved.summon = summon:getId()
				doTargetCombatHealth(summon, boss, COMBAT_PHYSICALDAMAGE, -1000000, -1000000, CONST_ME_NONE)
			end
			-- (the bot and its rat stay until the next step: a monster's death runs on the next tick, and its killer
			-- must still be there; the Snapper is dead, nothing else is in the room)
		end),
		act("the summon's kill counted", function(t, bot)
			value(t, bot, SNAPPER_COUNT, 1, "the Snapper killed by the bot's summon counts for the bot")
			local summon = saved.summon and Creature(saved.summon)
			if summon then
				summon:remove()
			end
			saved.summon = nil
			bot:teleportTo(saved.spot)
		end),
		talk("hi", nil),
		talk("report", DJ.exactly("You've killed Snapper! Let's continue with your normal {tasks}.")),
		act("reported again", function(t, bot)
			value(t, bot, SNAPPER_TP, 3, "the Snapper reported (not its room opened again for free)")
		end),

		-- level 60: the lower range still costs a point
		act("level 60, one point", function(t, bot)
			fakeLevel = 60
			set(bot, { [K.BossPoints] = 1, [SNAPPER_TP] = -1 })
		end),
		talk("boss", has("{Esmeralda}")),
		talk("snapper", DJ.exactly("Okay. Go forth and kill him.")),
		act("paid", function(t, bot)
			value(t, bot, K.BossPoints, 0, "level 60: the Snapper costs a boss point (it was free above level 50)")
			value(t, bot, SNAPPER_TP, 1, "the Snapper's room open")
		end),

		-- level 130 with 100 points: a lower boss free, once
		act("level 130, 100 points, one point", function(t, bot)
			fakeLevel = 130
			set(bot, { [POINTSSTORAGE] = 100, [K.PawAndFurRank] = 7, [K.BossPoints] = 1, [DEATHBINE_TP] = -1 })
		end),
		talk("boss", has("{Leviathan}")),
		talk("deathbine", DJ.exactly("You're a lucky one. You can go and kill him without spending your 'boss points'. Have fun!")),
		act("free", function(t, bot)
			value(t, bot, K.BossPoints, 1, "level 130 with 100 points: Deathbine free, the boss point kept")
			value(t, bot, DEATHBINE_TP, 1, "Deathbine's room open")
		end),
		talk("boss", has("{Leviathan}")),
		talk("deathbine", DJ.exactly("You have 'Deathbine' task active.")),

		-- the most points of the range: a boss point per task (Badgers have no boss of their own)
		act("level 60, 70 points, 300 badgers", function(t, bot)
			fakeLevel = 60
			set(bot, { [POINTSSTORAGE] = 70, [K.PawAndFurRank] = 4, [K.BossPoints] = 0, [QUESTSTORAGE_BASE + 2] = 1, [KILLS + 2] = 300, [KILLSSTORAGE_BASE + 2] = 0 })
		end),
		talk("task", has("This time you'll just get an experience reward, no points for our society")),
		act("a boss point", function(t, bot)
			value(t, bot, K.BossPoints, 1, "at the most points of the range a task gives a boss point")
			value(t, bot, POINTSSTORAGE, 70, "and no points")
		end),
		act("level 140 Elite Hunter, 100 points, 300 badgers", function(t, bot)
			fakeLevel = 140
			set(bot, { [POINTSSTORAGE] = 100, [K.PawAndFurRank] = 7, [K.BossPoints] = 0, [QUESTSTORAGE_BASE + 2] = 1, [KILLS + 2] = 300 })
		end),
		talk("task", nil),
		act("no more points", function(t, bot)
			value(t, bot, POINTSSTORAGE, 100, "an Elite Hunter gains no more points")
			value(t, bot, K.BossPoints, 1, "but a boss point")
		end),

		-- the special tasks
		act("level 85 Big Game Hunter, 70 points", function(t, bot)
			fakeLevel = 85
			set(bot, { [K.PawAndFurRank] = 4, [POINTSSTORAGE] = 70, [K.MissionTiquandasRevenge] = -1, [K.MissionDemodras] = -1 })
		end),
		talk("special", false),
		act("Trophy Hunter, level 95", function(t, bot)
			value(t, bot, K.MissionTiquandasRevenge, -1, "no special task below the Trophy Hunter rank (it took 70 points and level 80)")
			fakeLevel = 95
			bot:setStorageValue(K.PawAndFurRank, 6)
		end),
		talk("special", has("Have you heard about {Tiquanda's Revenge}?")),
		act("Tiquanda's Revenge done", function(t, bot)
			value(t, bot, K.MissionTiquandasRevenge, 1, "Tiquanda's Revenge given at level 95")
			bot:setStorageValue(K.MissionTiquandasRevenge, 3)
		end),
		talk("special", false),
		act("level 105", function(t, bot)
			value(t, bot, K.MissionDemodras, -1, "no Demodras below level 100")
			fakeLevel = 105
		end),
		talk("special", has("I want you to look for {Demodras'} hideout.")),
		act("Demodras done", function(t, bot)
			value(t, bot, K.MissionDemodras, 1, "Demodras given at level 105")
			bot:setStorageValue(K.MissionDemodras, 3)
		end),
		talk("special", DJ.exactly("You bested everything in terms of my special tasks. You're one marvel of a hunter, I give you that.")),
		act("the highest rank", function(t, bot)
			bot:setStorageValue(K.PawAndFurRank, 7)
		end),
		talk("promotion", DJ.exactly("You already have the highest rank within our hunting society. You are one of our most ambitious hunters |PLAYERNAME|!")),
	}

	QW.run(t, {
		npcs = { ["Grizzly Adams"] = grizzly:getPosition() },
		setup = function(t, bot)
			saved = { keys = {}, exp = bot:getExperience(), achievement = bot:hasAchievement(ACHIEVEMENT), home = bot:getPosition() }
			-- the Snapper kills raise the weapon proficiency of the weapon in the bot's hands: put back too
			saved.proficiency = {}
			for _, slot in ipairs({ CONST_SLOT_LEFT, CONST_SLOT_RIGHT }) do
				local item = bot:getSlotItem(slot)
				if item then
					local id = tostring(item:getId())
					saved.proficiency[id] = { value = bot:kv():scoped("weapon-proficiency"):get(id) }
				end
			end
			for _, key in ipairs(keys()) do
				saved.keys[key] = bot:getStorageValue(key)
				bot:setStorageValue(key, -1)
			end
			set(bot, { [K.QuestLogEntry] = 0, [JOIN_STOR] = 1, [POINTSSTORAGE] = 0, [K.BossPoints] = 0 })
			local botId = bot:getId()
			fakeLevel = 40
			realGetLevel = Player.getLevel
			Player.getLevel = function(p)
				if fakeLevel and p:getId() == botId then
					return fakeLevel
				end
				return realGetLevel(p)
			end
			t.check(QW.beside(bot, grizzly), "the bot stands beside Grizzly Adams")
			saved.spot = bot:getPosition()
		end,
		finish = function(t, bot)
			if realGetLevel then
				Player.getLevel = realGetLevel
			end
			fakeLevel = nil
			local fixed = {}
			for key, v in pairs(saved.keys) do
				bot:setStorageValue(key, v)
			end
			if not saved.achievement and bot:hasAchievement(ACHIEVEMENT) then
				bot:removeAchievement(ACHIEVEMENT)
				fixed[#fixed + 1] = "achievement " .. ACHIEVEMENT
			end
			local extra = bot:getExperience() - saved.exp
			if extra > 0 then
				bot:removeExperience(extra)
				fixed[#fixed + 1] = extra .. " experience"
			end
			for _, s in ipairs(snappers()) do
				s:remove()
				fixed[#fixed + 1] = "a Snapper"
			end
			local summon = saved.summon and Creature(saved.summon)
			if summon then
				summon:remove()
				fixed[#fixed + 1] = "the summoned rat"
			end
			local proficiency = bot:kv():scoped("weapon-proficiency")
			for id, entry in pairs(saved.proficiency or {}) do
				if entry.value == nil then
					proficiency:remove(id)
				else
					proficiency:set(id, entry.value)
				end
			end
			bot:teleportTo(saved.home)
			t.log("put back: " .. (#fixed == 0 and "nothing else" or table.concat(fixed, ", ")))
		end,
		steps = steps,
	})
end
