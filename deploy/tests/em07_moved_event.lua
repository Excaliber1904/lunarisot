-- run.ps1 -Server 2 -Seconds 40 em07_moved_event (only through deploy\tests\em_gold.ps1, which logs "Gold Tester" in as a real client)
-- Engine chat M, m07 (playtest chat C's finding (146), 2026-10-14; deploy/ENGINE-NEXT-CHAT-PROMPT.md part A5): the
-- onItemMoved event and callback ran after a move the engine had refused. Game::playerMoveItem ran them whatever
-- Game::internalMoveItem answered, so the datapack's handlers acted on a move that never took place: the Secret
-- Library's turtle fed and its passage opened, the Cults of Tibia boss turned, Rashid's fine vase broken where it lay
-- (The Travelling Trader, quest lane 2's moved_items.lua: the vase breaks when it is moved). With m07 they run only
-- after a move that happened.
-- V1: Rashid's vase (its mark, as Briasol sells it) on the tester's square and a full backpack worn; the client drags
-- the vase onto the backpack's slot: refused ("You cannot put more objects in this container."), and the vase stays
-- whole on the square. V2, the control: the same with room in the backpack: the vase goes in and breaks, as before.
-- V3 (m07's review): the vase dragged from the square's browse field onto the square itself, where the engine answers
-- "no error" and moves nothing (Game::internalMoveItem: the destination is the item itself): it stays whole too. (The
-- client drops a drag that ends where it began, protocolgame.cpp parseThrow; from the browse field window it starts
-- elsewhere.)
-- On the engine before m07 (exe 79C7FE86) V1's and V3's vases break on the square (V3's on m07's first version too,
-- exe FCFD17AC); V2 passes on both (what must not change).
local EM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/em_lib.lua")
local VASE, BROKEN, MARK = 227, 3113, "lunaris-rashid-vase" -- data-otservbr-global/lib/quests/the_travelling_trader.lua
local FULL = "You cannot put more objects in this container."

return function(t)
	local p = EM.tester()
	if not t.check(p ~= nil, "Gold Tester is online (the runner's client)") then
		return t.done()
	end
	if not t.check(TravellingTrader ~= nil and TravellingTrader.VASE == VASE and TravellingTrader.VASE_MARK == MARK, "The Travelling Trader's vase is item 227 with its mark") then
		return t.done()
	end
	local spot = EM.quietSpot(EM.CENTER)
	if not t.check(spot ~= nil, "a quiet square near the temple") then
		return t.done()
	end
	-- the number the square's browse field opens as (Game::playerBrowseField)
	local BROWSE_CID = 15 - ((spot.x % 3) * 3 + (spot.y % 3))
	local base = EM.baseCapacity(p)
	p:teleportTo(spot)
	if not t.check(p:getPosition() == spot, "the tester stands on the quiet square " .. spot:toString()) then
		return t.done()
	end

	local function onSquare(id)
		local tile = Tile(spot)
		return tile and tile:getItemCountById(id) or 0
	end
	local function inBackpack(tester, id)
		local bp = tester:getSlotItem(CONST_SLOT_BACKPACK)
		local n = 0
		for _, item in ipairs(bp and bp:isContainer() and bp:getItems() or {}) do
			if item:getId() == id then
				n = n + 1
			end
		end
		return n
	end
	-- the vases and their pottery on the square (EM.clear takes the backpack and marked items only)
	local function clearSquare()
		local tile = Tile(spot)
		local gone = {}
		for _, item in ipairs(tile and tile:getItems() or {}) do
			if item:getId() == VASE or item:getId() == BROKEN then
				gone[#gone + 1] = item
			end
		end
		for _, item in ipairs(gone) do
			item:remove()
		end
	end
	local function setup(case, fill)
		local tester = EM.tester()
		EM.clear(tester, spot)
		clearSquare()
		EM.setFree(tester, 100000)
		if not t.check(EM.pack(tester, {}, fill) ~= nil, string.format("%s: a backpack of %d labels worn", case, fill)) then
			return nil
		end
		local vase = Game.createItem(VASE, 1, spot)
		if not t.check(vase ~= nil, case .. ": a vase on the tester's square") then
			return nil
		end
		vase:setCustomAttribute(MARK, tester:getGuid())
		t.check(TravellingTrader.isRashidVase(vase), case .. ": it is Rashid's vase (its mark)")
		return tester
	end
	local function drag()
		return EM.send("move", { fromx = spot.x, fromy = spot.y, fromz = spot.z, id = VASE, stack = 1, tox = 65535, toy = CONST_SLOT_BACKPACK, toz = 0, count = 1 })
	end

	local n
	local steps = {
		-- V1: onto a full backpack: refused, the vase whole
		function()
			if not setup("V1", 20) then
				return
			end
			n = drag()
			return 1500
		end,
		function()
			local tester = EM.tester()
			local texts = EM.textsOf(n) or {}
			t.check(onSquare(VASE) == 1 and onSquare(BROKEN) == 0, string.format("V1: the refused move breaks nothing: the vase lies whole on the square (vase %d, pottery %d)", onSquare(VASE), onSquare(BROKEN)))
			t.check(EM.hasText(texts, FULL), "V1: the player reads \"" .. FULL .. "\" (" .. table.concat(texts, " | ") .. ")")
		end,
		-- V2, the control: room in the backpack: the vase goes in and breaks there, as before
		function()
			if not setup("V2", 19) then
				return
			end
			n = drag()
			return 1500
		end,
		function()
			local tester = EM.tester()
			t.check(onSquare(VASE) == 0 and inBackpack(tester, VASE) == 0 and inBackpack(tester, BROKEN) == 1, string.format("V2: moved into the backpack, the vase breaks, as before (square %d, backpack: vase %d, pottery %d)", onSquare(VASE), inBackpack(tester, VASE), inBackpack(tester, BROKEN)))
		end,
		-- V3: dragged from the square's browse field onto the square itself (the client drops a drag that ends where it
		-- began; this one starts in the browse field window): nothing moves, the vase stays whole
		function()
			if not setup("V3", 19) then
				return
			end
			EM.send("browse", { x = spot.x, y = spot.y, z = spot.z })
			return 1500
		end,
		function()
			local tile = Tile(spot)
			local vase = tile and tile:getItemById(VASE)
			local field = vase and vase:getParent()
			local index
			if field and field.isContainer and field:isContainer() then
				for i = 0, field:getSize() - 1 do
					local inner = field:getItem(i)
					if inner and inner:getId() == VASE then
						index = i
					end
				end
			end
			if not t.check(index ~= nil, "V3: the vase lies in the square's open browse field (container " .. BROWSE_CID .. ")") then
				return
			end
			n = EM.send("move", { fromx = 65535, fromy = 64 + BROWSE_CID, fromz = index, id = VASE, stack = index, tox = spot.x, toy = spot.y, toz = spot.z, count = 1 })
			return 1500
		end,
		function()
			t.check(onSquare(VASE) == 1 and onSquare(BROKEN) == 0, string.format("V3: dropped on its own square, nothing moved: the vase lies whole (vase %d, pottery %d)", onSquare(VASE), onSquare(BROKEN)))
			EM.send("close", { cid = BROWSE_CID })
			return 1000
		end,
		-- the end: nothing left on the tester or its square, its capacity back
		function()
			local tester = EM.tester()
			EM.clear(tester, spot)
			clearSquare()
			tester:setCapacity(base)
			t.check(onSquare(VASE) == 0 and onSquare(BROKEN) == 0 and tester:getSlotItem(CONST_SLOT_BACKPACK) == nil, "the tester and its square are empty again")
			t.done()
		end,
	}
	EM.run(t, steps, 400)
end
