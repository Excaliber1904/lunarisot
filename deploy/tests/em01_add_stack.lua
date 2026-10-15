-- run.ps1 -Server 2 -Seconds 90 em01_add_stack (only through deploy\tests\em_gold.ps1, which logs "Gold Tester" in as a real client)
-- Engine chat M, m01 (finding (101), 2026-10-14; deploy/ENGINE-NEXT-CHAT-PROMPT.md part A1): a stack added to a player
-- lost part of itself in three ways, found by m01's adversarial review after the finding's own trace (which assumed the
-- room count) turned out wrong for real players:
--   1. the form of Game::internalAddItem that reports no remainder (player:addItemEx(item[, false]) and item:moveTo(player))
--      merged what fitted into a partial stack and threw the rest away, answering NOERROR;
--   2. a stack spread over two partial stacks lost what fitted in neither, in every form (player:addItem, Bank.withdraw,
--      player:addMoney): the rest was added with that same form;
--   3. a stack added to a slot that holds a full stack of the same item, or a stack of its kind that is not its equal (a
--      Store mark: m01's second review), replaced the stack worn there.
-- Player::queryMaxCount counted the store inbox (CONST_SLOT_LAST), whose pages answer "room for anything", so every player
-- had room for every stack, and the add went on. With m01 the count covers only the places an item can go, the rest of a
-- stack goes in by the same rule (its own rest reported), the form without a remainder adds the whole stack or nothing,
-- and a full stack in a slot is never replaced.
-- Each case gives "Gold Tester" (deploy/tests/em_tester.php, a throwaway level-25 knight, store inbox kept) a backpack and
-- counts its gold carried, on its square and in its bank before and after: never more, never less. No second database
-- connection is needed: every case runs on the dispatcher in one tick, and the bank balance lives with the online player.
-- On the engine before m01 (exe 79C7FE86) A2, A2b, A7, A7b, A9, A10, A11 and A12 lose items; A1, A3-A6 and A8 pass on
-- both (what must not change).
local EM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/em_lib.lua")
local STAR = 3287 -- a throwing star: stackable, held in a hand, any vocation

return function(t)
	local p = EM.tester()
	if not t.check(p ~= nil, "Gold Tester is online (the runner's client)") then
		return t.done()
	end
	if not t.check(p:getStoreInbox() ~= nil, "the tester has its store inbox, as every player does") then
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
	local GW = ItemType(EM.GOLD):getWeight()

	local function fresh()
		local tester = EM.tester()
		EM.clear(tester, spot)
		EM.setFree(tester, 100000) -- 1,000 oz free
		return tester
	end

	local function packed(case, tester, stacks, fill)
		local bp, why = EM.pack(tester, stacks, fill)
		t.check(bp ~= nil, case .. ": the backpack is set up" .. (bp and "" or " (" .. tostring(why) .. ")"))
		return bp
	end

	-- the form without a remainder: refused whole, nothing placed or lost
	local function refusedWhole(case, how, add)
		local tester = fresh()
		if not packed(case, tester, { { EM.GOLD, 95 } }, 20) then
			return
		end
		local before = EM.money(tester, spot)
		local coins = Game.createItem(EM.GOLD, 100)
		local answer = add(tester, coins)
		local after = EM.money(tester, spot)
		t.check(answer == false or (type(answer) == "number" and answer ~= RETURNVALUE_NOERROR), case .. ": " .. how .. " of 100 gold coins into a full backpack whose stack has room for 5 refuses (" .. tostring(answer) .. ")")
		t.check(after.total == before.total and after.carried == 95, case .. ": nothing was placed or lost (" .. EM.describe(before) .. " -> " .. EM.describe(after) .. ")")
		t.check(coins:getCount() == 100, case .. ": the stack offered still holds 100 (" .. coins:getCount() .. ")")
	end

	local steps = {
		-- A1: player:addItem (internalPlayerAddItem, which drops what does not fit): 5 into the stack, 95 at the feet
		function()
			local tester = fresh()
			if not packed("A1", tester, { { EM.GOLD, 95 } }, 20) then
				return
			end
			local before = EM.money(tester, spot)
			local item = tester:addItem(EM.GOLD, 100)
			local after = EM.money(tester, spot)
			t.check(item ~= nil, "A1: player:addItem(gold coin, 100) answers an item")
			t.check(after.total == before.total + 100 and after.carried == 100 and after.floor == 95, "A1: 5 fill the stack, 95 lie at the tester's feet (" .. EM.describe(before) .. " -> " .. EM.describe(after) .. ")")
		end,
		-- A2, A2b: player:addItemEx(item, false) and player:addItemEx(item) (its default): the whole stack or nothing
		function()
			refusedWhole("A2", "player:addItemEx(item, false)", function(tester, coins)
				return tester:addItemEx(coins, false)
			end)
		end,
		function()
			refusedWhole("A2b", "player:addItemEx(item)", function(tester, coins)
				return tester:addItemEx(coins)
			end)
		end,
		-- A3: player:addItemEx(item, true) goes through internalPlayerAddItem: what does not fit lands at the feet
		function()
			local tester = fresh()
			if not packed("A3", tester, { { EM.GOLD, 95 } }, 20) then
				return
			end
			local before = EM.money(tester, spot)
			local ret = tester:addItemEx(Game.createItem(EM.GOLD, 100), true)
			local after = EM.money(tester, spot)
			t.check(ret == RETURNVALUE_NOERROR, "A3: player:addItemEx(100 gold coins, true) answers NOERROR (" .. tostring(ret) .. ")")
			t.check(after.total == before.total + 100 and after.carried == 100 and after.floor == 95, "A3: 5 in the stack, 95 at the feet (" .. EM.describe(before) .. " -> " .. EM.describe(after) .. ")")
		end,
		-- A7, A7b: item:moveTo(player, 0) and item:moveTo(player) (its default flags, FLAG_NOLIMIT among them) of a new item
		function()
			refusedWhole("A7", "item:moveTo(player, 0)", function(tester, coins)
				return coins:moveTo(tester, 0)
			end)
		end,
		function()
			refusedWhole("A7b", "item:moveTo(player)", function(tester, coins)
				return coins:moveTo(tester)
			end)
		end,
		-- A9: a stack spread over two partial stacks (room for 3 and 5) by player:addItem: 8 in, 92 at the feet
		function()
			local tester = fresh()
			if not packed("A9", tester, { { EM.GOLD, 95 }, { EM.GOLD, 97 } }, 20) then
				return
			end
			local before = EM.money(tester, spot)
			local item = tester:addItem(EM.GOLD, 100)
			local after = EM.money(tester, spot)
			t.check(item ~= nil, "A9: player:addItem(gold coin, 100) answers an item")
			t.check(after.total == before.total + 100, "A9: all 100 arrive, none lost (" .. EM.describe(before) .. " -> " .. EM.describe(after) .. ")")
			t.check(after.carried == before.carried + 8 and after.floor == 92, "A9: 8 fill the two stacks, 92 lie at the feet")
		end,
		-- A10: the same through Bank.withdraw (Game::addMoney, the rest back to the bank): 8 platinum coins in, the rest stays
		function()
			local tester = fresh()
			if not packed("A10", tester, { { EM.PLATINUM, 95 }, { EM.PLATINUM, 97 } }, 20) then
				return
			end
			tester:setBankBalance(9050)
			local before = EM.money(tester, spot)
			Bank.withdraw(tester, 9050)
			local after = EM.money(tester, spot)
			t.check(after.total == before.total, "A10: no gold lost or made (" .. EM.describe(before) .. " -> " .. EM.describe(after) .. ")")
			t.check(after.carried == before.carried + 800 and after.bank == 8250, "A10: 8 platinum coins delivered, 8250 stay in the bank")
		end,
		-- A11: a full stack worn in a slot (100 throwing stars in the left hand: the tester is a knight, and any vocation
		-- throws them) and 100 more given to that slot: the worn stack stays, the new one goes into the backpack
		function()
			local tester = fresh()
			if not packed("A11", tester, {}, 1) then
				return
			end
			local worn = tester:addItemEx(Game.createItem(STAR, 100), false, CONST_SLOT_LEFT)
			local slotItem = tester:getSlotItem(CONST_SLOT_LEFT)
			if not t.check(slotItem and slotItem:getId() == STAR and slotItem:getCount() == 100, string.format("A11: 100 throwing stars held in the left hand (answer %s, hand %s x%s)", tostring(worn), slotItem and slotItem:getId() or "empty", slotItem and slotItem:getCount() or 0)) then
				return
			end
			local added = tester:addItem(STAR, 1, true, 100, CONST_SLOT_LEFT)
			t.check(added ~= nil, "A11: player:addItem(throwing star, 1, true, 100, left hand) answers an item")
			t.check(EM.count(tester, STAR) == 200, "A11: 200 throwing stars carried: the stack held was not replaced (" .. EM.count(tester, STAR) .. ")")
			EM.clear(tester, spot)
			local tile = Tile(spot)
			local gone = {}
			for _, item in ipairs(tile and tile:getItems() or {}) do
				if item:getId() == STAR then
					gone[#gone + 1] = item
				end
			end
			for _, item in ipairs(gone) do
				item:remove()
			end
		end,
		-- A12: a stack of the same kind that is not its equal held in the slot (50 throwing stars with a Store mark, as daily
		-- rewards have; Item::equals compares the mark) and 10 plain ones given to that slot: the stack held stays, the new
		-- one goes into the backpack (m01's review: addThing at the slot replaced the stack held there)
		function()
			local tester = fresh()
			if not packed("A12", tester, {}, 1) then
				return
			end
			local marked = Game.createItem(STAR, 50)
			marked:setAttribute(ITEM_ATTRIBUTE_STORE, systemTime())
			local worn = tester:addItemEx(marked, false, CONST_SLOT_LEFT)
			local slotItem = tester:getSlotItem(CONST_SLOT_LEFT)
			if not t.check(slotItem and slotItem:getId() == STAR and slotItem:getCount() == 50 and slotItem:getAttribute(ITEM_ATTRIBUTE_STORE) > 0, string.format("A12: 50 Store-marked throwing stars held in the left hand (answer %s)", tostring(worn))) then
				return
			end
			local added = tester:addItem(STAR, 1, true, 10, CONST_SLOT_LEFT)
			t.check(added ~= nil, "A12: player:addItem(throwing star, 1, true, 10, left hand) answers an item")
			slotItem = tester:getSlotItem(CONST_SLOT_LEFT)
			t.check(EM.count(tester, STAR) == 60, "A12: 60 throwing stars carried: the stack held was not replaced (" .. EM.count(tester, STAR) .. ")")
			t.check(slotItem and slotItem:getCount() == 50 and slotItem:getAttribute(ITEM_ATTRIBUTE_STORE) > 0, "A12: the hand still holds the 50 Store-marked stars (" .. (slotItem and slotItem:getCount() or 0) .. ")")
			EM.clear(tester, spot)
			local tile = Tile(spot)
			local gone = {}
			for _, item in ipairs(tile and tile:getItems() or {}) do
				if item:getId() == STAR then
					gone[#gone + 1] = item
				end
			end
			for _, item in ipairs(gone) do
				item:remove()
			end
		end,
		-- A4: Bank.withdraw into a full backpack whose platinum stack has room for 5 (one stack: as before)
		function()
			local tester = fresh()
			if not packed("A4", tester, { { EM.PLATINUM, 95 } }, 20) then
				return
			end
			tester:setBankBalance(9050)
			local before = EM.money(tester, spot)
			local ok = Bank.withdraw(tester, 9050)
			local after = EM.money(tester, spot)
			t.check(ok == true, "A4: Bank.withdraw(9050) answers true (some was delivered)")
			t.check(after.total == before.total and after.carried == before.carried + 500 and after.bank == 8550, "A4: 5 platinum coins delivered, 8550 stay in the bank (" .. EM.describe(before) .. " -> " .. EM.describe(after) .. ")")
		end,
		-- A5: more than 100 coins of one kind (Bank.withdraw of 1,500,000: two stacks of crystal coins) with a crystal stack
		-- of 60 and one free slot: 140 fit, the last 10 go back to the bank
		function()
			local tester = fresh()
			if not packed("A5", tester, { { EM.CRYSTAL, 60 } }, 19) then
				return
			end
			tester:setBankBalance(1500000)
			local before = EM.money(tester, spot)
			Bank.withdraw(tester, 1500000)
			local after = EM.money(tester, spot)
			t.check(after.total == before.total, "A5: no gold lost or made (" .. EM.describe(before) .. " -> " .. EM.describe(after) .. ")")
			t.check(EM.count(tester, EM.CRYSTAL) == 200 and after.bank == 100000, "A5: 140 crystal coins delivered (200 carried: " .. EM.count(tester, EM.CRYSTAL) .. "), 10 back in the bank (" .. after.bank .. ")")
		end,
		-- A6: a full backpack whose 1-coin gold stack has room for 99, and capacity for exactly the 5 added: they stack
		function()
			local tester = fresh()
			if not packed("A6", tester, { { EM.GOLD, 1 } }, 20) then
				return
			end
			local free = EM.setFree(tester, 5 * GW)
			local before = EM.money(tester, spot)
			local item = tester:addItem(EM.GOLD, 5)
			local after = EM.money(tester, spot)
			t.check(free == 5 * GW, "A6: free capacity for exactly 5 gold coins (" .. free .. ")")
			t.check(item ~= nil and after.carried == 6 and after.floor == 0, "A6: the 5 gold coins join the stack (" .. EM.describe(before) .. " -> " .. EM.describe(after) .. ")")
		end,
		-- A8: player:addMoney (Game::addMoney, the first step of our quests' pay helpers, lesson L45) answers what it placed
		function()
			local tester = fresh()
			if not packed("A8", tester, { { EM.PLATINUM, 95 } }, 20) then
				return
			end
			local before = EM.money(tester, spot)
			local ok, added = tester:addMoney(9050)
			local after = EM.money(tester, spot)
			t.check(ok == false and added == after.carried - before.carried and added == 500 and after.floor == 0, string.format("A8: player:addMoney(9050) places 5 platinum coins and says so (ok %s, added %s, placed %d)", tostring(ok), tostring(added), after.carried - before.carried))
		end,
		-- the end: nothing left on the tester or its square, its capacity back
		function()
			local tester = EM.tester()
			if tester then
				EM.clear(tester, spot)
				tester:setCapacity(base)
				t.check(tester:getMoney() == 0 and EM.floorMoney(spot) == 0 and tester:getBankBalance() == 0 and tester:getStoreInbox() ~= nil, "the tester and its square are empty again, its store inbox kept")
				t.check(EM.baseCapacity(tester) == base, "the tester's capacity is back (" .. base .. ")")
			end
			t.done()
		end,
	}
	EM.run(t, steps, 400)
end
