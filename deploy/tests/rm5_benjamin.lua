-- Ravenous Madness, Benjamin (deploy/quests/ravenous-madness.md, rm5): his greeting unchanged; at step 5 "mushroom" is
-- no quest word; at step 6 with the mushroom "mushroom" / "hector" -> his question, "no" -> his line (the mushroom
-- stays), "yes" -> the mushroom taken, step 7, the Quest Log message; at step 6 without it "yes" -> his line; "job"
-- and "measurements" (Postman Missions) unchanged. Bot Tester 1 is put back. Needs 1 bot
-- (run.ps1 -Bots 1 -Seconds 60 rm5_benjamin).
local RM = RavenousMadness
local RMT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rm_lib.lua")
local L = RM.LINES
local S = RM.STEP

local rec, messages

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

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Benjamin", lines = {
		{ "hi", "Hello. How may I help you Bot Tester 1? Ask me for a {trade} if you want to buy something. I can also explain the {mail} system." },
		{ "mushroom", function(answers, bot)
			RM.setStep(bot, S.BENJAMIN)
			bot:addItem(RM.ITEM.MUSHROOM, 1)
			return #answers == 0, "step 5: no answer (" .. table.concat(answers, " | ") .. "); now step 6 with the mushroom"
		end },
		{ "mushroom", L.BENJAMIN_ASK },
		{ "no", one(L.BENJAMIN_NO, function(bot)
			return RM.step(bot) == S.BENJAMIN and bot:getItemCount(RM.ITEM.MUSHROOM) == 1, "still step 6, the mushroom kept"
		end) },
		-- another word drops his question: a "yes" after it sends nothing
		{ "mushroom", L.BENJAMIN_ASK },
		{ "job", "I'm working here at the post office. If you have questions about the Royal Tibia Mail System or the depots, ask me." },
		{ "yes", function(answers, bot)
			return #answers == 0 and RM.step(bot) == S.BENJAMIN and bot:getItemCount(RM.ITEM.MUSHROOM) == 1, "no answer, still step 6, the mushroom kept (" .. table.concat(answers, " | ") .. ")"
		end },
		{ "hector", function(answers, bot)
			messages.clear()
			return #answers == 1 and answers[1] == L.BENJAMIN_ASK, table.concat(answers, " | ")
		end },
		{ "yes", one(L.BENJAMIN_SENT, function(bot)
			local updated = table.contains(messages.messages, "Your questlog has been updated.")
			local ok = RM.step(bot) == S.DONE and bot:getItemCount(RM.ITEM.MUSHROOM) == 0 and updated
			RM.setStep(bot, S.BENJAMIN)
			return ok, "step 7, the mushroom taken, the Quest Log message; now step 6 without it"
		end) },
		{ "mushroom", L.BENJAMIN_ASK },
		{ "yes", one(L.BENJAMIN_NONE, function(bot)
			return RM.step(bot) == S.BENJAMIN, "still step 6"
		end) },
		{ "yes", false },
		{ "job", "I'm working here at the post office. If you have questions about the Royal Tibia Mail System or the depots, ask me." },
		{ "measurements", "..." },
		{ "bye", function(answers, bot)
			messages.stop()
			bot:setStorageValue(Storage.Quest.U7_24.ThePostmanMissions.Mission07, rec.postman)
			local fixed = RMT.restore(bot, rec)
			return #answers == 1 and answers[1] == "It was a pleasure to help you.", table.concat(answers, " | ") .. " (restored: " .. (fixed == "" and "nothing to fix" or fixed) .. ")"
		end },
	} },
})

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	rec = RMT.record(bot)
	-- "measurements" moves the Postman Missions on for a player on that mission: not for the bot during the test
	rec.postman = bot:getStorageValue(Storage.Quest.U7_24.ThePostmanMissions.Mission07)
	bot:setStorageValue(Storage.Quest.U7_24.ThePostmanMissions.Mission07, -1)
	RMT.reset(bot, rec.tibiaTales)
	RM.setStep(bot, S.MUSHROOM)
	messages = RMT.captureMessages(bot)
	return dialogue(t)
end
