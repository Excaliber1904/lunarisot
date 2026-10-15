-- run.ps1 -Server 2 -Seconds 60 em23_shop_storage (only through deploy\tests\em_gold.ps1, which logs "Gold Tester" in as a real client)
-- Engine chat M, m23 (part D7: P0-D's finding (79), and its review's two; deploy/ENGINE-NEXT-CHAT-PROMPT.md): an NPC's shop
-- trades by the entry the player sees.
--   S1: a buy entry gated by a storage (Berenice sells an atlas, 150 gold, once the Explorer Society quest line is at
--       35) was only left out of the shop window (ProtocolGame::sendShop): the tester, the quest line unset, sends the
--       client's buy request for it: refused, no atlas, no gold paid.
--   S2, the control: with the quest line at 35 the same request buys it, as before.
--   S3: one price for the check and the charge. Bashira lists a vial of oil (20) and a vial of water (10), one item
--       (2874) of two kinds: the funds check read the item's last entry and the charge its first, neither by the kind,
--       so 10 vials of water passed the check at 10 each with 100 gold, failed the charge at 20, and the vials were the
--       player's for nothing (the charge's failure only logged an [error]). Now: 10 vials of water for 100 gold.
--   S4: a sell entry gated by a storage (Grizzly Adams buys a cyclops toe, 55 gold, once the tester has 10 hunting
--       points) bought from anyone: the tester, no points, sends the client's sell request: refused, the toe kept.
--   S5, the control: with 10 points the same request sells it, as before.
--   S6 (m23's second review): a container bought with "ignore capacity" (Bashira's green backpack, 20 gold, with 20
--       gold): the purchase drops below the player, and each bought container was counted as a shopping bag, 20 gold more
--       than the checks had asked: the charge failed and the backpack was free. Now: it costs 20.
-- On the engine before m23 (exe 1B9230E9) S1 buys the atlas, S3 gives the vials and keeps the gold, S4 sells the toe and
-- S6 gives the backpack for nothing (S3 and S6 also log the [error] em_gold.ps1 fails the run on); S2 and S5 pass on
-- both. The quest line and the points are put back.
local EM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/em_lib.lua")
local ATLAS, ATLAS_PRICE = 6108, 150
local QUEST_LINE = Storage.Quest.U7_6.ExplorerSociety.QuestLine
local VIAL, WATER = 2874, 1 -- a vial; its kind 1, water (Bashira: a vial of water at 10, a vial of oil, kind 7, at 20)
local TOE, TOE_PRICE = 9657, 55
local BAG, BAG_PRICE = 2865, 20 -- Bashira's green backpack

return function(t)
	local p = EM.tester()
	if not t.check(p ~= nil, "Gold Tester is online (the runner's client)") then
		return t.done()
	end
	local spot = EM.quietSpot(EM.CENTER)
	local oldLine = p:getStorageValue(QUEST_LINE)
	local oldPoints = p:getStorageValue(POINTSSTORAGE)
	local npcs = {}
	for _, name in ipairs({ "Berenice", "Bashira", "Grizzly Adams" }) do
		local npc = Npc(name)
		local beside = npc and EM.freeBeside(npc:getPosition())
		if not t.check(npc ~= nil and beside ~= nil, name .. " is in the world, with a free square beside") then
			return t.done()
		end
		npcs[name] = { id = npc:getId(), beside = beside }
	end

	-- the tester beside the NPC with `gold` in a backpack and its shop window open; returns the tester and the NPC
	local function setUp(case, name, gold)
		local tester = EM.tester()
		local npc = Npc(npcs[name].id)
		if not t.check(npc ~= nil, case .. ": " .. name .. " is still there") then
			return nil
		end
		EM.clear(tester, npcs[name].beside)
		tester:teleportTo(npcs[name].beside)
		EM.setFree(tester, 100000)
		local stacks = {}
		if gold >= 100 then
			stacks[#stacks + 1] = { EM.PLATINUM, math.floor(gold / 100) }
		end
		if gold % 100 > 0 then
			stacks[#stacks + 1] = { EM.GOLD, gold % 100 }
		end
		if not t.check(EM.pack(tester, stacks, #stacks) ~= nil and tester:getMoney() == gold, string.format("%s: a backpack with %d gold", case, gold)) then
			return nil
		end
		npc:setMoveLocked(true)
		if not t.check(npc:openShopWindow(tester), case .. ": " .. name .. "'s shop window is open") then
			return nil
		end
		return tester, npc
	end

	local function tearDown(name)
		local tester = EM.tester()
		local npc = Npc(npcs[name].id)
		if npc then
			npc:closeShopWindow(tester)
			npc:setMoveLocked(false)
		end
		EM.clear(tester, npcs[name].beside)
	end

	local n
	local steps = {
		-- S1: the atlas without the quest step
		function()
			local tester = setUp("S1", "Berenice", 500)
			if not tester then
				return
			end
			tester:setStorageValue(QUEST_LINE, -1)
			n = EM.send("npcbuy", { id = ATLAS, count = 1, amount = 1 })
			return 1600
		end,
		function()
			local tester = EM.tester()
			t.check(EM.textsOf(n) ~= nil and EM.count(tester, ATLAS) == 0 and tester:getMoney() == 500, string.format("S1: without the quest step the atlas is not sold (atlases %d, gold %d of 500)", EM.count(tester, ATLAS), tester:getMoney()))
			tearDown("Berenice")
		end,
		-- S2: with the quest step
		function()
			local tester = setUp("S2", "Berenice", 500)
			if not tester then
				return
			end
			tester:setStorageValue(QUEST_LINE, 35)
			n = EM.send("npcbuy", { id = ATLAS, count = 1, amount = 1 })
			return 1600
		end,
		function()
			local tester = EM.tester()
			t.check(EM.count(tester, ATLAS) == 1 and tester:getMoney() == 500 - ATLAS_PRICE, string.format("S2: with the quest step it is sold, as before (atlases %d, gold %d of %d)", EM.count(tester, ATLAS), tester:getMoney(), 500 - ATLAS_PRICE))
			tearDown("Berenice")
		end,
		-- S3: 10 vials of water with 100 gold
		function()
			if not setUp("S3", "Bashira", 100) then
				return
			end
			n = EM.send("npcbuy", { id = VIAL, count = WATER, amount = 10 })
			return 1600
		end,
		function()
			local tester = EM.tester()
			local vials = tester:getItemCount(VIAL, WATER)
			t.check(EM.textsOf(n) ~= nil and vials == 10 and tester:getMoney() == 0 and tester:getBankBalance() == 0, string.format("S3: 10 vials of water cost 100 gold, the price shown (vials of water %d, gold %d, bank %d)", vials, tester:getMoney(), tester:getBankBalance()))
			tearDown("Bashira")
		end,
		-- S4: a cyclops toe to Grizzly Adams without hunting points
		function()
			local tester = setUp("S4", "Grizzly Adams", 0)
			if not tester then
				return
			end
			tester:setStorageValue(POINTSSTORAGE, -1)
			local toe = tester:addItem(TOE, 1)
			if toe then
				toe:setCustomAttribute(EM.TAG, 1)
			end
			n = EM.send("npcsell", { id = TOE, count = 1, amount = 1 })
			return 1600
		end,
		function()
			local tester = EM.tester()
			t.check(EM.textsOf(n) ~= nil and EM.count(tester, TOE) == 1 and tester:getMoney() + tester:getBankBalance() == 0, string.format("S4: without the points the toe is not bought (toes %d, gold %d, bank %d)", EM.count(tester, TOE), tester:getMoney(), tester:getBankBalance()))
			tearDown("Grizzly Adams")
		end,
		-- S5: with 10 points
		function()
			local tester = setUp("S5", "Grizzly Adams", 0)
			if not tester then
				return
			end
			tester:setStorageValue(POINTSSTORAGE, 10)
			local toe = tester:addItem(TOE, 1)
			if toe then
				toe:setCustomAttribute(EM.TAG, 1)
			end
			n = EM.send("npcsell", { id = TOE, count = 1, amount = 1 })
			return 1600
		end,
		function()
			local tester = EM.tester()
			t.check(EM.count(tester, TOE) == 0 and tester:getMoney() + tester:getBankBalance() == TOE_PRICE, string.format("S5: with the points it is bought, as before (toes %d, gold and bank %d of %d)", EM.count(tester, TOE), tester:getMoney() + tester:getBankBalance(), TOE_PRICE))
			tearDown("Grizzly Adams")
		end,
		-- S6: a green backpack with "ignore capacity" and exactly its price
		function()
			if not setUp("S6", "Bashira", BAG_PRICE) then
				return
			end
			n = EM.send("npcbuy", { id = BAG, count = 1, amount = 1, ignorecap = 1 })
			return 1600
		end,
		function()
			local tester = EM.tester()
			local tile = Tile(npcs["Bashira"].beside)
			local bag = tile and tile:getItemById(BAG)
			t.check(EM.textsOf(n) ~= nil and bag ~= nil and tester:getMoney() + tester:getBankBalance() == 0, string.format("S6: the backpack, dropped below the player, cost its %d gold (on the square: %s; gold and bank %d)", BAG_PRICE, tostring(bag ~= nil), tester:getMoney() + tester:getBankBalance()))
			if bag then
				bag:remove()
			end
			tearDown("Bashira")
		end,
		function()
			local tester = EM.tester()
			tester:setStorageValue(QUEST_LINE, oldLine)
			tester:setStorageValue(POINTSSTORAGE, oldPoints)
			if spot then
				tester:teleportTo(spot)
			end
			t.check(tester:getStorageValue(QUEST_LINE) == oldLine and tester:getStorageValue(POINTSSTORAGE) == oldPoints, string.format("the quest line and the points put back (%d, %d)", oldLine, oldPoints))
			t.done()
		end,
	}
	EM.run(t, steps, 500)
end
