local senders = require("gamestore.senders")
local purchases = {}

local sendStorePurchaseSuccessful = senders.sendStorePurchaseSuccessful
local sendRequestPurchaseData = senders.sendRequestPurchaseData
local sendUpdatedStoreBalances = senders.sendUpdatedStoreBalances

-- TibiaOT (Astra 02 A-32): coins were taken and the database refused to give them back (logged for support)
local COINS_NOT_BACK = "Your purchase failed and your coins could not be given back yet. Please contact support."

-- TibiaOT (Astra 02 B-08): what part of an offer arrived before a later piece failed is taken back, as the price is
-- given back (the player kept it). Each piece is its own item (stacks are added without stacking onto ones already
-- there), so removing them is exact; one that can't be removed is logged for support.
local function takeBackDelivered(player, delivered)
	for i = #delivered, 1, -1 do
		local item = delivered[i]
		local id, count = item:getId(), item:getCount()
		if not item:remove() then
			logger.error("[GameStore] could not take back {}x item {} from the Store inbox of {} after a failed purchase", count, id, player:getName())
		end
	end
end

local function processItemPurchase(player, offerId, offerCount, movable, setOwner)
	local canReceive, errorMsg = player:canReceiveStoreItems(offerId, offerCount)
	if not canReceive then
		return error({ code = 0, message = errorMsg })
	end

	local inbox = player:getStoreInbox()
	local batchUpdate
	if inbox then
		batchUpdate = BatchUpdate(player)
		batchUpdate:add(inbox)
	end

	local delivered = {}
	for t = 1, offerCount do
		-- TibiaOT: a failed delivery was ignored, so the purchase went on and charged the coins
		local item = player:addItemStoreInbox(offerId, 1, movable, setOwner)
		if not item then
			takeBackDelivered(player, delivered)
			if batchUpdate then
				batchUpdate:delete()
			end
			return error({ code = 0, message = "The item could not be delivered. Your purchase has been cancelled." })
		end
		delivered[#delivered + 1] = item
	end

	if batchUpdate then
		batchUpdate:delete()
	end
end

local function processChargesPurchase(player, offerId, name, charges, movable, setOwner)
	local canReceive, errorMsg = player:canReceiveStoreItems(offerId, 1)
	if not canReceive then
		return error({ code = 0, message = errorMsg })
	end

	-- TibiaOT: a failed delivery (e.g. an offer without charges) was ignored, so the coins were still charged
	if not player:addItemStoreInbox(offerId, charges, movable, setOwner) then
		return error({ code = 0, message = "The item could not be delivered. Your purchase has been cancelled." })
	end
end

local function processSingleBlessingPurchase(player, blessId, count)
	player:addBlessing(blessId, count)
end

local function processAllBlessingsPurchase(player, count)
	local twistOfFateCount = player:getBlessingCount(1)

	if twistOfFateCount == 0 then
		player:addBlessing(1, count)
	elseif twistOfFateCount > 0 and twistOfFateCount < 5 then
		player:addBlessing(1, 5 - twistOfFateCount)
	end

	for i = 2, 8 do
		local currentCount = player:getBlessingCount(i)
		if currentCount < 5 then
			player:addBlessing(i, math.min(count, 5 - currentCount))
		end
	end
end

local function processInstantRewardAccess(player, offerCount)
	local limit = GameStore.ItemLimit.INSTANT_REWARD_ACCESS
	if player:getCollectionTokens() + offerCount >= limit + 1 then
		return error({ code = 1, message = "You cannot own more than " .. limit .. " reward tokens." })
	end
	player:setCollectionTokens(player:getCollectionTokens() + offerCount)
end

local function processCharmsPurchase(player)
	player:charmExpansion(true)
end

local function processPremiumPurchase(player, offerId)
	-- TibiaOT: with LunarisOT VIP these offers sell VIP time (data/libs/systems/vip.lua), not premium days (free)
	if VipPerks and VipPerks.enabled then
		-- TibiaOT (Astra 02 A-18): VIP that could not be added (the database refused it) cancels the purchase, which gives
		-- the price back; it counted as bought. The days count for loyalty (D78) in the same update (true).
		if not player:addVipDays(offerId - 3000, true) then
			return error({ code = 0, message = "Your VIP time could not be added. Your purchase has been cancelled." })
		end
		player:onAddVip(offerId - 3000)
		return
	end
	player:addPremiumDays(offerId - 3000)
	if configManager.getBoolean(configKeys.VIP_SYSTEM_ENABLED) then
		player:onAddVip(offerId - 3000)
	end
end

local function processStackablePurchase(player, offerId, offerCount, offerName, movable, setOwner)
	local canReceive, errorMsg = player:canReceiveStoreItems(offerId, offerCount)
	if not canReceive then
		return error({ code = 0, message = errorMsg })
	end

	local iType = ItemType(offerId)
	if not iType then
		return nil
	end

	local inbox = player:getStoreInbox()
	if inbox then
		local batchUpdate = BatchUpdate(player)
		batchUpdate:add(inbox)

		local stackSize = iType:getStackSize()
		local remainingCount = offerCount
		local delivered = {}
		while remainingCount > 0 do
			local countToAdd = math.min(remainingCount, stackSize)
			-- TibiaOT (Astra 02 B-08): never stacked onto a stack already in the inbox (each stack stays the purchase's
			-- own, so a later failure takes back exactly what arrived; it also kept non-movable Store stacks from merging
			-- into movable ones before they got their Store mark)
			local inboxItem = inbox:addItem(offerId, countToAdd, INDEX_WHEREEVER, FLAG_IGNOREAUTOSTACK)
			if inboxItem then
				delivered[#delivered + 1] = inboxItem
				if not movable then
					inboxItem:setAttribute(ITEM_ATTRIBUTE_STORE, systemTime())
				end
			else
				takeBackDelivered(player, delivered)
				batchUpdate:delete()
				return error({ code = 0, message = "Error adding item to store inbox." })
			end
			remainingCount = remainingCount - countToAdd
		end

		batchUpdate:delete()
	end
end

local function processHouseRelatedPurchase(player, offer)
	local function isCaskItem(itemId)
		return (itemId >= ITEM_HEALTH_CASK_START and itemId <= ITEM_HEALTH_CASK_END) or (itemId >= ITEM_MANA_CASK_START and itemId <= ITEM_MANA_CASK_END) or (itemId >= ITEM_SPIRIT_CASK_START and itemId <= ITEM_SPIRIT_CASK_END)
	end

	local itemIds = offer.itemtype
	if type(itemIds) ~= "table" then
		itemIds = { itemIds }
	end

	-- TibiaOT: this checked room for "item id #itemIds" (1 or 2) instead of the kits the offer delivers, and a kit
	-- that did not fit was skipped while the coins were still charged. Check every kit; cancel if one fails.
	local kitsNeeded = 0
	for _, itemId in ipairs(itemIds) do
		kitsNeeded = kitsNeeded + (isCaskItem(itemId) and 1 or (offer.count or 1))
	end
	local canReceive, errorMsg = player:canReceiveStoreItems(ITEM_DECORATION_KIT, kitsNeeded)
	if not canReceive then
		return error({ code = 0, message = errorMsg })
	end

	local inbox = player:getStoreInbox()
	if inbox then
		local batchUpdate = BatchUpdate(player)
		batchUpdate:add(inbox)

		local added = {}
		local function failDelivery()
			for _, kit in ipairs(added) do
				kit:remove()
			end
			batchUpdate:delete()
			return error({ code = 0, message = "The item could not be delivered. Your purchase has been cancelled." })
		end

		for _, itemId in ipairs(itemIds) do
			if isCaskItem(itemId) then
				local decoKit = inbox:addItem(ITEM_DECORATION_KIT, 1)
				if not decoKit then
					return failDelivery()
				end
				added[#added + 1] = decoKit
				if decoKit then
					decoKit:setAttribute(ITEM_ATTRIBUTE_DESCRIPTION, "You bought this item in the Store.\nUnwrap it in your own house to create a <" .. ItemType(itemId):getName() .. ">.")
					decoKit:setCustomAttribute("unWrapId", itemId)
					decoKit:setAttribute(ITEM_ATTRIBUTE_DATE, offer.count)

					if not offer.movable then
						decoKit:setAttribute(ITEM_ATTRIBUTE_STORE, systemTime())
					end
				end
			else
				for i = 1, offer.count or 1 do
					local decoKit = inbox:addItem(ITEM_DECORATION_KIT, 1)
					if not decoKit then
						return failDelivery()
					end
					added[#added + 1] = decoKit
					if decoKit then
						decoKit:setAttribute(ITEM_ATTRIBUTE_DESCRIPTION, "You bought this item in the Store.\nUnwrap it in your own house to create a <" .. ItemType(itemId):getName() .. ">.")
						decoKit:setCustomAttribute("unWrapId", itemId)

						if not offer.movable then
							decoKit:setAttribute(ITEM_ATTRIBUTE_STORE, systemTime())
						end
					end
				end
			end
		end

		batchUpdate:delete()
	end
end

local function processOutfitPurchase(player, offerSexIdTable, addon)
	local looktype
	local _addon = addon and addon or 0

	if player:getSex() == PLAYERSEX_MALE then
		looktype = offerSexIdTable.male
	elseif player:getSex() == PLAYERSEX_FEMALE then
		looktype = offerSexIdTable.female
	end

	if not looktype then
		return error({ code = 0, message = "This outfit seems not to suit your sex, we are sorry for that!" })
	elseif (not player:hasOutfit(looktype, 0)) and (_addon == 1 or _addon == 2) then
		return error({ code = 0, message = "You must own the outfit before you can buy its addon." })
	elseif player:hasOutfit(looktype, _addon) then
		return error({ code = 0, message = "You already own this outfit." })
	else
		if not player:addOutfitAddon(looktype, _addon) or not player:hasOutfit(looktype, _addon) then
			error({ code = 0, message = "There has been an issue with your outfit purchase. Your purchase has been cancelled." })
		else
			player:addOutfitAddon(offerSexIdTable.male, _addon)
			player:addOutfitAddon(offerSexIdTable.female, _addon)
		end
	end
end

local function processMountPurchase(player, offerId)
	if player:hasMount(offerId) then
		return error({ code = 0, message = "You already own this mount." })
	end

	player:addMount(offerId)
end

local function processNameChangePurchase(player, offer, productType, newName)
	if productType == GameStore.ClientOfferTypes.CLIENT_STORE_OFFER_NAMECHANGE then
		local tile = Tile(player:getPosition())
		if tile then
			if not tile:hasFlag(TILESTATE_PROTECTIONZONE) then
				return error({ code = 1, message = "You can change name only in Protection Zone." })
			end
		end

		newName = newName:lower():trim():gsub("(%l)(%w*)", function(a, b)
			return string.upper(a) .. b
		end)

		-- TibiaOT (D77): the website's rules and words, in its order (Create Character checks the name, then whether it
		-- is taken); the player decides the staff exception
		local result = GameStore.canChangeToName(newName, player)
		if not result.ability then
			return error({ code = 1, message = result.reason })
		end

		-- LunarisOT (the Lua fixes chat, 2026-10-16; the quality backlog chat's (1), L17): the players table, as the
		-- website asks it (the column's collation ignores case). Game.getNormalizedPlayerName(name, true) loaded an
		-- offline player of that name, and for every free name the engine logged "Result is nullptr" as an [error].
		-- (COUNT(*) always has a row, so a failed query is not taken for a free name)
		local resultId = db.storeQuery("SELECT COUNT(*) AS `n` FROM `players` WHERE `name` = " .. db.escapeString(newName))
		if not resultId then
			return error({ code = 1, message = "The name could not be checked. Please try again later." })
		end
		local taken = Result.getNumber(resultId, "n") > 0
		Result.free(resultId)
		if taken then
			return error({ code = 1, message = "A character with this name already exists. Please pick another one." })
		end

		local namelockReason = player:kv():get("namelock")
		local message
		if not namelockReason then
			-- TibiaOT (Astra 02 A-01): the name changed even when this payment failed
			local paid, lost = player:makeCoinTransaction(offer)
			if not paid then
				return error({ code = 1, message = lost and COINS_NOT_BACK or "You don't have enough coins. Your purchase has been cancelled." })
			end
			message = string.format("You have purchased %s for %d coins.", offer.name, offer.price)
		else
			message = "Your character has been renamed successfully."
		end
		addPlayerEvent(sendStorePurchaseSuccessful, 500, player:getId(), message)

		-- TibiaOT (D77): the name it leaves stays reserved, 90 days for other characters, for good after a namelock
		GameStore.reserveOldName(player:getName(), player:getGuid(), namelockReason and "namelock" or "rename")
		player:changeName(newName)
	else
		return addPlayerEvent(sendRequestPurchaseData, 250, player:getId(), offer.id, GameStore.ClientOfferTypes.CLIENT_STORE_OFFER_NAMECHANGE)
	end
end

local function processSexChangePurchase(player)
	player:toggleSex()
end

local function processExpBoostPurchase(player)
	local currentXpBoostTime = player:getXpBoostTime()
	player:setXpBoostPercent(50)
	player:setXpBoostTime(currentXpBoostTime + 3600)
end

local function processPreyThirdSlot(player)
	if player:preyThirdSlot() then
		return error({ code = 1, message = "You already have unlocked all prey slots." })
	end
	player:preyThirdSlot(true)
end

local function processTaskHuntingThirdSlot(player)
	if player:taskHuntingThirdSlot() then
		return error({ code = 1, message = "You already have unlocked all task hunting slots." })
	end
	player:taskHuntingThirdSlot(true)
end

local function processPreyBonusReroll(player, offerCount)
	local limit = GameStore.ItemLimit.PREY_WILDCARD
	if player:getPreyCards() + offerCount >= limit + 1 then
		return error({ code = 1, message = "You cannot own more than " .. limit .. " prey wildcards." })
	end
	player:addPreyCards(offerCount)
end

local function processTempleTeleportPurchase(player)
	-- LunarisOT (the reward wall chat, 2026-10-08; TibiaWiki "Temple Teleport"): not in a no-logout zone, nor with a
	-- battle sign or a protection zone block. It was refused only in a fight out of a protection zone: a no-logout boss
	-- room or arena let a player out for 15 coins. A teleport that does not happen (on the temple square itself, or one
	-- the engine refuses) is refused too: its coins were taken for nothing. (Real Tibia also refuses it close to the home
	-- temple; how close, no source says: tracker.)
	local tile = player:getTile()
	if not tile or tile:hasFlag(TILESTATE_NOLOGOUT) then
		return error({ code = 0, message = "You can't use temple teleport here!" })
	end
	local inFight = player:isPzLocked() or player:getCondition(CONDITION_INFIGHT, CONDITIONID_DEFAULT)
	if inFight then
		return error({ code = 0, message = "You can't use temple teleport in fight!" })
	end

	local town = player:getTown()
	local temple = town and town:getTemplePosition()
	if not temple or not player:teleportTo(temple) then
		return error({ code = 0, message = "You can't use temple teleport here!" })
	end
	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have been teleported to your hometown.")
	-- LunarisOT (P0-C2): Rashid does not take a scarab cheese carried by a temple teleport (TibiaWiki, The Travelling
	-- Trader Quest; lib/quests/the_travelling_trader.lua)
	if TravellingTrader then
		TravellingTrader.spoilCarriedCheese(player)
	end
end

local function processHirelingPurchase(player, offer, productType, hirelingName, chosenSex)
	if player:getClient().version < 1200 then
		return error({ code = 1, message = "You cannot buy hirelings on client 10, please relog on client 12 and try again." })
	end

	if productType == GameStore.ClientOfferTypes.CLIENT_STORE_OFFER_HIRELING then
		local result = GameStore.canUseHirelingName(hirelingName, player) -- TibiaOT (D77): the website's name rules
		if not result.ability then
			return error({ code = 1, message = result.reason })
		end

		hirelingName = hirelingName:lower():gsub("(%l)(%w*)", function(a, b)
			return string.upper(a) .. b
		end)

		-- TibiaOT (Astra 02 A-01): paid first (the lamp was given even when the payment failed), and given back if the
		-- lamp can't be delivered
		local paid, lost = player:payForOffer(offer)
		if not paid then
			return error({ code = 1, message = lost and COINS_NOT_BACK or "You don't have enough coins. Your purchase has been cancelled." })
		end
		local hireling = player:addNewHireling(hirelingName, chosenSex)
		if not hireling then
			-- (Astra 02 A-32: a give-back the database refused said "try again later" with the coins gone)
			local back = player:refundOffer(paid)
			return error({ code = 1, message = back and "Error delivering your hireling lamp, try again later." or "Error delivering your hireling lamp, and your coins could not be given back yet. Please contact support." })
		end

		player:recordOfferPaid(offer, paid, hirelingName)
		local message = "You have successfully bought " .. hirelingName
		player:createTransactionSummary(offer.type, 1)
		return addPlayerEvent(sendStorePurchaseSuccessful, 650, player:getId(), message)
		-- If not, we ask him to do!
	else
		if player:getHirelingsCount() >= GameStore.ItemLimit.HIRELING then
			return error({ code = 1, message = "You cannot have more than " .. GameStore.ItemLimit.HIRELING .. " hirelings." })
		end
		-- TODO: Use the correct dialog (byte 0xDB) on client 1205+
		-- for compatibility, request name using the change name dialog
		return addPlayerEvent(sendRequestPurchaseData, 250, player:getId(), offer.id, GameStore.ClientOfferTypes.CLIENT_STORE_OFFER_HIRELING)
	end
end

-- LunarisOT (the Lua fixes chat, 2026-10-16; engine chat M's finding (187)): a paid change to a hireling goes to the
-- database right away: its row (Hireling:save, the whole row from memory, where the hireling lives) and the player
-- (the lamp's words). Hireling:save answers false when the database refused it: then SaveHirelings tries again (at the
-- shutdown, /save and /reload), and the log says so.
local function saveHirelingChange(player, hireling)
	if not hireling:save() then
		logger.error("[GameStore] the paid change to hireling {} (id {}) of {} could not be saved yet; SaveHirelings tries again (the shutdown, /save, /reload)", hireling:getName(), hireling:getId(), player:getName())
	end
	player:save()
end

-- Hireling Helpers
local function HandleHirelingNameChange(playerId, offer, newHirelingName)
	local player = Player(playerId)
	if not player then
		return
	end

	local functionCallback = function(playerIdInFunction, data, hireling)
		local playerInFunction = Player(playerIdInFunction)
		if not playerInFunction then
			return
		end

		if not hireling then
			return playerInFunction:showInfoModal("Error", "Your must select a hireling.")
		end

		if hireling.active > 0 then
			return playerInFunction:showInfoModal("Error", "Your hireling must be inside his/her lamp.")
		end

		-- TibiaOT (Astra 02 A-01): paid before the name changes. The name changed first, so a player who spent the coins
		-- while this window was open (on the website, say) got the new name for free.
		local oldName = hireling.name
		local paid, lost = playerInFunction:makeCoinTransaction(data.offer, oldName .. " to " .. data.newHirelingName)
		if not paid then
			return playerInFunction:showInfoModal("Error", lost and COINS_NOT_BACK or "You don't have enough coins. The hireling keeps its name.")
		end
		hireling.name = data.newHirelingName

		local lamp = playerInFunction:findHirelingLamp(hireling:getId())
		if lamp then
			lamp:setAttribute(ITEM_ATTRIBUTE_DESCRIPTION, "This mysterious lamp summons your very own personal hireling.\nThis item cannot be traded.\nThis magic lamp is the home of " .. hireling:getName() .. ".")
		end
		-- LunarisOT (the Lua fixes chat, 2026-10-16; finding (187)): paid in the database, so the new name goes there now
		-- (the hireling's row, and the lamp's words with the player), not at the next hireling save
		saveHirelingChange(playerInFunction, hireling)
		logger.debug("{} has been renamed to {}", oldName, hireling.name)
		sendUpdatedStoreBalances(playerIdInFunction)
	end

	player:sendHirelingSelectionModal("Choose a Hireling", "Select a hireling below", functionCallback, { offer = offer, newHirelingName = newHirelingName })
end

local function processHirelingChangeNamePurchase(player, offer, productType, newHirelingName)
	if player:getClient().version < 1200 then
		return error({
			code = 1,
			message = "You cannot buy hireling change name on client 10, please relog on client 12 and try again.",
		})
	end

	if productType == GameStore.ClientOfferTypes.CLIENT_STORE_OFFER_NAMECHANGE then
		local result = GameStore.canUseHirelingName(newHirelingName, player) -- TibiaOT (D77): the website's name rules
		if not result.ability then
			return error({ code = 1, message = result.reason })
		end

		newHirelingName = newHirelingName:lower():gsub("(%l)(%w*)", function(a, b)
			return string.upper(a) .. b
		end)

		local message = "Close the store window to select which hireling should be renamed to " .. newHirelingName
		local playerId = player:getId()
		addPlayerEvent(sendStorePurchaseSuccessful, 200, playerId, message)
		addPlayerEvent(HandleHirelingNameChange, 550, playerId, offer, newHirelingName)
	else
		return addPlayerEvent(sendRequestPurchaseData, 250, player:getId(), offer.id, GameStore.ClientOfferTypes.CLIENT_STORE_OFFER_NAMECHANGE)
	end
end

local function HandleHirelingSexChange(playerId, offer)
	local player = Player(playerId)
	if not player then
		return
	end

	local functionCallback = function(playerIdInFunction, data, hireling)
		local playerInFunction = Player(playerIdInFunction)
		if not playerInFunction then
			return
		end

		if not hireling then
			return playerInFunction:showInfoModal("Error", "Your must select a hireling.")
		end

		if hireling.active > 0 then
			return playerInFunction:showInfoModal("Error", "Your hireling must be inside his/her lamp.")
		end

		local paid, lost = playerInFunction:makeCoinTransaction(data.offer, hireling:getName())
		if not paid then
			return playerInFunction:showInfoModal("Error", lost and COINS_NOT_BACK or "Transaction error")
		end

		local changeTo, sexString, lookType
		if hireling.sex == HIRELING_SEX.FEMALE then
			changeTo = HIRELING_SEX.MALE
			sexString = "male"
			lookType = HIRELING_OUTFIT_DEFAULT.male
		else
			changeTo = HIRELING_SEX.FEMALE
			sexString = "female"
			lookType = HIRELING_OUTFIT_DEFAULT.female
		end

		hireling.sex = changeTo
		hireling.looktype = lookType
		saveHirelingChange(playerInFunction, hireling) -- (LunarisOT, finding (187): paid, so saved now)

		logger.debug("{} sex was changed to {}", hireling:getName(), sexString)
		sendUpdatedStoreBalances(playerIdInFunction)
	end

	player:sendHirelingSelectionModal("Choose a Hireling", "Select a hireling below", functionCallback, { offer = offer })
end

local function processHirelingChangeSexPurchase(player, offer)
	if player:getClient().version < 1200 then
		return error({
			code = 1,
			message = "You cannot buy hireling change sex on client 10, please relog on client 12 and try again.",
		})
	end

	local message = "Close the store window to select which hireling should have the sex changed."
	local playerId = player:getId()
	addPlayerEvent(sendStorePurchaseSuccessful, 200, playerId, message)
	addPlayerEvent(HandleHirelingSexChange, 550, playerId, offer)
end

local function processHirelingSkillPurchase(player, offer)
	if player:getClient().version < 1200 then
		return error({
			code = 1,
			message = "You cannot buy hireling skill on client 10, please relog on client 12 and try again.",
		})
	end

	player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
	player:enableHirelingSkill(GetHirelingSkillNameById(offer.id))
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "A new hireling skill has been added to all your hirelings")
end

local function processHirelingOutfitPurchase(player, offer)
	if player:getClient().version < 1200 then
		return error({
			code = 1,
			message = "You cannot buy hireling outfit on client 10, please relog on client 12 and try again.",
		})
	end

	local outfitName = GetHirelingOutfitNameById(offer.id)
	logger.debug("Processing hireling outfit purchase name {}", outfitName)
	player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
	player:enableHirelingOutfit(outfitName)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "A new hireling outfit has been added to all your hirelings")
end

purchases.processItemPurchase = processItemPurchase
purchases.processChargesPurchase = processChargesPurchase
purchases.processSingleBlessingPurchase = processSingleBlessingPurchase
purchases.processAllBlessingsPurchase = processAllBlessingsPurchase
purchases.processInstantRewardAccess = processInstantRewardAccess
purchases.processCharmsPurchase = processCharmsPurchase
purchases.processPremiumPurchase = processPremiumPurchase
purchases.processStackablePurchase = processStackablePurchase
purchases.processHouseRelatedPurchase = processHouseRelatedPurchase
purchases.processOutfitPurchase = processOutfitPurchase
purchases.processMountPurchase = processMountPurchase
purchases.processNameChangePurchase = processNameChangePurchase
purchases.processSexChangePurchase = processSexChangePurchase
purchases.processExpBoostPurchase = processExpBoostPurchase
purchases.processPreyThirdSlot = processPreyThirdSlot
purchases.processTaskHuntingThirdSlot = processTaskHuntingThirdSlot
purchases.processPreyBonusReroll = processPreyBonusReroll
purchases.processTempleTeleportPurchase = processTempleTeleportPurchase
purchases.processHirelingPurchase = processHirelingPurchase
purchases.processHirelingChangeNamePurchase = processHirelingChangeNamePurchase
purchases.processHirelingChangeSexPurchase = processHirelingChangeSexPurchase
purchases.processHirelingSkillPurchase = processHirelingSkillPurchase
purchases.processHirelingOutfitPurchase = processHirelingOutfitPurchase

return purchases
