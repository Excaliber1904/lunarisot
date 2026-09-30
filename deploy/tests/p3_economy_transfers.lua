-- Phase 3 #8a: the big-transfer log (Economy.logTransfer / logTrade in data/libs/systems/economy.lua, the bank
-- transfer in data/libs/functions/player.lua, eventcallbacks/player/tibiaot_trade_log.lua). Bot Tester 1 sends Bot
-- Tester 2 1.5kk and then 100k through the bank (the same call the bank NPCs and !transfer use); then the trade
-- callback with real items: a backpack holding 150 crystal coins for a dragon scale mail, and 200 crystal coins back.
-- Logged: 1kk or more, with who, whom, accounts, IPs and what came back. Cleans up. Needs 2 bots.
local function rows(since)
	local list = {}
	local resultId = db.storeQuery("SELECT `kind`, `from_id`, `from_account`, `to_id`, `to_account`, `amount`, `note`, `from_ip` FROM `lunaris_gold_transfers` WHERE `created_at` >= " .. since .. " ORDER BY `id`")
	if resultId then
		repeat
			list[#list + 1] = { kind = Result.getString(resultId, "kind"), from = Result.getNumber(resultId, "from_id"), fromAccount = Result.getNumber(resultId, "from_account"), to = Result.getNumber(resultId, "to_id"), toAccount = Result.getNumber(resultId, "to_account"), amount = Result.getNumber(resultId, "amount"), note = Result.getString(resultId, "note"), ip = Result.getNumber(resultId, "from_ip") }
		until not Result.next(resultId)
		Result.free(resultId)
	end
	return list
end

return function(t)
	local started = os.time()
	local a, b = Player("Bot Tester 1"), Player("Bot Tester 2")
	if not t.check(a ~= nil and b ~= nil, "Bot Tester 1 and 2 are online") then
		return t.done()
	end
	local aBank, bBank = a:getBankBalance(), b:getBankBalance()
	local created = {}
	local function cleanup()
		local p1, p2 = Player("Bot Tester 1"), Player("Bot Tester 2")
		if p1 then
			p1:setBankBalance(aBank)
		end
		if p2 then
			p2:setBankBalance(bBank)
		end
		for _, item in ipairs(created) do
			item:remove()
		end
		db.query("DELETE FROM `lunaris_gold_transfers` WHERE `created_at` >= " .. (started - 5))
	end
	db.query("DELETE FROM `lunaris_gold_transfers` WHERE `created_at` >= " .. (started - 5))

	-- the bank
	a:setBankBalance(2000000)
	t.check(a:transferMoneyTo("Bot Tester 2", 1500000) and b:getBankBalance() == bBank + 1500000, "Bot Tester 1 transfers 1.5kk to Bot Tester 2 through the bank")
	t.check(a:transferMoneyTo("Bot Tester 2", 100000), "and then 100k")

	-- a trade, as the engine calls it when both have accepted
	local callback
	for _, object in ipairs(t.capture("data/scripts/eventcallbacks/player/tibiaot_trade_log.lua")) do
		if object.kind == "EventCallback" then
			callback = object
		end
	end
	local backpack = Game.createItem(2854, 1)
	backpack:addItem(3043, 100)
	backpack:addItem(3043, 50)
	local armor = Game.createItem(3386, 1)
	local coins = Game.createItem(3043, 100)
	created = { backpack, armor, coins }
	t.check(Economy.goldIn(backpack) == 1500000 and Economy.goldIn(armor) == 0 and Economy.goldIn(nil) == 0, "gold in a traded item: a backpack of 150 crystal coins = 1.5kk, an armor none")
	t.check(Economy.describeItem(backpack) == "a backpack (2 items)" and Economy.describeItem(armor) == "a dragon scale mail" and Economy.describeItem(coins) == "100 crystal coins", "what was traded: " .. Economy.describeItem(backpack) .. " / " .. Economy.describeItem(armor) .. " / " .. Economy.describeItem(coins))
	t.check(callback and callback.playerOnTradeAccept(a, b, backpack, armor) == true, "the trade callback never stops a trade")
	callback.playerOnTradeAccept(a, b, armor, coins) -- Bot Tester 2 pays 1kk for the armor: logged the other way
	callback.playerOnTradeAccept(a, b, armor, armor) -- no gold: nothing

	t.after(1500, function(t)
		local list = rows(started - 5)
		local p1, p2 = Player("Bot Tester 1"), Player("Bot Tester 2")
		t.check(#list == 3, #list .. " transfers logged (the 1.5kk bank transfer, two trades; not the 100k, not the trade without gold)")
		local bank, trade1, trade2 = list[1] or {}, list[2] or {}, list[3] or {}
		t.check(bank.kind == "bank" and bank.from == p1:getGuid() and bank.to == p2:getGuid() and bank.fromAccount == p1:getAccountId() and bank.toAccount == p2:getAccountId() and bank.amount == 1500000 and bank.ip == p1:getIp(), "bank: Bot Tester 1 -> Bot Tester 2, accounts, IP, 1.5kk")
		t.check(trade1.kind == "trade" and trade1.from == p1:getGuid() and trade1.to == p2:getGuid() and trade1.amount == 1500000 and trade1.note == "for a dragon scale mail", "trade: 1.5kk in a backpack " .. tostring(trade1.note))
		t.check(trade2.from == p2:getGuid() and trade2.to == p1:getGuid() and trade2.amount == 1000000 and trade2.note == "for a dragon scale mail", "trade: Bot Tester 2 pays 100 crystal coins for the armor " .. tostring(trade2.note))
		cleanup()
		t.done()
	end)
end
