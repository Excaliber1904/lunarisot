-- The Store's Instant Reward Access as real Tibia (the reward wall chat, 2026-10-07; owner D98 (2); TibiaWiki "Instant
-- Reward Access"): 30 uses for 100 coins (it was 1 use for 100), at most 90 a character. The offer is read from its
-- catalog file (the Store builds its catalog at the server's start, so the file is what the next start sells); it is
-- checked before a payment at 60 and at 61 uses (the count stubbed), and added to Bot Tester 3 through the Store's own
-- delivery (GameStore.processInstantRewardAccess); the bot's uses are put back. Server 2.
-- Run: run.ps1 -Server 2 -Bots 3 -Seconds 20 rw_ira_store
return function(t)
	local p = Player("Bot Tester 3")
	if not t.check(p ~= nil, "Bot Tester 3 is online") then
		return t.done()
	end
	local T = GameStore.OfferTypes
	local category = dofile("data/modules/scripts/gamestore/catalog/extras_usefull_things.lua")
	local offer
	for _, o in ipairs(category.offers or {}) do
		if o.type == T.OFFER_TYPE_INSTANT_REWARD_ACCESS then
			offer = o
		end
	end
	if not t.check(offer ~= nil, "the Store's catalog has the Instant Reward Access") then
		return t.done()
	end
	t.check(offer.count == 30 and offer.price == 100, "30 uses for 100 coins (" .. tostring(offer.count) .. " for " .. tostring(offer.price) .. ")")

	-- before the payment: the whole count must fit under 90
	local realGet = Player.getCollectionTokens
	local tokens = 60
	local ok, err = pcall(function()
		Player.getCollectionTokens = function(self)
			if self:getId() == p:getId() then
				return tokens
			end
			return realGet(self)
		end
		local fits = p:canBuyOffer(offer)
		tokens = 61
		local tooMany = p:canBuyOffer(offer)
		Player.getCollectionTokens = realGet
		t.check(fits.disabled == 0 and tooMany.disabled == 1 and tooMany.disabledReason == "You can own at most 90 reward tokens.",
			"at 60 uses it can be bought, at 61 it is refused before the payment (" .. tostring(tooMany.disabledReason) .. ")")
	end)
	Player.getCollectionTokens = realGet
	if not ok then
		t.check(false, "error: " .. tostring(err))
	end

	-- the Store's delivery adds the offer's count
	local key = DailyReward.storages.collectionTokens
	local saved = p:getStorageValue(key)
	local before = p:getCollectionTokens()
	local delivered, deliveryError = pcall(GameStore.processInstantRewardAccess, p, offer.count)
	local after = p:getCollectionTokens()
	p:setStorageValue(key, saved)
	t.check(delivered and after == before + 30, "a purchase gives 30 uses (" .. before .. " -> " .. after .. (delivered and "" or ", " .. tostring(deliveryError)) .. ")")
	t.check(p:getStorageValue(key) == saved, "Bot Tester 3's uses are put back")
	t.done()
end
