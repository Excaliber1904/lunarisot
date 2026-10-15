-- The Curse Spreads, the five alpha leaders (deploy/quests/the-curse-spreads.md, cs5). Before stage 12 a death portal,
-- walked onto for real, pushes back with the datapack's line; a leader's kill (CurseSpreads.onAlphaKill, called as the
-- reward chest does) counts nothing below stage 11. Daniel's DA on stage 10 -> 11; then each leader its bit, another
-- boss nothing, an offline player object counts too; DA's last part with four; DR with five: the foxtail amulet, Over
-- the Moon, stage 12; DT with the bot's name; both death portals lead through at stage 12. Everything put back (the
-- achievement removed). Needs 1 bot (run.ps1 -Bots 1 -Seconds 150 cs5_alphas).
local CS = CurseSpreads
local CST = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/cs_lib.lua")
local L = CS.LINES
local S = CS.STORAGE

local rec, messages

local function text(value)
	return type(value) == "table" and table.concat(value, " ") or value
end

local function one(expected, extra)
	return function(answers, bot)
		local want = text(expected)
		if bot then
			want = want:gsub("|PLAYERNAME|", bot:getName())
		end
		local ok = #answers == 1 and answers[1] == want
		local detail = table.concat(answers, " | ")
		if extra and bot then
			local good, more = extra(bot)
			ok, detail = ok and good, detail .. " (" .. more .. ")"
		end
		return ok, detail
	end
end

local function heard(line)
	for _, m in ipairs(messages.messages) do
		if m == line then
			return true
		end
	end
	return false
end

-- a stand-in for an offline player (the reward chest may hand one over): it checks that onAlphaKill needs nothing but
-- storages and the creature id (0: an offline player was never placed, so no questlog message goes anywhere); saving
-- an offline player is the reward chest's own code
local function offlineStandIn()
	local storage = { [S.Questline] = CS.STAGE.ALPHAS }
	return {
		getId = function()
			return 0
		end,
		getStorageValue = function(_, key)
			return storage[key] or -1
		end,
		setStorageValue = function(_, key, value)
			storage[key] = value
		end,
		storage = storage,
	}
end

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Daniel Steelsoul", lines = {
		{ "hi", function(answers, bot)
			messages.clear()
			local landed, from = CST.stepOnto(bot, CS.POS.edronPortal, bot:getPosition())
			local pushed = landed ~= nil and landed == from and heard(CS.PORTAL_REFUSED)
			CS.onAlphaKill(MonsterType("bloodback"), bot)
			local early = bot:getStorageValue(S.Alphas) <= 0
			return #answers == 1 and pushed and early, "a death portal before the quest: pushed back with the line; a leader below stage 11: nothing"
		end },
		-- the visit to the portal took the bot out of Daniel's range: his talk ended (walkaway), so greet again
		{ "hi", any, channel = "say" },
		{ "curse", one(L.DA, function(bot)
			local stage = CS.stage(bot) == CS.STAGE.ALPHAS
			for i = 1, 4 do
				CS.onAlphaKill(MonsterType(CS.ALPHAS[i].name), bot)
			end
			CS.onAlphaKill(MonsterType("trollwut"), bot)
			local four = bot:getStorageValue(S.Alphas) == 1 + 2 + 4 + 8
			local offline = offlineStandIn()
			CS.onAlphaKill(MonsterType("black vixen"), offline)
			local log = CS.questLog(bot):find("Black Vixen (werefoxes): no", 1, true) ~= nil
			return stage and four and offline.storage[S.Alphas] == 16 and log, "stage 11; four leaders, another boss nothing; a stand-in for an offline player counts; the Quest Log"
		end) },
		{ "curse", one(L.DA[2], function(bot)
			CS.onAlphaKill(MonsterType("black vixen"), bot)
			return bot:getStorageValue(S.Alphas) == CS.ALL_ALPHAS, "four: DA's last part; now the fifth"
		end) },
		{ "curse", one(L.DR, function(bot)
			return CS.stage(bot) == CS.STAGE.DONE and bot:getItemCount(CS.ITEM.AMULET) == rec.items[CS.ITEM.AMULET] + 1 and bot:hasAchievement(CST.ACHIEVEMENT_ID), "stage 12, the foxtail amulet, Over the Moon"
		end) },
		{ "curse", one(L.DT) },
		{ "bye", function(answers, bot)
			local home = bot:getPosition()
			local toCormaya = CST.stepOnto(bot, CS.POS.edronPortal, home)
			local toEdron = CST.stepOnto(bot, CS.POS.cormayaPortal, home)
			return toCormaya == CS.POS.edronPortalTo and toEdron == CS.POS.cormayaPortalTo, "stage 12: both death portals lead through"
		end },
	} },
})

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	rec = CST.record(bot)
	CST.reset(bot)
	CS.setStage(bot, CS.STAGE.REPORT)
	messages = CST.captureMessages(bot)
	local finish = t.done
	t.done = function()
		messages.stop()
		local b = Player("Bot Tester 1")
		if b then
			local fixed = CST.restore(b, rec)
			t.check(CST.statsKept(b, rec) and not (b:hasAchievement(CST.ACHIEVEMENT_ID) and not rec.hadAchievement), "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
		end
		t.done = finish
		finish()
	end
	return dialogue(t)
end
