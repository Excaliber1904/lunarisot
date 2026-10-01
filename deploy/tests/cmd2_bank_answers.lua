-- Phase 6 finding (command bugs): the answers of !withdraw and !transfer (data/scripts/talkactions/player/bank.lua).
-- !withdraw said the full amount when only part of the coins fit (the engine puts the rest back in the bank) and "You
-- don't have enough money" when none fit; !transfer answered "You don't have enough money" to every refusal. Runs the
-- real handlers on Bot Tester 1 and 2 (capacity squeezed to force a partial withdrawal; balances, carried gold,
-- capacity and towns put back afterwards). Needs 2 bots.
return function(t)
	local handlers = {}
	for _, object in ipairs(t.capture("data/scripts/talkactions/player/bank.lua")) do
		handlers[object.args[1]] = object.onSay
	end
	local b1, b2 = Player("Bot Tester 1"), Player("Bot Tester 2")
	if not t.check(b1 ~= nil and b2 ~= nil, "Bot Tester 1 and 2 are online") then
		return t.done()
	end
	t.check(configKeys.MIN_TOWN_ID_TO_BANK_TRANSFER_FROM_MAIN ~= nil, "Lua knows the config key minTownIdToBankTransferFromMain")

	local saved = { bank1 = b1:getBankBalance(), bank2 = b2:getBankBalance(), money1 = b1:getMoney(), town2 = b2:getTown():getId() }
	local total = b1:getCapacity()
	b1:setCapacity(0)
	local baseCapacity = total - b1:getCapacity()
	b1:setCapacity(baseCapacity)

	local messages = {}
	local realText = Player.sendTextMessage
	Player.sendTextMessage = function(self, kind, text, ...)
		if self:getId() == b1:getId() then
			messages[#messages + 1] = text
		end
		return realText(self, kind, text, ...)
	end
	local function say(words, param)
		messages = {}
		handlers[words](b1, words, param)
		return messages[#messages] or "", messages
	end
	local capacityNow = baseCapacity
	local function setFreeCapacity(free)
		capacityNow = capacityNow - (b1:getFreeCapacity() - free)
		b1:setCapacity(capacityNow)
	end

	local offlineName, offlineTown
	local ok, err = pcall(function()
		-- !withdraw: not enough in the bank
		b1:setBankBalance(50)
		local answer = say("!withdraw", "100")
		t.check(answer == "There is not enough gold on your account. Your balance is 50 gold." and b1:getBankBalance() == 50, '!withdraw 100 with 50 in the bank: "' .. answer .. '"')

		-- !withdraw: only the crystal coin fits (room for one coin's weight), the platinum coin goes back
		b1:setBankBalance(20100)
		local money = b1:getMoney()
		setFreeCapacity(15)
		-- (the engine also tells the client "Only 10000 of 10100 gold coins were delivered ... <reason>"; that message
		-- goes straight from C++ to the client, so Lua cannot see it here)
		answer = say("!withdraw", "10100")
		t.check(b1:getMoney() - money == 10000 and b1:getBankBalance() == 10100, string.format("!withdraw 10100 with room for one coin: 10000 delivered, bank 10100 (carried +%d, bank %d)", b1:getMoney() - money, b1:getBankBalance()))
		t.check(answer == "You have withdrawn 10,000 gold coins. The other 100 stay in the bank.", '!withdraw partial: "' .. answer .. '"')

		-- !withdraw: nothing fits
		money = b1:getMoney()
		setFreeCapacity(5)
		answer = say("!withdraw", "100")
		t.check(answer == "No gold was withdrawn." and b1:getMoney() == money and b1:getBankBalance() == 10100, string.format('!withdraw 100 with no room (free capacity %d): "%s"', b1:getFreeCapacity(), answer))
		b1:setCapacity(baseCapacity)
		capacityNow = baseCapacity

		-- !withdraw: the normal case still answers the full amount
		money = b1:getMoney()
		answer = say("!withdraw", "100")
		t.check(answer == "You have withdrawn 100 gold coins." and b1:getMoney() == money + 100 and b1:getBankBalance() == 10000, '!withdraw 100: "' .. answer .. '"')

		-- !transfer refusals
		answer = say("!transfer", "Bot Tester 1, 100")
		t.check(answer == "You can't transfer gold to yourself." and b1:getBankBalance() == 10000, '!transfer to yourself: "' .. answer .. '"')
		answer = say("!transfer", "Bot Tester 2, 20000")
		t.check(answer == "There is not enough gold on your account. Your balance is 10,000 gold.", '!transfer more than the balance: "' .. answer .. '"')
		if Game.getNormalizedPlayerName("Rook Sample") then
			answer = say("!transfer", "Rook Sample, 100")
			t.check(answer == "A player with name Rook Sample does not exist." and b1:getBankBalance() == 10000, '!transfer to a Sample character: "' .. answer .. '"')
		end
		answer = say("!transfer", "Nobody Named Like This, 100")
		t.check(answer == "A player with name Nobody Named Like This does not exist.", '!transfer to nobody: "' .. answer .. '"')
		b2:setTown(Town(3))
		answer = say("!transfer", "Bot Tester 2, 100")
		t.check(answer == "You can't transfer gold to Bot Tester 2. Gold can't move between Rookgaard or Dawnport and the main continent." and b1:getBankBalance() == 10000 and b2:getBankBalance() == saved.bank2, '!transfer to a Rookgaard player (online): "' .. answer .. '"')
		b2:setTown(Town(saved.town2))

		-- an offline character in Rookgaard (read from the database)
		local resultId = db.storeQuery("SELECT `name`, `town_id` FROM `players` WHERE `name` LIKE 'Bot Tester %' ORDER BY `id` DESC LIMIT 1")
		if resultId then
			offlineName, offlineTown = Result.getString(resultId, "name"), Result.getNumber(resultId, "town_id")
			Result.free(resultId)
		end
		if offlineName and not Player(offlineName) then
			db.query("UPDATE `players` SET `town_id` = 3 WHERE `name` = " .. db.escapeString(offlineName))
			answer = say("!transfer", offlineName .. ", 100")
			t.check(answer == "You can't transfer gold to " .. offlineName .. ". Gold can't move between Rookgaard or Dawnport and the main continent.", "!transfer to a Rookgaard player (offline, " .. offlineName .. '): "' .. answer .. '"')
			db.query("UPDATE `players` SET `town_id` = " .. offlineTown .. " WHERE `name` = " .. db.escapeString(offlineName))
			offlineName = nil
		else
			t.log("no offline Bot Tester to try an offline Rookgaard player")
		end

		-- !transfer that works
		local bank2 = b2:getBankBalance()
		answer = say("!transfer", "Bot Tester 2, 100")
		t.check(answer == "You have transferred 100 gold coins to Bot Tester 2." and b1:getBankBalance() == 9900 and b2:getBankBalance() == bank2 + 100, '!transfer 100 to Bot Tester 2: "' .. answer .. '"')
	end)
	Player.sendTextMessage = realText
	if offlineName then
		db.query("UPDATE `players` SET `town_id` = " .. offlineTown .. " WHERE `name` = " .. db.escapeString(offlineName))
	end
	b1:setCapacity(baseCapacity)
	b2:setTown(Town(saved.town2))
	b2:setBankBalance(saved.bank2)
	local extra = b1:getMoney() - saved.money1
	if extra > 0 then
		b1:removeMoney(extra)
	end
	b1:setBankBalance(saved.bank1 + math.max(0, -extra))
	if not ok then
		t.check(false, "Lua error: " .. tostring(err))
	end
	t.done()
end
