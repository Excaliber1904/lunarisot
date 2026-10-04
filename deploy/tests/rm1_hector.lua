-- Ravenous Madness, Hector the Mentor (deploy/quests/ravenous-madness.md, rm1): TibiaWiki's greeting and "started";
-- level 7 refused; the offer, "no", "quest" = "mission", "yes" (step 1, kills 0, Tibia Tales started, the Quest Log
-- message); his line at every step (2: the door key and step 3; 5: only with the mushroom, which stays); a quest
-- question never reaches the bank and the bank still works (withdraw 1, deposit 1). Bot Tester 1 is put back as it
-- was. Needs 1 bot (run.ps1 -Bots 1 -Seconds 90 rm1_hector).
local RM = RavenousMadness
local RMT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rm_lib.lua")
local L = RM.LINES
local S = RM.STEP

local rec, messages, undoLevel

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

local function joined(lines)
	return table.concat(lines, " ")
end

local function questlogMessage()
	for _, m in ipairs(messages.messages) do
		if m == "Your questlog has been updated." then
			return true
		end
	end
	return false
end

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Hector the Mentor", lines = {
		{ "hi", L.GREETING },
		{ "started", one(L.STARTED, function(bot)
			undoLevel = RMT.fake(bot, "getLevel", 7)
			return true, "now level 7"
		end) },
		{ "mission", one(L.LOW_LEVEL, function(bot)
			undoLevel()
			undoLevel = nil
			return RM.step(bot) == 0, "no step"
		end) },
		{ "mission", joined(L.OFFER) },
		{ "no", one(L.DECLINE, function(bot)
			return RM.step(bot) == 0, "still no step"
		end) },
		{ "quest", joined(L.OFFER) },
		{ "yes", one(L.ACCEPT, function(bot)
			local ok = RM.step(bot) == S.TAKEN and RM.kills(bot) == 0 and bot:getStorageValue(RM.TIBIA_TALES) == 1 and questlogMessage()
			bot:setStorageValue(RM.STORAGE.WolfKills, 7)
			return ok, "step 1, 0 kills, Tibia Tales started, \"Your questlog has been updated.\"; now 7 kills"
		end) },
		{ "mission", one(string.format(L.STEP1, 7), function(bot)
			local log = RM.questLog(bot)
			RM.setStep(bot, S.REPORT)
			return log:find("Rabid wolves slain: 7 of 20", 1, true) ~= nil, "the Quest Log counts 7; now step 2"
		end) },
		{ "mission", one(joined(L.STEP2), function(bot)
			return RM.step(bot) == S.CAUSE and bot:getStorageValue(RM.STORAGE.TrollwutDoor) == 1, "step 3, the door key"
		end) },
		{ "mission", one(L.STEP3, function(bot)
			RM.setStep(bot, S.TROLLWUT)
			return true, "now step 4"
		end) },
		{ "mission", one(L.STEP4, function(bot)
			RM.setStep(bot, S.MUSHROOM)
			return true, "now step 5 without the mushroom"
		end) },
		{ "mission", one(L.STEP5_NONE, function(bot)
			local ok = RM.step(bot) == S.MUSHROOM
			bot:addItem(RM.ITEM.MUSHROOM, 1)
			return ok, "step 5 kept; now with the mushroom"
		end) },
		{ "mission", one(joined(L.STEP5), function(bot)
			return RM.step(bot) == S.BENJAMIN and bot:getItemCount(RM.ITEM.MUSHROOM) == 1, "step 6, the mushroom stays"
		end) },
		{ "mission", one(L.STEP6, function(bot)
			RM.setStep(bot, S.DONE)
			return true, "now step 7"
		end) },
		{ "mission", one(L.STEP7, function(bot)
			RMT.reset(bot, rec.tibiaTales)
			return true, "the quest reset"
		end) },
		-- another word drops his question: a "yes" after it accepts nothing
		{ "mission", joined(L.OFFER) },
		{ "name", "My name is Hector, pleased to meet you, traveller!" },
		{ "yes", function(answers, bot)
			return #answers == 0 and RM.step(bot) == 0, "no answer, no step (" .. table.concat(answers, " | ") .. ")"
		end },
		-- a quest question goes to the quest, not to the bank
		{ "mission", joined(L.OFFER) },
		{ "yes", one(L.ACCEPT, function(bot)
			RMT.reset(bot, rec.tibiaTales)
			return RM.step(bot) == 0, "(the quest's yes) the quest reset"
		end) },
		-- and the bank still answers its own questions
		{ "withdraw 1", "Are you sure you wish to withdraw 1 gold from your bank account?" },
		{ "yes", "Here you are, 1 gold. Please let me know if there is something else I can do for you." },
		{ "deposit 1", "Would you really like to deposit 1 gold?" },
		{ "yes", one("Alright, we have added the amount of 1 gold to your {balance}. You can {withdraw} your money anytime you want to.", function(bot)
			return bot:getBankBalance() == rec.bank + 10 and bot:getMoney() == rec.money, string.format("bank %d (+10 for the test), money %d as before", bot:getBankBalance(), bot:getMoney())
		end) },
		{ "bye", function(answers, bot)
			messages.stop()
			if undoLevel then
				undoLevel()
			end
			bot:setBankBalance(rec.bank)
			local fixed = RMT.restore(bot, rec)
			return #answers == 1 and answers[1] == "Farewell, traveller and take care!", table.concat(answers, " | ") .. " (restored: " .. (fixed == "" and "nothing to fix" or fixed) .. ")"
		end },
	} },
})

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	rec = RMT.record(bot)
	rec.bank, rec.money = bot:getBankBalance(), bot:getMoney()
	-- a known balance for the bank's withdraw/deposit (put back at the end)
	bot:setBankBalance(rec.bank + 10)
	RMT.reset(bot, rec.tibiaTales)
	messages = RMT.captureMessages(bot)
	return dialogue(t)
end
