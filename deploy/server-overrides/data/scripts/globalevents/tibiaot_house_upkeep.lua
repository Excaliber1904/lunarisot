-- TibiaOT: weekly house rent and inactivity, run at every server start (the server restarts at the daily server save).
--
-- Why not the engine's own rent (houseRentPeriod): Canary v3.6.1 charges rent at startup, when every owner is
-- offline, from an offline copy of the player that it never saves (Houses::payHouses only saves in the inactivity
-- branch). The house was marked paid but the gold stayed in the bank, so rent was never really paid, and the warning
-- letters were lost the same way. So config.lua has houseRentPeriod = "never" (which also skips the engine's inactivity
-- check, in the same function) and this script does both:
--   * rent: every RENT_PERIOD_DAYS the house's rent (houses.xml rent x houseRentRate) is taken from the owner's bank.
--     If the bank has too little, the owner gets a warning at each server start; after MAX_WARNINGS the house is lost
--     (its items go to the owner's depot, as in Tibia). A new owner (auction or transfer) starts with a paid period.
--   * inactivity: an owner who has not logged in for houseLoseAfterInactivity days loses the house
--     (VIP accounts: VIP_INACTIVITY_DAYS; VIP time is accounts.vip_until, see data/libs/systems/vip.lua).
-- Owners are told at their next login. State per house is kept in the KV store ("tibiaot-house-rent").
TibiaOTHouseUpkeep = {
	RENT_PERIOD_DAYS = 7,
	MAX_WARNINGS = 7,
	VIP_INACTIVITY_DAYS = VipPerks and VipPerks.houseDays or 10, -- data/libs/systems/vip.lua
}

local DAY = 86400
local rentKV = function()
	return kv.scoped("tibiaot-house-rent")
end
local noticeKV = function()
	return kv.scoped("tibiaot-house-notices")
end

local function formatGold(amount)
	return FormatNumber and FormatNumber(amount) or tostring(amount)
end

-- Queues a message for the owner's next login (and sends it now if they are online).
function TibiaOTHouseUpkeep.notify(guid, text)
	local player = Player(guid)
	if player then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, text)
		return
	end
	local notices = noticeKV():get(tostring(guid)) or {}
	notices[#notices + 1] = text
	noticeKV():set(tostring(guid), notices)
end

local function ownerRow(guid)
	local resultId = db.storeQuery("SELECT `p`.`name`, `p`.`lastlogin`, `p`.`balance`, `a`.`vip_until` FROM `players` `p` JOIN `accounts` `a` ON `a`.`id` = `p`.`account_id` WHERE `p`.`id` = " .. guid)
	if not resultId then
		return nil
	end
	local row = {
		name = Result.getString(resultId, "name"),
		lastLogin = Result.getNumber(resultId, "lastlogin"),
		balance = Result.getNumber(resultId, "balance"),
		vipUntil = Result.getNumber(resultId, "vip_until"), -- LunarisOT VIP (data/libs/systems/vip.lua)
	}
	Result.free(resultId)
	return row
end

-- Takes `amount` from the owner's bank: online through the player, offline in the database (the UPDATE only
-- applies while the balance covers it; comparing the balance before and after tells whether it did).
local function chargeBank(guid, amount, balanceBefore)
	local player = Player(guid)
	if player then
		if player:getBankBalance() < amount then
			return false
		end
		player:setBankBalance(player:getBankBalance() - amount)
		return true
	end
	db.query("UPDATE `players` SET `balance` = `balance` - " .. amount .. " WHERE `id` = " .. guid .. " AND `balance` >= " .. amount)
	local row = ownerRow(guid)
	return row ~= nil and row.balance == balanceBefore - amount
end

local function loseHouse(house, guid, reason)
	house:setHouseOwner(0)
	rentKV():remove(tostring(house:getId()))
	logger.info("[TibiaOTHouseUpkeep] {} lost {} ({})", guid, house:getName(), reason)
	TibiaOTHouseUpkeep.notify(guid, string.format("You have lost your house \"%s\" %s. Its items are in your depot.", house:getName(), reason))
end

-- One pass over all houses; `now` is only passed by tests.
function TibiaOTHouseUpkeep.run(now)
	now = now or os.time()
	local period = TibiaOTHouseUpkeep.RENT_PERIOD_DAYS * DAY
	local inactivityDays = configManager.getNumber(configKeys.HOUSE_LOSE_AFTER_INACTIVITY)
	local vipOn = VipPerks and VipPerks.enabled
	local stats = { owned = 0, charged = 0, warned = 0, lost = 0 }
	for _, house in ipairs(Game.getHouses()) do
		local id, guid = tostring(house:getId()), house:getOwnerGuid()
		local state = rentKV():get(id)
		if guid == 0 then
			if state then
				rentKV():remove(id)
			end
		else
			stats.owned = stats.owned + 1
			local owner = ownerRow(guid)
			local online = Player(guid)
			if owner and online then
				owner.balance = online:getBankBalance()
			end
			local limit = inactivityDays
			if owner and vipOn and owner.vipUntil > now then
				limit = math.max(limit, TibiaOTHouseUpkeep.VIP_INACTIVITY_DAYS)
			end
			if not owner then
				house:setHouseOwner(0)
				rentKV():remove(id)
				stats.lost = stats.lost + 1
			elseif limit > 0 and not online and now - owner.lastLogin >= limit * DAY then
				loseHouse(house, guid, string.format("because you did not log in for %d days", limit))
				stats.lost = stats.lost + 1
			elseif not state or state.owner ~= guid then
				-- new owner (auction, transfer or first run): the first period counts as paid
				rentKV():set(id, { owner = guid, paidUntil = now + period, warnings = 0 })
			else
				if state.paidUntil <= now then
					local rent = house:getRent()
					if rent <= 0 or (owner.balance >= rent and chargeBank(guid, rent, owner.balance)) then
						rentKV():set(id, { owner = guid, paidUntil = now + period, warnings = 0 })
						stats.charged = stats.charged + 1
					elseif state.warnings >= TibiaOTHouseUpkeep.MAX_WARNINGS then
						loseHouse(house, guid, "because its rent was not paid")
						stats.lost = stats.lost + 1
					else
						local warnings = state.warnings + 1
						rentKV():set(id, { owner = guid, paidUntil = state.paidUntil, warnings = warnings })
						stats.warned = stats.warned + 1
						TibiaOTHouseUpkeep.notify(guid, string.format("The weekly rent of %s gold for your house \"%s\" is due and your bank account does not cover it. Deposit the money: it is taken at the next server save. After %d more server save%s without payment you lose the house.", formatGold(rent), house:getName(), TibiaOTHouseUpkeep.MAX_WARNINGS - warnings + 1, TibiaOTHouseUpkeep.MAX_WARNINGS - warnings + 1 == 1 and "" or "s"))
					end
				end
			end
		end
	end
	return stats
end

local upkeep = GlobalEvent("TibiaOTHouseUpkeep")

function upkeep.onStartup()
	local stats = TibiaOTHouseUpkeep.run()
	logger.info("[TibiaOTHouseUpkeep] {} owned houses: {} rents paid, {} warnings, {} lost", stats.owned, stats.charged, stats.warned, stats.lost)
	return true
end

upkeep:register()

local notices = CreatureEvent("TibiaOTHouseNotices")

function notices.onLogin(player)
	local key = tostring(player:getGuid())
	local list = noticeKV():get(key)
	if list then
		for _, text in ipairs(list) do
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, text)
		end
		noticeKV():remove(key)
	end
	return true
end

notices:register()
