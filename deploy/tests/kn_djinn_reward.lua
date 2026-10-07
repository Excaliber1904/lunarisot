-- Killing in the Name of... (P0-C2, quest lane 2, 2026-10-07; truth sheet deploy/quests/truth/killing-in-the-name-of.md):
-- Malor's and Gabel's task rewards reach a hunter whose bags hold nothing more. Bot Tester 1 with no free capacity
-- hands in the blue djinn task to Malor (as an Efreet ally) and the green djinn task to Gabel (as a Marid ally): each
-- 5,000 gold goes to the bank with "5000 gold coins transferred to your bank." (player:addMoney alone adds only the
-- coins that fit: the gold was lost; LAUNCH-PLAN finding (77), lesson L45). The NPCs come to the bot (qw_lib bring).
-- Puts back: the djinn and task keys, the capacity, the gold, the bank, the experience.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 150 kn_djinn_reward (lane 2: -Server 2)
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local DW = Storage.Quest.U7_4.DjinnWar
local K = Storage.Quest.U8_5.KillingInTheNameOf
local KEYS = { DW.Faction.EfreetDoor, DW.Faction.MaridDoor, DW.Faction.Greeting, DW.EfreetFaction.Mission03, DW.MaridFaction.Mission03, K.BlueDjinnTask, K.GreenDjinnTask }

local saved

local function act(label, fn)
	return { label = label, act = fn }
end

local function has(text)
	return function(answers)
		for _, a in ipairs(answers) do
			if a:find(text, 1, true) then
				return true, a:sub(1, 100)
			end
		end
		return false, "expected one containing " .. text .. "; got " .. (#answers == 0 and "(nothing)" or table.concat(answers, " | "):sub(1, 300))
	end
end

local function set(bot, list)
	for key, v in pairs(list) do
		bot:setStorageValue(key, v)
	end
end

return function(t)
	local steps = {
		act("an Efreet ally, the blue djinn task done, no free capacity", function(t, bot)
			set(bot, { [DW.Faction.EfreetDoor] = 1, [DW.Faction.MaridDoor] = -1, [DW.Faction.Greeting] = 0, [DW.EfreetFaction.Mission03] = 3, [K.BlueDjinnTask] = 2 })
			-- (setCapacity sets the base; gear, conditions and the wheel come on top: af13_stump's way to 0 oz free)
			bot:setCapacity(saved.base - bot:getFreeCapacity())
			saved.goldBefore, saved.bankBefore = bot:getMoney(), bot:getBankBalance()
			t.check(bot:getFreeCapacity() <= 0, string.format("no free capacity (%d oz)", bot:getFreeCapacity() / 100))
		end),
		{ npc = "Malor", say = "hi", expect = nil },
		{ npc = "Malor", say = "task", expect = has("You've met Fahim the Wise?") },
		act("Malor's 5,000 gold", function(t, bot)
			t.check(bot:getStorageValue(K.BlueDjinnTask) == 3, "the blue djinn task handed in")
			t.check(bot:getBankBalance() - saved.bankBefore == 5000 and bot:getMoney() == saved.goldBefore, string.format("Malor's 5,000 gold went to the bank (bank %+d, carried %+d)", bot:getBankBalance() - saved.bankBefore, bot:getMoney() - saved.goldBefore))
			set(bot, { [DW.Faction.EfreetDoor] = -1, [DW.Faction.MaridDoor] = 1, [DW.MaridFaction.Mission03] = 3, [K.GreenDjinnTask] = 2 })
			saved.goldBefore, saved.bankBefore = bot:getMoney(), bot:getBankBalance()
		end),
		{ npc = "Gabel", say = "hi", expect = nil },
		{ npc = "Gabel", say = "task", expect = has("So you've been there and faced Merikh the Slaughterer!") },
		act("Gabel's 5,000 gold", function(t, bot)
			t.check(bot:getStorageValue(K.GreenDjinnTask) == 3, "the green djinn task handed in")
			t.check(bot:getBankBalance() - saved.bankBefore == 5000 and bot:getMoney() == saved.goldBefore, string.format("Gabel's 5,000 gold went to the bank (bank %+d, carried %+d)", bot:getBankBalance() - saved.bankBefore, bot:getMoney() - saved.goldBefore))
		end),
	}

	QW.run(t, {
		bring = true,
		npcs = { Malor = Position(33044, 32621, 1), Gabel = Position(33102, 32520, 1) },
		setup = function(t, bot)
			saved = { keys = {}, capacity = bot:getCapacity(), money = bot:getMoney(), bank = bot:getBankBalance(), exp = bot:getExperience() }
			for _, key in ipairs(KEYS) do
				saved.keys[key] = bot:getStorageValue(key)
			end
			bot:setCapacity(0)
			saved.base = saved.capacity - bot:getCapacity()
			bot:setCapacity(saved.base)
		end,
		finish = function(t, bot)
			local fixed = {}
			for key, v in pairs(saved.keys) do
				bot:setStorageValue(key, v)
			end
			if saved.base then
				bot:setCapacity(saved.base)
			end
			if bot:getCapacity() ~= saved.capacity then
				fixed[#fixed + 1] = string.format("capacity %d, was %d", bot:getCapacity(), saved.capacity)
			end
			local money = bot:getMoney()
			if money > saved.money then
				bot:removeMoney(money - saved.money)
			elseif money < saved.money then
				bot:addMoney(saved.money - money)
			end
			if bot:getBankBalance() ~= saved.bank then
				fixed[#fixed + 1] = string.format("bank %+d", saved.bank - bot:getBankBalance())
				bot:setBankBalance(saved.bank)
			end
			local extra = bot:getExperience() - saved.exp
			if extra > 0 then
				bot:removeExperience(extra)
				fixed[#fixed + 1] = extra .. " experience"
			end
			t.log("put back: " .. (#fixed == 0 and "nothing else" or table.concat(fixed, ", ")))
		end,
		steps = steps,
	})
end
