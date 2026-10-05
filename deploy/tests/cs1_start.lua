-- The Curse Spreads, the start (deploy/quests/the-curse-spreads.md, cs1), in place: Milos and Yoem say nothing to the
-- quest words before the mission; Daniel's question (DQ) for "curse", "no" gets no answer, the question again for
-- "moon", "yes" (DY): stage 1 and the Grimvale Quest started in the Quest Log; "were" on stage 1: DY's last part;
-- "potion" without a distillate: nothing from the mission; "lion" still An Ancient Feud's. Everything put back. Needs 1
-- bot (run.ps1 -Bots 1 -Seconds 150 cs1_start).
local CS = CurseSpreads
local CST = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/cs_lib.lua")
local L = CS.LINES

local rec

local function text(value)
	return type(value) == "table" and table.concat(value, " ") or value
end

local function one(expected, extra)
	return function(answers, bot)
		local ok = #answers == 1 and answers[1] == text(expected)
		local detail = table.concat(answers, " | ")
		if extra and bot then
			local good, more = extra(bot)
			ok, detail = ok and good, detail .. " (" .. more .. ")"
		end
		return ok, detail
	end
end

local function none(answers)
	return #answers == 0, "no answer (" .. table.concat(answers, " | ") .. ")"
end

local function any(answers)
	return #answers >= 1, table.concat(answers, " | ")
end

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Milos", lines = {
		{ "hi", any },
		{ "curse", none },
		{ "notes", none },
		{ "bye", any },
	} },
	{ npc = "Yoem", lines = {
		{ "hi", any },
		{ "curse", none },
		{ "bye", any },
	} },
	{ npc = "Daniel Steelsoul", lines = {
		{ "hi", any },
		{ "curse", one(L.DQ) },
		{ "no", function(answers, bot)
			return #answers == 0 and CS.stage(bot) == 0, "no answer, stage 0 (" .. table.concat(answers, " | ") .. ")"
		end },
		{ "moon", one(L.DQ) },
		{ "yes", one(L.DY, function(bot)
			return CS.stage(bot) == CS.STAGE.MILOS and bot:getStorageValue(CS.STARTED) == 1, "stage 1, the Grimvale Quest started"
		end) },
		{ "were", one(L.DY[3]) },
		{ "potion", none },
		{ "lion", any },
		{ "no", function(answers)
			return true, "An Ancient Feud's answer, whatever its stage (" .. table.concat(answers, " | ") .. ")"
		end },
		{ "bye", any },
	} },
})

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	rec = CST.record(bot)
	CST.reset(bot)
	local finish = t.done
	t.done = function()
		local b = Player("Bot Tester 1")
		if b then
			local questId = Game.getQuestIdByName("Grimvale Quest")
			local quest = questId and Game.getQuest(questId)
			local mission = quest and quest.missions and quest.missions[3]
			t.check(quest ~= nil and quest.startStorageId == CS.STARTED and mission ~= nil and mission.name == "The Curse Spreads" and mission.storageId == CS.STORAGE.Questline, "the Quest Log: the Grimvale Quest starts with Started, mission 3 is The Curse Spreads")
			t.check(CS.stage(b) == CS.STAGE.MILOS and CS.questLog(b):find("Magic Academy", 1, true) ~= nil, "on stage 1 its text names the Magic Academy")
			local fixed = CST.restore(b, rec)
			t.check(CST.statsKept(b, rec), "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
		end
		t.done = finish
		finish()
	end
	return dialogue(t)
end
