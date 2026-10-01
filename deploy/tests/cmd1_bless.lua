-- Phase 6 finding (command bugs): !bless (data/libs/systems/blessing.lua Blessings.BuyAllBlesses) charged the Twist of
-- Fate but never gave it, so every !bless charged it again. Now on our Optional PvP (no-pvp) world the Twist of Fate is
-- neither sold nor charged (D13, as the store), and on a PvP world (world 2) it is charged once and given. Checks the
-- gold before and after and every blessing, through the real !bless handler on "Bot Tester 1" (moved to its temple;
-- blessings, bank and carried gold put back afterwards). Needs 1 bot.
local ALL = { 1, 2, 3, 4, 5, 6, 7, 8 }

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local handler
	for _, object in ipairs(t.capture("data/scripts/talkactions/player/bless.lua")) do
		if object.args[1] == "!bless" then
			handler = object.onSay
		end
	end
	if not t.check(handler ~= nil, "the !bless handler is loaded") then
		return t.done()
	end

	local saved = { bank = bot:getBankBalance(), money = bot:getMoney(), blessings = {} }
	for _, id in ipairs(ALL) do
		saved.blessings[id] = bot:getBlessingCount(id)
	end
	bot:teleportTo(bot:getTown():getTemplePosition())

	local cancels = {}
	local realCancel, realWorldType = Player.sendCancelMessage, Game.getWorldType
	Player.sendCancelMessage = function(self, text, ...)
		if self:getId() == bot:getId() then
			cancels[#cancels + 1] = text
		end
		return realCancel(self, text, ...)
	end
	local function clear()
		for _, id in ipairs(ALL) do
			local n = bot:getBlessingCount(id)
			if n > 0 then
				bot:removeBlessing(id, n)
			end
		end
	end
	local function wealth()
		return bot:getMoney() + bot:getBankBalance()
	end
	local function bless()
		cancels = {}
		handler(bot, "!bless", "")
		return cancels[#cancels] or ""
	end
	local function missingRegular()
		local missing = {}
		for id = 2, 8 do
			if not bot:hasBlessing(id) then
				missing[#missing + 1] = id
			end
		end
		return #missing == 0 and "none" or table.concat(missing, ", ")
	end

	local ok, err = pcall(function()
		local level = bot:getLevel()
		local regular = 0
		for id = 2, 8 do
			regular = regular + Blessings.getBlessingCost(level, true, id >= 7)
		end
		local tof = Blessings.getPvpBlessingCost(level, true)
		t.log(string.format("level %d: the 7 blessings cost %d, the Twist of Fate %d", level, regular, tof))

		-- 1) our world: Optional PvP
		t.check(Game.getWorldType() == WORLD_TYPE_NO_PVP, "the world is Optional PvP (no-pvp)")
		clear()
		bot:setBankBalance(regular + tof + 5000)
		local before = wealth()
		local answer = bless()
		t.check(before - wealth() == regular, string.format("Optional PvP: !bless charges the 7 blessings only (%d gold; paid %d)", regular, before - wealth()))
		t.check(missingRegular() == "none", "Optional PvP: blessings 2-8 given (missing: " .. missingRegular() .. ")")
		t.check(not bot:hasBlessing(1), "Optional PvP: no Twist of Fate (it can never help here)")
		t.check(answer == string.format("You received the remaining 7 blesses for a total of %d gold.", regular), 'Optional PvP answer: "' .. answer .. '"')
		before = wealth()
		answer = bless()
		t.check(wealth() == before and answer == "You are already blessed.", 'Optional PvP, second !bless: nothing charged, "' .. answer .. '"')

		-- 2) a PvP world (world 2 later): the Twist of Fate is charged once and given
		Game.getWorldType = function()
			return WORLD_TYPE_PVP
		end
		clear()
		bot:setBankBalance(regular + tof + 5000)
		before = wealth()
		answer = bless()
		t.check(before - wealth() == regular + tof, string.format("PvP: !bless charges the 7 blessings and the Twist of Fate (%d gold; paid %d)", regular + tof, before - wealth()))
		t.check(bot:hasBlessing(1), "PvP: the Twist of Fate is given")
		t.check(missingRegular() == "none", "PvP: blessings 2-8 given (missing: " .. missingRegular() .. ")")
		t.check(answer == string.format("You received the remaining 8 blesses for a total of %d gold.", regular + tof), 'PvP answer: "' .. answer .. '"')
		before = wealth()
		answer = bless()
		t.check(wealth() == before and answer == "You are already blessed.", 'PvP, second !bless: nothing charged again (the old bug charged the Twist of Fate every time), "' .. answer .. '"')
		Game.getWorldType = realWorldType

		-- 3) not enough gold: nothing charged, nothing given
		clear()
		bot:removeMoney(bot:getMoney())
		bot:setBankBalance(regular - 1)
		before = wealth()
		answer = bless()
		local any = false
		for _, id in ipairs(ALL) do
			any = any or bot:hasBlessing(id)
		end
		t.check(wealth() == before and not any, "not enough gold: nothing charged, no blessing given")
		t.check(answer == string.format("You don't have enough money. You need %d to buy all blesses.", regular), 'not enough gold answer: "' .. answer .. '"')
	end)
	Game.getWorldType = realWorldType
	Player.sendCancelMessage = realCancel
	clear()
	for id, n in pairs(saved.blessings) do
		if n > 0 then
			bot:addBlessing(id, n)
		end
	end
	-- carried gold the test spent goes back through the bank, so the bot ends with the same total
	bot:setBankBalance(saved.bank + math.max(0, saved.money - bot:getMoney()))
	if not ok then
		t.check(false, "Lua error: " .. tostring(err))
	end
	t.done()
end
