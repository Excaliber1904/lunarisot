-- run.ps1 -Server 2 -Seconds 60 em04_inner_bags (only through deploy\tests\em_gold.ps1, which logs "Gold Tester" in as a real client)
-- Engine chat M, m04 (finding (120), 2026-10-14; deploy/ENGINE-NEXT-CHAT-PROMPT.md part A3): a full main backpack hid
-- the bags inside it from a new item that is no stack. Player::queryDestination skipped a full container with
-- `continue` before it added that container's bags to the search, so player:addItemEx(item, false) answered "not enough
-- room" while a bag inside the backpack had room. player:addItem (quest rewards) goes to the obtain containers first,
-- and the main backpack is one by default (MoveEvents::onPlayerEquip, Player::setMainBackpackUnassigned): that search
-- (Game::processLootItems) does look into the bags, so it lands there on both engines. But when the obtain containers do
-- not take it, a quick loot list that skips the item for one (a client setting, sent at every login), the engine's own
-- search runs, and before m04 it dropped the item on the floor. An NPC purchase was never affected: its check counts the
-- bags' free slots too (Container::getFreeSlots). Real Tibia fills the next bag inside a full backpack (TibiaQA 16634 and
-- 14338, 2020: loot "will continue to go into the other nested backpacks as each one fills up"; bought items go "to the
-- first available spot").
-- Each case gives "Gold Tester" (a knight: a spellbook can't be worn, so it never goes to a hand) a full backpack (20
-- items) holding a bag (8 slots), and checks where the item went.
-- m04's review: the place found was the container's index 0, and a move asks that index again (Game::internalMoveItem):
-- when the container's first item was a bag, the move went into that bag, and a full one refused it (a trade's second
-- move lost; Canary's own when the backpack itself had room). The place is now the first free slot (D7, D8).
-- On the engine before m04 (exe 79C7FE86) D1, D2, D4, D7 and D8 fail; D2c, D3, D5 and D6 pass on both (what must not
-- change).
local EM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/em_lib.lua")
local BAG, SPELLBOOK, SHOP_NPC, SPELLBOOK_PRICE = 2853, 3059, "Xodet", 150
local SKIPPED_LOOT = 0 -- QUICKLOOTFILTER_SKIPPEDLOOT: the list names what quick loot leaves alone

return function(t)
	local p = EM.tester()
	if not t.check(p ~= nil, "Gold Tester is online (the runner's client)") then
		return t.done()
	end
	local spot = EM.quietSpot(EM.CENTER)
	if not t.check(spot ~= nil, "a quiet square near the temple") then
		return t.done()
	end
	local base = EM.baseCapacity(p)
	p:teleportTo(spot)
	if not t.check(p:getPosition() == spot, "the tester stands on the quiet square " .. spot:toString()) then
		return t.done()
	end

	local function onFloor(where, id)
		local tile = Tile(where)
		return tile and tile:getItemCountById(id) or 0
	end

	-- the spellbooks a case dropped on the square (EM.clear takes coins and marked items only)
	local function clearBooks(where)
		local tile = Tile(where)
		local gone = {}
		for _, item in ipairs(tile and tile:getItems() or {}) do
			if item:getId() == SPELLBOOK then
				gone[#gone + 1] = item
			end
		end
		for _, item in ipairs(gone) do
			item:remove()
		end
	end

	local function fresh(where)
		local tester = EM.tester()
		EM.clear(tester, where or spot)
		clearBooks(where or spot)
		EM.setFree(tester, 100000)
		return tester
	end

	-- a full backpack (19 labels and a bag) whose bag holds `inBag` labels (and, with `inner`, a second bag with room)
	local function setup(case, tester, inBag, inner)
		local bp = EM.pack(tester, { { BAG, 1 } }, 20)
		if not t.check(bp ~= nil, case .. ": a full backpack holding a bag") then
			return nil
		end
		local bag
		for _, item in ipairs(bp:getItems()) do
			if item:getId() == BAG then
				bag = item
			end
		end
		if not t.check(bag ~= nil, case .. ": the bag is in the backpack") then
			return nil
		end
		local innerBag
		if inner then
			innerBag = bag:addItem(BAG, 1)
			innerBag:setCustomAttribute(EM.TAG, 1)
		end
		for _ = 1, inBag do
			local label = bag:addItem(EM.FILLER, 1)
			if label then
				label:setCustomAttribute(EM.TAG, 1)
			end
		end
		return bp, bag, innerBag
	end

	local function countIn(container, id)
		local n = 0
		for _, item in ipairs(container:getItems()) do
			if item:getId() == id then
				n = n + 1
			end
		end
		return n
	end

	-- where the spellbooks are: in the backpack itself, the bag, the bag's own bag, a hand, the square
	local function where(tester, bp, bag, innerBag)
		local hands = 0
		for _, slot in ipairs({ CONST_SLOT_LEFT, CONST_SLOT_RIGHT }) do
			local item = tester:getSlotItem(slot)
			if item and item:getId() == SPELLBOOK then
				hands = hands + 1
			end
		end
		return string.format("backpack %d, bag %d, inner bag %d, hands %d, floor %d", bp and countIn(bp, SPELLBOOK) or 0, bag and countIn(bag, SPELLBOOK) or 0, innerBag and countIn(innerBag, SPELLBOOK) or 0, hands, onFloor(spot, SPELLBOOK))
	end

	local npc, buyN, bagD3, bankBefore, listN, d2
	local steps = {
		-- D1: player:addItemEx(item, false): into the bag with room, not refused
		function()
			local tester = fresh()
			local bp, bag = setup("D1", tester, 3)
			if not bag then
				return
			end
			local ret = tester:addItemEx(Game.createItem(SPELLBOOK, 1), false)
			t.check(ret == RETURNVALUE_NOERROR, "D1: player:addItemEx(spellbook, false) with a full backpack holding a bag with room answers NOERROR (" .. tostring(ret) .. ")")
			t.check(countIn(bag, SPELLBOOK) == 1, "D1: the spellbook is in the bag (" .. where(tester, bp, bag) .. ")")
		end,
		-- D4: bags inside bags: the backpack and its bag are full, the bag's own bag has room
		function()
			local tester = fresh()
			local bp, bag, innerBag = setup("D4", tester, 7, true)
			if not innerBag then
				return
			end
			t.check(bag:getSize() == 8, "D4: the bag is full too (" .. bag:getSize() .. " of 8)")
			local ret = tester:addItemEx(Game.createItem(SPELLBOOK, 1), false)
			t.check(ret == RETURNVALUE_NOERROR and countIn(innerBag, SPELLBOOK) == 1, string.format("D4: the spellbook went into the bag inside the bag (%s; %s)", tostring(ret), where(tester, bp, bag, innerBag)))
		end,
		-- D7: item:moveTo(player) (a move "wherever", as a pick-up or the equip hotkey taking an item off): the backpack has a
		-- free slot and its first item is a full bag. The move went into that bag and was refused (Canary's own; m04's review)
		function()
			local tester = fresh()
			local bp = EM.pack(tester, {}, 18)
			if not t.check(bp ~= nil, "D7: a backpack of 18 labels") then
				return
			end
			local fullBag = bp:addItem(BAG, 1) -- (the last added is the container's first item)
			fullBag:setCustomAttribute(EM.TAG, 1)
			for _ = 1, 8 do
				fullBag:addItem(EM.FILLER, 1):setCustomAttribute(EM.TAG, 1)
			end
			if not t.check(bp:getSize() == 19 and bp:getItem(0) == fullBag and fullBag:getSize() == 8, "D7: the backpack has one free slot and its first item is a full bag") then
				return
			end
			local book = Game.createItem(SPELLBOOK, 1, spot)
			local moved = book and book:moveTo(tester)
			t.check(moved == true and countIn(bp, SPELLBOOK) == 1, string.format("D7: the spellbook moved from the square goes into the backpack's free slot (%s; %s)", tostring(moved), where(tester, bp, fullBag)))
		end,
		-- D8: the same into a bag inside a full backpack: the bag has room and its first item is a full bag
		function()
			local tester = fresh()
			local bp, bag = setup("D8", tester, 3)
			if not bag then
				return
			end
			local innerBag = bag:addItem(BAG, 1) -- (its first item)
			innerBag:setCustomAttribute(EM.TAG, 1)
			for _ = 1, 8 do
				innerBag:addItem(EM.FILLER, 1):setCustomAttribute(EM.TAG, 1)
			end
			if not t.check(bp:getSize() == 20 and bag:getSize() == 4 and bag:getItem(0) == innerBag and innerBag:getSize() == 8, "D8: a full backpack whose bag has 4 free slots and a full bag as its first item") then
				return
			end
			local book = Game.createItem(SPELLBOOK, 1, spot)
			local moved = book and book:moveTo(tester)
			t.check(moved == true and countIn(bag, SPELLBOOK) == 1, string.format("D8: the spellbook moved from the square goes into the bag's free slot (%s; %s)", tostring(moved), where(tester, bp, bag, innerBag)))
		end,
		-- D2: player:addItem when the obtain containers leave the item alone: the client's quick loot list skips spellbooks
		function()
			local tester = fresh()
			local bp, bag = setup("D2", tester, 3)
			if not bag then
				return
			end
			d2 = { bp = bp, bag = bag }
			listN = EM.send("lootlist", { filter = SKIPPED_LOOT, item = SPELLBOOK })
			return 1500
		end,
		function()
			if not d2 then
				return
			end
			local tester = EM.tester()
			t.check(EM.textsOf(listN) ~= nil, "D2: the client sent its quick loot list (skipping spellbooks)")
			local item = tester:addItem(SPELLBOOK, 1)
			t.check(item ~= nil, "D2: player:addItem(spellbook) answers an item")
			t.check(countIn(d2.bag, SPELLBOOK) == 1 and onFloor(spot, SPELLBOOK) == 0, "D2: the spellbook is in the bag, not on the floor (" .. where(tester, d2.bp, d2.bag) .. ")")
			-- the list emptied again: the next cases go through the obtain containers
			listN = EM.send("lootlist", { filter = SKIPPED_LOOT })
			return 1500
		end,
		-- D2c: player:addItem with no list: the main backpack, the default obtain container, takes it into the bag (as before)
		function()
			local tester = fresh()
			t.check(EM.textsOf(listN) ~= nil, "D2c: the client emptied its quick loot list")
			local bp, bag = setup("D2c", tester, 3)
			if not bag then
				return
			end
			local item = tester:addItem(SPELLBOOK, 1)
			t.check(item ~= nil and countIn(bag, SPELLBOOK) == 1 and onFloor(spot, SPELLBOOK) == 0, "D2c: through the obtain container, the spellbook is in the bag, as before (" .. where(tester, bp, bag) .. ")")
		end,
		-- D5: everything full: refused by addItemEx(item, false), dropped by addItem, as before
		function()
			local tester = fresh()
			local bp, bag = setup("D5", tester, 8)
			if not bag then
				return
			end
			t.check(bag:getSize() == 8, "D5: the bag is full too (" .. bag:getSize() .. " of 8)")
			local book = Game.createItem(SPELLBOOK, 1)
			local ret = tester:addItemEx(book, false)
			t.check(ret ~= RETURNVALUE_NOERROR, "D5: with the bag full too, player:addItemEx(spellbook, false) refuses (" .. tostring(ret) .. ")")
			local item = tester:addItem(SPELLBOOK, 1)
			t.check(item ~= nil and onFloor(spot, SPELLBOOK) == 1, "D5: player:addItem drops it at the tester's feet, as before (" .. where(tester, bp, bag) .. ")")
		end,
		-- D6: a stack went into the bags inside a full backpack already: unchanged
		function()
			local tester = fresh()
			local _, bag = setup("D6", tester, 3)
			if not bag then
				return
			end
			local item = tester:addItem(EM.GOLD, 10)
			t.check(item ~= nil and countIn(bag, EM.GOLD) == 1 and tester:getMoney() == 10, "D6: 10 gold coins in the bag, as before (" .. tester:getMoney() .. ")")
		end,
		-- D3: an NPC purchase through the client's buy packet (0x7A) with a full backpack holding a bag with room: bought
		-- into the bag, paid from the bank, as before (Npc::onPlayerBuyItem counts the bags' free slots)
		function()
			npc = Npc(SHOP_NPC)
			if not t.check(npc ~= nil, "D3: " .. SHOP_NPC .. " is in the world") then
				return
			end
			local beside = EM.freeBeside(npc:getPosition())
			if not t.check(beside ~= nil, "D3: a free square beside " .. SHOP_NPC) then
				return
			end
			local tester = fresh()
			tester:teleportTo(beside)
			if not t.check(tester:getPosition() == beside, "D3: the tester stands beside " .. SHOP_NPC) then
				return
			end
			local _, bag = setup("D3", tester, 3)
			if not bag then
				return
			end
			bagD3 = bag
			tester:setBankBalance(1000)
			bankBefore = tester:getBankBalance()
			npc:setMoveLocked(true)
			if not t.check(npc:openShopWindow(tester), "D3: " .. SHOP_NPC .. "'s shop window is open for the tester") then
				return
			end
			buyN = EM.send("npcbuy", { id = SPELLBOOK, count = 1, amount = 1 })
			return 1600
		end,
		function()
			if not buyN then
				return
			end
			local tester = EM.tester()
			local texts = EM.textsOf(buyN) or {}
			t.check(bagD3 and countIn(bagD3, SPELLBOOK) == 1, "D3: the spellbook bought is in the bag, as before (" .. (bagD3 and countIn(bagD3, SPELLBOOK) or 0) .. "; the client read: " .. table.concat(texts, " | ") .. ")")
			t.check(tester:getBankBalance() == bankBefore - SPELLBOOK_PRICE, string.format("D3: %d gold paid from the bank (%d -> %d)", SPELLBOOK_PRICE, bankBefore, tester:getBankBalance()))
			npc:closeShopWindow(tester)
			local here = tester:getPosition()
			EM.clear(tester, here)
			tester:teleportTo(spot)
		end,
		-- the end: nothing left on the tester or its square, its capacity back, its quick loot list empty
		function()
			local tester = EM.tester()
			if npc and not npc:isRemoved() then
				npc:setMoveLocked(false)
			end
			if tester then
				EM.send("lootlist", { filter = SKIPPED_LOOT })
				EM.clear(tester, spot)
				clearBooks(spot)
				tester:setCapacity(base)
				t.check(onFloor(spot, SPELLBOOK) == 0 and tester:getMoney() == 0 and tester:getBankBalance() == 0, "the tester and its square are empty again")
			end
			return 1200
		end,
		function()
			t.done()
		end,
	}
	EM.run(t, steps, 400)
end
