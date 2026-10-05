local senders = require("gamestore.senders")
local player = {}

local sendStoreBalanceUpdating = senders.sendStoreBalanceUpdating
local sendShowStoreOffers = senders.sendShowStoreOffers
local sendHomePage = senders.sendHomePage
local openStorePacket = senders.openStore

local function canBuyOffer(self, offer)
	local disabled, disabledReason = 0, ""
	if offer.disabled or not offer.type then
		disabled = 1
	end

	if
		offer.type ~= GameStore.OfferTypes.OFFER_TYPE_NAMECHANGE
		and offer.type ~= GameStore.OfferTypes.OFFER_TYPE_EXPBOOST
		and offer.type ~= GameStore.OfferTypes.OFFER_TYPE_PREYSLOT
		and offer.type ~= GameStore.OfferTypes.OFFER_TYPE_HUNTINGSLOT
		and offer.type ~= GameStore.OfferTypes.OFFER_TYPE_PREYBONUS
		and offer.type ~= GameStore.OfferTypes.OFFER_TYPE_TEMPLE
		and offer.type ~= GameStore.OfferTypes.OFFER_TYPE_SEXCHANGE
		and offer.type ~= GameStore.OfferTypes.OFFER_TYPE_HIRELING_SKILL
		and offer.type ~= GameStore.OfferTypes.OFFER_TYPE_HIRELING_OUTFIT
		and not offer.id
	then
		disabled = 1
	end

	if disabled == 1 and offer.disabledReason then
		-- dynamic disable
		disabledReason = offer.disabledReason
	end

	if disabled ~= 1 then
		if offer.type == GameStore.OfferTypes.OFFER_TYPE_ITEM_UNIQUE then
			local item = self:getItemById(offer.itemtype, true)
			if item then
				disabled = 1
				disabledReason = "You already have a " .. ItemType(item:getId()):getName() .. "."
			end
		-- TibiaOT (Astra 02 A-19): an offer is refused when its whole count does not fit under 5 of a blessing. It was refused
		-- only at 5, and the delivery stops at 5: with 4 of each, the five-set bundle took 650 coins for one set.
		elseif offer.type == GameStore.OfferTypes.OFFER_TYPE_BLESSINGS then
			local count = self:getBlessingCount(offer.blessid)
			if count >= 5 then
				disabled = 1
				disabledReason = "You reached the maximum amount for this blessing."
			elseif count + (offer.count or 1) > 5 then
				disabled = 1
				disabledReason = "You can have at most 5 of this blessing."
			end
		elseif offer.type == GameStore.OfferTypes.OFFER_TYPE_ALLBLESSINGS then
			local hasAnyMaxBlessing, overMax = false, false
			for i = 2, 8 do
				local count = self:getBlessingCount(i)
				if count >= 5 then
					hasAnyMaxBlessing = true
					break
				elseif count + (offer.count or 1) > 5 then
					overMax = true
				end
			end
			if hasAnyMaxBlessing then
				disabled = 1
				disabledReason = "You already have all Blessings."
			elseif overMax then
				disabled = 1
				disabledReason = "You can have at most 5 of each blessing."
			end
		elseif offer.type == GameStore.OfferTypes.OFFER_TYPE_OUTFIT or offer.type == GameStore.OfferTypes.OFFER_TYPE_OUTFIT_ADDON then
			local outfitLookType
			if self:getSex() == PLAYERSEX_MALE then
				outfitLookType = offer.sexId.male
			else
				outfitLookType = offer.sexId.female
			end
			if outfitLookType then
				if offer.type == GameStore.OfferTypes.OFFER_TYPE_OUTFIT and self:hasOutfit(outfitLookType) then
					disabled = 1
					disabledReason = "You already have this outfit."
				elseif offer.type == GameStore.OfferTypes.OFFER_TYPE_OUTFIT_ADDON then
					if self:hasOutfit(outfitLookType) then
						if self:hasOutfit(outfitLookType, offer.addon) then
							disabled = 1
							disabledReason = "You already have this addon."
						end
					else
						disabled = 1
						disabledReason = "You don't have the outfit, you can't buy the addon."
					end
				end
			else
				disabled = 1
				disabledReason = "The offer is fake."
			end
		elseif offer.type == GameStore.OfferTypes.OFFER_TYPE_MOUNT then
			if self:hasMount(offer.id) then
				disabled = 1
				disabledReason = "You already have this mount."
			end
		-- TibiaOT (Astra 02 A-17): refused before the payment when the offer's whole count would pass the limit; the
		-- delivery refused it after the payment and gave the price back
		elseif offer.type == GameStore.OfferTypes.OFFER_TYPE_INSTANT_REWARD_ACCESS then
			local tokens = self:getCollectionTokens()
			if tokens >= GameStore.ItemLimit.INSTANT_REWARD_ACCESS then
				disabled = 1
				disabledReason = "You already have maximum of reward tokens."
			elseif tokens + (offer.count or 1) > GameStore.ItemLimit.INSTANT_REWARD_ACCESS then
				disabled = 1
				disabledReason = "You can own at most " .. GameStore.ItemLimit.INSTANT_REWARD_ACCESS .. " reward tokens."
			end
		elseif offer.type == GameStore.OfferTypes.OFFER_TYPE_PREYBONUS then
			local cards = self:getPreyCards()
			if cards >= GameStore.ItemLimit.PREY_WILDCARD then
				disabled = 1
				disabledReason = "You already have maximum of prey wildcards."
			elseif cards + (offer.count or 1) > GameStore.ItemLimit.PREY_WILDCARD then
				disabled = 1
				disabledReason = "You can own at most " .. GameStore.ItemLimit.PREY_WILDCARD .. " prey wildcards."
			end
		elseif offer.type == GameStore.OfferTypes.OFFER_TYPE_CHARMS then
			if self:charmExpansion() then
				disabled = 1
				disabledReason = "You already have charm expansion."
			end
		elseif offer.type == GameStore.OfferTypes.OFFER_TYPE_HUNTINGSLOT then
			if self:taskHuntingThirdSlot() then
				disabled = 1
				disabledReason = "You already have 3 slots released."
			end
		elseif offer.type == GameStore.OfferTypes.OFFER_TYPE_PREYSLOT then
			if self:preyThirdSlot() then
				disabled = 1
				disabledReason = "You already have 3 slots released."
			end
		elseif offer.type == GameStore.OfferTypes.OFFER_TYPE_EXPBOOST then
			local playerKV = self:kv()
			local purchaseExpCount = playerKV:get(GameStore.Kv.expBoostCount) or 0
			if purchaseExpCount == GameStore.ItemLimit.EXPBOOST then
				disabled = 1
				disabledReason = "You can't buy XP Boost for today."
			end
			if self:getXpBoostTime() > 0 then
				disabled = 1
				disabledReason = "You already have an active XP boost."
			end
		elseif offer.type == GameStore.OfferTypes.OFFER_TYPE_HIRELING then
			if self:getHirelingsCount() >= GameStore.ItemLimit.HIRELING then
				disabled = 1
				disabledReason = "You already have bought the maximum number of allowed hirelings."
			end
		elseif offer.type == GameStore.OfferTypes.OFFER_TYPE_HIRELING_SKILL then
			if self:hasHirelingSkill(GetHirelingSkillNameById(offer.id)) then
				disabled = 1
				disabledReason = "This skill is already unlocked."
			end
			if self:getHirelingsCount() <= 0 then
				disabled = 1
				disabledReason = "You need to have a hireling."
			end
		elseif offer.type == GameStore.OfferTypes.OFFER_TYPE_HIRELING_OUTFIT then
			if self:hasHirelingOutfit(GetHirelingOutfitNameById(offer.id)) then
				disabled = 1
				disabledReason = "This hireling outfit is already unlocked."
			end
			if self:getHirelingsCount() <= 0 then
				disabled = 1
				disabledReason = "You need to have a hireling."
			end
		elseif offer.type == GameStore.OfferTypes.OFFER_TYPE_HIRELING_NAMECHANGE then
			if self:getHirelingsCount() <= 0 then
				disabled = 1
				disabledReason = "You need to have a hireling."
			end
		elseif offer.type == GameStore.OfferTypes.OFFER_TYPE_HIRELING_SEXCHANGE then
			if self:getHirelingsCount() <= 0 then
				disabled = 1
				disabledReason = "You need to have a hireling."
			end
		end
	end

	return { disabled = disabled, disabledReason = disabledReason }
end

local function canReceiveStoreItems(self, offerId, offerCount)
	local inbox = self:getStoreInbox()
	if not inbox then
		return false, "No store inbox found."
	end

	local itemType = ItemType(offerId)
	local slotsNeeded = offerCount or 1
	if itemType and itemType:isStackable() then
		slotsNeeded = math.ceil(slotsNeeded / itemType:getStackSize())
	end

	local inboxItems = inbox:getItems(true)
	local slotsOccupied = #inboxItems
	local maxCapacity = inbox:getMaxCapacity()

	if slotsOccupied + slotsNeeded > maxCapacity then
		local slotsAvailable = maxCapacity - slotsOccupied
		return false, string.format("Not enough free slots in your store inbox. You need %d more slot(s). Currently occupied: %d/%d", slotsNeeded - slotsAvailable, slotsOccupied, maxCapacity)
	end

	-- TibiaOT: no capacity check: the Store inbox weighs nothing for the player (D19, Player.syncStoreInboxCapacity)

	return true, ""
end

local function canRemoveCoins(self, coins)
	return self:getTibiaCoins() >= coins
end

local function removeCoinsBalance(self, coins)
	if self:canRemoveCoins(coins) then
		sendStoreBalanceUpdating(self:getId(), true)
		return self:removeTibiaCoins(coins) == true
	end

	return false
end

local function addCoinsBalance(self, coins, update)
	self:addTibiaCoins(coins)
	if update then
		sendStoreBalanceUpdating(self:getId(), true)
	end
	return true
end

local function canRemoveTransferableCoins(self, coins)
	return self:getTransferableCoins() >= coins
end

local function removeTransferableCoinsBalance(self, coins)
	if self:canRemoveTransferableCoins(coins) then
		sendStoreBalanceUpdating(self:getId(), true)
		return self:removeTransferableCoins(coins) == true
	end

	return false
end

local function addTransferableCoinsBalance(self, coins, update)
	self:addTransferableCoins(coins)
	if update then
		sendStoreBalanceUpdating(self:getId(), true)
	end
	return true
end

local function removeCombinedCoinsBalance(self, coins)
	local removed = self:removeTransferableAndTibiaCoins(coins) == true
	if removed then
		sendStoreBalanceUpdating(self:getId(), true)
	end
	return removed
end

-- TibiaOT: an ordinary offer is paid with any Tibia Coins, the non-transferable ones first (as on real Tibia), so
-- Lunari bought on the website (non-transferable) pay for it. Returns true and what it took of each kind.
local function removeAnyCoinsBalance(self, coins)
	local fromRegular = math.min(self:getTibiaCoins(), coins)
	local fromTransferable = coins - fromRegular
	if fromTransferable > self:getTransferableCoins() then
		return false
	end
	if fromRegular > 0 and self:removeTibiaCoins(fromRegular) ~= true then
		return false
	end
	if fromTransferable > 0 and self:removeTransferableCoins(fromTransferable) ~= true then
		-- the coins taken first go back; TibiaOT (Astra 02 A-32): a give-back the database refused is logged for support
		-- and reported (the fourth value), not taken for done
		if fromRegular > 0 and self:addTibiaCoins(fromRegular) ~= true then
			logger.error("[GameStore] a purchase of {} (account {}) took {} coins and could not give them back: add them by hand", self:getName(), self:getAccountId(), fromRegular)
			return false, nil, nil, true
		end
		return false
	end
	sendStoreBalanceUpdating(self:getId(), true)
	return true, fromRegular, fromTransferable
end

-- TibiaOT: the XP boost price used to be written into the shared offer (offer.price), so after one player's
-- 2nd-5th boost of the day every other player's first boost showed that higher price. Keep it per purchase.
local function expBoostCount(self)
	local count = tonumber(self:kv():get(GameStore.Kv.expBoostCount)) or 0
	if count <= 0 or count > 5 then
		count = 1
	end
	return count
end

-- TibiaOT (Astra 02 A-01): takes the offer's price and returns what it took ({ price, regular, transferable }), or nil
-- when the coins are not there (and true after it when coins were taken that could not be given back: A-32). The Store takes the price before it delivers (a delivery that fails gives exactly this
-- back: refundOffer) and writes the history once the offer arrived (recordOfferPaid): delivering first and charging
-- after kept the goods when the charge failed, e.g. after the coins were spent on the website meanwhile.
local function payForOffer(self, offer)
	local price = offer.price
	if offer.type == GameStore.OfferTypes.OFFER_TYPE_EXPBOOST then
		local priceTable = GameStore.ExpBoostValuesCustom or GameStore.ExpBoostValues
		price = priceTable[expBoostCount(self)] or priceTable[1]
	end
	if not self:canPayForOffer(price, offer.coinType) then
		return nil
	end
	if offer.coinType == GameStore.CoinType.Coin then
		local ok, regular, transferable, lost = removeAnyCoinsBalance(self, price)
		if ok then
			return { price = price, regular = regular, transferable = transferable }
		end
		return nil, lost
	elseif offer.coinType == GameStore.CoinType.Transferable and removeCombinedCoinsBalance(self, price) then
		return { price = price, regular = 0, transferable = price } -- (no catalog offer is paid this way)
	end
	return nil
end

-- gives back what payForOffer took, when the offer could not be delivered. TibiaOT (Astra 02 A-18): false when the
-- database refused it, logged for support to add the coins by hand (it was taken for done); the log names only what
-- did not go back, per kind (A-31: it named both, so support could add a part that had arrived)
local function refundOffer(self, paid)
	local missingRegular, missingTransferable = 0, 0
	if paid.regular > 0 and self:addTibiaCoins(paid.regular) ~= true then
		missingRegular = paid.regular
	end
	if paid.transferable > 0 and self:addTransferableCoins(paid.transferable) ~= true then
		missingTransferable = paid.transferable
	end
	local back = missingRegular == 0 and missingTransferable == 0
	if not back then
		logger.error("[GameStore] could not give back {} coins and {} transferable coins to account {} ({}): add them by hand", missingRegular, missingTransferable, self:getAccountId(), self:getName())
	end
	sendStoreBalanceUpdating(self:getId(), true)
	return back
end

-- the paid offer arrived: the store history entry (and the XP boost's daily count)
local function recordOfferPaid(self, offer, paid, desc)
	if offer.type == GameStore.OfferTypes.OFFER_TYPE_EXPBOOST then
		self:kv():set(GameStore.Kv.expBoostCount, expBoostCount(self) + 1)
	end
	desc = desc and (offer.name .. " (" .. desc .. ")") or offer.name
	GameStore.insertHistory(self:getAccountId(), GameStore.HistoryTypes.HISTORY_TYPE_NONE, desc, paid.price * -1, offer.coinType)
end

-- pays and records in one go, for the offers that charge on their own (name change, hirelings): called after their
-- checks and before the change, which happens only when it returns true
local function makeCoinTransaction(self, offer, desc)
	local paid, lost = payForOffer(self, offer)
	if paid then
		recordOfferPaid(self, offer, paid, desc)
	end
	return paid ~= nil, lost -- (lost: coins taken that could not be given back, Astra 02 A-32)
end

local function canPayForOffer(self, coinsToRemove, coinType)
	if coinType == GameStore.CoinType.Coin then
		-- TibiaOT: any Tibia Coins (non-transferable first, see removeAnyCoinsBalance)
		return ((self:getTransferableCoins() or 0) + (self:getTibiaCoins() or 0)) >= coinsToRemove
	end

	if coinType == GameStore.CoinType.Transferable then
		-- Transferable coin offers can be paid using transferable and regular coins combined
		return ((self:getTransferableCoins() or 0) + (self:getTibiaCoins() or 0)) >= coinsToRemove
	end

	return false
end

local function sendButtonIndication(self, value1, value2)
	local msg = NetworkMessage()
	msg:addByte(0x19)
	msg:addByte(value1)
	msg:addByte(value2)
	msg:sendToPlayer(self)
end

local function toggleSex(self)
	local currentSex = self:getSex()
	local playerOutfit = self:getOutfit()

	playerOutfit.lookAddons = 0
	if currentSex == PLAYERSEX_FEMALE then
		self:setSex(PLAYERSEX_MALE)
		playerOutfit.lookType = 128
	else
		self:setSex(PLAYERSEX_FEMALE)
		playerOutfit.lookType = 136
	end
	self:setOutfit(playerOutfit)
end

local function openStore(self, serviceName)
	local playerId = self:getId()
	openStorePacket(playerId)

	local category = GameStore.Categories and GameStore.Categories[1] or nil

	if serviceName and serviceName:lower() == "home" then
		return sendHomePage(playerId)
	end

	if serviceName and GameStore.getCategoryByName(serviceName) then
		category = GameStore.getCategoryByName(serviceName)
	end

	if category then
		addPlayerEvent(sendShowStoreOffers, 50, playerId, category)
	end
end

player.canBuyOffer = canBuyOffer
player.canReceiveStoreItems = canReceiveStoreItems
player.canRemoveCoins = canRemoveCoins
player.removeCoinsBalance = removeCoinsBalance
player.addCoinsBalance = addCoinsBalance
player.canRemoveTransferableCoins = canRemoveTransferableCoins
player.removeTransferableCoinsBalance = removeTransferableCoinsBalance
player.addTransferableCoinsBalance = addTransferableCoinsBalance
player.makeCoinTransaction = makeCoinTransaction
player.payForOffer = payForOffer
player.refundOffer = refundOffer
player.recordOfferPaid = recordOfferPaid
player.canPayForOffer = canPayForOffer
player.sendButtonIndication = sendButtonIndication
player.toggleSex = toggleSex
player.openStore = openStore

return player
