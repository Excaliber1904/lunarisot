-- Phase 3 #8a: the big-transfer log (Economy.logTransfer / logTrade in data/libs/systems/economy.lua, the bank
-- transfer in data/libs/functions/player.lua, eventcallbacks/player/tibiaot_trade_log.lua). Bot Tester 1 sends Bot
-- Tester 2 1.5kk and then 100k through the bank (the same call the bank NPCs and !transfer use); then the trade
-- callback with real items in the bots' bags, moved as the engine moves them: a backpack holding 150 crystal coins for a
-- might ring, then a bag of 100 crystal coins for it back; a trade whose items never move logs nothing (the
-- Lua fixes chat, 2026-10-16, finding (182)).
-- Logged: 1kk or more, with who, whom, accounts, IPs and what came back. Cleans up (the items, wherever they are). Needs
-- 2 bots.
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
	-- (the Lua fixes chat, 2026-10-16, finding (182): the rows are written after the transfer, only for a trade that
	-- happened, so the traded items are in the bots' bags and are moved as the engine moves them, right after the
	-- callback; the coins go in bags, which move as themselves: a whole stack moved is a copy, finding (180))
	local backpack = Game.createItem(2854, 1)
	backpack:addItem(3043, 100)
	backpack:addItem(3043, 50)
	local ring = Game.createItem(3048, 1) -- a might ring: light (Bot Tester 2 is level 8)
	local goods = "for " .. Economy.describeItem(ring)
	local bag = Game.createItem(2853, 1)
	bag:addItem(3043, 100)
	local stay = Game.createItem(2854, 1)
	stay:addItem(3043, 100)
	created = { backpack, ring, bag, stay }
	t.check(Economy.goldIn(backpack) == 1500000 and Economy.goldIn(ring) == 0 and Economy.goldIn(nil) == 0, "gold in a traded item: a backpack of 150 crystal coins = 1.5kk, a ring none")
	t.check(Economy.describeItem(backpack) == "a backpack (2 items)" and Economy.describeItem(ring) == "a might ring" and Economy.describeItem(bag) == "a bag (1 item)", "what was traded: " .. Economy.describeItem(backpack) .. " / " .. Economy.describeItem(ring) .. " / " .. Economy.describeItem(bag))
	local r1, r2, r3, r4 = a:addItemEx(backpack), b:addItemEx(ring), b:addItemEx(bag), a:addItemEx(stay)
	local held = r1 == RETURNVALUE_NOERROR and r2 == RETURNVALUE_NOERROR and r3 == RETURNVALUE_NOERROR and r4 == RETURNVALUE_NOERROR
	if not t.check(held, string.format("the traded items are in the bots' bags (answers %s, %s, %s, %s; free capacity %d, %d oz)", tostring(r1), tostring(r2), tostring(r3), tostring(r4), a:getFreeCapacity() / 100, b:getFreeCapacity() / 100)) then
		cleanup()
		return t.done()
	end
	-- a trade that happens: Bot Tester 1's backpack of 1.5kk for Bot Tester 2's ring
	t.check(callback and callback.playerOnTradeAccept(a, b, backpack, ring) == true, "the trade callback never stops a trade")
	t.check(backpack:moveTo(b) and ring:moveTo(a), "the engine's transfer: the backpack to Bot Tester 2, the ring to Bot Tester 1")
	t.after(300, function(t)
		local p1, p2 = Player("Bot Tester 1"), Player("Bot Tester 2")
		-- a trade that happens the other way: Bot Tester 2 pays a bag of 1kk for the ring
		callback.playerOnTradeAccept(p1, p2, ring, bag)
		t.check(ring:moveTo(p2) and bag:moveTo(p1), "the engine's transfer: the ring back, the bag of 1kk to Bot Tester 1")
		-- a trade whose transfer fails (nothing moves): no row
		callback.playerOnTradeAccept(p1, p2, stay, ring)
		callback.playerOnTradeAccept(p1, p2, ring, ring) -- no gold: no row
		t.after(1500, function(t)
			local list = rows(started - 5)
			local q1, q2 = Player("Bot Tester 1"), Player("Bot Tester 2")
			t.check(#list == 3, #list .. " transfers logged (the 1.5kk bank transfer, two trades that happened; not the 100k, not the trades that did not happen)")
			local bank, trade1, trade2 = list[1] or {}, list[2] or {}, list[3] or {}
			t.check(bank.kind == "bank" and bank.from == q1:getGuid() and bank.to == q2:getGuid() and bank.fromAccount == q1:getAccountId() and bank.toAccount == q2:getAccountId() and bank.amount == 1500000 and bank.ip == q1:getIp(), "bank: Bot Tester 1 -> Bot Tester 2, accounts, IP, 1.5kk")
			t.check(trade1.kind == "trade" and trade1.from == q1:getGuid() and trade1.to == q2:getGuid() and trade1.amount == 1500000 and trade1.note == goods, "trade: 1.5kk in a backpack " .. tostring(trade1.note))
			t.check(trade2.from == q2:getGuid() and trade2.to == q1:getGuid() and trade2.amount == 1000000 and trade2.note == goods, "trade: Bot Tester 2 pays a bag of 100 crystal coins for the ring " .. tostring(trade2.note))
			cleanup()
			t.done()
		end)
	end)
end
