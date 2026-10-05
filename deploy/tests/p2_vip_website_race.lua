-- Astra 02 A-03: VIP bought in the game right after VIP bought on the website keeps both. The game kept the account's
-- VIP time in a cache (up to a minute old) and wrote "cached time + days" back, which erased the website's days.
-- Bot Tester 1: 30 days (cached), the website adds 90 (as Payments::buyVip does, in the database only), the in-game
-- purchase adds 30: 150 days, not 60. Then the same through the real store purchase (30 Days of VIP). Its VIP time,
-- coins and VIP looks are put back at the end.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 20 p2_vip_website_race
local DAY = 86400

local function dbVipUntil(accountId)
	local resultId = db.storeQuery("SELECT `vip_until` FROM `accounts` WHERE `id` = " .. accountId)
	local value = resultId and Result.getNumber(resultId, "vip_until") or -1
	if resultId then
		Result.free(resultId)
	end
	return value
end

local function dbVipDaysBought(accountId)
	local resultId = db.storeQuery("SELECT `vip_days_bought` FROM `accounts` WHERE `id` = " .. accountId)
	local value = resultId and Result.getNumber(resultId, "vip_days_bought") or -1
	if resultId then
		Result.free(resultId)
	end
	return value
end

local function websiteAddsVip(accountId, days)
	-- Payments::buyVip's own statement
	db.query(string.format("UPDATE `accounts` SET `vip_until` = GREATEST(`vip_until`, UNIX_TIMESTAMP()) + %d WHERE `id` = %d", days * DAY, accountId))
end

return function(t)
	local p = Player("Bot Tester 1")
	if not t.check(p ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local accountId = p:getAccountId()
	local originalUntil = dbVipUntil(accountId)
	local originalBought = dbVipDaysBought(accountId) -- the store purchase counts for loyalty (D78)
	local hadFlag = p:kv():scoped("account"):get("vip-system") or false
	local originalCoins, originalTransferable = p:getTibiaCoins(), p:getTransferableCoins()

	local ok, err = pcall(function()
		-- 1. the direct call
		local now = os.time()
		p:setVipUntil(now + 30 * DAY)
		t.check(p:getVipDays() == 30, "start: 30 days of VIP, in the game's cache (" .. p:getVipDays() .. ")")
		websiteAddsVip(accountId, 90)
		t.check(p:getVipDays() == 30, "the website added 90 days the cache has not seen yet (cache: " .. p:getVipDays() .. ")")
		p:addVipDays(30)
		local saved = dbVipUntil(accountId)
		t.check(math.abs(saved - (now + 150 * DAY)) <= 5, string.format("database: 150 days after the in-game 30 (%.2f days)", (saved - now) / DAY))
		t.check(p:getVipDays() == 150, "the game shows 150 days too (" .. p:getVipDays() .. ")")
		t.check(not p.setEngineVipUntil or p:getEngineVipUntil() == saved, "the engine's copy of the VIP time follows")

		-- 2. the real store purchase (30 Days of VIP for 300 Lunari)
		local offer = GameStore.getCategoryByName("VIP Shop").offers[1]
		now = os.time()
		p:setVipUntil(now + 10 * DAY)
		websiteAddsVip(accountId, 30)
		if p:getTransferableCoins() > 0 then
			p:removeTransferableCoins(p:getTransferableCoins())
		end
		if p:getTibiaCoins() < offer.price then
			p:addTibiaCoins(offer.price - p:getTibiaCoins())
		end
		p:kv():set(GameStore.Kv.purchaseCooldown, 0)
		parseBuyStoreOffer(p:getId(), {
			getU32 = function()
				return offer.id
			end,
			getByte = function()
				return 0
			end,
		})
		saved = dbVipUntil(accountId)
		t.check(math.abs(saved - (now + 70 * DAY)) <= 5, string.format("store purchase: 10 + 30 (website) + 30 (store) = 70 days (%.2f days)", (saved - now) / DAY))
	end)
	t.check(ok, "no script error" .. (ok and "" or (": " .. tostring(err))))

	-- put everything back
	db.query(string.format("UPDATE `accounts` SET `vip_days_bought` = %d WHERE `id` = %d", originalBought, accountId))
	if Loyalty then
		Loyalty.refreshAccount(accountId)
	end
	p:setVipUntil(originalUntil)
	if not hadFlag and p:kv():scoped("account"):get("vip-system") then
		p:onRemoveVip()
	end
	p:syncVip(true)
	local transferable = p:getTransferableCoins()
	if transferable > originalTransferable then
		p:removeTransferableCoins(transferable - originalTransferable)
	elseif transferable < originalTransferable then
		p:addTransferableCoins(originalTransferable - transferable)
	end
	local coins = p:getTibiaCoins()
	if coins > originalCoins then
		p:removeTibiaCoins(coins - originalCoins)
	elseif coins < originalCoins then
		p:addTibiaCoins(originalCoins - coins)
	end
	t.check(dbVipUntil(accountId) == originalUntil and dbVipDaysBought(accountId) == originalBought and p:getTibiaCoins() == originalCoins, "Bot Tester 1's VIP time, VIP days bought and Lunari are back as before")
	t.done()
end
