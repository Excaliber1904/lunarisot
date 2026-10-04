-- Goblin Merchant, Rafzan's quest talk (deploy/quests/goblin-merchant.md, gm1): each of the six task words (and the
-- variants advertisement, guards, destroyed, killing) gives the offer; "no" gets our line; "yes" gives the "yes" line,
-- the tool (3 signs, the gatherer, the guardcatcher, the bottle, the hammer, nothing for Kill), state 1 and the quest in
-- the Quest Log; the word again while running: "not finished"; "yes" with no offer: no answer; every task done (states
-- set to 2 in a check, a full gatherer for Perfume): the report line, exactly the table's experience and gold, state 3,
-- the payment time, the full gatherer taken, one Task Manager step each; then "resting"; another keyword drops an open
-- offer. Everything put back. Needs 1 bot (run.ps1 -Bots 1 -Seconds 150 gm1_rafzan).
local GM = GoblinMerchant
local GMT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/gm_lib.lua")
local T = GM.T
local S = GM.STORAGE

local rec, before

local function one(text, extra)
	return function(answers, bot)
		local ok = #answers == 1 and answers[1] == text
		local detail = table.concat(answers, " | ")
		if extra and bot then
			local good, more = extra(bot)
			ok, detail = ok and good, detail .. " (" .. more .. ")"
		end
		return ok, detail
	end
end

-- a several-message answer arrives joined with spaces (n3_lib)
local function offer(task)
	return type(task.offer) == "table" and table.concat(task.offer, " ") or task.offer
end

local function yes(task)
	return type(task.yes) == "table" and table.concat(task.yes, " ") or task.yes
end

-- the accept: the tool given, state 1, the quest started
local function accepted(task)
	return function(bot)
		local tool = task.tool
		local gotTool = not tool or bot:getItemCount(tool[1]) - rec.items[tool[1]] == tool[2]
		return gotTool and bot:getStorageValue(S[task.key]) == 1 and bot:getStorageValue(S.Questline) == 1, task.key .. ": tool given, state 1, Questline 1"
	end
end

local function progress(bot)
	return bot:kv():scoped("achievements"):get("Task Manager-progress") or 0
end

-- the payment: exactly the table's experience and gold, state 3, paid now, one Task Manager step
local function paid(task)
	return function(bot)
		local exp = bot:getExperience() - before.exp
		local gold = bot:getMoney() - before.money
		local when = bot:getStorageValue(S[task.done])
		local steps = progress(bot) - before.progress
		local ok = exp == task.exp and gold == task.gold and bot:getStorageValue(S[task.key]) == 3 and math.abs(when - os.time()) <= 5 and steps == 1
		local detail = string.format("%s: +%d exp, +%d gold, state %d, Task Manager +%d", task.key, exp, gold, bot:getStorageValue(S[task.key]), steps)
		if task.key == "Perfume" then
			ok = ok and bot:getItemCount(GM.ITEM.GATHERER_FULL) == rec.items[GM.ITEM.GATHERER_FULL]
			detail = detail .. ", the full gatherer taken"
		end
		before = { exp = bot:getExperience(), money = bot:getMoney(), progress = progress(bot) }
		return ok, detail
	end
end

local TK = GM.TASK
local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Rafzan", lines = {
		{ "hi", function(answers)
			return #answers == 1, table.concat(answers, " | ")
		end },
		{ "advertising", one(offer(TK.Advertising)) },
		{ "no", one(GM.OURS.no, function(bot)
			return bot:getStorageValue(S.Advertising) == -1, "nothing taken"
		end) },
		{ "advertisement", one(offer(TK.Advertising)) },
		{ "yes", one(yes(TK.Advertising), accepted(TK.Advertising)) },
		{ "advertising", one(GM.OURS.notFinished) },
		{ "perfume", one(offer(TK.Perfume)) },
		{ "yes", one(yes(TK.Perfume), accepted(TK.Perfume)) },
		{ "guards", one(offer(TK.Guards)) },
		{ "yes", one(yes(TK.Guards), accepted(TK.Guards)) },
		{ "busy", one(offer(TK.Busy)) },
		{ "yes", one(yes(TK.Busy), accepted(TK.Busy)) },
		{ "destroyed", one(offer(TK.Destroy)) },
		{ "yes", one(yes(TK.Destroy), accepted(TK.Destroy)) },
		{ "killing", one(offer(TK.Kill)) },
		{ "yes", one(yes(TK.Kill), accepted(TK.Kill)) },
		{ "perfume", one(GM.OURS.notFinished) },
		-- no open offer: no answer; then every task done (Perfume: a full gatherer carried)
		{ "yes", function(answers, bot)
			for _, task in ipairs(GM.TASKS) do
				if task.key ~= "Perfume" then
					bot:setStorageValue(S[task.key], 2)
				end
			end
			bot:addItem(GM.ITEM.GATHERER_FULL, 1)
			before = { exp = bot:getExperience(), money = bot:getMoney(), progress = progress(bot) }
			return #answers == 0, "no answer (" .. table.concat(answers, " | ") .. "); now all done"
		end },
		{ "advertising", one(T["TW:report"], paid(TK.Advertising)) },
		{ "perfume", one(T["TW:report"], paid(TK.Perfume)) },
		{ "guard", one(T["TW:report"], paid(TK.Guards)) },
		{ "busy", one(T["TW:report"], paid(TK.Busy)) },
		{ "destroy", one(T["TW:report"], paid(TK.Destroy)) },
		{ "kill", one(T["TW:report"], paid(TK.Kill)) },
		{ "advertising", one(GM.OURS.resting, function(bot)
			bot:setStorageValue(S.Advertising, -1) -- free again for the next lines
			return bot:getStorageValue(S.Guards) == 3, "resting; now Advertising free"
		end) },
		-- another keyword drops the open offer
		{ "advertising", one(offer(TK.Advertising)) },
		{ "name", function(answers)
			return #answers == 1 and answers[1] ~= GM.OURS.no, "his name (" .. table.concat(answers, " | ") .. ")"
		end },
		{ "yes", function(answers, bot)
			return #answers == 0 and bot:getStorageValue(S.Advertising) == -1, "the offer was dropped: no answer, nothing taken (" .. table.concat(answers, " | ") .. ")"
		end },
		{ "bye", function(answers)
			return #answers == 1, table.concat(answers, " | ")
		end },
	} },
})

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	rec = GMT.record(bot)
	GMT.reset(bot)
	-- n3_lib ends the test with t.done(): put the bot back first
	local finish = t.done
	t.done = function()
		local b = Player("Bot Tester 1")
		if b then
			local fixed = GMT.restore(b, rec)
			t.check(GMT.statsKept(b, rec), "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
		end
		t.done = finish
		finish()
	end
	return dialogue(t)
end
