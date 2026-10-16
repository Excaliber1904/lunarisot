-- run.ps1 -Server 2 -Bots 1 -Seconds 40 p0e2_depot_limits
-- P0-E2 (2026-10-05), owner decision (depot size: 15,000 for everyone, as real Tibia's premium) / `i05-depot-limits`:
-- the depot boxes hold 15,000 items together; the limit is counted live (before i05 every depot held 2,000, counted only
-- as it was when first opened, so a session could store past it); moving an item between the depot's own boxes adds
-- nothing; a depot over its limit keeps every item, refuses new ones and lets items be taken out. Bot Tester 1's
-- (empty) boxes 15-20 are filled server-side up to the limit with full backpacks of ropes (at most 3,000 a box:
-- Canary also caps each box at 5,000 items and 500 containers), the checks add the normal way (flags 0, the engine's
-- own add checks), and everything the test added is removed again. Every loop is bounded (an endless one hangs the
-- server: it happened once while writing this test).
local FILLER_BP, FILLER = 2854, 3003 -- backpack (holds 20), rope
local LIMIT = 15000

local function depotCount(bot)
	local n = 0
	for i = 1, 20 do
		local box = bot:getDepotChest(i, false)
		if box then
			n = n + box:getItemHoldingCount()
		end
	end
	return n
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	t.check(bot:getMaxDepotItems() == LIMIT, "the depot holds " .. tostring(bot:getMaxDepotItems()) .. " items (want 15000, real Tibia's premium)")

	bot:getDepotLocker(bot:getTown():getId()) -- joins the 20 boxes into one depot, as opening it does
	local boxes = {}
	for i = 20, 15, -1 do
		boxes[#boxes + 1] = bot:getDepotChest(i, true)
	end
	local startTotal = depotCount(bot)
	local empty = true
	for _, b in ipairs(boxes) do
		empty = empty and b:getItemHoldingCount() == 0
	end
	if not t.check(empty and startTotal < LIMIT - 10, string.format("boxes 15-20 are empty, the depot holds %d", startTotal)) then
		return t.done()
	end

	local added = {}
	-- (R1, the beta readiness chat, 2026-10-15: the depot and the boxes are counted once per fill and the count is kept
	-- as items go in; recounting every item of the 20 boxes at each of up to 3000 steps held the game thread for millions
	-- of item visits in one tick: RUNNER-GROUPING.md section 15)
	local function fill(target)
		local have = depotCount(bot)
		local inBox = {}
		for i, b in ipairs(boxes) do
			inBox[i] = b:getItemHoldingCount()
		end
		for _ = 1, 3000 do
			if have >= target then
				return depotCount(bot) >= target
			end
			local into
			for i, b in ipairs(boxes) do
				if inBox[i] < 3000 then
					into = i
					break
				end
			end
			if not into then
				t.log("filling stopped: boxes 15-20 hold 3000 items each")
				return false
			end
			local need = math.min(target - have, 3000 - inBox[into])
			local item, size
			if need >= 21 then
				item, size = Game.createItem(FILLER_BP, 1), 21
				for _ = 1, 20 do
					item:addItem(FILLER, 1)
				end
			else
				item, size = Game.createItem(FILLER, 1), 1
			end
			local ret = boxes[into]:addItemEx(item, INDEX_WHEREEVER, FLAG_NOLIMIT)
			if ret ~= RETURNVALUE_NOERROR then
				t.log(string.format("filling stopped: a box refused an item (return value %s) at %d of %d", tostring(ret), have, target))
				return false
			end
			table.insert(added, item)
			have, inBox[into] = have + size, inBox[into] + size
		end
		return depotCount(bot) >= target
	end
	local function tryAdd(box)
		local rope = Game.createItem(FILLER, 1)
		local ret = (box or boxes[1]):addItemEx(rope, INDEX_WHEREEVER, 0)
		if ret == RETURNVALUE_NOERROR then
			table.insert(added, rope)
		end
		return ret
	end

	local ok, err = pcall(function()
		if not t.check(fill(LIMIT) and depotCount(bot) == LIMIT, "the depot holds 15000 items (the boxes themselves not counted): " .. depotCount(bot)) then
			return
		end
		local r = tryAdd()
		t.check(r == RETURNVALUE_DEPOTISFULL and depotCount(bot) == LIMIT, "at 15000 one more rope is refused: \"You cannot put more items in this depot.\" (return value " .. tostring(r) .. ")")
		-- a single rope in box 20 moves to box 19 the normal way (flags 0): it is in the depot already
		local single
		for _, it in ipairs(boxes[1]:getItems(false)) do
			if it:getId() == FILLER then
				single = it
				break
			end
		end
		if not single then
			single = Game.createItem(FILLER, 1)
			boxes[1]:addItemEx(single, INDEX_WHEREEVER, FLAG_NOLIMIT)
			table.insert(added, single)
			local bp = boxes[1]:getItems(false)[2]
			if bp and bp:isContainer() then
				bp:getItem(0):remove() -- keep the total at 15000
			end
		end
		local moved = single:moveTo(boxes[2], 0)
		t.check(moved == true and depotCount(bot) == LIMIT and boxes[2]:getItemCountById(FILLER) > 0, "at 15000 a rope still moves from box 20 to box 19 (" .. tostring(moved) .. ", the depot " .. depotCount(bot) .. ")")
		-- taking out is always allowed
		local rope = added[1]:getItem(0)
		local before = bot:getItemCount(FILLER)
		local out = rope and rope:moveTo(bot, 0)
		t.check(out == true and bot:getItemCount(FILLER) == before + 1 and depotCount(bot) == LIMIT - 1, "at 15000 a rope can be taken out (" .. tostring(out) .. ", the depot " .. depotCount(bot) .. ")")
		if out then
			bot:removeItem(FILLER, 1)
		end
		r = tryAdd()
		t.check(r == RETURNVALUE_NOERROR and depotCount(bot) == LIMIT, "below the limit again, the 15000th item goes in (return value " .. tostring(r) .. ")")
		-- over the limit (as after a server-side delivery): every item stays, nothing new goes in, taking out works
		if not t.check(fill(LIMIT + 5), "filled server-side to 15005") then
			return
		end
		r = tryAdd()
		t.check(r == RETURNVALUE_DEPOTISFULL and depotCount(bot) == LIMIT + 5, "at 15005 every item is kept and a new one is refused (return value " .. tostring(r) .. ")")
		rope = added[2]:getItem(0)
		before = bot:getItemCount(FILLER)
		out = rope and rope:moveTo(bot, 0)
		t.check(out == true and depotCount(bot) == LIMIT + 4, "over the limit a rope can still be taken out (" .. tostring(out) .. ", the depot " .. depotCount(bot) .. ")")
		if out then
			bot:removeItem(FILLER, 1)
		end
	end)
	if not ok then
		t.check(false, "no Lua error: " .. tostring(err))
	end
	for i = #added, 1, -1 do
		pcall(function()
			added[i]:remove()
		end)
	end
	-- anything still in boxes 15-20 was added by this test (they were empty)
	for _, b in ipairs(boxes) do
		for _, it in ipairs(b:getItems(false)) do
			pcall(function()
				it:remove()
			end)
		end
	end
	local back = true
	for _, b in ipairs(boxes) do
		back = back and b:getItemHoldingCount() == 0
	end
	t.check(back and depotCount(bot) == startTotal, string.format("everything the test added is gone: boxes 15-20 empty, the depot holds %d again", depotCount(bot)))
	t.done()
end
