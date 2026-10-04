-- Goblin Merchant, the 20-hour rule, Task Manager and the Quest Log (deploy/quests/goblin-merchant.md, gm6), with
-- made-up payment times relative to the real os.time(): each task paid a minute short of 20 hours ago rests (Rafzan's
-- "resting" line through his quest talk), 20 hours and a second ago it is offered again. Task Manager: the progress set
-- to 498, two payments award achievement 325, a third does not count further. The Quest Log texts: the counters, the
-- perfume "Next:" line by the gatherer carried, "again in about N hours". Everything put back (the achievement removed,
-- the progress as it was). Needs 1 bot (run.ps1 -Bots 1 -Seconds 60 gm6_daily).
local GM = GoblinMerchant
local GMT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/gm_lib.lua")
local S = GM.STORAGE
local I = GM.ITEM

-- Rafzan's quest talk without Rafzan: a stand-in handler that records what he would say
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
	}
	GM.onRafzan(handler, nil, bot, message)
	return said[1], current
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local rec = GMT.record(bot)
	GMT.reset(bot)

	local ok, err = pcall(function()
		-- the 20-hour rule, each task
		for _, task in ipairs(GM.TASKS) do
			GMT.setPaid(bot, { [task.key] = GM.COOLDOWN - 60 })
			local said = talk(bot, task.words[1])
			t.check(said == GM.OURS.resting and not GM.canTake(bot, task), task.key .. ": paid 19 h 59 min ago: resting")
			GMT.setPaid(bot, { [task.key] = GM.COOLDOWN + 1 })
			local offer, topic = talk(bot, task.words[1])
			local expected = type(task.offer) == "table" and table.concat(task.offer, " ") or task.offer
			t.check(offer == expected and topic == task.index and GM.canTake(bot, task), task.key .. ": paid 20 h and a second ago: offered again")
		end

		-- Task Manager after 500 payments
		local scope = bot:kv():scoped("achievements")
		scope:set("Task Manager-progress", 498)
		local had = bot:hasAchievement(GMT.TASK_MANAGER)
		t.check(not had, "the bot has no Task Manager yet")
		local task = GM.TASK.Kill
		bot:setStorageValue(S.Kill, 2)
		GM.pay(bot, task)
		t.check(scope:get("Task Manager-progress") == 499 and not bot:hasAchievement(GMT.TASK_MANAGER), "the 499th task: no achievement yet")
		bot:setStorageValue(S.Kill, 2)
		GM.pay(bot, task)
		t.check(scope:get("Task Manager-progress") == 500 and bot:hasAchievement(GMT.TASK_MANAGER), "the 500th task: Task Manager")
		bot:setStorageValue(S.Kill, 2)
		GM.pay(bot, task)
		t.check(scope:get("Task Manager-progress") == 500, "a 501st does not count further")

		-- the Quest Log texts
		bot:setStorageValue(S.Advertising, 1)
		bot:setStorageValue(S.AdvertisingSigns, 2)
		t.check(GM.questLog(bot, 1):find("Signs placed: 2 of 3.", 1, true) ~= nil, "Goblin Advertisement: \"Signs placed: 2 of 3.\"")
		bot:setStorageValue(S.Perfume, 1)
		local next = {
			{ nil, "Next: slug slime." },
			{ I.GATHERER_1, "Next: black swamp gas." },
			{ I.GATHERER_2, "Next: a rotworm's fart." },
			{ I.GATHERER_3, "Next: mouldy cheese." },
			{ I.GATHERER_FULL, "Your gatherer is full. Bring it to Rafzan." },
		}
		for _, n in ipairs(next) do
			if n[1] then
				bot:addItem(n[1], 1)
			end
			t.check(GM.questLog(bot, 2):find(n[2], 1, true) ~= nil, "Rattraction: \"" .. n[2] .. "\"")
		end
		bot:setStorageValue(S.Guards, 2)
		t.check(GM.questLog(bot, 3) == "Done. Tell Rafzan in his shop east of Venore.", "a task done: tell Rafzan")
		GMT.setPaid(bot, { Busy = 2 * 3600 + 10 })
		t.check(GM.questLog(bot, 4) == "Rafzan paid you.\n\nYou can do it again in about 18 hours.", "paid 2 hours ago: \"again in about 18 hours\"")
		GMT.setPaid(bot, { Destroy = GM.COOLDOWN - 600 })
		t.check(GM.questLog(bot, 5):find("in less than an hour", 1, true) ~= nil, "10 minutes left: \"in less than an hour\"")
		GMT.setPaid(bot, { Kill = GM.COOLDOWN + 5 })
		t.check(GM.questLog(bot, 6):find("You can do it again. Ask Rafzan.", 1, true) ~= nil, "the 20 hours over: \"Ask Rafzan.\"")
	end)
	t.check(ok, "no Lua error" .. (ok and "" or (": " .. tostring(err))))

	local fixed = GMT.restore(bot, rec)
	t.check(GMT.statsKept(bot, rec) and not bot:hasAchievement(GMT.TASK_MANAGER), "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
	t.done()
end
