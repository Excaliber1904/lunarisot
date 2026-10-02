-- An Ancient Feud, step 5 (deploy/LION-SANCTUM-DESIGN.md): the three hundred. Werehyaenas and werehyaena shamans
-- killed from Lua with Bot Tester 1 (or its summon) as the killer, next to the bot outside the Thais temple (no
-- protection zone, no other monsters; each creature dies in the same tick it appears): nothing before Daniel's
-- "yes", counted from stage 1 to 8 (the Moon Hunts rule: a summon's kill for its master, its own death never), a hyaena
-- not, never above 300, nothing after the ring; the Quest Log counts. Then Domizian: the same speech below 300, the
-- ring speech and the Lion Ring at 300 (stage 9), "lost lion ring". The bot's experience from the kills is taken
-- back; its quest storages and items are reset before and after. Needs 1 bot (run.ps1 -Bots 1 -Seconds 60 af5_kills).
local AF = AncientFeud
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")

local SPOT = Position(32312, 32122, 7)
local KILLS = "You destroyed the pact between the werehyaenas and the undead! You did Darashia a great favour, that's for sure. But there are still so many of them, they could be a real threat to the caravans that try to reach the city. ... Please, kill three hundred of those ferocious werehyaenas and their shamans."
local RING = "Yes, there are less of them now! What a relief for Darashia. Well, I guess, now I can trust you enough to tell you a little secret about myself. I'm actually a werelion. Don't be scared, though. ... There's something special to the werelions: We can control the curse and don't attack people like mindless beasts. This is the reason why I can live here in the city and talk to you in such a civilized way. ... Well, the werehyaenas were a danger to Darashia but they also caused a very personal problem for me. Look, I assumed that they are up to something and that this something could be the undead in Drefia. ... I warned our king, Heliodor, about it but he didn't believe me. I insisted and got short-tempered - which is never a good idea in the presence of your king. He exiled me as punishment for my impudence. ... This is the reason why I live here in Darashia. This city has its conveniences but I would like to return to my pride. Please find Heliodor and tell him about the werehyaenas' pact with the undead. ... Take this ring, it will allow you to enter the lower part of the sanctum. Wear it while you touch one of the lion columns in the centre of the sanctum's upper floor. Then you will reach the lower part."
local FIND = "This is the reason why I live here in Darashia. This city has its conveniences but I would like to return to my pride. Please find Heliodor and tell him about the werehyaenas' pact with the undead."
local NEW_RING = "Take this ring, it will allow you to enter the lower part of the sanctum. Wear it while you touch one of the lion columns in the centre of the sanctum's upper floor. Then you will reach the lower part."

local T, snap, expBefore

local function one(text, extra)
	return function(answers, bot)
		local ok = #answers == 1 and answers[1] == text
		local detail = table.concat(answers, " | ")
		if ok and extra and bot then
			local good, more = extra(bot)
			ok, detail = good, detail .. " (" .. more .. ")"
		end
		return ok, detail
	end
end

local function nothing(extra)
	return function(answers, bot)
		local ok, detail = #answers == 0, "no answer (" .. table.concat(answers, " | ") .. ")"
		if extra and bot then
			local good, more = extra(bot)
			ok, detail = ok and good, detail .. " " .. more
		end
		return ok, detail
	end
end

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Domizian", lines = {
		{ "hi", "Greetings, traveller!" },
		{ "kill", one(KILLS, function(bot)
			local ok = AF.stage(bot) == AF.STAGE.KILLS and bot:getItemCount(AF.ITEM.RING) == 0
			bot:setStorageValue(AF.STORAGE.Kills, 300)
			return ok, "299 killed: the same speech, no ring yet; now 300"
		end) },
		{ "kill", one(RING, function(bot)
			return AF.stage(bot) == AF.STAGE.RING and bot:getItemCount(AF.ITEM.RING) == 1 and AF.questLog(bot):find("Heliodor", 1, true) ~= nil, "the Lion Ring, stage 9, the Quest Log names Heliodor"
		end) },
		{ "mission", one(FIND) },
		{ "lost lion ring", nothing(function(bot)
			local ok = bot:getItemCount(AF.ITEM.RING) == 1
			bot:removeItem(AF.ITEM.RING, 1)
			return ok, "(the ring is still there: none given; now it is lost)"
		end) },
		{ "lost lion ring", one(NEW_RING, function(bot)
			return bot:getItemCount(AF.ITEM.RING) == 1, "a new Lion Ring"
		end) },
		{ "curse", one(FIND) },
		{ "bye", function(answers, bot)
			AFT.reset(bot)
			local fixed = AFT.restoreItems(bot, snap)
			return #answers == 1 and answers[1] == "Farewell.", table.concat(answers, " | ") .. " (storages reset; items: " .. fixed .. ")"
		end },
	} },
})

return function(t)
	T = t
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	AFT.reset(bot)
	snap = AFT.snapshot(bot)
	expBefore = bot:getExperience()
	local home = bot:getPosition()
	bot:teleportTo(SPOT)
	local victim = Position(SPOT.x + 1, SPOT.y, SPOT.z)
	local function spawn(name)
		return Game.createMonster(name, victim, false, true)
	end
	local function kill(attacker, monster)
		local amount = monster:getMaxHealth() * 5
		doTargetCombatHealth(attacker:getId(), monster, COMBAT_PHYSICALDAMAGE, -amount, -amount, CONST_ME_NONE)
	end
	local summon
	-- a death is processed a moment after the killing blow: each step checks the step before
	local steps = {
		function(b)
			kill(b, spawn("werehyaena"))
		end,
		function(b)
			t.check(AF.kills(b) == 0, "before Daniel's yes: a werehyaena counts nothing")
			AF.setStage(b, AF.STAGE.SENT)
			kill(b, spawn("werehyaena"))
		end,
		function(b)
			t.check(AF.kills(b) == 1, "from Daniel's yes (stage 1): a werehyaena counts")
			AF.setStage(b, AF.STAGE.KILLS)
			kill(b, spawn("werehyaena shaman"))
		end,
		function(b)
			t.check(AF.kills(b) == 2, "a werehyaena shaman counts too")
			kill(b, spawn("hyaena"))
		end,
		function(b)
			t.check(AF.kills(b) == 2, "a hyaena counts nothing")
			summon = spawn("werehyaena")
			summon:setMaster(b)
			kill(summon, spawn("werehyaena"))
		end,
		function(b)
			t.check(AF.kills(b) == 3, "a summon's kill counts for its master")
			kill(b, summon)
		end,
		function(b)
			t.check(AF.kills(b) == 3, "the summon's own death counts nothing")
			b:setStorageValue(AF.STORAGE.Kills, 299)
			kill(b, spawn("werehyaena"))
		end,
		function(b)
			local log = AF.questLog(b)
			t.check(AF.kills(b) == 300 and log:find("Killed: 300 of 300", 1, true) ~= nil and log:find("Tell Domizian", 1, true) ~= nil, "the 300th: the Quest Log says \"Killed: 300 of 300\" and to tell Domizian")
			kill(b, spawn("werehyaena"))
		end,
		function(b)
			t.check(AF.kills(b) == 300, "never above 300")
			AF.setStage(b, AF.STAGE.RING)
			b:setStorageValue(AF.STORAGE.Kills, 5)
			kill(b, spawn("werehyaena"))
		end,
		function(b)
			t.check(AF.kills(b) == 5, "after the ring (stage 9): nothing counts")
			-- Domizian next: stage 8 with 299 kills
			AF.setStage(b, AF.STAGE.KILLS)
			b:setStorageValue(AF.STORAGE.Kills, 299)
			local gained = b:getExperience() - expBefore
			if gained > 0 then
				b:removeExperience(gained, false)
			end
			t.check(b:getExperience() == expBefore, string.format("the kills' experience taken back (%d)", gained))
			b:teleportTo(home)
		end,
	}
	local function run(i)
		return function(t)
			local b = Player("Bot Tester 1")
			if not b then
				t.check(false, "Bot Tester 1 stayed online")
				return t.done()
			end
			b:addHealth(b:getMaxHealth())
			if i > #steps then
				return t.after(1500, dialogue)
			end
			local ok, err = pcall(steps[i], b)
			if not ok then
				t.check(false, "Lua error: " .. tostring(err))
			end
			t.after(1200, run(i + 1))
		end
	end
	t.after(1200, run(1))
end
