-- The Curse Spreads, the start (deploy/quests/the-curse-spreads.md, cs1; the truth sheet
-- deploy/quests/truth/grimvale-quest.md), in place. Maeryn: a word before her greeting gets no answer (she answered
-- anyone near her); "spread" her question, "no" her line, "The Curse Spreads" the question again, another topic drops
-- it ("yes" then nothing), "spread" and "yes" her thanks (the stage stays 0). Milos before the mission: "curse" his word
-- on the were-sickness (TibiaWiki BR), "notes" nothing, "ingredients" his line (TibiaWiki BR). Yoem before the mission:
-- "curse", "lycanthropy" and "were" send the player to Daniel first (CipSoft), "furniture" CipSoft's line. Daniel's
-- question (DQ) for "curse", "no" gets no answer, the question again for "moon", "yes" (DY): stage 1 and the Grimvale
-- Quest started in the Quest Log, and one "Your questlog has been updated." after his answer; "were" on stage 1: DY's
-- last part; "potion" without a distillate: nothing from the mission; "lion" still An Ancient Feud's. Maeryn on stage
-- 1: her short pointer. Everything put back. Needs 1 bot (run.ps1 -Bots 1 -Seconds 150 cs1_start).
local CS = CurseSpreads
local CST = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/cs_lib.lua")
local L = CS.LINES

-- Yoem's "furniture" (npc/yoem.lua, CipSoft's line: s2ward Edron/Cormaya/Yoem.txt:24)
local FURNITURE = "Well, as you can see, I sell furniture. Ask me for a {trade} if you're interested to see my wares."

local rec, messages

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

local function stage0(bot)
	return CS.stage(bot) == 0, "stage 0"
end

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Maeryn", lines = {
		-- (in Default chat, before "hi": she answered it with her moon story)
		{ "moon", none },
		{ "hi", any, channel = "say" },
		{ "spread", one(L.MaerynAsk, stage0) },
		{ "no", one(L.MaerynNo) },
		{ "The Curse Spreads", one(L.MaerynAsk) },
		{ "grimvale", any },
		{ "yes", none },
		{ "spread", one(L.MaerynAsk) },
		{ "yes", one(L.MaerynYes, stage0) },
		{ "bye", any },
	} },
	{ npc = "Milos", lines = {
		{ "hi", any },
		{ "curse", one(L.M0, stage0) },
		{ "notes", none },
		{ "ingredients", one(L.MNotes) },
		{ "bye", any },
	} },
	{ npc = "Yoem", lines = {
		{ "hi", any },
		{ "curse", one(L.Y0, stage0) },
		{ "lycanthropy", one(L.Y0) },
		{ "were", one(L.Y0) },
		{ "furniture", one(FURNITURE) },
		{ "bye", any },
	} },
	{ npc = "Daniel Steelsoul", lines = {
		{ "hi", any },
		{ "curse", one(L.DQ) },
		{ "no", function(answers, bot)
			return #answers == 0 and CS.stage(bot) == 0, "no answer, stage 0 (" .. table.concat(answers, " | ") .. ")"
		end },
		{ "moon", function(answers, bot)
			messages.clear()
			return one(L.DQ)(answers, bot)
		end },
		-- (the questlog message comes 100 ms after the last part of his answer, part A3. Since D113 every part comes in one
		-- moment 1 s after the line, so the message is due 1.1 s after it, about when this line's check runs, 1.2 s after
		-- it: none or one here, exactly one by the next line's check. Its order after the parts is pa3_questlog's, at the
		-- client: chat G, 2026-10-16)
		{ "yes", one(L.DY, function(bot)
			local none, got = CST.messagesAre(messages, {})
			local single = CST.messagesAre(messages, { CST.QUESTLOG })
			return CS.stage(bot) == CS.STAGE.MILOS and bot:getStorageValue(CS.STARTED) == 1 and (none or single), "stage 1, the Grimvale Quest started, at most the questlog message with his answer " .. got
		end) },
		{ "were", one(L.DY[3], function()
			local ok, got = CST.messagesAre(messages, { CST.QUESTLOG })
			return ok, "one questlog message for the start " .. got
		end) },
		{ "potion", none },
		{ "lion", any },
		{ "no", function(answers)
			return true, "An Ancient Feud's answer, whatever its stage (" .. table.concat(answers, " | ") .. ")"
		end },
		{ "bye", any },
	} },
	{ npc = "Maeryn", lines = {
		{ "hi", any },
		{ "spread", one(L.MaerynPoint) },
		{ "yes", none },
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
	messages = CST.captureMessages(bot)
	local finish = t.done
	t.done = function()
		messages.stop()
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
