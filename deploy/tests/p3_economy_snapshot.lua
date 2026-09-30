-- Phase 3 #8a: the daily economy snapshot and its alerts (data/libs/systems/economy.lua). Two snapshots for made-up
-- days (1 and 2 Aug 2031, run at once instead of queued) with known changes between them for Bot Tester 5 (offline,
-- level 8): +50kk bank, +1kk in the depot, a 200k market buy offer, 50,003 gold in a house (a made-up house holding a
-- real backpack with coins), and a rare item jumping from 4 to 10+ pieces; a market sale at 5,000 times the usual
-- price; the god's gold must not count. Checks every place's change, the holder row, the alerts (account, low level,
-- item, market; none twice), the pure rules (world +20%, account threshold, rare items, gold wording) and the cost.
-- Cleans up. Needs 1 bot (Bot Tester 5 must be offline).
local TP, TP_ACCOUNT, BUYER = 18, 105, 19 -- Bot Tester 5, its account, Bot Tester 6
local ITEM = 3386 -- dragon scale mail (not stackable, not in the store)
local D0, D1, WEEK = "2031-08-01", "2031-08-02", "2031-07-26"

local function scalar(query, column)
	local value
	local resultId = db.storeQuery(query)
	if resultId then
		value = Result.getNumber(resultId, column)
		Result.free(resultId)
	end
	return value
end

local function daily(day)
	local row
	local resultId = db.storeQuery("SELECT * FROM `lunaris_economy_daily` WHERE `day` = '" .. day .. "'")
	if resultId then
		row = {}
		for _, key in ipairs({ "total", "bank", "carried", "depot", "inbox", "rewards", "market", "houses", "guilds", "coins", "holders", "alerts" }) do
			row[key] = Result.getNumber(resultId, key)
		end
		Result.free(resultId)
	end
	return row
end

local function alertsOf(day)
	local list = {}
	local resultId = db.storeQuery("SELECT `kind`, `subject_id`, `text` FROM `lunaris_economy_alerts` WHERE `day` = '" .. day .. "' ORDER BY `id`")
	if resultId then
		repeat
			list[#list + 1] = { kind = Result.getString(resultId, "kind"), subject = Result.getNumber(resultId, "subject_id"), text = Result.getString(resultId, "text") }
		until not Result.next(resultId)
		Result.free(resultId)
	end
	return list
end

return function(t)
	t.check(Player(TP) == nil, "Bot Tester 5 is offline (its database rows are what counts)")
	local tpBank = scalar("SELECT `balance` FROM `players` WHERE `id` = " .. TP, "balance")
	local godGuid = t.player:getGuid()
	local godBank = scalar("SELECT `balance` FROM `players` WHERE `id` = " .. godGuid, "balance")
	local created = {}
	local function cleanup()
		db.query(string.format("UPDATE `players` SET `balance` = %d WHERE `id` = %d", tpBank, TP))
		db.query(string.format("UPDATE `players` SET `balance` = %d WHERE `id` = %d", godBank, godGuid))
		db.query("DELETE FROM `player_depotitems` WHERE `player_id` = " .. TP .. " AND `sid` >= 900000")
		db.query("DELETE FROM `market_offers` WHERE `player_id` = " .. TP .. " AND `itemtype` = " .. ITEM)
		db.query("DELETE FROM `market_history` WHERE `player_id` IN (" .. TP .. ", " .. BUYER .. ") AND `itemtype` = " .. ITEM)
		for _, tableName in ipairs({ "lunaris_economy_daily", "lunaris_economy_holders", "lunaris_economy_items", "lunaris_economy_alerts" }) do
			db.query("DELETE FROM `" .. tableName .. "` WHERE `day` IN ('" .. D0 .. "', '" .. D1 .. "', '" .. WEEK .. "')")
		end
		for _, item in ipairs(created) do
			if item:getId() > 0 then
				item:remove()
			end
		end
	end
	cleanup()
	local T1 = os.time()
	local T0 = T1 - 86400
	-- a real row of today (the made-up days' clean-up of old rows must leave it alone)
	local today = AntiBot.dayOf(T1)
	db.query(string.format("REPLACE INTO `lunaris_economy_items` (`day`, `itemtype`, `total`) VALUES ('%s', 999999, 1)", today))

	-- the pure rules
	t.check(Economy.gold(999999) == "999,999" and Economy.gold(1234567) == "1.2kk" and Economy.gold(12000000) == "12kk" and Economy.gold(2000000000) == "2kkk" and Economy.gold(12345000000) == "12.3kkk", "gold wording: 999,999 / 1.2kk / 12kk / 2kkk / 12.3kkk")
	t.check(Economy.worldJump(600000000, 719000000) == nil and Economy.worldJump(600000000, 720000000) == "World gold +20% in a day (600kk to 720kk)" and Economy.worldJump(400000000, 800000000) == nil, "world +20% in a day, only once the world holds 500kk")
	t.check(Economy.accountThreshold(100000000) == 10000000 and Economy.accountThreshold(4000000000) == 200000000 and Economy.accountThreshold(20000000000) == 500000000, "an account alert at 5% of the world's gold, between 10kk and 500kk")
	t.check(Economy.rareJump(4, 9, 2) and not Economy.rareJump(4, 8, 2) and not Economy.rareJump(10, 14, 2) and not Economy.rareJump(4, 9, 0) and not Economy.rareJump(201, 400, 150), "rare items: +5 and +50%, at most 200, already there a week before")

	-- day 0: the rare item has 4 pieces (plus any already in the world), the usual market price is 1,000
	local existing = scalar("SELECT (SELECT COUNT(*) FROM `player_items` WHERE `itemtype` = " .. ITEM .. ") + (SELECT COUNT(*) FROM `player_depotitems` WHERE `itemtype` = " .. ITEM .. ") + (SELECT COUNT(*) FROM `player_inboxitems` WHERE `itemtype` = " .. ITEM .. ") AS `n`", "n")
	for i = 1, 4 do
		db.query(string.format("INSERT INTO `player_depotitems` (`player_id`, `sid`, `pid`, `itemtype`, `count`, `attributes`) VALUES (%d, %d, 0, %d, 1, '')", TP, 900000 + i, ITEM))
	end
	for i = 1, 3 do
		db.query(string.format("INSERT INTO `market_history` (`player_id`, `sale`, `itemtype`, `amount`, `price`, `expires_at`, `inserted`, `state`, `tier`) VALUES (%d, 1, %d, 1, 1000, %d, %d, 3, 0)", TP, ITEM, T0 - 3600 * i, T0 - 3600 * i))
	end
	local snap0
	Economy.snapshot(D0, { sync = true, now = T0, houses = {}, done = function(s)
		snap0 = s
	end })
	local day0 = daily(D0)
	t.check(snap0 ~= nil and day0 ~= nil and day0.total == snap0.total and day0.total == day0.bank + day0.carried + day0.depot + day0.inbox + day0.rewards + day0.market + day0.houses + day0.guilds, "day 0 written; the total is the sum of the places (" .. (day0 and Economy.gold(day0.total) or "none") .. ")")
	local y = scalar("SELECT `total` FROM `lunaris_economy_items` WHERE `day` = '" .. D0 .. "' AND `itemtype` = " .. ITEM, "total")
	t.check(y == existing + 4, string.format("item counts: %d dragon scale mails (%d already in the world + 4)", y or -1, existing))

	-- between the days
	db.query(string.format("UPDATE `players` SET `balance` = `balance` + 50000000 WHERE `id` = %d", TP))
	db.query(string.format("UPDATE `players` SET `balance` = `balance` + 1000000 WHERE `id` = %d", godGuid))
	db.query(string.format("INSERT INTO `player_depotitems` (`player_id`, `sid`, `pid`, `itemtype`, `count`, `attributes`) VALUES (%d, 900100, 0, 3043, 100, '')", TP))
	db.query(string.format("INSERT INTO `market_offers` (`player_id`, `sale`, `itemtype`, `amount`, `created`, `anonymous`, `price`, `tier`) VALUES (%d, 0, %d, 2, %d, 0, 100000, 0)", TP, ITEM, T1))
	local extra = math.max(5, math.ceil(y / 2)) + 1
	for i = 1, extra do
		db.query(string.format("INSERT INTO `player_depotitems` (`player_id`, `sid`, `pid`, `itemtype`, `count`, `attributes`) VALUES (%d, %d, 0, %d, 1, '')", TP, 900200 + i, ITEM))
	end
	db.query(string.format("INSERT INTO `lunaris_economy_items` (`day`, `itemtype`, `total`) VALUES ('%s', %d, 2)", WEEK, ITEM))
	db.query(string.format("INSERT INTO `market_history` (`player_id`, `sale`, `itemtype`, `amount`, `price`, `expires_at`, `inserted`, `state`, `tier`) VALUES (%d, 1, %d, 1, 5000000, %d, %d, 3, 0), (%d, 0, %d, 1, 5000000, %d, %d, 255, 0)", TP, ITEM, T0 + 100, T0 + 100, BUYER, ITEM, T0 + 101, T0 + 101))
	-- a house of Bot Tester 5 with a backpack (5 crystal coins, a stack of 3 gold coins inside) on a tile
	local here = t.player:getPosition()
	local backpack = Game.createItem(2854, 1, Position(here.x + 1, here.y + 1, here.z))
	created[#created + 1] = backpack
	backpack:addItem(3043, 5)
	backpack:addItem(3031, 3)
	local house = { getOwnerGuid = function()
		return TP
	end, getItems = function()
		return { backpack }
	end }

	local snap1
	Economy.snapshot(D1, { sync = true, now = T1, houses = { house }, done = function(s)
		snap1 = s
	end })
	local day1 = daily(D1)
	t.check(day1 ~= nil, "day 1 written")
	if not day1 then
		cleanup()
		return t.done()
	end
	t.check(day1.bank - day0.bank == 50000000, "bank: +50kk (the god's +1kk is not counted): " .. Economy.gold(day1.bank - day0.bank))
	t.check(day1.depot - day0.depot == 1000000 and day1.market - day0.market == 200000 and day1.houses - day0.houses == 50003, string.format("depot +%s, market buy offers +%s, houses +%s", Economy.gold(day1.depot - day0.depot), Economy.gold(day1.market - day0.market), Economy.gold(day1.houses - day0.houses)))
	t.check(day1.total - day0.total == 51250003, "the world: +" .. Economy.gold(day1.total - day0.total) .. " (51,250,003)")
	local holderGold = scalar(string.format("SELECT `gold` FROM `lunaris_economy_holders` WHERE `day` = '%s' AND `player_id` = %d", D1, TP), "gold")
	t.check(holderGold == tpBank + 51250003, "Bot Tester 5's holder row: " .. tostring(holderGold))
	local row = {}
	local resultId = db.storeQuery(string.format("SELECT `name`, `bank`, `depot`, `carried`, `market`, `houses`, `inbox`, `rewards` FROM `lunaris_economy_holders` WHERE `day` = '%s' AND `player_id` = %d", D1, TP))
	if resultId then
		row = { name = Result.getString(resultId, "name"), bank = Result.getNumber(resultId, "bank"), depot = Result.getNumber(resultId, "depot"), market = Result.getNumber(resultId, "market"), houses = Result.getNumber(resultId, "houses") }
		Result.free(resultId)
	end
	t.check(row.name == "Bot Tester 5" and row.bank == tpBank + 50000000 and row.depot >= 1000000 and row.market == 200000 and row.houses == 50003, string.format("its row by place: name, bank %s, depot %s, market %s, house %s", tostring(row.bank), tostring(row.depot), tostring(row.market), tostring(row.houses)))
	local sum = scalar(string.format("SELECT COALESCE(SUM(`gold`), 0) AS `n` FROM `lunaris_economy_holders` WHERE `day` = '%s'", D1), "n")
	t.check(sum + day1.guilds == day1.total, string.format("every character with gold has a row: their gold %s + guild banks %s = the world %s", Economy.gold(sum), Economy.gold(day1.guilds), Economy.gold(day1.total)))

	local kinds = {}
	for _, alert in ipairs(alertsOf(D1)) do
		kinds[alert.kind] = alert
	end
	t.check(kinds.account and kinds.account.subject == TP_ACCOUNT and kinds.account.text:find("^Account 105 %(Bot Tester 5%) gained 51.3kk gold in a day") ~= nil, "account alert: " .. (kinds.account and kinds.account.text or "none"))
	t.check(kinds.lowlevel and kinds.lowlevel.text:find("^Bot Tester 5 %(level 8%) holds 51.3kk gold") ~= nil, "low-level alert: " .. (kinds.lowlevel and kinds.lowlevel.text or "none"))
	t.check(kinds.item and kinds.item.subject == ITEM and kinds.item.text:find("^dragon scale mail: %d+ pieces in the world, %d+ the day before") ~= nil, "rare item alert: " .. (kinds.item and kinds.item.text or "none"))
	t.check(kinds.market and kinds.market.text == "Bot Tester 5 sold 1x dragon scale mail for 5kk each to Bot Tester 6 (usual 1,000, 5000 times more)", "market alert: " .. (kinds.market and kinds.market.text or "none"))
	t.check(kinds.world == nil and day1.alerts == 4, "no world alert (the world is under 500kk); 4 alerts on the day")
	t.check(scalar(string.format("SELECT COUNT(*) AS `n` FROM `lunaris_economy_items` WHERE `day` = '%s' AND `itemtype` = 999999", today), "n") == 1, "today's real rows survive a made-up day's clean-up of old rows")
	db.query(string.format("DELETE FROM `lunaris_economy_items` WHERE `day` = '%s' AND `itemtype` = 999999", today))
	t.check(snap1.gameMs < 500, string.format("cost in the game: %d ms (the rest ran on the database)", snap1.gameMs))

	-- run again: nothing twice
	local again
	Economy.snapshot(D1, { sync = true, now = T1, houses = { house }, done = function(s)
		again = s
	end })
	t.check(again and #again.alerts == 0 and #alertsOf(D1) == 4, "the same day again: no alert twice")
	-- the game's cost per result row, to size a full database (every snapshot step reads rows like this)
	local rowsStart, rowCount = os.clock(), 0
	local resultId = db.storeQuery("SELECT `seq` AS `itemtype`, `seq` % 7 AS `c`, `seq` AS `n` FROM `seq_1_to_50000`")
	if resultId then
		repeat
			local id = Result.getNumber(resultId, "itemtype")
			local _ = (id % 2 == 0) and Result.getNumber(resultId, "n") or Result.getNumber(resultId, "c")
			rowCount = rowCount + 1
		until not Result.next(resultId)
		Result.free(resultId)
	end
	local rowsMs = math.floor((os.clock() - rowsStart) * 1000)
	t.check(rowCount == 50000 and rowsMs < 2000, string.format("50,000 result rows read in %d ms in the game (a big world: about 30,000 characters + 20,000 item types a day)", rowsMs))

	-- the real way: queued on the database thread, the game only gets the results
	local finished = false
	local queued = Economy.snapshot(D1, { houses = {}, done = function(s)
		finished = true
		t.run(function(t)
			t.check(s.total > 0 and daily(D1) ~= nil, string.format("the queued snapshot finished: %.2f s, %d ms of it in the game", s.seconds, s.gameMs))
			cleanup()
			t.done()
		end)
	end })
	t.check(queued == true, "a queued snapshot starts")
	t.check(Economy.snapshot(D1, { houses = {} }) == false, "while one runs, another is refused")
	t.after(20000, function(t)
		if finished then
			return
		end
		t.check(false, "the queued snapshot did not finish within 20 s")
		cleanup()
		t.done()
	end)
end
