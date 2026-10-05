-- Venore Daily Tasks, Norman the Foreman (deploy/quests/norman-the-foreman.md, vdt1), in place: "job"; each offer and
-- "no"; each offer and "yes" (the can, the kit and the stone given, states 1, the quest in the Quest Log); "still busy"
-- for each, the maintenance line naming the central, northern and southern site by the machines done; a lost can and
-- a lost stone given again (nothing given twice); every job done (states set to 2 in a check): the three "paid" lines
-- (the pathfinder one with the bot's name), +250 experience and +250 gold each, states 3, paid now; "no" to the bonus
-- question; "yes": the bonus (+250/+250); "yes" again and "bonus" + "yes": the explanation; the three "resting" lines.
-- Everything put back. Needs 1 bot (run.ps1 -Bots 1 -Seconds 150 vdt1_norman).
local VDT = VenoreDailyTasks
local VDTT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/vdt_lib.lua")
local T = VDT.T
local S = VDT.STORAGE
local I = VDT.ITEM
local J = VDT.JOB

local rec, before

local function text(value)
	return type(value) == "table" and table.concat(value, " ") or value
end

local function one(expected, extra)
	return function(answers, bot)
		local want = bot and VDTT.named(text(expected), bot) or text(expected)
		local ok = #answers == 1 and answers[1] == want
		local detail = table.concat(answers, " | ")
		if extra and bot then
			local good, more = extra(bot)
			ok, detail = ok and good, detail .. " (" .. more .. ")"
		end
		return ok, detail
	end
end

local function busyLine(word)
	return (J.Maintenance.busy:gsub("the central production site", "the " .. word .. " production site"))
end

local function count(bot, id)
	return bot:getItemCount(id) - rec.items[id]
end

local function paid(job)
	return function(bot)
		local exp, gold = bot:getExperience() - before.exp, bot:getMoney() - before.money
		before = { exp = bot:getExperience(), money = bot:getMoney() }
		return exp == 250 and gold == 250 and bot:getStorageValue(S[job.key]) == 3 and math.abs(bot:getStorageValue(S[job.done]) - os.time()) <= 5, string.format("%s: +%d exp, +%d gold, state 3, paid now", job.key, exp, gold)
	end
end

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Norman The Foreman", lines = {
		{ "hi", function(answers)
			return #answers == 1, table.concat(answers, " | ")
		end },
		{ "job", one({ T["Norman:32"], T["Norman:33"] }) },
		{ "sabotage", one(J.Sabotage.offer) },
		{ "no", one(J.Sabotage.no) },
		{ "maintenance", one(J.Maintenance.offer) },
		{ "no", one(J.Maintenance.no) },
		{ "pathfinder", one(J.Pathfinder.offer) },
		{ "no", one(J.Pathfinder.no, function(bot)
			return bot:getStorageValue(S.Sabotage) == -1 and bot:getStorageValue(S.Maintenance) == -1 and bot:getStorageValue(S.Pathfinder) == -1, "nothing taken"
		end) },
		{ "sabotage", one(J.Sabotage.offer) },
		{ "yes", one(J.Sabotage.yes, function(bot)
			return bot:getStorageValue(S.Sabotage) == 1 and bot:getStorageValue(S.SabotageKills) == 0 and bot:getStorageValue(S.Questline) == 1, "state 1, 0 kills, Questline 1"
		end) },
		{ "maintenance", one(J.Maintenance.offer) },
		{ "yes", one(J.Maintenance.yes, function(bot)
			return bot:getStorageValue(S.Maintenance) == 1 and bot:getItemCount(I.CAN) >= 1 and count(bot, I.CAN) <= 1, "state 1, a can (only if none was carried)"
		end) },
		{ "pathfinder", one(J.Pathfinder.offer) },
		{ "yes", one(J.Pathfinder.yes, function(bot)
			return bot:getStorageValue(S.Pathfinder) == 1 and bot:getItemCount(I.KIT) >= 1 and bot:getItemCount(I.STONE) >= 1, "state 1, the kit and the stone"
		end) },
		{ "sabotage", one(J.Sabotage.busy) },
		{ "maintenance", one(busyLine("central"), function(bot)
			bot:setStorageValue(S.MaintenanceMachines, 8 + 16 + 32) -- the central site done
			return true, "now the central site done"
		end) },
		{ "maintenance", one(busyLine("northern"), function(bot)
			bot:setStorageValue(S.MaintenanceMachines, 8 + 16 + 32 + 1 + 2 + 4) -- and the northern
			local can = bot:getItemCount(I.CAN)
			bot:removeItem(I.CAN, can) -- the can lost
			return true, "now the northern site done too, the can lost"
		end) },
		{ "maintenance", one(busyLine("southern"), function(bot)
			return bot:getItemCount(I.CAN) == 1, "a new can"
		end) },
		{ "maintenance", one(busyLine("southern"), function(bot)
			local stones = bot:getItemCount(I.STONE)
			bot:removeItem(I.STONE, stones) -- the stone lost
			return bot:getItemCount(I.CAN) == 1, "no second can; now the stone lost"
		end) },
		{ "pathfinder", one(J.Pathfinder.busy, function(bot)
			local ok = bot:getItemCount(I.STONE) == 1 and bot:getItemCount(I.KIT) == math.max(1, rec.items[I.KIT])
			bot:removeItem(I.KIT, bot:getItemCount(I.KIT)) -- now the kit lost
			return ok, "the stone given again, no second kit; now the kit lost"
		end) },
		{ "pathfinder", one(J.Pathfinder.busy, function(bot)
			local kits = bot:getItemCount(I.KIT)
			-- everything done (states 2) for the payments
			for _, job in ipairs(VDT.JOBS) do
				bot:setStorageValue(S[job.key], 2)
			end
			before = { exp = bot:getExperience(), money = bot:getMoney() }
			return kits == 1 and bot:getItemCount(I.STONE) == 1, "the kit given again, no second stone; now all done"
		end) },
		{ "sabotage", one(J.Sabotage.paid, paid(J.Sabotage)) },
		{ "no", one(T["Norman:51"]) },
		{ "maintenance", one(J.Maintenance.paid, paid(J.Maintenance)) },
		{ "pathfinder", one(J.Pathfinder.paid, paid(J.Pathfinder)) },
		{ "yes", one(T["Norman:79"], function(bot)
			local exp, gold = bot:getExperience() - before.exp, bot:getMoney() - before.money
			before = { exp = bot:getExperience(), money = bot:getMoney() }
			return exp == 250 and gold == 250 and math.abs(bot:getStorageValue(S.BonusClaimed) - os.time()) <= 5, string.format("the bonus: +%d exp, +%d gold", exp, gold)
		end) },
		{ "yes", one({ T["Norman:75"], T["Norman:76"], T["Norman:77"] }, function(bot)
			return bot:getExperience() == before.exp, "no second bonus"
		end) },
		{ "bonus", one(T["TW:bonus"]) },
		{ "yes", one({ T["Norman:75"], T["Norman:76"], T["Norman:77"] }) },
		{ "sabotage", one(J.Sabotage.resting) },
		{ "maintenance", one(J.Maintenance.resting) },
		{ "pathfinder", one(J.Pathfinder.resting) },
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
	rec = VDTT.record(bot)
	VDTT.reset(bot)
	local finish = t.done
	t.done = function()
		local b = Player("Bot Tester 1")
		if b then
			local fixed = VDTT.restore(b, rec)
			t.check(VDTT.statsKept(b, rec), "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
		end
		t.done = finish
		finish()
	end
	return dialogue(t)
end
