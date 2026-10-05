-- run.ps1 -Server 2 -Bots 1 -Seconds 30 p0e2_depot_save_a, then (no restart) run.ps1 -Server 2 -Bots 1 -Seconds 30 p0e2_depot_save_b
-- P0-E2 (2026-10-05), `i05-depot-limits` (owner: "make sure you do the proper checks for stability within the depot"):
-- a full depot of 15,000 items survives a save, the logout and the next login exactly. Part a fills Bot Tester 1's
-- (empty) boxes 15-20 with 15,000 items: full backpacks of ropes, full gold and platinum stacks (full, so they never merge), ropes carrying a custom
-- description and a custom attribute (so attributes must survive too); records a fingerprint (count per item id and
-- stack, the attributes found) in a Lua global; saves the bot and times the save; checks that the depot table got
-- exactly 15,000 more rows. The bot then logs out (a second save). Part b checks everything after the new login and
-- removes it again. Bounded loops only.
local FILLER_BP, FILLER, GOLD, PLATINUM = 2854, 3003, 3031, 3035
local LIMIT = 15000

local function nowMs()
	return os.mtime and os.mtime() or math.floor(os.clock() * 1000)
end

local function depotRows(guid)
	local resultId = db.storeQuery("SELECT COUNT(*) AS `n` FROM `player_depotitems` WHERE `player_id` = " .. guid)
	local n = resultId and Result.getNumber(resultId, "n") or -1
	if resultId then
		Result.free(resultId)
	end
	return n
end

-- the fingerprint of boxes 15-20: items per id, total stack counts per id, ropes with the test's description/attribute
function P0E2DepotFingerprint(bot)
	local fp = { items = 0, perId = {}, countPerId = {}, described = 0, custom = 0 }
	local function walk(container, depth)
		if depth > 8 then
			return
		end
		for _, it in ipairs(container:getItems(false)) do
			fp.items = fp.items + 1
			local id = it:getId()
			fp.perId[id] = (fp.perId[id] or 0) + 1
			fp.countPerId[id] = (fp.countPerId[id] or 0) + it:getCount()
			if it:getAttribute(ITEM_ATTRIBUTE_DESCRIPTION) == "P0-E2 depot test" then
				fp.described = fp.described + 1
			end
			if it:getCustomAttribute("p0e2") == 15000 then
				fp.custom = fp.custom + 1
			end
			if it:isContainer() then
				walk(it, depth + 1)
			end
		end
	end
	for i = 20, 15, -1 do
		local box = bot:getDepotChest(i, false)
		if box then
			walk(box, 0)
		end
	end
	return fp
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	bot:getDepotLocker(bot:getTown():getId())
	local boxes = {}
	for i = 20, 15, -1 do
		boxes[#boxes + 1] = bot:getDepotChest(i, true)
	end
	local empty = true
	for _, b in ipairs(boxes) do
		empty = empty and b:getItemHoldingCount() == 0
	end
	local rows0 = depotRows(bot:getGuid())
	if not t.check(empty, "boxes 15-20 are empty; the depot table holds " .. rows0 .. " rows for the bot") then
		return t.done()
	end

	-- 15,000 items: box 20 gets 10 gold and 5 platinum stacks of 100; 50 ropes with the test's description
	-- and attribute; the rest full backpacks of ropes (each box at most 3,000: Canary caps a box at 5,000)
	local made, failed = 0, nil
	local function put(box, item)
		local ret = box:addItemEx(item, INDEX_WHEREEVER, FLAG_NOLIMIT)
		if ret ~= RETURNVALUE_NOERROR then
			failed = failed or ("return value " .. tostring(ret))
			return false
		end
		return true
	end
	for _ = 1, 10 do
		if put(boxes[1], Game.createItem(GOLD, 100)) then
			made = made + 1
		end
	end
	for _ = 1, 5 do
		if put(boxes[1], Game.createItem(PLATINUM, 100)) then
			made = made + 1
		end
	end
	for _ = 1, 50 do
		local rope = Game.createItem(FILLER, 1)
		rope:setAttribute(ITEM_ATTRIBUTE_DESCRIPTION, "P0-E2 depot test")
		rope:setCustomAttribute("p0e2", 15000)
		if put(boxes[2], rope) then
			made = made + 1
		end
	end
	for _ = 1, 1000 do
		if made >= LIMIT or failed then
			break
		end
		local into
		for _, b in ipairs(boxes) do
			if b:getItemHoldingCount() < 3000 then
				into = b
				break
			end
		end
		if not into then
			failed = "boxes 15-20 hold 3000 each"
			break
		end
		local need = math.min(LIMIT - made, 3000 - into:getItemHoldingCount())
		local item
		if need >= 21 then
			item = Game.createItem(FILLER_BP, 1)
			for _ = 1, 20 do
				item:addItem(FILLER, 1)
			end
		else
			item = Game.createItem(FILLER, 1)
		end
		if put(into, item) then
			made = made + (need >= 21 and 21 or 1)
		end
	end
	local fp = P0E2DepotFingerprint(bot)
	if not t.check(not failed and fp.items == LIMIT, "15000 items in boxes 15-20 (" .. fp.items .. (failed and (", stopped: " .. failed) or "") .. ")") then
		return t.done()
	end
	local t0 = nowMs()
	local saved = bot:save()
	local dt = nowMs() - t0
	local rows = depotRows(bot:getGuid())
	t.check(saved ~= false and rows == rows0 + LIMIT, string.format("saved in %d ms; the depot table holds %d rows for the bot (%d before + 15000)", dt, rows, rows0))
	P0E2DepotSave = { fp = fp, rows0 = rows0, guid = bot:getGuid(), saveMs = dt }
	t.log(string.format("fingerprint: %d items, ropes %d, backpacks %d, gold %d coins in %d stacks, platinum %d in %d stacks, %d described, %d with the custom attribute", fp.items, fp.perId[FILLER] or 0, fp.perId[FILLER_BP] or 0, fp.countPerId[GOLD] or 0, fp.perId[GOLD] or 0, fp.countPerId[PLATINUM] or 0, fp.perId[PLATINUM] or 0, fp.described, fp.custom))
	t.done()
end
