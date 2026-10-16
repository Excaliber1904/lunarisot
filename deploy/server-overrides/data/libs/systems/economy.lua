-- TibiaOT: LunarisOT economy report (Phase 3 #8a, owner decision D24; economy principle D21). Once per server day,
-- two minutes after the start-up that follows the 06:00 server save (everything was just saved; an hourly check
-- covers a server that did not restart), a snapshot counts:
--   all gold by place: bank, carried, depot, mail inbox, reward chest, market buy offers, houses (counted in the
--   game: floors, chests, backpacks), guild banks; Lunari on accounts; every item type (pieces);
--   each character's gold by place (a row for every character holding holderMin or more; 1 = every character with
--   gold, so the top holders, gainers and the places' totals on the website always add up).
-- and raises alerts (Admin > Economy, the log, one line to the GMs online):
--   world gold up worldAlertPercent% in a day (once the world holds worldAlertMin),
--   an account gaining accountAlertPercent% of the world's gold in a day (between accountAlertMin and Max),
--   a rare item (at most rareMax pieces, already around a week ago) gaining rareMinGain pieces and rareGainPercent%,
--   a character below lowLevel holding lowLevelGold (again only when it doubled within 30 days),
--   a market sale at marketTimes an item's usual price (at least marketMinPrice in total, marketMinTrades earlier).
-- Staff characters (group 4+, or on an account of type 4+) are left out. The database work runs as queued queries on
-- the database thread; only the house count and the arithmetic run in the game (milliseconds).
Economy = {
	settings = {
		startDelaySeconds = 120,
		holderMin = 1,
		keepHolderDays = 90,
		keepItemDays = 35,
		worldAlertPercent = 20, -- EverQuest II found a gold dupe from a 20% jump in 24 hours
		worldAlertMin = 500000000,
		accountAlertPercent = 5,
		accountAlertMin = 10000000,
		accountAlertMax = 500000000,
		rareMax = 200,
		rareMinGain = 5,
		rareGainPercent = 50,
		lowLevel = 50,
		lowLevelGold = 10000000,
		marketTimes = 10,
		marketMinPrice = 1000000,
		marketMinTrades = 3,
		transferMin = 1000000, -- bank transfers and trades of this much gold or more are logged
		keepTransferDays = 180,
	},
	CURRENCY = { [3031] = 1, [3035] = 100, [3043] = 10000 },
	PLACES = { "bank", "carried", "depot", "inbox", "rewards", "market", "houses", "guilds" },
}

db.query([[CREATE TABLE IF NOT EXISTS `lunaris_economy_daily` (
	`day` DATE NOT NULL,
	`created_at` INT UNSIGNED NOT NULL,
	`total` BIGINT UNSIGNED NOT NULL DEFAULT 0,
	`bank` BIGINT UNSIGNED NOT NULL DEFAULT 0,
	`carried` BIGINT UNSIGNED NOT NULL DEFAULT 0,
	`depot` BIGINT UNSIGNED NOT NULL DEFAULT 0,
	`inbox` BIGINT UNSIGNED NOT NULL DEFAULT 0,
	`rewards` BIGINT UNSIGNED NOT NULL DEFAULT 0,
	`market` BIGINT UNSIGNED NOT NULL DEFAULT 0,
	`houses` BIGINT UNSIGNED NOT NULL DEFAULT 0,
	`guilds` BIGINT UNSIGNED NOT NULL DEFAULT 0,
	`coins` BIGINT UNSIGNED NOT NULL DEFAULT 0,
	`coins_transferable` BIGINT UNSIGNED NOT NULL DEFAULT 0,
	`characters` INT UNSIGNED NOT NULL DEFAULT 0,
	`holders` INT UNSIGNED NOT NULL DEFAULT 0,
	`alerts` INT UNSIGNED NOT NULL DEFAULT 0,
	`seconds` DECIMAL(8,2) NOT NULL DEFAULT 0,
	PRIMARY KEY (`day`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])

db.query([[CREATE TABLE IF NOT EXISTS `lunaris_economy_holders` (
	`day` DATE NOT NULL,
	`player_id` INT NOT NULL,
	`account_id` INT NOT NULL,
	`level` INT NOT NULL,
	`gold` BIGINT UNSIGNED NOT NULL,
	`bank` BIGINT UNSIGNED NOT NULL DEFAULT 0,
	PRIMARY KEY (`day`, `player_id`),
	KEY `account` (`account_id`, `day`),
	KEY `player` (`player_id`, `day`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])
-- each character's gold by place and its name that day (added after the first version of the table)
for _, column in ipairs({ "carried", "depot", "inbox", "rewards", "market", "houses" }) do
	db.query("ALTER TABLE `lunaris_economy_holders` ADD COLUMN IF NOT EXISTS `" .. column .. "` BIGINT UNSIGNED NOT NULL DEFAULT 0")
end
db.query("ALTER TABLE `lunaris_economy_holders` ADD COLUMN IF NOT EXISTS `name` VARCHAR(255) NOT NULL DEFAULT ''")

db.query([[CREATE TABLE IF NOT EXISTS `lunaris_economy_items` (
	`day` DATE NOT NULL,
	`itemtype` INT NOT NULL,
	`total` BIGINT UNSIGNED NOT NULL,
	PRIMARY KEY (`day`, `itemtype`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])

-- one alert per kind, subject and day (subject: account id, player id, item id, market history id, or 0 for the world)
db.query([[CREATE TABLE IF NOT EXISTS `lunaris_economy_alerts` (
	`id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
	`day` DATE NOT NULL,
	`kind` VARCHAR(16) NOT NULL,
	`subject_id` INT NOT NULL DEFAULT 0,
	`subject` VARCHAR(64) NOT NULL DEFAULT '',
	`text` VARCHAR(512) NOT NULL,
	`value` BIGINT NOT NULL DEFAULT 0,
	`status` VARCHAR(10) NOT NULL DEFAULT 'open',
	`reviewed_by` INT NOT NULL DEFAULT 0,
	`reviewed_at` INT UNSIGNED NOT NULL DEFAULT 0,
	`note` VARCHAR(512) NOT NULL DEFAULT '',
	`created_at` INT UNSIGNED NOT NULL,
	PRIMARY KEY (`id`),
	UNIQUE KEY `subject` (`kind`, `subject_id`, `day`),
	KEY `status` (`status`, `day`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])

-- big gold moves between characters (bank transfers, trades): bot farms feeding a buyer, real-money trading
db.query([[CREATE TABLE IF NOT EXISTS `lunaris_gold_transfers` (
	`id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
	`created_at` INT UNSIGNED NOT NULL,
	`kind` VARCHAR(8) NOT NULL,
	`from_id` INT NOT NULL,
	`from_account` INT NOT NULL,
	`from_ip` INT UNSIGNED NOT NULL DEFAULT 0,
	`to_id` INT NOT NULL,
	`to_account` INT NOT NULL,
	`to_ip` INT UNSIGNED NOT NULL DEFAULT 0,
	`amount` BIGINT UNSIGNED NOT NULL,
	`note` VARCHAR(255) NOT NULL DEFAULT '',
	PRIMARY KEY (`id`),
	KEY `created` (`created_at`),
	KEY `to_account` (`to_account`, `created_at`),
	KEY `from_account` (`from_account`, `created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]])

-- "1,234,567" / "12.3kk" / "1.2kkk" (players say kk for millions, kkk for billions)
function Economy.gold(amount)
	amount = math.floor(amount or 0)
	if math.abs(amount) >= 1000000000 then
		local text = string.format("%.1fkkk", amount / 1000000000)
		return (text:gsub("%.0kkk$", "kkk"))
	end
	if math.abs(amount) >= 1000000 then
		local text = string.format("%.1fkk", amount / 1000000)
		return (text:gsub("%.0kk$", "kk"))
	end
	local text, n = tostring(amount), 0
	repeat
		text, n = text:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
	until n == 0
	return text
end

local stackable = {}
local function isStackable(id)
	local value = stackable[id]
	if value == nil then
		local itemType = ItemType(id)
		value = itemType and itemType:getId() ~= 0 and itemType:isStackable() or false
		stackable[id] = value
	end
	return value
end

-- gold and pieces inside a house (floors, containers in containers); returns gold, and adds pieces to `items`
function Economy.houseItems(house, items)
	local gold = 0
	local function add(item)
		local id = item:getId()
		local count = isStackable(id) and item:getCount() or 1
		local worth = Economy.CURRENCY[id]
		if worth then
			gold = gold + count * worth
		end
		items[id] = (items[id] or 0) + count
	end
	for _, item in ipairs(house:getItems() or {}) do
		add(item)
		if item:isContainer() then
			for _, inner in ipairs(item:getItems(true) or {}) do
				add(inner)
			end
		end
	end
	return gold
end

-- the alert rules (pure, for the tests)
function Economy.worldJump(yesterday, today)
	local cfg = Economy.settings
	if yesterday < cfg.worldAlertMin or today - yesterday < yesterday * cfg.worldAlertPercent / 100 then
		return nil
	end
	return string.format("World gold +%d%% in a day (%s to %s)", math.floor((today - yesterday) * 100 / yesterday), Economy.gold(yesterday), Economy.gold(today))
end

function Economy.accountThreshold(worldYesterday)
	local cfg = Economy.settings
	return math.min(cfg.accountAlertMax, math.max(cfg.accountAlertMin, math.floor(worldYesterday * cfg.accountAlertPercent / 100)))
end

function Economy.rareJump(yesterday, today, weekAgo)
	local cfg = Economy.settings
	return yesterday >= 1 and yesterday <= cfg.rareMax and (weekAgo or 0) >= 1 and today - yesterday >= cfg.rareMinGain and today * 100 >= yesterday * (100 + cfg.rareGainPercent)
end

local function notifyStaff(text)
	local told = 0
	for _, player in ipairs(Game.getPlayers()) do
		if player:getGroup():getAccess() then
			player:sendTextMessage(MESSAGE_ADMINISTRATOR, "[Economy] " .. text)
			told = told + 1
		end
	end
	return told
end

local function scalar(query, column)
	local value
	local resultId = db.storeQuery(query)
	if resultId then
		value = Result.getNumber(resultId, column)
		Result.free(resultId)
	end
	return value
end

-- records an alert once per kind/subject/day; returns true when it is new
local function raiseAlert(snap, kind, subjectId, subject, text, value)
	local exists = scalar(string.format("SELECT COUNT(*) AS `n` FROM `lunaris_economy_alerts` WHERE `kind` = %s AND `subject_id` = %d AND `day` = '%s'", db.escapeString(kind), subjectId, snap.day), "n")
	if exists and exists > 0 then
		return false
	end
	db.query(string.format("INSERT INTO `lunaris_economy_alerts` (`day`, `kind`, `subject_id`, `subject`, `text`, `value`, `created_at`) VALUES ('%s', %s, %d, %s, %s, %d, %d)", snap.day, db.escapeString(kind), subjectId, db.escapeString(subject:sub(1, 64)), db.escapeString(text:sub(1, 512)), math.floor(value), snap.now))
	logger.info("[Economy] alert ({}): {}", kind, text)
	snap.alerts[#snap.alerts + 1] = text
	return true
end

local function eachRow(resultId, fn)
	if resultId then
		repeat
			fn(resultId)
		until not Result.next(resultId)
	end
end

local function daysBefore(day, n)
	local y, m, d = day:match("^(%d+)-(%d+)-(%d+)$")
	return os.date("%Y-%m-%d", os.time({ year = tonumber(y), month = tonumber(m), day = tonumber(d) - n, hour = 12 }))
end

-- the queued queries of a snapshot, in order; each handler reads its result into `snap`
local function steps(snap)
	local list = {}
	local function step(query, handler)
		list[#list + 1] = { query = query, handler = handler }
	end
	local function goldOf(guid)
		return snap.players[guid]
	end
	local currencyIds = "3031, 3035, 3043"

	step(function()
		return "SELECT `p`.`id` FROM `players` `p` LEFT JOIN `accounts` `a` ON `a`.`id` = `p`.`account_id` WHERE `p`.`group_id` >= 4 OR `a`.`type` >= 4"
	end, function(resultId)
		local ids = {}
		eachRow(resultId, function(r)
			ids[#ids + 1] = Result.getNumber(r, "id")
		end)
		snap.exclude = #ids > 0 and (" AND `player_id` NOT IN (" .. table.concat(ids, ", ") .. ")") or ""
	end)
	step(function()
		return "SELECT `p`.`id`, `p`.`name`, `p`.`account_id`, `p`.`level`, `p`.`balance` FROM `players` `p` JOIN `accounts` `a` ON `a`.`id` = `p`.`account_id` WHERE `p`.`group_id` < 4 AND `a`.`type` < 4"
	end, function(resultId)
		eachRow(resultId, function(r)
			local bank = Result.getNumber(r, "balance")
			snap.players[Result.getNumber(r, "id")] = { account = Result.getNumber(r, "account_id"), level = Result.getNumber(r, "level"), name = Result.getString(r, "name"), bank = bank, gold = bank, at = { carried = 0, depot = 0, inbox = 0, rewards = 0, market = 0, houses = 0 } }
			snap.places.bank = snap.places.bank + bank
			snap.characters = snap.characters + 1
		end)
	end)
	for _, source in ipairs({ { "player_items", "carried" }, { "player_depotitems", "depot" }, { "player_inboxitems", "inbox" }, { "player_rewards", "rewards" } }) do
		local tableName, place = source[1], source[2]
		step(function()
			return string.format("SELECT `player_id`, `itemtype`, SUM(`count`) AS `n` FROM `%s` WHERE `itemtype` IN (%s) GROUP BY `player_id`, `itemtype`", tableName, currencyIds)
		end, function(resultId)
			eachRow(resultId, function(r)
				local p = goldOf(Result.getNumber(r, "player_id"))
				if p then
					local gold = Result.getNumber(r, "n") * Economy.CURRENCY[Result.getNumber(r, "itemtype")]
					p.gold = p.gold + gold
					p.at[place] = p.at[place] + gold
					snap.places[place] = snap.places[place] + gold
				end
			end)
		end)
		step(function()
			return string.format("SELECT `itemtype`, COUNT(*) AS `c`, SUM(`count`) AS `n` FROM `%s` WHERE 1 = 1%s GROUP BY `itemtype`", tableName, snap.exclude)
		end, function(resultId)
			eachRow(resultId, function(r)
				local id = Result.getNumber(r, "itemtype")
				snap.items[id] = (snap.items[id] or 0) + (isStackable(id) and Result.getNumber(r, "n") or Result.getNumber(r, "c"))
			end)
		end)
	end
	step(function()
		return "SELECT `item_id`, SUM(`item_count`) AS `n` FROM `player_stash` WHERE 1 = 1" .. snap.exclude .. " GROUP BY `item_id`"
	end, function(resultId)
		eachRow(resultId, function(r)
			local id = Result.getNumber(r, "item_id")
			snap.items[id] = (snap.items[id] or 0) + Result.getNumber(r, "n")
		end)
	end)
	step(function()
		return "SELECT `player_id`, `sale`, `itemtype`, SUM(`amount`) AS `n`, SUM(`price` * `amount`) AS `gold` FROM `market_offers` GROUP BY `player_id`, `sale`, `itemtype`"
	end, function(resultId)
		eachRow(resultId, function(r)
			local p = goldOf(Result.getNumber(r, "player_id"))
			if p then
				if Result.getNumber(r, "sale") == 0 then
					local gold = Result.getNumber(r, "gold") -- a buy offer holds its gold
					p.gold = p.gold + gold
					p.at.market = p.at.market + gold
					snap.places.market = snap.places.market + gold
				else
					local id = Result.getNumber(r, "itemtype") -- a sell offer holds its items
					snap.items[id] = (snap.items[id] or 0) + Result.getNumber(r, "n")
				end
			end
		end)
	end)
	step(function()
		return "SELECT COALESCE(SUM(`balance`), 0) AS `n` FROM `guilds`"
	end, function(resultId)
		if resultId then
			snap.places.guilds = Result.getNumber(resultId, "n")
		end
	end)
	step(function()
		return "SELECT COALESCE(SUM(`coins`), 0) AS `c`, COALESCE(SUM(`coins_transferable`), 0) AS `t` FROM `accounts` WHERE `type` < 4"
	end, function(resultId)
		if resultId then
			snap.coins, snap.coinsTransferable = Result.getNumber(resultId, "c"), Result.getNumber(resultId, "t")
		end
	end)
	-- the day before and a week before, and the market's day
	step(function()
		return string.format("SELECT `total`, `created_at` FROM `lunaris_economy_daily` WHERE `day` = '%s'", daysBefore(snap.day, 1))
	end, function(resultId)
		if resultId then
			snap.yesterday = { total = Result.getNumber(resultId, "total"), at = Result.getNumber(resultId, "created_at") }
		end
	end)
	step(function()
		return string.format("SELECT `account_id`, SUM(`gold`) AS `g` FROM `lunaris_economy_holders` WHERE `day` = '%s' GROUP BY `account_id`", daysBefore(snap.day, 1))
	end, function(resultId)
		eachRow(resultId, function(r)
			snap.accountsBefore[Result.getNumber(r, "account_id")] = Result.getNumber(r, "g")
		end)
	end)
	for _, ago in ipairs({ 1, 7 }) do
		step(function()
			-- the day before: only rare items (the ones the rule looks at); a week before: every item
			return string.format("SELECT `itemtype`, `total` FROM `lunaris_economy_items` WHERE `day` = '%s'%s", daysBefore(snap.day, ago), ago == 1 and (" AND `total` <= " .. Economy.settings.rareMax) or "")
		end, function(resultId)
			local into = ago == 1 and snap.itemsYesterday or snap.itemsWeekAgo
			eachRow(resultId, function(r)
				into[Result.getNumber(r, "itemtype")] = Result.getNumber(r, "total")
			end)
		end)
	end
	step(function()
		snap.marketSince = snap.yesterday and snap.yesterday.at or (snap.now - 86400)
		return string.format("SELECT `id`, `player_id`, `itemtype`, `amount`, `price`, `inserted` FROM `market_history` WHERE `sale` = 1 AND `state` IN (3, 255) AND `inserted` >= %d AND `price` * `amount` >= %d", snap.marketSince, Economy.settings.marketMinPrice)
	end, function(resultId)
		eachRow(resultId, function(r)
			snap.sales[#snap.sales + 1] = { id = Result.getNumber(r, "id"), player = Result.getNumber(r, "player_id"), item = Result.getNumber(r, "itemtype"), amount = Result.getNumber(r, "amount"), price = Result.getNumber(r, "price"), at = Result.getNumber(r, "inserted") }
		end)
	end)
	step(function()
		return string.format("SELECT `itemtype`, COUNT(*) AS `n`, AVG(`price`) AS `avg` FROM `market_history` WHERE `sale` = 1 AND `state` IN (3, 255) AND `inserted` >= %d AND `inserted` < %d GROUP BY `itemtype`", snap.now - 30 * 86400, snap.marketSince)
	end, function(resultId)
		eachRow(resultId, function(r)
			snap.usualPrice[Result.getNumber(r, "itemtype")] = { trades = Result.getNumber(r, "n"), price = Result.getNumber(r, "avg") }
		end)
	end)
	return list
end

local function playerName(guid)
	local resultId = db.storeQuery("SELECT `name` FROM `players` WHERE `id` = " .. guid)
	if not resultId then
		return "#" .. guid
	end
	local name = Result.getString(resultId, "name")
	Result.free(resultId)
	return name
end

-- after the queries: houses, totals, alerts, rows
local function finish(snap, houses)
	local cfg = Economy.settings
	local finishStart = os.clock() -- systemTime() is the tick's cached time: no good inside one call
	for _, house in ipairs(houses or Game.getHouses()) do
		local owner = house:getOwnerGuid()
		if owner and owner > 0 then
			local gold = Economy.houseItems(house, snap.items)
			local p = snap.players[owner]
			if p and gold > 0 then
				p.gold = p.gold + gold
				p.at.houses = p.at.houses + gold
				snap.places.houses = snap.places.houses + gold
			end
		end
	end
	local total = 0
	for _, place in ipairs(Economy.PLACES) do
		total = total + snap.places[place]
	end
	snap.total = total
	local before = snap.yesterday and snap.yesterday.total or nil

	-- the world
	if before then
		local text = Economy.worldJump(before, total)
		if text then
			raiseAlert(snap, "world", 0, "World", text, total - before)
		end
	end
	-- accounts and low-level characters
	local accounts = {}
	for guid, p in pairs(snap.players) do
		accounts[p.account] = (accounts[p.account] or 0) + p.gold
		if p.level < cfg.lowLevel and p.gold >= cfg.lowLevelGold then
			local earlier = scalar(string.format("SELECT COALESCE(MAX(`value`), 0) AS `v` FROM `lunaris_economy_alerts` WHERE `kind` = 'lowlevel' AND `subject_id` = %d AND `day` >= '%s' AND `day` < '%s'", guid, daysBefore(snap.day, 30), snap.day), "v") or 0
			if p.gold >= earlier * 2 then
				local name = playerName(guid)
				raiseAlert(snap, "lowlevel", guid, name, string.format("%s (level %d) holds %s gold", name, p.level, Economy.gold(p.gold)), p.gold)
			end
		end
	end
	if before then
		local threshold = Economy.accountThreshold(before)
		for accountId, gold in pairs(accounts) do
			local gain = gold - (snap.accountsBefore[accountId] or 0)
			if gain >= threshold then
				local main, best = nil, -1
				for guid, p in pairs(snap.players) do
					if p.account == accountId and p.gold > best then
						main, best = guid, p.gold
					end
				end
				local name = main and playerName(main) or "?"
				raiseAlert(snap, "account", accountId, "Account " .. accountId .. " (" .. name .. ")", string.format("Account %d (%s) gained %s gold in a day (%s to %s)", accountId, name, Economy.gold(gain), Economy.gold(snap.accountsBefore[accountId] or 0), Economy.gold(gold)), gain)
			end
		end
	end
	-- rare items
	for id, yesterday in pairs(snap.itemsYesterday) do
		local today = snap.items[id] or 0
		if not Economy.CURRENCY[id] and Economy.rareJump(yesterday, today, snap.itemsWeekAgo[id]) then
			local itemType = ItemType(id)
			local name = itemType and itemType:getName() or ("item " .. id)
			raiseAlert(snap, "item", id, name, string.format("%s: %d pieces in the world, %d the day before (+%d%%)", name, today, yesterday, math.floor((today - yesterday) * 100 / yesterday)), today - yesterday)
		end
	end
	-- market sales far above the usual price
	for _, sale in ipairs(snap.sales) do
		local usual = snap.usualPrice[sale.item]
		if usual and usual.trades >= cfg.marketMinTrades and usual.price > 0 and sale.price >= usual.price * cfg.marketTimes then
			local itemType = ItemType(sale.item)
			local name = itemType and itemType:getName() or ("item " .. sale.item)
			local buyer = scalar(string.format("SELECT `player_id` FROM `market_history` WHERE `sale` = 0 AND `state` IN (3, 255) AND `itemtype` = %d AND `amount` = %d AND `price` = %d AND `inserted` BETWEEN %d AND %d LIMIT 1", sale.item, sale.amount, sale.price, sale.at - 2, sale.at + 2), "player_id")
			raiseAlert(snap, "market", sale.id, name, string.format("%s sold %dx %s for %s each to %s (usual %s, %d times more)", playerName(sale.player), sale.amount, name, Economy.gold(sale.price), buyer and playerName(buyer) or "?", Economy.gold(usual.price), math.floor(sale.price / usual.price)), sale.price * sale.amount)
		end
	end

	-- the rows: the day, the holders, the item counts
	local holders = {}
	for guid, p in pairs(snap.players) do
		if p.gold >= cfg.holderMin then
			local at = p.at
			holders[#holders + 1] = string.format("('%s', %d, %d, %d, %s, %d, %d, %d, %d, %d, %d, %d, %d)", snap.day, guid, p.account, p.level, db.escapeString(p.name), p.gold, p.bank, at.carried, at.depot, at.inbox, at.rewards, at.market, at.houses)
		end
	end
	local items = {}
	for id, count in pairs(snap.items) do
		if count > 0 then
			items[#items + 1] = string.format("('%s', %d, %d)", snap.day, id, count)
		end
	end
	-- The rows are written in this order, one after the other (the quality backlog chat, 2026-10-15; the quality review's
	-- (1b), lesson L01: they were separate async writes, which Canary runs in no order, so a day's DELETE could land after
	-- its INSERTs and take the day's holders and items away while its daily row counted them). On the database thread
	-- (each statement starts when the one before is done, db.asyncQuery's callback), or at once when `sync` (tests); the
	-- daily row comes last, so Admin > Economy never shows a day whose holders and items are not in yet.
	local writes = {}
	-- a snapshot taken again the same day (/economy) replaces the day's rows: no stale row stays behind
	writes[#writes + 1] = string.format("DELETE FROM `lunaris_economy_holders` WHERE `day` = '%s'", snap.day)
	writes[#writes + 1] = string.format("DELETE FROM `lunaris_economy_items` WHERE `day` = '%s'", snap.day)
	for first = 1, #holders, 500 do
		writes[#writes + 1] = "INSERT INTO `lunaris_economy_holders` (`day`, `player_id`, `account_id`, `level`, `name`, `gold`, `bank`, `carried`, `depot`, `inbox`, `rewards`, `market`, `houses`) VALUES " .. table.concat(holders, ", ", first, math.min(first + 499, #holders))
	end
	for first = 1, #items, 1000 do
		writes[#writes + 1] = "REPLACE INTO `lunaris_economy_items` (`day`, `itemtype`, `total`) VALUES " .. table.concat(items, ", ", first, math.min(first + 999, #items))
	end
	-- older rows go (counted from today, not from the snapshot's day: a test's made-up day must not delete real rows)
	local today = AntiBot.dayOf(os.time())
	writes[#writes + 1] = string.format("DELETE FROM `lunaris_economy_holders` WHERE `day` < '%s'", daysBefore(today, cfg.keepHolderDays))
	writes[#writes + 1] = string.format("DELETE FROM `lunaris_economy_items` WHERE `day` < '%s'", daysBefore(today, cfg.keepItemDays))
	writes[#writes + 1] = string.format("DELETE FROM `lunaris_gold_transfers` WHERE `created_at` < %d", os.time() - cfg.keepTransferDays * 86400)
	local p = snap.places
	snap.holders = #holders
	snap.gameMs = math.floor(snap.gameMs + (os.clock() - finishStart) * 1000)
	snap.seconds = (systemTime() - snap.clock) / 1000
	writes[#writes + 1] = string.format("REPLACE INTO `lunaris_economy_daily` (`day`, `created_at`, `total`, `bank`, `carried`, `depot`, `inbox`, `rewards`, `market`, `houses`, `guilds`, `coins`, `coins_transferable`, `characters`, `holders`, `alerts`, `seconds`) VALUES ('%s', %d, %d, %d, %d, %d, %d, %d, %d, %d, %d, %d, %d, %d, %d, %d, %.2f)", snap.day, snap.now, total, p.bank, p.carried, p.depot, p.inbox, p.rewards, p.market, p.houses, p.guilds, snap.coins, snap.coinsTransferable, snap.characters, #holders, #snap.alerts, snap.seconds)
	if snap.sync then
		for _, query in ipairs(writes) do
			db.query(query)
		end
	else
		local function writeFrom(i)
			if i > #writes then
				return
			end
			db.asyncQuery(writes[i], function(success)
				if not success then
					-- (the rest is not written: no daily row for a day whose rows are not all in)
					logger.error("[Economy] {}: the snapshot's write {} of {} failed, the rest not written", snap.day, i, #writes)
					return
				end
				writeFrom(i + 1)
			end)
		end
		writeFrom(1)
	end

	local change = before and before > 0 and string.format(" (%+.1f%% in a day)", (total - before) * 100 / before) or ""
	logger.info("[Economy] {}: {} gold in the world{}, {} Lunari, {} of {} characters hold gold, {} new alert(s); {} s, {} ms of it in the game", snap.day, Economy.gold(total), change, snap.coins, #holders, snap.characters, #snap.alerts, string.format("%.1f", snap.seconds), snap.gameMs)
	if #snap.alerts > 0 then
		snap.told = notifyStaff(string.format("%d new alert%s today. See Admin > Economy.", #snap.alerts, #snap.alerts == 1 and "" or "s"))
	end
	return snap
end

local running = false

-- Takes the snapshot for `day` (default: today's server day). options: sync (run the queries now; tests), houses (a
-- list of houses instead of the game's; tests), now, done(snap). Returns false when a snapshot is already running.
function Economy.snapshot(day, options)
	options = options or {}
	if running then
		return false
	end
	running = true
	local snap = {
		day = day or AntiBot.dayOf(os.time()),
		now = options.now or os.time(),
		clock = systemTime(),
		gameMs = 0, -- time spent in the game's thread (handlers, houses, alerts); the rest is the database's
		sync = options.sync,
		exclude = "",
		players = {},
		places = {},
		items = {},
		itemsYesterday = {},
		itemsWeekAgo = {},
		accountsBefore = {},
		sales = {},
		usualPrice = {},
		alerts = {},
		characters = 0,
		coins = 0,
		coinsTransferable = 0,
	}
	for _, place in ipairs(Economy.PLACES) do
		snap.places[place] = 0
	end
	local list = steps(snap)
	local function run(i)
		if i > #list then
			local ok, result = pcall(finish, snap, options.houses)
			running = false
			if not ok then
				logger.error("[Economy] the snapshot failed: {}", tostring(result))
				return
			end
			if options.done then
				options.done(snap)
			end
			return
		end
		local step = list[i]
		local query = step.query()
		local function handle(resultId)
			local started = os.clock()
			local ok, err = pcall(step.handler, resultId or nil)
			snap.gameMs = snap.gameMs + (os.clock() - started) * 1000
			if resultId then
				Result.free(resultId)
			end
			if not ok then
				running = false
				logger.error("[Economy] the snapshot failed at step {}: {}", i, tostring(err))
				return
			end
			run(i + 1)
		end
		if snap.sync then
			handle(db.storeQuery(query))
		else
			db.asyncStoreQuery(query, handle)
		end
	end
	run(1)
	return true
end

-- today's snapshot, unless it exists already
function Economy.daily()
	local day = AntiBot.dayOf(os.time())
	if (scalar(string.format("SELECT COUNT(*) AS `n` FROM `lunaris_economy_daily` WHERE `day` = '%s'", day), "n") or 0) > 0 then
		return false
	end
	return Economy.snapshot(day)
end

-- Big gold moves (Admin > Economy lists them, with the receivers that got gold from many accounts): a bank transfer
-- (the bank NPCs and !transfer both use Player.transferMoneyTo) or a trade (data/scripts/eventcallbacks/player/
-- tibiaot_trade_log.lua) of transferMin or more. `to` is a player or a character name.
function Economy.goldIn(item)
	if not item then
		return 0
	end
	local worth = Economy.CURRENCY[item:getId()]
	local gold = worth and item:getCount() * worth or 0
	if item:isContainer() then
		for _, inner in ipairs(item:getItems(true) or {}) do
			local innerWorth = Economy.CURRENCY[inner:getId()]
			if innerWorth then
				gold = gold + inner:getCount() * innerWorth
			end
		end
	end
	return gold
end

-- "a dragon scale mail", "a backpack (12 items)", "100 crystal coins"
function Economy.describeItem(item)
	if not item then
		return "nothing"
	end
	local itemType = ItemType(item:getId())
	local name = itemType and itemType:getName() or ("item " .. item:getId())
	local count = item:getCount()
	local text = count > 1 and (count .. " " .. (itemType and itemType:getPluralName() ~= "" and itemType:getPluralName() or name)) or ((itemType and itemType:getArticle() ~= "" and (itemType:getArticle() .. " ") or "") .. name)
	if item:isContainer() then
		local inside = #(item:getItems(true) or {})
		text = text .. string.format(" (%d item%s)", inside, inside == 1 and "" or "s")
	end
	return text
end

-- one row; from and to are plain values: { guid, account, ip } (insert only: async is safe, L01)
local function writeTransfer(kind, from, to, amount, note)
	db.asyncQuery(string.format("INSERT INTO `lunaris_gold_transfers` (`created_at`, `kind`, `from_id`, `from_account`, `from_ip`, `to_id`, `to_account`, `to_ip`, `amount`, `note`) VALUES (%d, %s, %d, %d, %d, %d, %d, %d, %d, %s)", os.time(), db.escapeString(kind), from.guid, from.account, from.ip, to.guid, to.account, to.ip, amount, db.escapeString((note or ""):sub(1, 255))))
end

function Economy.logTransfer(kind, from, to, amount, note)
	if not from or amount < Economy.settings.transferMin then
		return false
	end
	local toPlayer = type(to) == "string" and Player(to) or to
	local toId, toAccount, toIp = 0, 0, 0
	if type(toPlayer) == "userdata" then
		toId, toAccount, toIp = toPlayer:getGuid(), toPlayer:getAccountId(), toPlayer:getIp()
	elseif type(to) == "string" then
		local resultId = db.storeQuery("SELECT `id`, `account_id` FROM `players` WHERE `name` = " .. db.escapeString(to))
		if resultId then
			toId, toAccount = Result.getNumber(resultId, "id"), Result.getNumber(resultId, "account_id")
			Result.free(resultId)
		end
	end
	writeTransfer(kind, { guid = from:getGuid(), account = from:getAccountId(), ip = from:getIp() }, { guid = toId, account = toAccount, ip = toIp }, amount, note)
	return true
end

-- one side of a trade as plain values: no Player object is kept for later
local function tradeSide(player)
	return { id = player:getId(), guid = player:getGuid(), account = player:getAccountId(), ip = player:getIp(), money = player:getMoney() }
end

-- LunarisOT (the Lua fixes chat, 2026-10-16; engine chat M's finding (182)): both players accepted a trade (item = what
-- `player` gives). The engine moves the items right after this call, and the move can still fail (no room, no
-- capacity): this logged trades that never happened, and two players could make rows at will (gold against something
-- that cannot fit). What each side gives is taken now, and the rows are written a moment later, after the transfer,
-- only for a trade that happened (Economy.finishTrade). Returns the trade, or nil when no side gives transferMin.
function Economy.logTrade(player, target, item, targetItem)
	local given, received = Economy.goldIn(item), Economy.goldIn(targetItem)
	local min = Economy.settings.transferMin
	if given < min and received < min then
		return nil
	end
	local trade = {
		a = tradeSide(player),
		b = tradeSide(target),
		given = given,
		received = received,
		givenFor = "for " .. Economy.describeItem(targetItem),
		receivedFor = "for " .. Economy.describeItem(item),
	}
	addEvent(Economy.finishTrade, 0, trade)
	return trade
end

-- whether a trade happened, read from the coins the players carry (the traded items are in their bags until the
-- transfer): "done" when a side's coins moved by what it received less what it gave, "failed" when no side still
-- online saw its coins move, "unknown" otherwise (gold for as much gold, both players gone, or another change of coins
-- in that moment)
function Economy.tradeOutcome(trade)
	local change = trade.received - trade.given -- side a's coins after the trade; side b's move the other way
	if change == 0 then
		return "unknown"
	end
	local seen, unmoved = 0, 0
	for _, side in ipairs({ { trade.a, change }, { trade.b, -change } }) do
		local player = Player(side[1].id)
		if player then
			seen = seen + 1
			local moved = player:getMoney() - side[1].money
			if moved == side[2] then
				return "done"
			elseif moved == 0 then
				unmoved = unmoved + 1
			end
		end
	end
	if seen > 0 and unmoved == seen then
		return "failed"
	end
	return "unknown"
end

-- after the transfer: the rows of a trade that happened (one that could not be checked is logged and says so)
function Economy.finishTrade(trade)
	local outcome = Economy.tradeOutcome(trade)
	if outcome == "failed" then
		return 0
	end
	local mark = outcome == "unknown" and " (outcome not checked)" or ""
	local logged = 0
	if trade.given >= Economy.settings.transferMin then
		writeTransfer("trade", trade.a, trade.b, trade.given, trade.givenFor .. mark)
		logged = logged + 1
	end
	if trade.received >= Economy.settings.transferMin then
		writeTransfer("trade", trade.b, trade.a, trade.received, trade.receivedFor .. mark)
		logged = logged + 1
	end
	return logged
end