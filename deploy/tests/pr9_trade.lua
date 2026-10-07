-- The Phase Regalia: a piece through trade, the Market, the Supply Stash and the forge (deploy/quests/phase-regalia.md
-- 10.1, 13.1, the owner's R9; test pr9_trade of 13). Bot Tester 1 and Bot Tester 2 are logged in as real game clients by
-- deploy/tests/pr_client.php, which sends the packets a player's client sends (trade, Market, stash, forge) on cue from
-- this test, so every step runs through the engine's own packet handlers. Proves: a traded piece keeps its finder's line
-- (the same item moves); a Market sale gives the buyer a new piece without it (Canary makes the item again: R9, the
-- ledger keeps the finder), and the money moves; a cancelled offer gives a new piece back; the Supply Stash takes a
-- piece and gives back a new one; the forge fuses two pieces (classification 4 from the appearances) and its result
-- is a piece without the line. Every Market row of the ids 64000-64025 is deleted at the start and on every exit path,
-- and checked to be gone (S2's login hazard: a client without the objects cannot read their price at login); run it
-- right after a restart, not across the half-hourly price refresh (marketRefreshPricesInterval keeps any id it saw in
-- memory until the next restart). Both bots' items, gold, dust, stash, forge history and squares are put back.
-- Start it with deploy/tests/pr9_trade.ps1 (it runs: run.ps1 -Seconds 150 pr9_trade, with the two clients).
local PRT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/pr_lib.lua")
local PR = PhaseRegalia

local NAMES = { "Bot Tester 1", "Bot Tester 2" }
local LOCKER_IDS = { 3497, 3498, 3499, 3500 }
-- Thais depot, first floor up (j04_resting_seeds.lua): lockers to stand in front of
local LOCKERS = { Position(32344, 32218, 6), Position(32346, 32218, 6), Position(32344, 32225, 6), Position(32346, 32225, 6), Position(32344, 32231, 6), Position(32346, 32231, 6) }
local ROPE, CHEST = 3003, 37561
local COINS = { [3031] = true, [3035] = true, [3043] = true } -- gold, platinum and crystal coins
local DEPOT_TILES = { 419, 431, 452, 563, 549, 10145 } -- the squares in front of lockers (special_tiles.lua)
local CIRCLET, COWL, MENGU = 64009, 64006, 64012
local FUND, FORGE_PRICE = 20000000, 8000000
local DURATION = configManager.getNumber(configKeys.MARKET_OFFER_DURATION)

local function marketRows()
	local n = 0
	for _, tbl in ipairs({ "market_offers", "market_history" }) do
		local resultId = db.storeQuery(string.format("SELECT COUNT(*) AS `n` FROM `%s` WHERE `itemtype` BETWEEN 64000 AND 64025", tbl))
		if resultId then
			n = n + Result.getNumber(resultId, "n")
			Result.free(resultId)
		end
	end
	return n
end

local function clearMarket()
	db.query("DELETE FROM `market_offers` WHERE `itemtype` BETWEEN 64000 AND 64025")
	db.query("DELETE FROM `market_history` WHERE `itemtype` BETWEEN 64000 AND 64025")
end

local function offerOf(guid, itemId)
	local resultId = db.storeQuery(string.format("SELECT `id`, `created`, `amount`, `price`, `tier` FROM `market_offers` WHERE `player_id` = %d AND `itemtype` = %d ORDER BY `id` DESC LIMIT 1", guid, itemId))
	if not resultId then
		return nil
	end
	local offer = { id = Result.getNumber(resultId, "id"), created = Result.getNumber(resultId, "created"), amount = Result.getNumber(resultId, "amount"), price = Result.getNumber(resultId, "price"), tier = Result.getNumber(resultId, "tier") }
	Result.free(resultId)
	-- the client names an offer by its end and a counter (IOMarket::getOfferByCounter)
	offer.timestamp = offer.created + DURATION
	offer.counter = bit.band(bit.bxor(offer.id, 0xABCDEF), 0xFFFF)
	return offer
end

local function historyRows(guid, itemId)
	local n, resultId = 0, db.storeQuery(string.format("SELECT COUNT(*) AS `n` FROM `market_history` WHERE `player_id` = %d AND `itemtype` = %d", guid, itemId))
	if resultId then
		n = Result.getNumber(resultId, "n")
		Result.free(resultId)
	end
	return n
end

--- Every item with this id in a container (and its containers), and in the player's slots.
local function find(player, container, itemId)
	local list = {}
	if container then
		for _, item in ipairs(container:getItems(true)) do
			if item:getId() == itemId then
				list[#list + 1] = item
			end
		end
	end
	return list
end

--- A piece as the drop makes it: the finder's line set before it is put anywhere; `tag` marks it as the test's.
local function foundPiece(id, number, tag)
	local item = Game.createItem(id, 1)
	item:setCustomAttribute("regalia-finder", "Bot Tester 1")
	item:setCustomAttribute("regalia-found", os.time())
	item:setCustomAttribute("regalia-number", number)
	item:setCustomAttribute("pr-test", tag)
	return item
end

local function count(container, itemId)
	return #find(nil, container, itemId)
end

return function(t)
	local s = { bots = {}, created = {}, start = os.time() }
	local today = string.format("%d %s", tonumber(os.date("%d")), os.date("%b %Y"))
	local finished = false
	local bot1, bot2

	local function cleanup()
		if finished then
			return
		end
		finished = true
		local notes = {}
		for _, name in ipairs(NAMES) do
			local b = s.bots[name]
			-- a bot whose client left early is put back offline (loaded, changed, saved)
			local p, offline = Player(name), false
			if not p and b then
				p, offline = Game.getOfflinePlayer(b.guid), true
			end
			-- (each bot on its own, so an error never stops the rest of the clean-up: the Market rows, the clients, t.done)
			local restored, restoreErr = pcall(function()
				if p and b then
					pcall(function()
						p:closeForge()
					end)
					-- (the forge's history reaches the database with the player's save: saved first, then deleted below)
					if not offline then
						pcall(function()
							p:save()
						end)
						-- (after that save: the backpack's open-container attribute as it was; the client closes number 12
						-- at its quit, so the logout's save keeps it)
						local bp = p:getSlotItem(CONST_SLOT_BACKPACK)
						if bp and b.openCid < 0 then
							if b.openAttr == false then
								bp:removeAttribute(ITEM_ATTRIBUTE_OPENCONTAINER)
							else
								bp:setAttribute(ITEM_ATTRIBUTE_OPENCONTAINER, b.openAttr)
							end
						end
					end
					-- every test item still around: the pieces in the backpack, the inbox and the forge's chest, the rope
					local removed = 0
					for _, container in ipairs({ p:getSlotItem(CONST_SLOT_BACKPACK), p:getInbox() }) do
						if container then
							for _, item in ipairs(container:getItems(true)) do
								local id, tag = item:getId(), item:getCustomAttribute("pr-test")
								-- (the coins' bag stays until its coins are back in the backpack, below)
								if (id >= 64000 and id <= 64025) or (tag and tag ~= "coins") then
									item:remove()
									removed = removed + 1
								end
							end
						end
					end
					local backpack = p:getSlotItem(CONST_SLOT_BACKPACK)
					for _, id in ipairs({ CHEST, ROPE }) do
						local extra = (backpack and count(backpack, id) or 0) - (b.items[id] or 0)
						for _, item in ipairs(backpack and find(p, backpack, id) or {}) do
							if extra <= 0 then
								break
							end
							if id ~= CHEST or #item:getItems(true) == 0 then
								item:remove()
								extra = extra - 1
								removed = removed + 1
							end
						end
					end
					-- the carried gold back into the backpack, and its bag in the inbox gone (an offline bot has its own copy)
					local coinBag = b.coinBag
					if offline then
						coinBag = nil
						for _, item in ipairs(p:getInbox() and p:getInbox():getItems(false) or {}) do
							if item:getCustomAttribute("pr-test") == "coins" then
								coinBag = item
							end
						end
					end
					if coinBag then
						for _, coin in ipairs(coinBag:getItems(false)) do
							pcall(function()
								coin:moveTo(backpack)
							end)
						end
						if #coinBag:getItems(false) == 0 then
							coinBag:remove()
						end
					end
					-- the stash
					local stashed = p:getStashItemCount(CIRCLET) - b.stash
					if stashed > 0 then
						p:removeStashItem(CIRCLET, stashed)
					end
					-- gold, dust, the forge's history, the square
					p:setBankBalance(b.bank)
					p:setForgeDusts(b.dust)
					local level = p:getForgeDustLevel()
					if level > b.dustLevel then
						p:removeForgeDustLevel(level - b.dustLevel)
					elseif level < b.dustLevel then
						p:addForgeDustLevel(b.dustLevel - level)
					end
					db.query(string.format("DELETE FROM `forge_history` WHERE `player_id` = %d AND `id` > %d", b.guid, s.forgeMax or 0))
					if offline then
						p:save()
						-- (an offline character's square is only its row: Lua has no setter for it)
						db.query(string.format("UPDATE `players` SET `posx` = %d, `posy` = %d, `posz` = %d WHERE `id` = %d", b.home.x, b.home.y, b.home.z, b.guid))
						notes[#notes + 1] = string.format("%s (offline, saved): %d test items removed", name, removed)
					else
						p:teleportTo(b.home)
						notes[#notes + 1] = string.format("%s: %d test items removed, %s", name, removed, p:getPosition() == b.home and "home" or "NOT home")
					end
				end
			end)
			if not restored then
				t.check(false, "putting back " .. name .. ": " .. tostring(restoreErr))
			end
		end
		clearMarket()
		t.check(marketRows() == 0, "no Market row of the pieces is left (offers and history)")
		t.log("put back: " .. table.concat(notes, "; "))
		for _, name in ipairs(NAMES) do
			pcall(PRT.send, name, "quit", {})
		end
		t.done()
	end
	-- a fallback if the test stops early
	addEvent(function()
		if not finished then
			t.log("the fallback timer puts everything back")
			pcall(cleanup)
		end
	end, 140000)

	local function done(t, ok, why)
		if not ok then
			t.check(false, "the sequence ran to its end: " .. tostring(why))
		end
		cleanup()
	end

	local function setup(t)
		bot1, bot2 = Player(NAMES[1]), Player(NAMES[2])
		assert(bot1 and bot2, "both bots are online (pr_client.php)")
		local before = marketRows()
		clearMarket()
		t.check(marketRows() == 0, string.format("no Market row of the pieces at the start (%d found and deleted)", before))
		local resultId = db.storeQuery("SELECT COALESCE(MAX(`id`), 0) AS `m` FROM `forge_history`")
		if resultId then
			s.forgeMax = Result.getNumber(resultId, "m")
			Result.free(resultId)
		end
		-- two lockers whose front squares are 2 or fewer squares apart (a trade's reach)
		local fronts = {}
		for _, locker in ipairs(LOCKERS) do
			local tile = Tile(locker)
			local item
			for _, id in ipairs(LOCKER_IDS) do
				item = item or (tile and tile:getItemById(id))
			end
			if item then
				for _, d in ipairs({ { 0, 1 }, { 0, -1 }, { 1, 0 }, { -1, 0 } }) do
					local pos = Position(locker.x + d[1], locker.y + d[2], locker.z)
					local front = Tile(pos)
					-- the depot's own square: stepping on it opens the stash (data/scripts/movements/special_tiles.lua)
					local pressure = false
					for _, id in ipairs(DEPOT_TILES) do
						pressure = pressure or (front and front:getItemById(id) ~= nil)
					end
					if pressure and front:getGround() and not front:hasProperty(CONST_PROP_BLOCKSOLID) and not front:getTopCreature() and front:hasFlag(TILESTATE_PROTECTIONZONE) then
						fronts[#fronts + 1] = { locker = locker, item = item, stand = pos, stack = tile:getThingIndex(item) }
						break
					end
				end
			end
		end
		for i = 1, #fronts do
			for j = i + 1, #fronts do
				if not s.a and fronts[i].stand:getDistance(fronts[j].stand) <= 2 then
					s.a, s.b = fronts[i], fronts[j]
				end
			end
		end
		assert(s.a and s.b, "two lockers side by side in the Thais depot")
		for i, p in ipairs({ bot1, bot2 }) do
			local backpack = p:getSlotItem(CONST_SLOT_BACKPACK)
			assert(backpack, p:getName() .. " has a backpack")
			s.bots[p:getName()] = {
				home = p:getPosition(),
				bank = p:getBankBalance(),
				dust = p:getForgeDusts(),
				dustLevel = p:getForgeDustLevel(),
				stash = p:getStashItemCount(CIRCLET),
				items = { [CHEST] = count(backpack, CHEST), [ROPE] = count(backpack, ROPE) },
				backpackId = backpack:getId(),
				guid = p:getGuid(),
				-- the backpack as the bot's client left it: a saved-open container opens again at login, and a client's
				-- "use" on an open one closes it, so the test opens it only when it is closed (as number 12), closes it
				-- at the end (pr_client.php's quit) and puts back the attribute Canary saves for it
				openCid = p:getContainerId(backpack),
				openAttr = backpack:hasAttribute(ITEM_ATTRIBUTE_OPENCONTAINER) and backpack:getAttribute(ITEM_ATTRIBUTE_OPENCONTAINER) or false,
			}
			s.bots[p:getName()].cid = s.bots[p:getName()].openCid >= 0 and s.bots[p:getName()].openCid or 12
			-- the gold a bot carries waits in a bag of its own in the inbox (the Market takes fees from carried gold first;
			-- the bank pays here), so it never mixes with coins already there
			local b = s.bots[p:getName()]
			for _, item in ipairs(backpack:getItems(true)) do
				if COINS[item:getId()] then
					if not b.coinBag then
						local bag = Game.createItem(2853, 1)
						bag:setCustomAttribute("pr-test", "coins")
						assert(p:getInbox():addItemEx(bag, INDEX_WHEREEVER, FLAG_NOLIMIT) == RETURNVALUE_NOERROR, "a bag for the coins")
						b.coinBag = bag
					end
					item:moveTo(b.coinBag)
				end
			end
			assert(p:getMoney() == 0, p:getName() .. " carries no gold during the test")
			p:setBankBalance(s.bots[p:getName()].bank + FUND)
			p:teleportTo(i == 1 and s.a.stand or s.b.stand)
		end
		t.check(bot1:getPosition() == s.a.stand and bot2:getPosition() == s.b.stand, string.format("both bots in front of a locker (%d,%d,%d and %d,%d,%d), each with %d more gold in the bank", s.a.stand.x, s.a.stand.y, s.a.stand.z, s.b.stand.x, s.b.stand.y, s.b.stand.z, FUND))
		-- the trade's items: a found waning circlet (Bot Tester 1) and a rope (Bot Tester 2)
		s.tradePiece = foundPiece(CIRCLET, 7, "trade")
		bot1:getSlotItem(CONST_SLOT_BACKPACK):addItemEx(s.tradePiece, INDEX_WHEREEVER, FLAG_NOLIMIT)
		local rope = Game.createItem(ROPE, 1)
		rope:setCustomAttribute("pr-test", "rope")
		bot2:getSlotItem(CONST_SLOT_BACKPACK):addItemEx(rope, INDEX_WHEREEVER, FLAG_NOLIMIT)
		s.rope = rope
	end

	local function backpackPos(p, item)
		return PRT.containerPos(p:getSlotItem(CONST_SLOT_BACKPACK), item, s.bots[p:getName()].cid)
	end
	local function lockerUse(front)
		return { x = front.locker.x, y = front.locker.y, z = front.locker.z, id = front.item:getId(), stack = front.stack, index = 13 }
	end
	-- a bot's backpack opened for the test unless it is open already (a "use" would close it)
	local function openBackpack(name)
		return {
			client = name,
			op = function()
				return s.bots[name].openCid >= 0 and "noop" or "use"
			end,
			fields = function()
				return { x = 65535, y = CONST_SLOT_BACKPACK, z = 0, id = s.bots[name].backpackId, stack = 0, index = 12 }
			end,
		}
	end

	local steps = {
		{ act = setup },
		-- the trade: both open their backpacks, offer, accept
		openBackpack(NAMES[1]),
		openBackpack(NAMES[2]),
		{ client = NAMES[1], op = "trade", fields = function()
			local pos = assert(backpackPos(bot1, s.tradePiece), "the circlet in Bot Tester 1's backpack")
			pos.partner = bot2:getId()
			return pos
		end },
		{ client = NAMES[2], op = "trade", fields = function()
			local pos = assert(backpackPos(bot2, s.rope), "the rope in Bot Tester 2's backpack")
			pos.partner = bot1:getId()
			return pos
		end },
		{ client = NAMES[1], op = "accept" },
		{ client = NAMES[2], op = "accept", check = function(t)
			local got
			for _, item in ipairs(find(bot2, bot2:getSlotItem(CONST_SLOT_BACKPACK), CIRCLET)) do
				if item:getCustomAttribute("pr-test") == "trade" then
					got = item
				end
			end
			local look = got and PR.lookText(got)
			t.check(got ~= nil and look == "Found by Bot Tester 1 on " .. today .. " (no. 7).", "a trade: Bot Tester 2 has the waning circlet with its finder's line (\"" .. tostring(look) .. "\")")
			local ropeBack = false
			for _, item in ipairs(find(bot1, bot1:getSlotItem(CONST_SLOT_BACKPACK), ROPE)) do
				ropeBack = ropeBack or item:getCustomAttribute("pr-test") == "rope"
			end
			t.check(ropeBack, "...and Bot Tester 1 the rope")
		end },

		{ marketStart = true }, -- (the Market and the Supply Stash need the pieces' Market trade ids: off on the server under R12)
		-- the Market: both use a locker, Bot Tester 1 offers a found moonless cowl, Bot Tester 2 buys it
		{ act = function()
			s.marketPiece = foundPiece(COWL, 8, "market")
			assert(bot1:getInbox():addItemEx(s.marketPiece, INDEX_WHEREEVER, FLAG_NOLIMIT) == RETURNVALUE_NOERROR, "the cowl into Bot Tester 1's inbox")
		end },
		{ client = NAMES[1], op = "use", fields = function()
			return lockerUse(s.a)
		end },
		{ client = NAMES[2], op = "use", fields = function()
			return lockerUse(s.b)
		end },
		{ act = function()
			bot1:openMarket()
			bot2:openMarket()
			-- (gold carried and banked: the fee may come from either)
			s.bank1, s.bank2 = bot1:getBankBalance() + bot1:getMoney(), bot2:getBankBalance() + bot2:getMoney()
		end, gap = 1200 },
		{ client = NAMES[1], op = "sell", fields = { id = COWL, tier = 0, amount = 1, price = 1000 }, gap = 1200, check = function(t, texts)
			s.offer = offerOf(bot1:getGuid(), COWL)
			t.check(s.offer ~= nil and s.offer.amount == 1 and s.offer.price == 1000 and s.offer.tier == 0, "Bot Tester 1 offers the cowl for 1,000 gold: its offer row (tier 0)" .. (#texts > 0 and (" (" .. table.concat(texts, " | ") .. ")") or ""))
			t.check(count(bot1:getInbox(), COWL) == 0 and bot1:getBankBalance() + bot1:getMoney() == s.bank1 - 20, "...the cowl left the inbox and the fee (20 gold) was paid")
		end },
		{ client = NAMES[2], op = "acceptoffer", fields = function()
			return { timestamp = s.offer.timestamp, counter = s.offer.counter, amount = 1 }
		end, gap = 1200, check = function(t, texts)
			local got = find(bot2, bot2:getInbox(), COWL)[1]
			t.check(got ~= nil and got:getCustomAttribute("pr-test") == nil and got:getCustomAttribute("regalia-finder") == nil and PR.lookText(got) == nil, "Bot Tester 2 buys it: a new moonless cowl in the inbox, without the finder's line (R9: the ledger keeps the finder)" .. (#texts > 0 and (" (" .. table.concat(texts, " | ") .. ")") or ""))
			t.check(got ~= nil and got:getDescription(1):find("Final Dark:", 1, true) ~= nil and PR.PIECES[got:getId()] ~= nil, "...still a piece: its perk on the Look, the library knows it")
			t.check(bot1:getBankBalance() + bot1:getMoney() == s.bank1 - 20 + 1000 and bot2:getBankBalance() + bot2:getMoney() == s.bank2 - 1000, "...the gold moved: Bot Tester 1 +1,000 (less the fee), Bot Tester 2 -1,000")
			t.check(offerOf(bot1:getGuid(), COWL) == nil and historyRows(bot1:getGuid(), COWL) == 1 and historyRows(bot2:getGuid(), COWL) == 1, "...the offer is gone, each side has its history row")
			-- at once: an accepted sale is a price in Canary's half-hourly refresh (Game::loadItemsPrice), which keeps it
			clearMarket()
			t.check(marketRows() == 0, "...and the test's Market rows are deleted right away")
		end },
		-- a cancelled offer gives back a new piece
		{ act = function()
			s.cancelPiece = foundPiece(MENGU, 9, "cancel")
			assert(bot1:getInbox():addItemEx(s.cancelPiece, INDEX_WHEREEVER, FLAG_NOLIMIT) == RETURNVALUE_NOERROR, "the mengu into Bot Tester 1's inbox")
		end, gap = 1200 },
		{ client = NAMES[1], op = "sell", fields = { id = MENGU, tier = 0, amount = 1, price = 2000 }, gap = 1200, check = function(t)
			s.offer2 = offerOf(bot1:getGuid(), MENGU)
			t.check(s.offer2 ~= nil and count(bot1:getInbox(), MENGU) == 0, "Bot Tester 1 offers a found meridian mengu")
		end },
		{ client = NAMES[1], op = "canceloffer", fields = function()
			return { timestamp = s.offer2.timestamp, counter = s.offer2.counter }
		end, gap = 1200, check = function(t)
			local got = find(bot1, bot1:getInbox(), MENGU)[1]
			t.check(got ~= nil and got:getCustomAttribute("pr-test") == nil and PR.lookText(got) == nil and offerOf(bot1:getGuid(), MENGU) == nil, "...and cancels it: a new mengu back in the inbox, without the finder's line")
		end },
		{ client = NAMES[1], op = "leavemarket" },
		{ client = NAMES[2], op = "leavemarket" },

		-- the Supply Stash: a found circlet stowed comes back new
		{ act = function()
			s.stashPiece = foundPiece(CIRCLET, 10, "stash")
			bot1:getSlotItem(CONST_SLOT_BACKPACK):addItemEx(s.stashPiece, INDEX_WHEREEVER, FLAG_NOLIMIT)
			s.stash = bot1:getStashItemCount(CIRCLET)
		end, gap = 1200 },
		{ client = NAMES[1], op = "stow", fields = function()
			local pos = assert(backpackPos(bot1, s.stashPiece), "the circlet in the backpack")
			pos.count = 1
			return pos
		end, gap = 1200, check = function(t, texts)
			local left = 0
			for _, item in ipairs(find(bot1, bot1:getSlotItem(CONST_SLOT_BACKPACK), CIRCLET)) do
				left = left + (item:getCustomAttribute("pr-test") == "stash" and 1 or 0)
			end
			t.check(bot1:getStashItemCount(CIRCLET) == s.stash + 1 and left == 0, "Bot Tester 1 stows the found circlet: one more in the stash, gone from the backpack" .. (#texts > 0 and (" (" .. table.concat(texts, " | ") .. ")") or ""))
		end },
		{ client = NAMES[1], op = "withdraw", fields = { id = CIRCLET, count = 1, stack = 0 }, gap = 1200, check = function(t, texts)
			local fresh = 0
			for _, container in ipairs({ bot1:getSlotItem(CONST_SLOT_BACKPACK), bot1:getInbox() }) do
				for _, item in ipairs(find(bot1, container, CIRCLET)) do
					if item:getCustomAttribute("pr-test") == nil and PR.lookText(item) == nil then
						fresh = fresh + 1
						item:remove() -- (the forge below fuses the test's own two)
					end
				end
			end
			t.check(bot1:getStashItemCount(CIRCLET) == s.stash and fresh == 1, "...and takes it back: a new circlet, without the finder's line" .. (#texts > 0 and (" (" .. table.concat(texts, " | ") .. ")") or ""))
		end },

		{ marketEnd = true },
		-- the forge: two circlets (one found) fused at Bot Tester 1's square (its forge session: player:openForge)
		{ act = function()
			local backpack = bot1:getSlotItem(CONST_SLOT_BACKPACK)
			-- (the traded circlet went to Bot Tester 2; Bot Tester 1 holds none now)
			assert(count(backpack, CIRCLET) == 0, "Bot Tester 1 holds no other circlet")
			backpack:addItemEx(foundPiece(CIRCLET, 11, "forge"), INDEX_WHEREEVER, FLAG_NOLIMIT)
			local second = Game.createItem(CIRCLET, 1)
			second:setCustomAttribute("pr-test", "forge")
			backpack:addItemEx(second, INDEX_WHEREEVER, FLAG_NOLIMIT)
			if bot1:getForgeDustLevel() < 200 then
				bot1:addForgeDustLevel(200 - bot1:getForgeDustLevel())
			end
			bot1:setForgeDusts(200)
			s.forge = { dust = bot1:getForgeDusts(), gold = bot1:getBankBalance() + bot1:getMoney(), chests = count(backpack, CHEST) }
			t.check(s.forge.dust == 200 and backpack:getItem(0):getClassification() == 4, "two circlets (classification 4, read from the appearances), 200 dust, the forge open")
			bot1:openForge()
		end, gap = 1200 },
		{ client = NAMES[1], op = "fuse", fields = { first = CIRCLET, tier = 0, second = CIRCLET, core = 0, reduce = 0 }, gap = 1500, check = function(t, texts)
			local backpack = bot1:getSlotItem(CONST_SLOT_BACKPACK)
			local tiers, lines = {}, 0
			for _, item in ipairs(find(bot1, backpack, CIRCLET)) do
				tiers[#tiers + 1] = item:getTier()
				lines = lines + (PR.lookText(item) and 1 or 0)
			end
			table.sort(tiers)
			local tierText = table.concat(tiers, ",")
			local paid = s.forge.gold - (bot1:getBankBalance() + bot1:getMoney())
			local chests = count(backpack, CHEST) - s.forge.chests
			-- a success leaves one circlet of tier 1 (or 2) or a tier 1 beside a kept tier 0; a failure one of tier 0
			local outcome = (tierText == "1" or tierText == "2" or tierText == "1,1" or tierText == "0,1") and "success" or (tierText == "0" and "failed" or "?")
			t.check(outcome ~= "?" and chests == 1 and (paid == FORGE_PRICE or paid == 0) and bot1:getForgeDusts() <= s.forge.dust, string.format("the forge fuses two circlets: %s (tiers left %s, %d gold, %d dust, an Exaltation Chest)%s", outcome, tierText, paid, s.forge.dust - bot1:getForgeDusts(), #texts > 0 and (" (" .. table.concat(texts, " | ") .. ")") or ""))
			local tiered = nil
			for _, item in ipairs(find(bot1, backpack, CIRCLET)) do
				if item:getTier() > 0 then
					tiered = item
				end
			end
			if tiered then
				t.check(PR.lookText(tiered) == nil and PR.PIECES[tiered:getId()] ~= nil and tiered:getDescription(1):find("Tier: " .. tiered:getTier(), 1, true) ~= nil, "...the fused circlet: tier " .. tiered:getTier() .. " on its Look, a piece still, without the finder's line (the forge makes a new item: R9)")
			else
				t.log("the fusion failed this time (CipSoft's chance): the kept circlet is checked only")
			end
		end },
	}

	t.after(500, function(t)
		local tries = 0
		local function wait(t)
			if Player(NAMES[1]) and Player(NAMES[2]) then
				-- pr9_trade.ps1 -NoMarket (the owner's R12: no Market trade ids for the pieces on the server until the client
				-- check): the trade and the forge only
				local market, file = true, io.open(PRT.CLIENT_DIR .. "/market.txt", "r")
				if file then
					market = (file:read("*l") or "on") ~= "off"
					file:close()
				end
				local run, inMarket = {}, false
				for _, step in ipairs(steps) do
					if step.marketStart then
						inMarket = true
					elseif step.marketEnd then
						inMarket = false
					elseif market or not inMarket then
						run[#run + 1] = step
					end
				end
				if not market then
					t.log("the Market and the Supply Stash skipped (-NoMarket): the server has no Market trade ids for the pieces (R12)")
				end
				return PRT.sequence(t, run, done, function()
					return finished
				end)
			end
			tries = tries + 1
			if tries > 30 then
				t.check(false, "both bots online (pr_client.php)")
				return cleanup()
			end
			t.after(500, wait)
		end
		wait(t)
	end)
end
