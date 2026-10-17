-- Functions from The Forgotten Server
local foodCondition = Condition(CONDITION_REGENERATION, CONDITIONID_DEFAULT)

function Player.feed(self, food)
	local condition = self:getCondition(CONDITION_REGENERATION, CONDITIONID_DEFAULT)
	if condition then
		condition:setTicks(condition:getTicks() + (food * 1000))
	else
		local vocation = self:getVocation()
		if not vocation then
			return nil
		end

		foodCondition:setTicks(food * 1000)
		foodCondition:setParameter(CONDITION_PARAM_HEALTHGAIN, vocation:getHealthGainAmount())
		foodCondition:setParameter(CONDITION_PARAM_HEALTHTICKS, vocation:getHealthGainTicks())
		foodCondition:setParameter(CONDITION_PARAM_MANAGAIN, vocation:getManaGainAmount())
		foodCondition:setParameter(CONDITION_PARAM_MANATICKS, vocation:getManaGainTicks())

		self:addCondition(foodCondition)
	end
	return true
end

function Player.getClosestFreePosition(self, position, extended)
	if self:getGroup():getAccess() and self:getAccountType() == ACCOUNT_TYPE_GOD then
		return position
	end
	return Creature.getClosestFreePosition(self, position, extended)
end

function Player.getDepotItems(self, depotId)
	return self:getDepotChest(depotId, true):getItemHoldingCount()
end

function Player.hasFlag(self, flag)
	return self:getGroup():hasFlag(flag)
end

function Player.isPremium(self)
	return self:getPremiumDays() > 0 or configManager.getBoolean(configKeys.FREE_PREMIUM)
end

function Player.sendCancelMessage(self, message)
	if type(message) == "number" then
		message = Game.getReturnMessage(message)
	end
	return self:sendTextMessage(MESSAGE_FAILURE, message)
end

function Player.isUsingOtClient(self)
	return self:getClient().os >= CLIENTOS_OTCLIENT_LINUX
end

function Player.isUsingOTCR(self)
	return self:getClient().os >= CLIENTOS_OTCLIENT_LINUX and self:getClient().os < CLIENTOS_OTCLIENT_MAC
end

function Player.sendExtendedOpcode(self, opcode, buffer)
	if not self:isUsingOtClient() then
		return false
	end

	local networkMessage = NetworkMessage()
	networkMessage:addByte(0x32)
	networkMessage:addByte(opcode)
	networkMessage:addString(buffer, "Player.sendExtendedOpcode - buffer")
	networkMessage:sendToPlayer(self)
	networkMessage:delete()
	return true
end

APPLY_SKILL_MULTIPLIER = true
local addSkillTriesFunc = Player.addSkillTries
function Player.addSkillTries(...)
	local arg = { ... }
	local param4 = arg[4]
	local applySkill = not param4
	APPLY_SKILL_MULTIPLIER = applySkill
	local ret = addSkillTriesFunc(...)
	APPLY_SKILL_MULTIPLIER = true
	return ret
end

local addManaSpentFunc = Player.addManaSpent
function Player.addManaSpent(...)
	local arg = { ... }
	local param3 = arg[3]
	local applySkill = not param3
	APPLY_SKILL_MULTIPLIER = applySkill
	local ret = addManaSpentFunc(...)
	APPLY_SKILL_MULTIPLIER = true
	return ret
end

-- Functions From OTServBR-Global
function Player.depositMoney(self, amount)
	return Bank.deposit(self, amount)
end

function Player.transferMoneyTo(self, target, amount)
	if not target then
		return false
	end
	if not Bank.transfer(self, target, amount) then
		return false
	end
	-- TibiaOT: big transfers are logged for the GMs (Admin > Economy, data/libs/systems/economy.lua)
	if Economy then
		Economy.logTransfer("bank", self, target, amount)
	end

	local targetPlayer = Player(target)
	if targetPlayer then
		targetPlayer:sendTextMessage(MESSAGE_LOOK, self:getName() .. " has transferred " .. FormatNumber(amount) .. " gold coins to you.")
	end
	return true
end

function Player.withdrawMoney(self, amount)
	return Bank.withdraw(self, amount)
end

function Player.removeMoneyBank(self, amount)
	-- (the engine reads a uint64: NaN is undefined there, a negative becomes 0, a fraction is cut off; a price is never
	-- cut, it is taken up to the whole coin)
	if type(amount) ~= "number" or amount ~= amount or amount < 0 then
		return false
	end
	amount = math.ceil(amount)
	local inventoryMoney = self:getMoney()
	local bankBalance = self:getBankBalance()
	if amount > inventoryMoney + bankBalance then
		return false
	end

	-- LunarisOT (the Lua fixes chat, 2026-10-16; engine chat M's finding (172), L04, L78): the engine's own payment, the
	-- bags' coins first, then the bank, settled in one step (engine m02), and its answer is the answer. This took the
	-- coins, then Bank.debit, then wrote the balance read before as an absolute value (a credit to the bank in between
	-- was written over), and answered true whatever the coins' removal or the debit did.
	if not self:removeMoney(amount, 0, true) then
		return false
	end

	if amount <= inventoryMoney then
		if amount > 0 then
			self:sendTextMessage(MESSAGE_TRADE, ("Paid %d gold from inventory."):format(amount))
		end
		return true
	end

	-- (every coin carried is worth less than what is left to pay, so the engine took them all, whole, with no change)
	local fromBank = amount - inventoryMoney
	self:sendTextMessage(MESSAGE_TRADE, ("Paid %s from inventory and %s gold from bank account. Your account balance is now %s gold."):format(FormatNumber(inventoryMoney), FormatNumber(fromBank), FormatNumber(self:getBankBalance())))
	return true
end

function Player.hasRookgaardShield(self)
	-- Wooden Shield, Studded Shield, Brass Shield, Plate Shield, Copper Shield
	return self:getItemCount(3412) > 0 or self:getItemCount(3426) > 0 or self:getItemCount(3411) > 0 or self:getItemCount(3410) > 0 or self:getItemCount(3430) > 0
end

function Player:vocationAbbrev()
	local vocation = self:getVocation()
	if not vocation then
		return "N"
	end

	local vocationName = vocation:getName():split(" ")
	local abbrev = ""
	for _, name in ipairs(vocationName) do
		abbrev = abbrev .. name:sub(1, 1)
	end
	return abbrev:upper()
end

function Player.isMonk(self)
	return table.contains({ VOCATION.ID.MONK, VOCATION.ID.EXALTED_MONK }, self:getVocation():getId())
end

function Player.isSorcerer(self)
	return table.contains({ VOCATION.ID.SORCERER, VOCATION.ID.MASTER_SORCERER }, self:getVocation():getId())
end

function Player.isDruid(self)
	return table.contains({ VOCATION.ID.DRUID, VOCATION.ID.ELDER_DRUID }, self:getVocation():getId())
end

function Player.isKnight(self)
	return table.contains({ VOCATION.ID.KNIGHT, VOCATION.ID.ELITE_KNIGHT }, self:getVocation():getId())
end

function Player.isPaladin(self)
	return table.contains({ VOCATION.ID.PALADIN, VOCATION.ID.ROYAL_PALADIN }, self:getVocation():getId())
end

function Player.isMage(self)
	return table.contains({ VOCATION.ID.SORCERER, VOCATION.ID.MASTER_SORCERER, VOCATION.ID.DRUID, VOCATION.ID.ELDER_DRUID }, self:getVocation():getId())
end

local ACCOUNT_STORAGES = {}
function Player.getAccountStorage(self, key, forceUpdate)
	local accountId = self:getAccountId()
	if ACCOUNT_STORAGES[accountId] and not forceUpdate then
		return ACCOUNT_STORAGES[accountId]
	end

	local query = db.storeQuery("SELECT `key`, MAX(`value`) as value FROM `player_storage` WHERE `player_id` IN (SELECT `id` FROM `players` WHERE `account_id` = " .. accountId .. ") AND `key` = " .. key .. " GROUP BY `key` LIMIT 1;")
	if query ~= false then
		local value = Result.getNumber(query, "value")
		ACCOUNT_STORAGES[accountId] = value
		Result.free(query)
		return value
	end
	return false
end

function Player:getUpdatedAccountStorage(bucket)
	local fromMemory = self:getStorageValue(bucket) > 0 and self:getStorageValue(bucket) or 0
	local fromDB = self:getAccountStorage(bucket, true) and self:getAccountStorage(bucket, true) or 0
	return bit.bor(fromDB, fromMemory)
end

-- (LunarisOT, the Lua fixes chat, 2026-10-16; the quality backlog chat's (5): `self`, the one who looks, was an undefined
-- global, so it never said "You are", and the spouse went into a global; nothing calls it today)
function Player:getMarriageDescription(thing)
	local descr = ""
	if getPlayerMarriageStatus(thing:getGuid()) == MARRIED_STATUS then
		local playerSpouse = getPlayerSpouse(thing:getGuid())
		if self == thing then
			descr = descr .. " You are "
		else
			descr = descr .. " " .. thing:getSubjectPronoun():titleCase() .. " " .. thing:getSubjectVerb() .. " "
		end
		descr = descr .. "married to " .. getPlayerNameById(playerSpouse) .. "."
	end
	return descr
end

function Player:getFamiliarName()
	local vocation = FAMILIAR_ID[self:getVocation():getBaseId()]
	local familiarName
	if vocation then
		familiarName = vocation.name
	end
	return familiarName
end

function Player:CreateFamiliarSpell(spellId)
	local playerPosition = self:getPosition()
	if not self:isPremium() then
		playerPosition:sendMagicEffect(CONST_ME_POFF)
		self:sendCancelMessage("You need a premium account.")
		return false
	end

	if #self:getSummons() >= 1 and self:getAccountType() < ACCOUNT_TYPE_GOD then
		self:sendCancelMessage("You can't have other summons.")
		playerPosition:sendMagicEffect(CONST_ME_POFF)
		return false
	end

	local familiarName = self:getFamiliarName()
	if not familiarName then
		self:sendCancelMessage(RETURNVALUE_NOTPOSSIBLE)
		playerPosition:sendMagicEffect(CONST_ME_POFF)
		return false
	end

	-- Divide by 2 to get half the time (the default total time is 30 / 2 = 15)
	local summonDuration = 60 * configManager.getNumber(configKeys.FAMILIAR_TIME) / 2
	local condition = Condition(CONDITION_SPELLCOOLDOWN, CONDITIONID_DEFAULT, spellId)
	local cooldown = summonDuration * 2
	if self:isVip() then
		local reduction = configManager.getNumber(configKeys.VIP_FAMILIAR_TIME_COOLDOWN_REDUCTION)
		reduction = (reduction > summonDuration and summonDuration) or reduction
		cooldown = cooldown - reduction * 60
	end

	local createdSuccessfully = self:createFamiliar(familiarName, summonDuration)
	if createdSuccessfully then
		condition:setTicks(1000 * cooldown / configManager.getFloat(configKeys.RATE_SPELL_COOLDOWN))
		self:addCondition(condition)
		return true
	end

	return false
end

function Player:createFamiliar(familiarName, timeLeft)
	local playerPosition = self:getPosition()
	if not familiarName then
		self:sendCancelMessage(RETURNVALUE_NOTPOSSIBLE)
		playerPosition:sendMagicEffect(CONST_ME_POFF)
		return false
	end

	local myFamiliar = Game.createMonster(familiarName, playerPosition, true, false, self)
	if not myFamiliar then
		self:sendCancelMessage(RETURNVALUE_NOTENOUGHROOM)
		playerPosition:sendMagicEffect(CONST_ME_POFF)
		return false
	end

	myFamiliar:setOutfit({ lookType = self:getFamiliarLooktype() })
	myFamiliar:registerEvent("FamiliarDeath")
	myFamiliar:changeSpeed(math.max(self:getSpeed() - myFamiliar:getBaseSpeed(), 0))
	playerPosition:sendMagicEffect(CONST_ME_MAGIC_BLUE)
	myFamiliar:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	-- LunarisOT (the reward wall chat, 2026-10-08; owner D98 (4)): its clock (the end, the removal and the last-minute
	-- messages) through FamiliarTimer (data/libs/systems/familiar.lua), which can stop it while its master is offline or
	-- in a room the familiar may not enter
	FamiliarTimer.start(self, myFamiliar, timeLeft)
	return true
end

function Player:dispellFamiliar()
	local summons = self:getSummons()
	for i = 1, #summons do
		if summons[i]:getName():lower() == self:getFamiliarName():lower() then
			self:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
			summons[i]:getPosition():sendMagicEffect(CONST_ME_POFF)
			summons[i]:remove()
			return true
		end
	end
	return false
end

-- TibiaOT: the stage rate alone, without the event bonus
function Player.getStageRateExperience(self)
	local rateExperience = configManager.getNumber(configKeys.RATE_EXPERIENCE)
	if configManager.getBoolean(configKeys.RATE_USE_STAGES) then
		return getRateFromTable(experienceStages, self:getLevel(), rateExperience)
	end
	return rateExperience
end

-- The stage rate with the event bonus (Double XP: x2), what !serverinfo shows as the rate right now
function Player.getFinalBaseRateExperience(self)
	local baseRate = self:getStageRateExperience()
	-- Event scheduler
	if SCHEDULE_EXP_RATE ~= 100 then
		baseRate = math.max(0, (baseRate * SCHEDULE_EXP_RATE) / 100)
	end
	return baseRate
end

-- TibiaOT: the experience bonuses that add up, like real Tibia's (TibiaWiki, Double Experience and Skill Events): a
-- Double XP event is +100% of the base, next to the XP boost and the low-level bonus, not a multiplier on them.
-- Returns event, low-level and XP boost as fractions (Double XP 1.0 + 0.0 + 0.5 with a boost = 2.5 x the stage).
function Player.getAdditiveExperienceBonuses(self)
	local event = math.max(0, SCHEDULE_EXP_RATE / 100)
	local lowLevel = 0
	if self:getLevel() > 0 and self:getLevel() <= 50 then
		lowLevel = configManager.getNumber(configKeys.LOW_LEVEL_BONUS_EXP) / 100
	end
	local boost = self:getXpBoostTime() > 0 and self:getXpBoostPercent() / 100 or 0
	return event, lowLevel, boost
end

-- Sends the client its base experience rate (skills window) for the player's current stage, plus the VIP bonus.
-- Returns the VIP bonus percent that was included (0 if none). Rounded: 5.6 * 100 is 559.99... in floating point.
function Player.updateBaseXpGain(self)
	if not configManager.getBoolean(configKeys.XP_DISPLAY_MODE) then
		return 0
	end
	-- The client shows (base + low-level bonus + XP boost) x stamina, with both bonuses scaled by the base it gets. With
	-- an event the bonuses add up (Player.getAdditiveExperienceBonuses), so the base sent is stage x (event + low + boost)
	-- / (1 + low + boost): the client's total is then the real rate. Without an event it is the stage.
	local event, lowLevel, boost = self:getAdditiveExperienceBonuses()
	local rate = self:getStageRateExperience() * 100 * (event + lowLevel + boost) / (1 + lowLevel + boost)
	local vipBonusExp = 0
	-- TibiaOT: LunarisOT VIP (data/libs/systems/vip.lua), not Canary's premium-day VIP
	if VipPerks and self:isVip() then
		vipBonusExp = math.min(VipPerks.expPercent, 100)
		if vipBonusExp > 0 then
			rate = rate * (1 + vipBonusExp / 100)
		end
	end
	self:setBaseXpGain(math.floor(rate + 0.5))
	return math.max(vipBonusExp, 0)
end

-- TibiaOT: the Store inbox weighs nothing for the player (owner decision D19). The engine counts it in the character's
-- weight (Player::updateInventoryWeight includes the store inbox slot) and C++ can't be changed, so the character gets
-- an equal amount of extra base capacity instead ("store inbox allowance"): free capacity then ignores the inbox.
-- The allowance is kept in whole oz (the database saves capacity in oz) and remembered in the player's KV, so level
-- ups/downs (which add or take vocation capacity) and saving keep working. Re-synced at login, around store
-- deliveries (with room reserved for what is coming) and every 2 s (data/scripts/globalevents/tibiaot_store_inbox_weight.lua).
local STORE_INBOX_ALLOWANCE_KEY = "store-inbox-allowance"

function Player.syncStoreInboxCapacity(self, reserve)
	if self:getGroup():getAccess() then
		return -- staff have infinite capacity
	end
	local inbox = self:getStoreInbox()
	local weight = (inbox and inbox:getWeight() or 0) + (reserve or 0)
	local allowance = math.ceil(weight / 100) * 100
	local stored = self:kv():get(STORE_INBOX_ALLOWANCE_KEY)
	local current = tonumber(stored) or 0
	if allowance == current then
		-- LunarisOT (cloud T2-01): an inbox that never weighed anything left no key, and Canary keeps no "missing" in
		-- memory: every 2 s each such character read the database (tibiaot_store_inbox_weight.lua). The 0 is kept.
		if stored == nil then
			self:kv():set(STORE_INBOX_ALLOWANCE_KEY, 0)
		end
		return
	end
	-- setCapacity sets the base capacity; getCapacity adds imbuements, conditions and the wheel on top
	local total = self:getCapacity()
	self:setCapacity(0)
	local base = total - self:getCapacity()
	self:setCapacity(math.max(0, base - current + allowance))
	self:kv():set(STORE_INBOX_ALLOWANCE_KEY, allowance)
end

-- the base capacity without the store inbox allowance (for tests and GM checks)
function Player.getStoreInboxAllowance(self)
	return tonumber(self:kv():get(STORE_INBOX_ALLOWANCE_KEY)) or 0
end

-- TibiaOT: takes outfits away for good. The engine saves a player's outfits as numbered storage keys 10001001, 10001002,
-- ... (PlayerStorage::getReservedRange) but never deletes the old last keys when the list gets shorter, so an outfit
-- removed with removeOutfit() came back at the next login (and every regrant added another copy). This removes every
-- copy from the character and deletes the saved keys past the shortened list: the next save writes the list again
-- from key 10001001, so the saved outfits match the character. Returns how many copies were removed.
local OUTFIT_KEYS_START, OUTFIT_KEYS_SIZE = 10001000, 500

function Player.removeOutfitsForever(self, lookTypes)
	local removed = 0
	for _, lookType in ipairs(lookTypes) do
		while self:removeOutfit(lookType) do
			removed = removed + 1
		end
	end
	local looks = {}
	for _, lookType in ipairs(lookTypes) do
		looks[#looks + 1] = tonumber(lookType)
	end
	local total, unwanted = 0, 0
	local resultId = db.storeQuery(string.format(
		"SELECT COUNT(*) AS `total`, COALESCE(SUM((`value` >> 16) IN (%s)), 0) AS `unwanted` FROM `player_storage` WHERE `player_id` = %d AND `key` > %d AND `key` <= %d",
		table.concat(looks, ","), self:getGuid(), OUTFIT_KEYS_START, OUTFIT_KEYS_START + OUTFIT_KEYS_SIZE))
	if resultId then
		total, unwanted = Result.getNumber(resultId, "total"), Result.getNumber(resultId, "unwanted")
		Result.free(resultId)
	end
	if unwanted > 0 then
		db.query(string.format("DELETE FROM `player_storage` WHERE `player_id` = %d AND `key` > %d AND `key` <= %d",
			self:getGuid(), OUTFIT_KEYS_START + total - unwanted, OUTFIT_KEYS_START + OUTFIT_KEYS_SIZE))
	end
	return removed
end

function Player.getFinalBonusStamina(self)
	local staminaBonus = 1
	if configManager.getBoolean(configKeys.STAMINA_SYSTEM) then
		local staminaMinutes = self:getStamina()
		if staminaMinutes > 2340 and self:isPremium() then
			staminaBonus = 1.5
		elseif staminaMinutes <= 840 then
			staminaBonus = 0.5
		end
	end
	return staminaBonus
end

function Player.getFinalLowLevelBonus(self)
	local level = self:getLevel()
	if level > 0 and level <= 50 then
		self:setGrindingXpBoost(configManager.getNumber(configKeys.LOW_LEVEL_BONUS_EXP))
	else
		self:setGrindingXpBoost(0)
	end
	return self:getGrindingXpBoost()
end

-- LunarisOT (the Lua fixes chat, 2026-10-16; the reward wall chat's (12), the quality backlog chat's (5)): the helpers
-- take (pronoun, name, sex); these passed the sex as the name (a "Name" pronoun read "1's") and the name as the sex (never
-- "she"), and getSubjectVerb called Pronouns.getPlayerSubjectVerb, which does not exist (getVerbForPronoun does).
function Player.getSubjectPronoun(self)
	return Pronouns.getPlayerSubjectPronoun(self:getPronoun(), self:getName(), self:getSex())
end

function Player.getObjectPronoun(self)
	return Pronouns.getPlayerObjectPronoun(self:getPronoun(), self:getName(), self:getSex())
end

function Player.getPossessivePronoun(self)
	return Pronouns.getPlayerPossessivePronoun(self:getPronoun(), self:getName(), self:getSex())
end

function Player.getSubjectVerb(self, past)
	return Pronouns.getVerbForPronoun(self:getPronoun(), past)
end

function Player.updateHazard(self)
	local zones = self:getZones()
	if not zones or #zones == 0 then
		self:setHazardSystemPoints(0)
		return true
	end

	self:setHazardSystemPoints(0)
	for _, zone in pairs(zones) do
		local hazard = Hazard.getByName(zone:getName())
		if hazard then
			if self:getParty() then
				self:getParty():refreshHazard()
			else
				self:setHazardSystemPoints(hazard:getPlayerCurrentLevel(self))
			end
			return true
		end
	end
	return true
end

-- TibiaOT (Astra 02 A-30): nil when the item did not arrive. The result of addItemEx (a number, 0 = done) was ignored, so
-- an item the inbox refused (with FLAG_NOLIMIT it still refuses past its item limit, storeInboxMaxLimit, or maxContainer
-- containers, and an item that can't be picked up) counted as delivered: the Store kept the price, the Moon Hunts shop the marks. A new item
-- never stacks onto one already in the inbox (it stays the item it is, so a caller can take it back exactly).
function Player:addItemStoreInboxEx(item, movable, setOwner)
	local inbox = self:getStoreInbox()
	if not inbox then
		return nil
	end
	if not movable then
		item:setOwner(self)
		item:setAttribute(ITEM_ATTRIBUTE_STORE, systemTime())
	elseif setOwner then
		item:setOwner(self)
	end
	if inbox:addItemEx(item, INDEX_WHEREEVER, FLAG_NOLIMIT + FLAG_IGNOREAUTOSTACK) ~= RETURNVALUE_NOERROR then
		return nil
	end
	return item
end

function Player:addItemStoreInbox(itemId, amount, movable, setOwner)
	if not amount then
		logger.error("[Player:addItemStoreInbox] item '{}' amount is nil.", itemId)
		self:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Item amount is wrong, please contact an administrator.")
		return nil
	end

	local iType = ItemType(itemId)
	if not iType then
		return nil
	end

	local inbox = self:getStoreInbox()
	if not inbox then
		return nil
	end

	local batchUpdate = BatchUpdate(self)
	batchUpdate:add(inbox)

	-- TibiaOT (Astra 02 A-30): all or nothing: the stacks of a split amount that arrived go again when a later one fails
	local added = {}
	local function fail()
		for i = #added, 1, -1 do
			added[i]:remove()
		end
		batchUpdate:delete()
		return nil
	end

	if iType:isStackable() then
		local stackSize = iType:getStackSize()
		while amount > stackSize do
			local stackItem = Game.createItem(itemId, stackSize)
			if not stackItem or not self:addItemStoreInboxEx(stackItem, movable, setOwner) then
				return fail()
			end
			added[#added + 1] = stackItem
			amount = amount - stackSize
		end
	end

	local item
	if iType:getCharges() > 0 then
		item = Game.createItem(itemId, 1)
		if item then
			item:setAttribute(ITEM_ATTRIBUTE_CHARGES, amount)
		end
	else
		item = Game.createItem(itemId, amount)
	end

	if not item then
		return fail()
	end

	local inboxItem = self:addItemStoreInboxEx(item, movable, setOwner)
	if not inboxItem then
		return fail()
	end
	batchUpdate:delete()
	return inboxItem
end

---@param monster Monster
---@return {factor: number, msgSuffix: string}
function Player:calculateLootFactor(monster)
	if not self:canReceiveLoot() then
		return {
			factor = 0.0,
			msgSuffix = "due to low stamina",
		}
	end

	local participants = { self }
	local factor = 1
	if configManager.getBoolean(configKeys.PARTY_SHARE_LOOT_BOOSTS) then
		local party = self:getParty()
		if party and party:isSharedExperienceEnabled() then
			participants = party:getMembers()
			table.insert(participants, party:getLeader())
		end
	end

	local vipActivators = 0
	local vipBoost = 0
	local suffix = ""

	for _, participant in ipairs(participants) do
		if participant:isVip() then
			local boost = configManager.getNumber(configKeys.VIP_BONUS_LOOT)
			boost = ((boost > 100 and 100) or boost) / 100
			vipBoost = vipBoost + boost
			vipActivators = vipActivators + 1
		end
	end
	if vipActivators > 0 then
		vipBoost = vipBoost / (vipActivators ^ configManager.getFloat(configKeys.PARTY_SHARE_LOOT_BOOSTS_DIMINISHING_FACTOR))
		factor = factor * (1 + vipBoost)
	end
	if vipBoost > 0 then
		suffix = string.format("vip bonus %d%%", math.floor(vipBoost * 100 + 0.5))
	end

	local taskboard = rawget(_G, "Taskboard")
	if taskboard and type(taskboard.getLootBonus) == "function" then
		local ok, bonus = pcall(taskboard.getLootBonus, self, monster)
		local taskboardBonus = ok and (tonumber(bonus) or 0) or 0
		if taskboardBonus > 0 then
			factor = factor * (1 + taskboardBonus)
			local bonusText = string.format("task board bonus %d%%", math.floor(taskboardBonus * 100 + 0.5))
			suffix = suffix == "" and bonusText or suffix .. ", " .. bonusText
		end
	end

	return {
		factor = factor,
		msgSuffix = suffix,
	}
end

function Player:setExhaustion(scope, seconds)
	return self:kv():scoped("exhaustion"):set(scope, os.time() + seconds)
end

function Player:getExhaustion(scope)
	local exhaustionKV = self:kv():scoped("exhaustion"):get(scope) or 0
	return math.max(exhaustionKV - os.time(), 0)
end

function Player:hasExhaustion(scope)
	return self:getExhaustion(scope) > 0 and true or false
end

function Player:setFiendish()
	local position = self:getPosition()
	position:getNextPosition(self:getDirection())

	local tile = Tile(position)
	local thing = tile:getTopVisibleThing(self)
	if not tile or thing and not thing:isMonster() then
		self:sendCancelMessage("Monster not found.")
		return false
	end

	local monster = thing:getMonster()
	if monster then
		monster:setFiendish(position, self)
	end
	return false
end

function Player:showInfoModal(title, message, buttonText)
	local modal = ModalWindow({
		title = title,
		message = message,
	})
	buttonText = buttonText or "Close"
	modal:addButton(buttonText, function() end)
	modal:setDefaultEscapeButton(buttonText)

	modal:sendToPlayer(self)
end

function Player:showConfirmationModal(title, message, yesCallback, noCallback, yesText, noText)
	local modal = ModalWindow({
		title = title,
		message = message,
	})
	yesText = yesText or "Yes"
	modal:addButton(yesText, yesCallback or function() end)
	noText = noText or "No"
	modal:addButton(noText, noCallback or function() end)
	modal:setDefaultEscapeButton(noText)

	modal:sendToPlayer(self)
end

function Player:removeAll(itemId)
	local count = 0
	while self:removeItem(itemId, 1) do
		count = count + 1
	end
	return count
end

local function bossKVScope(bossNameOrId)
	local mType = MonsterType(bossNameOrId)
	if not mType then
		logger.error("bossKVScope - Invalid boss name or id: " .. bossNameOrId)
		return false
	end
	-- LunarisOT (2026-10-05, C1 finding 1): a boss without a Bosstiary race id (race 0) is keyed by its name, so the
	-- raceless bosses no longer share one cooldown (boss.cooldown.0). Race ids stay as they are: the Bosstiary timer
	-- (ProtocolGame::sendBosstiaryCooldownTimer) and daily_boosts.lua read those keys.
	local raceId = mType:raceId()
	if raceId == 0 then
		return "boss.cooldown." .. toKey(mType:name())
	end
	return "boss.cooldown." .. toKey(tostring(raceId))
end

-- LunarisOT: the cooldown key of a boss (shared with BossLever:kvScope)
function Player.bossCooldownScope(bossNameOrId)
	return bossKVScope(bossNameOrId)
end

function Player:getBossCooldown(bossNameOrId)
	local scope = bossKVScope(bossNameOrId)
	if not scope then
		return false
	end
	return self:kv():get(scope) or 0
end

function Player:setBossCooldown(bossNameOrId, time)
	local scope = bossKVScope(bossNameOrId)
	if not scope then
		return false
	end
	local result = self:kv():set(scope, time)
	self:sendBosstiaryCooldownTimer()
	return result
end

function Player:canFightBoss(bossNameOrId)
	local cooldown = self:getBossCooldown(bossNameOrId)
	return cooldown <= os.time()
end

function Player.getCollectionTokens(self)
	return math.max(self:getStorageValue(DailyReward.storages.collectionTokens), 0)
end

function Player.getJokerTokens(self)
	return math.max(self:getStorageValue(DailyReward.storages.jokerTokens), 0)
end

function Player.setJokerTokens(self, value)
	self:setStorageValue(DailyReward.storages.jokerTokens, value)
end

function Player.setCollectionTokens(self, value)
	self:setStorageValue(DailyReward.storages.collectionTokens, value)
end

function Player.getDayStreak(self)
	return math.max(self:getStorageValue(DailyReward.storages.currentDayStreak), 0)
end

function Player.setDayStreak(self, value)
	self:setStorageValue(DailyReward.storages.currentDayStreak, value)
end

function Player.getStreakLevel(self)
	return self:kv():scoped("daily-reward"):get("streak") or 0
end

function Player.setStreakLevel(self, value)
	self:kv():scoped("daily-reward"):set("streak", value)
end

function Player.setNextRewardTime(self, value)
	self:setStorageValue(DailyReward.storages.nextRewardTime, value)
end

function Player.getNextRewardTime(self)
	return math.max(self:getStorageValue(DailyReward.storages.nextRewardTime), 0)
end

function Player.getActiveDailyRewardBonusesName(self)
	local msg = ""
	local streakLevel = self:getStreakLevel()
	if streakLevel >= 2 then
		if streakLevel > 7 then
			streakLevel = 7
		end
		for i = DAILY_REWARD_FIRST, streakLevel do
			if i ~= streakLevel then
				msg = msg .. "" .. DailyReward.strikeBonuses[i].text .. ", "
			else
				msg = msg .. "" .. DailyReward.strikeBonuses[i].text .. "."
			end
		end
	end
	return msg
end

function Player.getDailyRewardBonusesCount(self)
	local count = 1
	local streakLevel = self:getStreakLevel()
	if streakLevel > 2 then
		if streakLevel > 7 then
			streakLevel = 7
		end
		for i = DAILY_REWARD_FIRST, streakLevel do
			count = count + 1
		end
	else
		count = 0
	end
	return count
end

function Player.isBonusActiveById(self, bonusId)
	local streakLevel = self:getStreakLevel()
	local bonus = "locked"
	if streakLevel > 2 then
		if streakLevel > 7 then
			streakLevel = 7
		end
		if streakLevel >= bonusId then
			bonus = "unlocked"
		end
	end
	return bonus
end

function Player.loadDailyRewardBonuses(self)
	local streakLevel = self:getStreakLevel()
	-- Stamina regeneration
	if streakLevel >= DAILY_REWARD_STAMINA_REGENERATION then
		local staminaEvent = DailyRewardBonus.Stamina[self:getId()]
		if not staminaEvent then
			local delay = 3
			if self:getStamina() > 2340 and self:getStamina() <= 2520 then
				delay = 6
			end
			DailyRewardBonus.Stamina[self:getId()] = addEvent(RegenStamina, delay * 60 * 1000, self:getId(), delay * 60 * 1000)
		end
	end
	-- Soul regeneration
	if streakLevel >= DAILY_REWARD_SOUL_REGENERATION then
		local soulEvent = DailyRewardBonus.Soul[self:getId()]
		if not soulEvent then
			local delay = self:getVocation():getSoulGainTicks()
			DailyRewardBonus.Soul[self:getId()] = addEvent(RegenSoul, delay, self:getId(), delay)
		end
	end
	logger.debug("Player: {}, streak level: {}, active bonuses: {}", self:getName(), streakLevel, self:getActiveDailyRewardBonusesName())
end

function Player.getRewardChest(self, autocreate)
	return self:getDepotChest(99, autocreate)
end

function Player.inBossFight(self)
	if not next(_G.GlobalBosses) then
		return false
	end

	local playerGuid = self:getGuid()
	for _, info in pairs(_G.GlobalBosses) do
		local stats = info[playerGuid]
		if stats and stats.active then
			return stats
		end
	end
	return false
end

-- TibiaOT (D78): Player.initializeLoyaltySystem, with Canary's titles ("Scout of Tibia" at 50 points up to "Enlightened of
-- Tibia" at 7,000) and its bonus (+5% per 360 points up to +50%), was replaced by LunarisOT's own ladder in
-- data/libs/systems/loyalty.lua

function Player:questKV(questName)
	return self:kv():scoped("quests"):scoped(questName)
end

function Player:canGetReward(rewardId, questName)
	if self:questKV(questName):get("completed") then
		self:sendTextMessage(MESSAGE_EVENT_ADVANCE, "It is empty.")
		return false
	end

	local rewardItem = ItemType(rewardId)
	if not rewardItem then
		self:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Reward item is wrong, please contact an administrator.")
		return false
	end

	local itemWeight = rewardItem:getWeight() / 100
	local baseMessage = "You have found a " .. rewardItem:getName()
	local backpack = self:getSlotItem(CONST_SLOT_BACKPACK)
	if not backpack or backpack:getEmptySlots(true) < 1 then
		baseMessage = baseMessage .. ", but you have no room to take it."
		self:sendTextMessage(MESSAGE_EVENT_ADVANCE, baseMessage)
		return false
	end

	if (self:getFreeCapacity() / 100) < itemWeight then
		baseMessage = baseMessage .. ". Weighing " .. itemWeight .. " oz, it is too heavy for you to carry."
		self:sendTextMessage(MESSAGE_EVENT_ADVANCE, baseMessage)
		return false
	end

	return true
end

function Player.getURL(self)
	local playerName = self:getName():gsub("%s+", "+")
	local serverURL = configManager.getString(configKeys.URL)

	return serverURL .. "/characters/" .. playerName
end

local emojiMap = {
	["knight"] = ":crossed_swords:",
	["paladin"] = ":bow_and_arrow:",
	["druid"] = ":herb:",
	["sorcerer"] = ":crystal_ball:",
}

function Player.getMarkdownLink(self)
	local vocation = self:vocationAbbrev()
	local emoji = emojiMap[self:getVocation():getName():lower()] or ":school_satchel:"
	local playerURL = self:getURL()

	return string.format("**[%s](%s)** %s [_%s_]", self:getName(), playerURL, emoji, vocation)
end

function Player.findItemInInbox(self, itemId, name)
	local inbox = self:getStoreInbox()
	local items = inbox:getItems()

	for _, item in pairs(items) do
		if item:getId() == itemId and (not name or item:getName() == name) then
			return item
		end
	end
	return nil
end
