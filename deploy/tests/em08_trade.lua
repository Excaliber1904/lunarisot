-- run.ps1 -Server 2 -Seconds 120 em08_trade (only through deploy\tests\em_trade.ps1, which logs "Gold Tester" and "Trade Tester" in as real clients)
-- Engine chat M, m08 (playtest chat C's finding (147), 2026-10-14; deploy/ENGINE-NEXT-CHAT-PROMPT.md part A5): a trade
-- could take a player's item and give nothing back. Game::playerAcceptTrade tested both adds, then moved the last
-- accepter's item to the partner and the partner's to the last accepter, and never read the second move's answer. Its
-- tests merged a stack into one of the same kind, while the moves give a traded stack a slot of its own
-- (FLAG_IGNOREAUTOSTACK): a player whose bags were full but held a stack of what he was getting passed the test, and the
-- second move failed. With m08 each item goes to a place found by the rule of its move, a failed second move brings the
-- first back whole, and what cannot be moved cannot be traded.
-- In every case Trade Tester accepts first, then Gold Tester: Gold Tester's item moves first.
-- T1: Gold Tester wears a wedding ring; its backpack is full (19 labels and 50 gold coins); Trade Tester offers 10 gold
-- coins for the ring: the trade is refused before anything moves ("You do not have enough room to carry these
-- objects."; a worn ring frees no bag place), and both keep what they had. T2, the control: a free slot in Gold
-- Tester's backpack: the trade goes through (the ring to Trade Tester, the 10 coins to Gold Tester), as before.
-- T3 (m08's review): Gold Tester offers 10 gold coins, Trade Tester a hireling lamp, which cannot be moved: the lamp is
-- refused at its offer ("This item is untradeable.") and nobody loses anything (the coins moved first and the lamp never
-- followed; an undo by the old pointer found no coins: a stack moves as a copy of itself).
-- T4: Gold Tester's backpack full of labels, 10 throwing stars worn in its left hand and offered for 10 coins: no room
-- for the coins, and the stars' leaving frees none (coins never go into a hand): refused before anything moves, the
-- stars stay whole in the hand. (The undo after a second move that fails is the rare case of a capacity bonus or a
-- script; m08's reviews read it, and no Lua function makes the Featherweight case a test can set up.)
-- T5 (m08's review): Gold Tester's backpack full, with 50 coins and the sword it offers among the 20: the sword's slot
-- takes the 10 coins it gets, as in Canary (the second item's place is found after the first has left).
-- On the engine before m08 (exe 79C7FE86): T1 takes the ring and gives no coins, T3 takes the coins; T2, T4, T5 pass.
-- On m08's first version (exe FCFD17AC): T3 takes the coins, T5 is refused; T1, T2, T4 pass.
local EM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/em_lib.lua")
local GOLD_NAME, TRADE_NAME = EM.NAME, "Trade Tester"
local RING = 3004 -- a wedding ring: worn in the ring slot, nothing happens when it is put on
local LAMP = 29432 -- a hireling lamp: picked up, never moved (items.xml movable 0), untradeable in real Tibia
local STARS = 3287 -- throwing stars: a stack worn in a hand
local SWORD = 3264 -- a sword: one item
local INBOX_CID = 12 -- the number Trade Tester's client opens its backpack as
local GOLD_CID = 13 -- and Gold Tester's
local NO_ROOM = "You do not have enough room to carry these objects."
local UNTRADEABLE = "This item is untradeable."
local NOT_DONE = "Trade could not be completed."

return function(t)
	local g, tr = Player(GOLD_NAME), Player(TRADE_NAME)
	if not t.check(g ~= nil and tr ~= nil, "Gold Tester and Trade Tester are online (the runner's clients)") then
		return t.done()
	end
	local spot = EM.quietSpot(EM.CENTER)
	if not t.check(spot ~= nil, "a quiet square near the temple") then
		return t.done()
	end
	-- the square beside it for Trade Tester: in the protection zone too, nothing on it, no house
	local beside
	for dx = -1, 1 do
		for dy = -1, 1 do
			if not beside and (dx ~= 0 or dy ~= 0) then
				local pos = Position(spot.x + dx, spot.y + dy, spot.z)
				local tile = Tile(pos)
				if tile and tile:getGround() and tile:hasFlag(TILESTATE_PROTECTIONZONE) and not tile:getHouse() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:hasFlag(TILESTATE_TELEPORT) and not tile:getTopCreature() and #(tile:getItems() or {}) == 0 then
					beside = pos
				end
			end
		end
	end
	if not t.check(beside ~= nil, "a free square beside it") then
		return t.done()
	end
	local baseG, baseT = EM.baseCapacity(g), EM.baseCapacity(tr)
	g:teleportTo(spot)
	tr:teleportTo(beside)
	if not t.check(g:getPosition() == spot and tr:getPosition() == beside, "the testers stand side by side at " .. spot:toString()) then
		return t.done()
	end

	local function tagged(item)
		return item and item:getCustomAttribute(EM.TAG) ~= nil
	end
	-- where a test item is: "ring slot"/"left hand", "backpack", or nil
	local function whereIs(p, id, slot, slotName)
		local item = p:getSlotItem(slot)
		if tagged(item) and item:getId() == id then
			return slotName
		end
		local bp = p:getSlotItem(CONST_SLOT_BACKPACK)
		for _, it in ipairs(bp and bp:isContainer() and bp:getItems(true) or {}) do
			if tagged(it) and it:getId() == id then
				return "backpack"
			end
		end
		return nil
	end
	local function ringOf(p)
		return whereIs(p, RING, CONST_SLOT_RING, "ring slot")
	end
	local function starsOf(p)
		local hand = p:getSlotItem(CONST_SLOT_LEFT)
		local count = tagged(hand) and hand:getId() == STARS and hand:getCount() or 0
		return whereIs(p, STARS, CONST_SLOT_LEFT, "left hand"), count
	end
	-- a fresh start for both: Gold Tester's backpack holds `goldStacks` and labels up to `goldFill`, Trade Tester's
	-- `tradeStacks` and labels up to `tradeFill`
	local function packBoth(case, goldStacks, goldFill, tradeStacks, tradeFill)
		local G, T = Player(GOLD_NAME), Player(TRADE_NAME)
		EM.clear(G, spot)
		EM.clear(T, beside)
		EM.setFree(G, 100000)
		EM.setFree(T, 100000)
		return t.check(EM.pack(G, goldStacks, goldFill) ~= nil and EM.pack(T, tradeStacks, tradeFill) ~= nil, string.format("%s: Gold Tester's backpack of %d, Trade Tester's of %d", case, goldFill, tradeFill))
	end
	-- a worn test item
	local function wear(case, p, id, count, slot)
		local item = Game.createItem(id, count)
		item:setCustomAttribute(EM.TAG, 1)
		local ret = p:addItemEx(item, false, slot)
		return t.check(ret == RETURNVALUE_NOERROR, string.format("%s: %s wears item %d (%s)", case, p:getName(), id, tostring(ret)))
	end
	-- where a client offers an item from: a worn slot, or the backpack it opened as `cid`
	local function fromSlot(slot, id)
		return function()
			return { x = 65535, y = slot, z = 0, id = id, stack = 0 }
		end
	end
	local function fromBackpack(name, cid, id)
		return function()
			local bp = Player(name):getSlotItem(CONST_SLOT_BACKPACK)
			for i = 0, (bp and bp:getSize() or 0) - 1 do
				local item = bp:getItem(i)
				if item and item:getId() == id then
					return { x = 65535, y = 64 + cid, z = i, id = id, stack = i }
				end
			end
			return nil
		end
	end

	local n, nOffer, offerTexts, ok
	-- one case's moves, as the players' clients send them: both open their backpacks; Gold Tester offers, Trade Tester
	-- answers with its own offer; Trade Tester accepts, then Gold Tester (the last to accept: its item moves first)
	local function tradeCase(case, prepare, goldOffer, tradeOffer)
		return {
			function()
				ok = prepare(case)
				if not ok then
					return
				end
				for _, open in ipairs({ { TRADE_NAME, INBOX_CID }, { GOLD_NAME, GOLD_CID } }) do
					local bp = Player(open[1]):getSlotItem(CONST_SLOT_BACKPACK)
					EM.sendAs(open[1], "use", { x = 65535, y = CONST_SLOT_BACKPACK, z = 0, id = bp:getId(), stack = 0, index = open[2] })
				end
				return 1500
			end,
			function()
				if not ok then
					return
				end
				local fields = goldOffer()
				if not t.check(fields ~= nil, case .. ": Gold Tester's offer where its client sees it") then
					ok = false
					return
				end
				fields.partner = Player(TRADE_NAME):getId()
				EM.sendAs(GOLD_NAME, "trade", fields)
				return 1500
			end,
			function()
				if not ok then
					return
				end
				local fields = tradeOffer()
				if not t.check(fields ~= nil, case .. ": Trade Tester's offer in its open backpack") then
					ok = false
					return
				end
				fields.partner = Player(GOLD_NAME):getId()
				nOffer = EM.sendAs(TRADE_NAME, "trade", fields)
				return 1500
			end,
			function()
				if not ok then
					return
				end
				-- (a client's answer to a request is there until its next one)
				offerTexts = EM.textsOfAs(TRADE_NAME, nOffer) or {}
				EM.sendAs(TRADE_NAME, "accept")
				return 1500
			end,
			function()
				if not ok then
					return
				end
				n = EM.sendAs(GOLD_NAME, "accept")
				return 1500
			end,
		}
	end

	local steps = {}
	local function add(list)
		for _, step in ipairs(list) do
			steps[#steps + 1] = step
		end
	end
	-- each case's checks, then both backpacks closed for the next case
	local function check(fn)
		steps[#steps + 1] = function()
			if ok then
				fn(Player(GOLD_NAME), Player(TRADE_NAME))
			end
			EM.sendAs(TRADE_NAME, "close", { cid = INBOX_CID })
			EM.sendAs(GOLD_NAME, "close", { cid = GOLD_CID })
			return 1500
		end
	end
	-- T1 and T2: the ring worn, 50 coins in Gold Tester's backpack; Trade Tester's 10 coins
	local function ringCase(fill)
		return function(case)
			return packBoth(case, { { EM.GOLD, 50 } }, fill, { { EM.GOLD, 10 } }, 1) and wear(case, Player(GOLD_NAME), RING, 1, CONST_SLOT_RING)
		end
	end

	add(tradeCase("T1", ringCase(20), fromSlot(CONST_SLOT_RING, RING), fromBackpack(TRADE_NAME, INBOX_CID, EM.GOLD)))
	check(function(G, T)
		local texts = EM.textsOfAs(GOLD_NAME, n) or {}
		t.check(ringOf(G) == "ring slot" and ringOf(T) == nil, string.format("T1: with no room for the coins, Gold Tester keeps its ring (Gold Tester: %s, Trade Tester: %s)", tostring(ringOf(G)), tostring(ringOf(T))))
		t.check(G:getMoney() == 50 and T:getMoney() == 10, string.format("T1: and the coins stay with Trade Tester (Gold Tester %d, Trade Tester %d)", G:getMoney(), T:getMoney()))
		t.check(EM.hasText(texts, NO_ROOM), "T1: Gold Tester reads \"" .. NO_ROOM .. "\" (" .. table.concat(texts, " | ") .. ")")
	end)

	add(tradeCase("T2", ringCase(19), fromSlot(CONST_SLOT_RING, RING), fromBackpack(TRADE_NAME, INBOX_CID, EM.GOLD)))
	check(function(G, T)
		t.check(ringOf(T) ~= nil and ringOf(G) == nil and G:getMoney() == 60 and T:getMoney() == 0, string.format("T2: with a free slot the trade is made, as before: the ring with Trade Tester (%s), 60 coins with Gold Tester (%d), Trade Tester 0 (%d)", tostring(ringOf(T)), G:getMoney(), T:getMoney()))
	end)

	add(tradeCase("T3", function(case)
		return packBoth(case, { { EM.GOLD, 10 } }, 1, { { LAMP, 1 } }, 1)
	end, fromBackpack(GOLD_NAME, GOLD_CID, EM.GOLD), fromBackpack(TRADE_NAME, INBOX_CID, LAMP)))
	check(function(G, T)
		local texts = EM.textsOfAs(GOLD_NAME, n) or {}
		local lampG, lampT = EM.count(G, LAMP), EM.count(T, LAMP)
		t.check(EM.hasText(offerTexts, UNTRADEABLE), "T3: the lamp, which cannot be moved, is refused at its offer: Trade Tester reads \"" .. UNTRADEABLE .. "\" (" .. table.concat(offerTexts, " | ") .. ")")
		t.check(G:getMoney() == 10 and T:getMoney() == 0 and lampT == 1 and lampG == 0, string.format("T3: nobody loses anything: Gold Tester keeps its 10 coins (%d), Trade Tester its lamp (%d) and gets no coins (%d)", G:getMoney(), lampT, T:getMoney()))
		t.check(EM.hasText(texts, NOT_DONE), "T3: Gold Tester's accept ends it: \"" .. NOT_DONE .. "\" (" .. table.concat(texts, " | ") .. ")")
	end)

	add(tradeCase("T4", function(case)
		return packBoth(case, {}, 20, { { EM.GOLD, 10 } }, 1) and wear(case, Player(GOLD_NAME), STARS, 10, CONST_SLOT_LEFT)
	end, fromSlot(CONST_SLOT_LEFT, STARS), fromBackpack(TRADE_NAME, INBOX_CID, EM.GOLD)))
	check(function(G, T)
		local texts = EM.textsOfAs(GOLD_NAME, n) or {}
		local whereG, countG = starsOf(G)
		local whereT = starsOf(T)
		t.check(whereG == "left hand" and countG == 10 and whereT == nil, string.format("T4: no room for the coins, and the stars' leaving frees none: the 10 stars stay whole in Gold Tester's hand (Gold Tester: %s, %d; Trade Tester: %s)", tostring(whereG), countG, tostring(whereT)))
		t.check(G:getMoney() == 0 and T:getMoney() == 10, string.format("T4: and the coins stay with Trade Tester (Gold Tester %d, Trade Tester %d)", G:getMoney(), T:getMoney()))
		t.check(EM.hasText(texts, NO_ROOM), "T4: Gold Tester reads \"" .. NO_ROOM .. "\" (" .. table.concat(texts, " | ") .. ")")
	end)

	add(tradeCase("T5", function(case)
		return packBoth(case, { { EM.GOLD, 50 }, { SWORD, 1 } }, 20, { { EM.GOLD, 10 } }, 1)
	end, fromBackpack(GOLD_NAME, GOLD_CID, SWORD), fromBackpack(TRADE_NAME, INBOX_CID, EM.GOLD)))
	check(function(G, T)
		local swordG, swordT = EM.count(G, SWORD), EM.count(T, SWORD)
		t.check(swordT == 1 and swordG == 0 and G:getMoney() == 60 and T:getMoney() == 0, string.format("T5: the sword's slot takes the coins, as in Canary: the sword with Trade Tester (%d), 60 coins with Gold Tester (%d), Trade Tester 0 (%d)", swordT, G:getMoney(), T:getMoney()))
	end)

	-- the end: nothing left on the testers or their squares, their capacity back
	steps[#steps + 1] = function()
		local G, T = Player(GOLD_NAME), Player(TRADE_NAME)
		if G then
			EM.clear(G, spot)
			G:setCapacity(baseG)
		end
		if T then
			EM.clear(T, beside)
			T:setCapacity(baseT)
		end
		t.check(G and T and G:getMoney() == 0 and T:getMoney() == 0 and ringOf(G) == nil and ringOf(T) == nil and EM.count(G, LAMP) + EM.count(T, LAMP) + EM.count(G, SWORD) + EM.count(T, SWORD) == 0 and select(2, starsOf(G)) == 0, "the testers are empty again")
		t.done()
	end
	EM.run(t, steps, 400)
end
