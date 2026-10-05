-- TibiaOT: LunarisOT Founder packs (Phase 2, owner decision D17). Sold on the website before the launch
-- (website/plugins/lunaris-payments, table lunaris_founders) and delivered here from the launch on (deliver_after):
--   the pack's Lunari and VIP days once per account, at the account's first login after the launch;
--   its outfits (both addons) and mounts to every character of the account, at the character's login;
--   the Founder mark when others look at the character (data/scripts/eventcallbacks/player/on_look.lua).
-- A pack refunded or charged back on the website (revoked = 1) loses its outfits, mounts and mark again at the next
-- login (the website takes the Lunari back). Cyclopedia titles are hard-coded in the engine, so the mark is look text.
Founder = {
	kvItems = "founder-items", -- per character: ids of the packs whose items this character got ("3,7")
	kvName = "founder-name", -- per character: the best pack's name, for the look text
}

db.query([[CREATE TABLE IF NOT EXISTS `lunaris_founders` (
	`id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
	`account_id` INT UNSIGNED NOT NULL,
	`payment_id` INT UNSIGNED NOT NULL,
	`pack` VARCHAR(16) NOT NULL,
	`name` VARCHAR(32) NOT NULL,
	`coins` INT UNSIGNED NOT NULL,
	`vip_days` INT UNSIGNED NOT NULL DEFAULT 0,
	`mounts` VARCHAR(64) NOT NULL DEFAULT '',
	`outfits` VARCHAR(64) NOT NULL DEFAULT '',
	`deliver_after` INT UNSIGNED NOT NULL,
	`delivered_at` INT UNSIGNED NOT NULL DEFAULT 0,
	`revoked` TINYINT(1) NOT NULL DEFAULT 0,
	`created_at` INT UNSIGNED NOT NULL,
	PRIMARY KEY (`id`),
	UNIQUE KEY `payment` (`payment_id`),
	KEY `account` (`account_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])

local function numbers(text)
	local list = {}
	for n in tostring(text or ""):gmatch("%d+") do
		list[#list + 1] = tonumber(n)
	end
	return list
end

-- the account's packs, the biggest first
local function founderRows(accountId)
	local rows = {}
	local resultId = db.storeQuery("SELECT `id`, `payment_id`, `name`, `coins`, `vip_days`, `mounts`, `outfits`, `deliver_after`, `delivered_at`, `revoked` FROM `lunaris_founders` WHERE `account_id` = " .. accountId .. " ORDER BY `coins` DESC, `id`")
	if resultId then
		repeat
			rows[#rows + 1] = {
				id = Result.getNumber(resultId, "id"),
				paymentId = Result.getNumber(resultId, "payment_id"),
				name = Result.getString(resultId, "name"),
				coins = Result.getNumber(resultId, "coins"),
				vipDays = Result.getNumber(resultId, "vip_days"),
				mounts = numbers(Result.getString(resultId, "mounts")),
				outfits = numbers(Result.getString(resultId, "outfits")), -- male and female look types
				deliverAfter = Result.getNumber(resultId, "deliver_after"),
				deliveredAt = Result.getNumber(resultId, "delivered_at"),
				revoked = Result.getNumber(resultId, "revoked") == 1,
			}
		until not Result.next(resultId)
		Result.free(resultId)
	end
	return rows
end

-- the pack's Lunari and VIP days, once per account: the first character to log in after the launch claims them
local function deliverAccountPart(player, row, now)
	db.query(string.format("UPDATE `lunaris_founders` SET `delivered_at` = %d WHERE `id` = %d AND `delivered_at` = 0 AND `revoked` = 0", now, row.id))
	local claimed = false
	local resultId = db.storeQuery("SELECT `delivered_at` FROM `lunaris_founders` WHERE `id` = " .. row.id)
	if resultId then
		claimed = Result.getNumber(resultId, "delivered_at") == now
		Result.free(resultId)
	end
	if not claimed then
		return false
	end
	row.deliveredAt = now
	local accountId = player:getAccountId()
	if row.coins > 0 then
		player:addTibiaCoins(row.coins)
		GameStore.insertHistory(accountId, GameStore.HistoryTypes.HISTORY_TYPE_NONE, row.name .. " Founder Pack", row.coins, GameStore.CoinType.Coin)
		-- the website takes these coins back if the payment is refunded or charged back later
		db.query(string.format("UPDATE `lunaris_payments` SET `coins_credited` = %d WHERE `id` = %d", row.coins, row.paymentId))
		db.query(string.format("INSERT INTO `lunaris_coin_ledger` (`account_id`, `payment_id`, `coins`, `balance_after`, `reason`, `note`, `created_at`) VALUES (%d, %d, %d, %d, 'founder', %s, %d)", accountId, row.paymentId, row.coins, player:getTibiaCoins(), db.escapeString(row.name .. " Founder pack delivered in the game"), now))
	end
	if row.vipDays > 0 then
		player:addVipDays(row.vipDays)
		player:addVipDaysBought(row.vipDays) -- TibiaOT (D78): the pack's VIP was bought, so it counts for loyalty
		player:syncVip(true)
	end
	return true
end

local function ownedPacks(player)
	local owned = {}
	for _, id in ipairs(numbers(player:kv():get(Founder.kvItems))) do
		owned[id] = true
	end
	return owned
end

local function saveOwnedPacks(player, owned)
	local ids = {}
	for id in pairs(owned) do
		ids[#ids + 1] = id
	end
	if #ids > 0 then
		table.sort(ids)
		player:kv():set(Founder.kvItems, table.concat(ids, ","))
	else
		player:kv():remove(Founder.kvItems)
	end
end

-- called at login (data/scripts/creaturescripts/player/login.lua)
function Player.checkFounderOnLogin(self)
	local rows = founderRows(self:getAccountId())
	if #rows == 0 then
		self:kv():remove(Founder.kvName)
		return
	end
	local now = os.time()
	local owned = ownedPacks(self)
	local keepMounts, keepOutfits, best = {}, {}, nil

	for _, row in ipairs(rows) do
		if not row.revoked and row.deliveredAt == 0 and row.deliverAfter <= now and deliverAccountPart(self, row, now) then
			local extras = {}
			if row.coins > 0 then
				extras[#extras + 1] = row.coins .. " Lunari"
			end
			if row.vipDays > 0 then
				extras[#extras + 1] = row.vipDays .. " days of VIP"
			end
			self:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("Welcome, Founder! Your %s Founder Pack arrived: %s.", row.name, table.concat(extras, " and ")))
		end
		if not row.revoked and row.deliveredAt > 0 then
			best = best or row
			for _, mount in ipairs(row.mounts) do
				keepMounts[mount] = true
			end
			for _, look in ipairs(row.outfits) do
				keepOutfits[look] = true
			end
		end
	end

	-- items for this character
	for _, row in ipairs(rows) do
		if not row.revoked and row.deliveredAt > 0 and not owned[row.id] then
			for _, mount in ipairs(row.mounts) do
				self:addMount(mount)
			end
			for _, look in ipairs(row.outfits) do
				self:addOutfitAddon(look, 3)
			end
			owned[row.id] = true
			self:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("Your %s Founder outfits and mounts are ready. They never come back to the store.", row.name))
		elseif row.revoked then
			-- at every login: the engine can bring removed outfits back from old saved keys (Player.removeOutfitsForever)
			for _, mount in ipairs(row.mounts) do
				if not keepMounts[mount] and self:hasMount(mount) then
					self:removeMount(mount)
				end
			end
			local drop = {}
			for _, look in ipairs(row.outfits) do
				if not keepOutfits[look] then
					drop[#drop + 1] = look
				end
			end
			if #drop > 0 and self:removeOutfitsForever(drop) > 0 then
				local current = self:getOutfit()
				if table.contains(drop, current.lookType) then
					current.lookType = self:getSex() == PLAYERSEX_FEMALE and 136 or 128
					current.lookAddons = 0
					self:setOutfit(current)
				end
			end
			if owned[row.id] then
				owned[row.id] = nil
				self:sendTextMessage(MESSAGE_STATUS, string.format("Your %s Founder Pack was refunded, so its outfits and mounts were removed.", row.name))
			end
		end
	end
	saveOwnedPacks(self, owned)

	if best then
		self:kv():set(Founder.kvName, best.name)
	else
		self:kv():remove(Founder.kvName)
	end
end

-- the best Founder pack's name ("Full Moon"), or nil
function Player.getFounderName(self)
	return self:kv():get(Founder.kvName)
end
