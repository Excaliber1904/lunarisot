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
-- Owners are told at their next login (notices in the KV store "tibiaot-house-notices").
--
-- LunarisOT (the quality backlog chat, 2026-10-15; engine chat J's finding (45), lesson L05): the rent state of each
-- house is a row of its own table, lunaris_house_rent, and a rent is taken in one statement that also moves "paid
-- until", so the money and its flag reach the database together. It lived in the KV scope "tibiaot-house-rent", which
-- reaches the database only at the hourly save: a crash in that hour charged the rent again at the next start. That
-- scope is carried over once and emptied. A database read or write that fails stops the pass, and the houses not done
-- yet wait for the next start as they are; only a character that no longer exists frees its house (before, a failed
-- read of the owner freed it). A warning counts once a day (WARNING_GAP), however often the server starts. A pass that
-- freed a house or warned an owner saves the server before the start ends, as Canary's own house transfer does: the
-- items moved to the owner's inbox are saved with the player at once, the house's floor and the notices only at a save
-- (a crash before it put the items back on the floor: in the inbox and on the floor).
TibiaOTHouseUpkeep = {
	RENT_PERIOD_DAYS = 7,
	MAX_WARNINGS = 7,
	VIP_INACTIVITY_DAYS = VipPerks and VipPerks.houseDays or 10, -- data/libs/systems/vip.lua
	WARNING_GAP = 20 * 3600, -- seconds between two warnings of a house (the daily start, not a restart within hours)
}

local DAY = 86400
local oldRentKV = function() -- the state before lunaris_house_rent (carried over once by the pass)
	return kv.scoped("tibiaot-house-rent")
end
local noticeKV = function()
	return kv.scoped("tibiaot-house-notices")
end

-- One row per owned house (removed when the house is freed), so it stays as small as the map's houses.
db.query([[CREATE TABLE IF NOT EXISTS `lunaris_house_rent` (
	`house_id` INT UNSIGNED NOT NULL,
	`owner` INT NOT NULL,
	`paid_until` BIGINT NOT NULL,
	`warnings` TINYINT UNSIGNED NOT NULL DEFAULT 0,
	`warned_at` BIGINT NOT NULL DEFAULT 0,
	PRIMARY KEY (`house_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])
-- (a table made before `warned_at`, on a test server the day it was written)
db.query("ALTER TABLE `lunaris_house_rent` ADD COLUMN IF NOT EXISTS `warned_at` BIGINT NOT NULL DEFAULT 0")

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

-- Every house's rent state by house id, or nil when the database did not answer (the query always has its first row,
-- so an empty table and a failed read are told apart).
local function loadStates()
	local resultId = db.storeQuery("SELECT 0 AS `house_id`, 0 AS `owner`, 0 AS `paid_until`, 0 AS `warnings`, 0 AS `warned_at` UNION ALL SELECT `house_id`, `owner`, `paid_until`, `warnings`, `warned_at` FROM `lunaris_house_rent`")
	if not resultId then
		return nil
	end
	local states = {}
	repeat
		local houseId = Result.getNumber(resultId, "house_id")
		if houseId ~= 0 then
			states[houseId] = {
				owner = Result.getNumber(resultId, "owner"),
				paidUntil = Result.getNumber(resultId, "paid_until"),
				warnings = Result.getNumber(resultId, "warnings"),
				warnedAt = Result.getNumber(resultId, "warned_at"),
			}
		end
	until not Result.next(resultId)
	Result.free(resultId)
	return states
end

-- The owner's row; false when no such character exists, nil when the database did not answer (storeQuery gives false
-- for both, so a count, which always has a row, tells them apart).
local function ownerRow(guid)
	local resultId = db.storeQuery("SELECT `p`.`lastlogin`, COALESCE(`a`.`vip_until`, 0) AS `vip_until` FROM `players` `p` LEFT JOIN `accounts` `a` ON `a`.`id` = `p`.`account_id` WHERE `p`.`id` = " .. guid)
	if resultId then
		local row = {
			lastLogin = Result.getNumber(resultId, "lastlogin"),
			vipUntil = Result.getNumber(resultId, "vip_until"), -- LunarisOT VIP (data/libs/systems/vip.lua)
		}
		Result.free(resultId)
		return row
	end
	resultId = db.storeQuery("SELECT COUNT(*) AS `n` FROM `players` WHERE `id` = " .. guid)
	if not resultId then
		return nil
	end
	local count = Result.getNumber(resultId, "n")
	Result.free(resultId)
	if count == 0 then
		return false
	end
	return nil -- (the row is there now: left for the next start)
end

-- Writes a house's state; a row that already has this owner keeps its own (a new owner, and the carry-over from the
-- KV store, run twice, change nothing the second time).
local function setState(houseId, guid, paidUntil, warnings)
	-- (MariaDB assigns left to right: `owner` last, so the IFs compare with the row's own owner)
	return db.query(string.format("INSERT INTO `lunaris_house_rent` (`house_id`, `owner`, `paid_until`, `warnings`, `warned_at`) VALUES (%d, %d, %d, %d, 0) ON DUPLICATE KEY UPDATE `paid_until` = IF(`owner` = VALUES(`owner`), `paid_until`, VALUES(`paid_until`)), `warnings` = IF(`owner` = VALUES(`owner`), `warnings`, VALUES(`warnings`)), `warned_at` = IF(`owner` = VALUES(`owner`), `warned_at`, 0), `owner` = VALUES(`owner`)", houseId, guid, paidUntil, warnings))
end

local function removeState(houseId)
	return db.query("DELETE FROM `lunaris_house_rent` WHERE `house_id` = " .. houseId)
end

-- Takes the rent from the owner's bank and moves "paid until" in one statement (both or neither; the bank must cover
-- it), then reads "paid until" back: the new date when this pass charged, an older one when the bank was short, nil
-- when the database did not answer. The balance changes in SQL by the rent, so a website change at the same moment
-- adds to it (the statement waits for that row).
local function chargeRent(houseId, guid, rent, now, paidUntil)
	if not db.query(string.format("UPDATE `lunaris_house_rent` `r` JOIN `players` `p` ON `p`.`id` = `r`.`owner` SET `p`.`balance` = `p`.`balance` - %d, `r`.`paid_until` = %d, `r`.`warnings` = 0 WHERE `r`.`house_id` = %d AND `r`.`owner` = %d AND `r`.`paid_until` <= %d AND `p`.`balance` >= %d", rent, paidUntil, houseId, guid, now, rent)) then
		return nil
	end
	local resultId = db.storeQuery(string.format("SELECT `paid_until` FROM `lunaris_house_rent` WHERE `house_id` = %d AND `owner` = %d", houseId, guid))
	if not resultId then
		return nil
	end
	local value = Result.getNumber(resultId, "paid_until")
	Result.free(resultId)
	return value
end

-- The house goes to nobody; Canary moves its items to the owner's inbox and saves the owner. Returns false when the
-- state row could not be removed (the next pass removes it: the house has no owner then).
local function loseHouse(house, guid, reason)
	house:setHouseOwner(0)
	logger.info("[TibiaOTHouseUpkeep] {} lost {} ({})", guid, house:getName(), reason)
	TibiaOTHouseUpkeep.notify(guid, string.format("You have lost your house \"%s\" %s. Its items are in your depot.", house:getName(), reason))
	return removeState(house:getId())
end

-- One house. Returns false when the database did not answer: the pass stops there.
local function upkeepHouse(house, state, now, period, inactivityDays, vipOn, stats)
	local houseId, guid = house:getId(), house:getOwnerGuid()
	local key = tostring(houseId)
	local old = oldRentKV():get(key)
	if old ~= nil then
		if type(old) == "table" and not state and guid ~= 0 and tonumber(old.owner) == guid then
			-- (values as the file before wrote them; anything else is held to the range it could have)
			local paidUntil = math.floor(math.min(math.max(tonumber(old.paidUntil) or (now + period), 0), now + period))
			local warnings = math.floor(math.min(math.max(tonumber(old.warnings) or 0, 0), TibiaOTHouseUpkeep.MAX_WARNINGS))
			if not setState(houseId, guid, paidUntil, warnings) then
				return false
			end
			state = { owner = guid, paidUntil = paidUntil, warnings = warnings, warnedAt = 0 }
		end
		oldRentKV():remove(key)
	end

	if guid == 0 then
		return not state or removeState(houseId)
	end
	stats.owned = stats.owned + 1
	local owner = ownerRow(guid)
	if owner == nil then
		return false
	end
	if owner == false then
		-- (deleting a character frees its houses by the players table's trigger; this catches the rest)
		house:setHouseOwner(0)
		logger.info("[TibiaOTHouseUpkeep] {} freed: its owner {} no longer exists", house:getName(), guid)
		stats.lost = stats.lost + 1
		return removeState(houseId)
	end

	local online = Player(guid)
	local limit = inactivityDays
	if vipOn and owner.vipUntil > now then
		limit = math.max(limit, TibiaOTHouseUpkeep.VIP_INACTIVITY_DAYS)
	end
	if limit > 0 and not online and now - owner.lastLogin >= limit * DAY then
		stats.lost = stats.lost + 1
		return loseHouse(house, guid, string.format("because you did not log in for %d days", limit))
	end
	if not state or state.owner ~= guid then
		-- new owner (auction, transfer or first run): the first period counts as paid
		return setState(houseId, guid, now + period, 0)
	end
	-- (an online owner pays at a later start: at a start nobody is online, only tests run a pass with players online)
	if state.paidUntil > now or online then
		return true
	end

	local rent = math.max(0, house:getRent())
	local paidUntil = chargeRent(houseId, guid, rent, now, now + period)
	if paidUntil == nil then
		return false
	end
	if paidUntil == now + period then
		stats.charged = stats.charged + 1
	elseif paidUntil > now then
		-- paid meanwhile by another pass
	elseif now - state.warnedAt < TibiaOTHouseUpkeep.WARNING_GAP then
		-- (warned at a start a few hours ago: the next warning, or the loss, waits for the next day's start)
	elseif state.warnings >= TibiaOTHouseUpkeep.MAX_WARNINGS then
		stats.lost = stats.lost + 1
		return loseHouse(house, guid, "because its rent was not paid")
	else
		local warnings = state.warnings + 1
		if not db.query(string.format("UPDATE `lunaris_house_rent` SET `warnings` = %d, `warned_at` = %d WHERE `house_id` = %d AND `owner` = %d AND `warnings` = %d AND `warned_at` = %d", warnings, now, houseId, guid, state.warnings, state.warnedAt)) then
			return false
		end
		-- (read back: the owner is told only by the pass that gave the warning)
		local resultId = db.storeQuery(string.format("SELECT `warnings`, `warned_at` FROM `lunaris_house_rent` WHERE `house_id` = %d AND `owner` = %d", houseId, guid))
		if not resultId then
			return false
		end
		local given = Result.getNumber(resultId, "warnings") == warnings and Result.getNumber(resultId, "warned_at") == now
		Result.free(resultId)
		if not given then
			return true
		end
		stats.warned = stats.warned + 1
		TibiaOTHouseUpkeep.notify(guid, string.format("The weekly rent of %s gold for your house \"%s\" is due and your bank account does not cover it. Deposit the money: it is taken at the next server save. After %d more server save%s without payment you lose the house.", formatGold(rent), house:getName(), TibiaOTHouseUpkeep.MAX_WARNINGS - warnings + 1, TibiaOTHouseUpkeep.MAX_WARNINGS - warnings + 1 == 1 and "" or "s"))
	end
	return true
end

-- One pass over all houses; `now` and `onlyHouses` (a set of house ids: the pass looks at no other) only by tests.
function TibiaOTHouseUpkeep.run(now, onlyHouses)
	now = now or os.time()
	local period = TibiaOTHouseUpkeep.RENT_PERIOD_DAYS * DAY
	local inactivityDays = configManager.getNumber(configKeys.HOUSE_LOSE_AFTER_INACTIVITY)
	local vipOn = VipPerks and VipPerks.enabled
	local stats = { owned = 0, charged = 0, warned = 0, lost = 0, stopped = false }
	local states = loadStates()
	if not states then
		logger.error("[TibiaOTHouseUpkeep] the rent table could not be read: no house was looked at, all wait for the next start")
		stats.stopped = true
		return stats
	end
	local houses = Game.getHouses()
	local owners = 0
	for _, house in ipairs(houses) do
		if house:getOwnerGuid() ~= 0 then
			owners = owners + 1
		end
	end
	if owners == 0 and next(states) then
		-- (rent rows but no house with an owner: the houses' owners did not load; freeing every row would hand each
		-- owner a free week once they are back)
		logger.error("[TibiaOTHouseUpkeep] no house has an owner, but the rent table has rows: no house was looked at")
		stats.stopped = true
		return stats
	end
	for _, house in ipairs(houses) do
		if not onlyHouses or onlyHouses[house:getId()] then
			if not upkeepHouse(house, states[house:getId()], now, period, inactivityDays, vipOn, stats) then
				logger.error("[TibiaOTHouseUpkeep] the database did not answer at {} (owner {}): the pass stops, the houses not done yet wait for the next start", house:getName(), house:getOwnerGuid())
				stats.stopped = true
				break
			end
		end
	end
	return stats
end

-- True when the house items' table has rows while no house in the game holds an item: their load at this start failed
-- (finding (202)), and a save now would empty the table for good. Asked before the pass (a lost house's items leave its
-- floor in it).
local function houseItemsMissing()
	local resultId = db.storeQuery("SELECT COUNT(*) AS `n` FROM `tile_store`")
	if not resultId then
		return true -- (unknown: no save)
	end
	local stored = Result.getNumber(resultId, "n")
	Result.free(resultId)
	if stored == 0 then
		return false
	end
	for _, house in ipairs(Game.getHouses()) do
		if #(house:getItems() or {}) > 0 then
			return false
		end
	end
	return true
end

local upkeep = GlobalEvent("TibiaOTHouseUpkeep")

function upkeep.onStartup()
	local itemsMissing = houseItemsMissing()
	local stats = TibiaOTHouseUpkeep.run()
	logger.info("[TibiaOTHouseUpkeep] {} owned houses: {} rents paid, {} warnings, {} lost", stats.owned, stats.charged, stats.warned, stats.lost)
	if stats.lost + stats.warned > 0 then
		-- (now, before the game opens, as Canary saves after its own house transfers at the start; the save runs in
		-- this call, toggleSaveAsync = false)
		if itemsMissing then
			logger.error("[TibiaOTHouseUpkeep] no save after the pass: the house items' table has rows, but no house holds an item (their load failed?)")
		else
			logger.info("[TibiaOTHouseUpkeep] saving the server: {} house(s) changed hands and {} owner(s) were warned at this start", stats.lost, stats.warned)
			saveServer()
		end
	end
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
