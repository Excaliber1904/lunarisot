-- run.ps1 -Server 2 -Bots 1 -Seconds 30 p0e2_depot_save_b   (right after p0e2_depot_save_a, no restart in between)
-- P0-E2 (2026-10-05), `i05-depot-limits`: after the logout and a new login, Bot Tester 1's 15,000 depot items are all
-- back exactly as part a recorded them (count per item id and stack, descriptions and custom attributes); then the
-- test removes them, saves (timed) and checks that the depot table is back to its rows from before part a.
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

return function(t)
	local bot = Player("Bot Tester 1")
	local before = P0E2DepotSave
	if not t.check(bot ~= nil and before ~= nil and P0E2DepotFingerprint ~= nil, "Bot Tester 1 logged in again and part a ran in this server run") then
		return t.done()
	end
	local fp = P0E2DepotFingerprint(bot)
	local same = fp.items == before.fp.items and fp.described == before.fp.described and fp.custom == before.fp.custom
	local diffs = {}
	for id, n in pairs(before.fp.perId) do
		if fp.perId[id] ~= n or fp.countPerId[id] ~= before.fp.countPerId[id] then
			same = false
			diffs[#diffs + 1] = string.format("%d: %s/%s items, %s/%s count", id, tostring(fp.perId[id]), n, tostring(fp.countPerId[id]), before.fp.countPerId[id])
		end
	end
	for id in pairs(fp.perId) do
		if not before.fp.perId[id] then
			same = false
			diffs[#diffs + 1] = "new id " .. id
		end
	end
	t.check(same and fp.items == LIMIT, string.format("after the logout and login all %d items are back exactly (ids, stack counts, %d descriptions, %d custom attributes)%s", fp.items, fp.described, fp.custom, #diffs > 0 and (": " .. table.concat(diffs, "; ")) or ""))
	t.check(bot:getMaxDepotItems() == LIMIT, "the limit after the login is still " .. tostring(bot:getMaxDepotItems()))

	-- clean up: everything in boxes 15-20 was added by part a
	for i = 20, 15, -1 do
		local box = bot:getDepotChest(i, false)
		if box then
			for _, it in ipairs(box:getItems(false)) do
				pcall(function()
					it:remove()
				end)
			end
		end
	end
	local after = P0E2DepotFingerprint(bot)
	local t0 = nowMs()
	bot:save()
	local dt = nowMs() - t0
	local rows = depotRows(bot:getGuid())
	t.check(after.items == 0 and rows == before.rows0, string.format("boxes 15-20 empty again; saved in %d ms (the full depot saved in %d ms); the depot table holds %d rows for the bot again (%d before)", dt, before.saveMs, rows, before.rows0))
	P0E2DepotSave = nil
	t.done()
end
