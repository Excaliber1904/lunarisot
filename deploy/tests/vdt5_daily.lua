-- Venore Daily Tasks, the 20-hour rule and the bonus (deploy/quests/norman-the-foreman.md, vdt5), with made-up payment
-- times relative to the real os.time(), through Norman's job talk with a stand-in handler: each job paid a minute short
-- of 20 hours ago rests, 20 hours and a second ago it is offered again. The bonus: paid 71,990 s / 36,000 s / 10 s ago
-- and none claimed: ready ("yes" pays it); once claimed: the explanation; paid 72,011 s / 36,000 s / 10 s ago (more
-- than 20 hours apart; the design's 72,001 s would be 71,991 s apart, under 20 hours): the explanation; one job never
-- paid: the explanation. The Quest Log's "again in about N hours" and the Bonus mission. Everything put back. Needs 1
-- bot (run.ps1 -Bots 1 -Seconds 60 vdt5_daily).
local VDT = VenoreDailyTasks
local VDTT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/vdt_lib.lua")
local T = VDT.T
local S = VDT.STORAGE

local EXPLANATION = table.concat({ T["Norman:75"], T["Norman:76"], T["Norman:77"] }, " ")

-- Norman's job talk without Norman: a stand-in handler that records what he would say
local function talk(bot, message, topic)
	local said = {}
	local current = topic or 0
	local handler = {
		getTopic = function()
			return current
		end,
		setTopic = function(_, _, value)
			current = value
		end,
		say = function(_, text)
			said[#said + 1] = type(text) == "table" and table.concat(text, " ") or text
		end,
		parseMessage = function(_, text, info)
			return (text:gsub("|PLAYERNAME|", info[TAG_PLAYERNAME]))
		end,
	}
	VDT.onNorman(handler, nil, bot, message)
	return said[1], current
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local rec = VDTT.record(bot)
	VDTT.reset(bot)

	local ok, err = pcall(function()
		for _, job in ipairs(VDT.JOBS) do
			VDTT.setPaid(bot, { [job.key] = VDT.COOLDOWN - 60 })
			local said = talk(bot, job.words[1])
			t.check(said == VDTT.named(job.resting, bot) and not VDT.canTake(bot, job), job.key .. ": paid 19 h 59 min ago: resting")
			VDTT.setPaid(bot, { [job.key] = VDT.COOLDOWN + 1 })
			local offer, topic = talk(bot, job.words[1])
			local expected = type(job.offer) == "table" and table.concat(job.offer, " ") or job.offer
			t.check(offer == expected and topic == job.index, job.key .. ": paid 20 h and a second ago: offered again")
		end

		-- the bonus
		VDTT.setPaid(bot, { Sabotage = 71990, Maintenance = 36000, Pathfinder = 10 })
		t.check(VDT.bonusLog(bot):find("Your bonus is ready. Ask Norman.", 1, true) ~= nil, "the Bonus mission: ready")
		local exp = bot:getExperience()
		local said = talk(bot, "yes")
		t.check(said == T["Norman:79"] and bot:getExperience() - exp == 250, "71,990 / 36,000 / 10 s ago: the bonus (+250 exp)")
		t.check(talk(bot, "yes") == EXPLANATION, "claimed: the explanation")
		t.check(VDT.bonusLog(bot):find("You got the bonus for these jobs.", 1, true) ~= nil, "the Bonus mission: got it")
		bot:setStorageValue(S.BonusClaimed, -1)
		VDTT.setPaid(bot, { Sabotage = 72011, Maintenance = 36000, Pathfinder = 10 })
		t.check(talk(bot, "yes") == EXPLANATION and not VDT.bonusReady(bot), "72,011 / 36,000 / 10 s ago (more than 20 hours apart): the explanation")
		bot:setStorageValue(S.PathfinderDone, -1)
		bot:setStorageValue(S.Pathfinder, -1)
		VDTT.setPaid(bot, { Sabotage = 100, Maintenance = 50 })
		t.check(talk(bot, "yes") == EXPLANATION, "one job never paid: the explanation")
		t.check(VDT.bonusLog(bot):find("Pathfinder: not paid yet", 1, true) ~= nil, "the Bonus mission: \"Pathfinder: not paid yet\"")

		-- the Quest Log's time left
		VDTT.setPaid(bot, { Sabotage = 2 * 3600 + 10 })
		t.check(VDT.questLog(bot, "Sabotage") == "Norman paid you for this job.\n\nYou can do it again in about 18 hours.", "paid 2 hours ago: \"again in about 18 hours\"")
		VDTT.setPaid(bot, { Maintenance = VDT.COOLDOWN - 600 })
		t.check(VDT.questLog(bot, "Maintenance"):find("in less than an hour", 1, true) ~= nil, "10 minutes left: \"in less than an hour\"")
		VDTT.setPaid(bot, { Pathfinder = VDT.COOLDOWN + 5 })
		t.check(VDT.questLog(bot, "Pathfinder"):find("You can do it again. Ask Norman the Foreman.", 1, true) ~= nil, "the 20 hours over: \"Ask Norman the Foreman.\"")
	end)
	t.check(ok, "no Lua error" .. (ok and "" or (": " .. tostring(err))))

	local fixed = VDTT.restore(bot, rec)
	t.check(VDTT.statsKept(bot, rec), "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
	t.done()
end
