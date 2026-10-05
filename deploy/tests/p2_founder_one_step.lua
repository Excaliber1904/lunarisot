-- Astra 02 A-02 and A-06 (owner D79): a Founder pack is claimed and paid out in one statement, and a part refund made
-- before the delivery holds back the refunded share of the Lunari, the website's rule after a delivery
-- (ceil(Lunari x refunded / paid)). Bot Tester 1's account gets two scratch packs (their payments made here, as the
-- website would): a Full Moon-sized pack (2,700 Lunari, 30 days of VIP, no items) part refunded $50 of $99.99 before the
-- launch, and one refunded in full (revoked). Checks: 1,349 Lunari delivered, 1,351 recorded as already taken back
-- (coins_credited 2,700, refund_coins 1,351), the VIP days and VIP days bought added, the ledger and history rows, no
-- second delivery, nothing for the refunded pack. Everything is removed and put back at the end.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 20 p2_founder_one_step
local DAY = 86400

local function one(query, column)
	local resultId = db.storeQuery(query)
	local value = resultId and Result.getNumber(resultId, column) or nil
	if resultId then
		Result.free(resultId)
	end
	return value
end

return function(t)
	local p = Player("Bot Tester 1")
	if not t.check(p ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local accountId = p:getAccountId()
	local now = os.time()
	local coinsBefore = p:getTibiaCoins()
	local vipBefore = one("SELECT `vip_until` FROM `accounts` WHERE `id` = " .. accountId, "vip_until")
	local boughtBefore = one("SELECT `vip_days_bought` FROM `accounts` WHERE `id` = " .. accountId, "vip_days_bought")
	local itemsBefore = p:kv():get(Founder.kvItems)
	local hadOwnRows = one("SELECT COUNT(*) AS `n` FROM `lunaris_founders` WHERE `account_id` = " .. accountId, "n") or 0
	if not t.check(hadOwnRows == 0, "Bot Tester 1's account has no Founder packs of its own (the test adds two)") then
		return t.done()
	end

	local refs = { "LN-T1" .. now, "LN-T2" .. now }
	local function addPack(ref, status, refunded, revoked)
		db.query(string.format("INSERT INTO `lunaris_payments` (`order_ref`, `account_id`, `provider`, `package_id`, `coins`, `amount_cents`, `currency`, `status`, `sandbox`, `refunded_cents`, `created_at`, `updated_at`) VALUES (%s, %d, 'stripe', 'f_fullmoon', 2700, 9999, 'USD', %s, 1, %d, %d, %d)", db.escapeString(ref), accountId, db.escapeString(status), refunded, now, now))
		local paymentId = one("SELECT `id` FROM `lunaris_payments` WHERE `order_ref` = " .. db.escapeString(ref), "id")
		db.query(string.format("INSERT INTO `lunaris_founders` (`account_id`, `payment_id`, `pack`, `name`, `coins`, `vip_days`, `mounts`, `outfits`, `deliver_after`, `revoked`, `created_at`) VALUES (%d, %d, 'f_fullmoon', %s, 2700, 30, '', '', %d, %d, %d)", accountId, paymentId, db.escapeString(revoked and "Test Refunded" or "Test Moon"), now - 60, revoked and 1 or 0, now))
		return paymentId
	end

	local ok, err = pcall(function()
		local partId = addPack(refs[1], "part_refunded", 5000, false)
		local fullId = addPack(refs[2], "refunded", 9999, true)
		p:checkFounderOnLogin()
		local got = p:getTibiaCoins() - coinsBefore
		t.check(got == 1349, string.format("part refunded $50 of $99.99 before the launch: 1,349 of 2,700 Lunari delivered (%d)", got))
		local credited = one("SELECT `coins_credited` FROM `lunaris_payments` WHERE `id` = " .. partId, "coins_credited")
		local taken = one("SELECT `refund_coins` FROM `lunaris_payments` WHERE `id` = " .. partId, "refund_coins")
		t.check(credited == 2700 and taken == 1351, string.format("the payment: coins_credited 2,700 and refund_coins 1,351, so a later full refund takes back what arrived (%s, %s)", tostring(credited), tostring(taken)))
		local vip = one("SELECT `vip_until` FROM `accounts` WHERE `id` = " .. accountId, "vip_until")
		local bought = one("SELECT `vip_days_bought` FROM `accounts` WHERE `id` = " .. accountId, "vip_days_bought")
		t.check(math.abs(vip - (math.max(vipBefore, now) + 30 * DAY)) <= 5 and bought == boughtBefore + 30 and p:isVip(), "30 days of VIP and 30 VIP days bought (loyalty) in the same statement")
		local ledger = one(string.format("SELECT `coins` FROM `lunaris_coin_ledger` WHERE `payment_id` = %d AND `reason` = 'founder' AND `note` LIKE '%%held back%%'", partId), "coins")
		local history = one("SELECT `coin_amount` FROM `store_history` WHERE `account_id` = " .. accountId .. " AND `description` = 'Test Moon Founder Pack' ORDER BY `id` DESC LIMIT 1", "coin_amount")
		t.check(ledger == 1349 and history == 1349, string.format("the ledger and the store history show the 1,349 that arrived (%s, %s)", tostring(ledger), tostring(history)))
		local fullDelivered = one("SELECT `delivered_at` FROM `lunaris_founders` WHERE `payment_id` = " .. fullId, "delivered_at")
		t.check(fullDelivered == 0, "the pack refunded in full is not delivered")
		p:checkFounderOnLogin()
		t.check(p:getTibiaCoins() - coinsBefore == 1349, "a second login delivers nothing twice")
	end)
	t.check(ok, "no script error" .. (ok and "" or (": " .. tostring(err))))

	-- put everything back
	for _, ref in ipairs(refs) do
		local paymentId = one("SELECT `id` FROM `lunaris_payments` WHERE `order_ref` = " .. db.escapeString(ref), "id")
		if paymentId then
			db.query("DELETE FROM `lunaris_founders` WHERE `payment_id` = " .. paymentId)
			db.query("DELETE FROM `lunaris_coin_ledger` WHERE `payment_id` = " .. paymentId)
			db.query("DELETE FROM `lunaris_payments` WHERE `id` = " .. paymentId)
		end
	end
	db.query("DELETE FROM `store_history` WHERE `account_id` = " .. accountId .. " AND `description` = 'Test Moon Founder Pack'")
	db.query("DELETE FROM `coins_transactions` WHERE `account_id` = " .. accountId .. " AND `description` = 'Test Moon Founder Pack'")
	db.query(string.format("UPDATE `accounts` SET `vip_until` = %d, `vip_days_bought` = %d WHERE `id` = %d", vipBefore, boughtBefore, accountId))
	local coins = p:getTibiaCoins()
	if coins > coinsBefore then
		p:removeTibiaCoins(coins - coinsBefore)
	end
	if itemsBefore then
		p:kv():set(Founder.kvItems, itemsBefore)
	else
		p:kv():remove(Founder.kvItems)
	end
	p:checkFounderOnLogin() -- no packs: the Founder mark goes
	p:syncVip(true)
	if Loyalty then
		Loyalty.refreshAccount(accountId)
	end
	t.check(p:getTibiaCoins() == coinsBefore and p:getVipUntil() == vipBefore and p:getFounderName() == nil, "Bot Tester 1's Lunari, VIP time and look are back as before")
	t.done()
end
