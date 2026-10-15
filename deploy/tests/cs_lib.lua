-- The Curse Spreads tests (cs1-cs7, deploy/quests/the-curse-spreads.md): shared helpers, loaded with
--   local CST = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/cs_lib.lua")
-- Bot Tester 1 (a level 48 knight) never stays among monsters: Daniel, Milos and Yoem are talked to in place (n3_lib);
-- quest objects (bookcases, veins, the plant, the device, the riddle, the totems) are used through the captured
-- handlers with the real map items while the bot stays home; the flame, the basin and the portals are one-tick visits
-- (a step with bot:move onto a step-in square). Everything the tests change is put back (record / restore).
local CS = CurseSpreads
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local CST = setmetatable({}, { __index = AFT })

CST.ITEMS_SCRIPT = "data-otservbr-global/scripts/quests/grimvale/curse_spreads_items.lua"
CST.PLACES_SCRIPT = "data-otservbr-global/scripts/quests/grimvale/curse_spreads_places.lua"
CST.KEYS = { CS.STARTED, CS.STORAGE.Questline, CS.STORAGE.Distillate, CS.STORAGE.Ritual, CS.STORAGE.Totems, CS.STORAGE.Alphas }

-- every item a test may give or take
CST.ITEMS = {}
for _, key in ipairs({ "NOTE_GOLD", "NOTE_SILVER", "NOTE_SHADOW", "NOTE_HASTY", "CRIMSON", "TABLET", "GOLD_NUGGETS", "SILVER_NUGGETS", "GOLD_DUST", "SILVER_DUST", "BERRIES", "DISTILLATE", "SYMBOL", "AMULET" }) do
	CST.ITEMS[#CST.ITEMS + 1] = CS.ITEM[key]
end
CST.ACHIEVEMENT_ID = 437 -- Over the Moon

--- Quest storages back to "never started" (Started back to what it was).
function CST.reset(bot, started)
	for _, key in ipairs(CST.KEYS) do
		bot:setStorageValue(key, -1)
	end
	if started then
		bot:setStorageValue(CS.STARTED, started)
	end
end

--- Everything a test changes on the bot, to put back at the end.
function CST.record(bot)
	local r = { items = AFT.snapshot(bot, CST.ITEMS), exp = bot:getExperience(), storages = {}, home = bot:getPosition(), hadAchievement = bot:hasAchievement(CST.ACHIEVEMENT_ID) }
	for _, key in ipairs(CST.KEYS) do
		r.storages[key] = bot:getStorageValue(key)
	end
	return r
end

--- Puts the bot back as recorded; returns a short list of what it fixed.
function CST.restore(bot, r)
	local fixed = {}
	for key, value in pairs(r.storages) do
		if bot:getStorageValue(key) ~= value then
			bot:setStorageValue(key, value)
		end
	end
	local items = AFT.restoreItems(bot, r.items)
	if items ~= "" then
		fixed[#fixed + 1] = "items " .. items
	end
	local gained = bot:getExperience() - r.exp
	if gained > 0 then
		bot:removeExperience(gained, false)
		fixed[#fixed + 1] = "exp -" .. gained
	end
	if bot:hasAchievement(CST.ACHIEVEMENT_ID) and not r.hadAchievement then
		bot:removeAchievement(CST.ACHIEVEMENT_ID)
		fixed[#fixed + 1] = "Over the Moon"
	end
	if AFT.forgetTracker(bot, "Grimvale Quest") > 0 then
		fixed[#fixed + 1] = "tracker"
	end
	return table.concat(fixed, ", ")
end

--- Takes every quest item from the bot (restore gives them back): the handlers refuse while one is held.
function CST.clearItems(bot)
	for _, id in ipairs(CST.ITEMS) do
		local count = bot:getItemCount(id)
		if count > 0 then
			bot:removeItem(id, count)
		end
	end
end

function CST.statsKept(bot, r)
	return bot:getExperience() == r.exp
end

--- The first item on `pos` whose id is in `ids` (a table) or equals `ids` (a number).
function CST.itemAt(pos, ids)
	local tile = Tile(pos)
	if not tile then
		return nil
	end
	if type(ids) == "number" then
		return tile:getItemById(ids)
	end
	for _, id in ipairs(ids) do
		local item = tile:getItemById(id)
		if item then
			return item
		end
	end
	return nil
end

CST.BOOKCASES = { 2435, 2436, 2437, 2438, 2439, 2440 }

local function walkable(pos)
	local tile = Tile(pos)
	return tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:hasFlag(TILESTATE_TELEPORT) and not tile:getTopCreature()
end
CST.walkable = walkable

--- One step onto `target` (a step-in square: a teleport onto it would be refused as recursive) from a walkable
--- neighbour, in a one-tick visit from `home`: returns where the step left the bot and the neighbour it came from.
function CST.stepOnto(bot, target, home)
	for _, d in ipairs({ { DIRECTION_NORTH, 0, 1 }, { DIRECTION_SOUTH, 0, -1 }, { DIRECTION_EAST, -1, 0 }, { DIRECTION_WEST, 1, 0 } }) do
		local from = Position(target.x + d[2], target.y + d[3], target.z)
		if walkable(from) then
			local landed = AFT.visit(bot, from, home, function(b)
				b:move(d[1])
				return b:getPosition()
			end)
			return landed, from
		end
	end
	return nil, nil
end

--- A free walkable square exactly `distance` squares from `pos` on its floor (the larger of the x and y offsets, as
--- the symbol's and the tablet's ranges count), no house square (a teleport there is refused: L69), or nil.
function CST.squareAt(pos, distance)
	for dy = -distance, distance do
		for dx = -distance, distance do
			if math.max(math.abs(dx), math.abs(dy)) == distance then
				local square = Position(pos.x + dx, pos.y + dy, pos.z)
				if walkable(square) and not Tile(square):getHouse() then
					return square
				end
			end
		end
	end
	return nil
end

CST.QUESTLOG = "Your questlog has been updated."

--- The messages a capture holds since its last clear: whether they are exactly `lines` in this order (a list; the
--- questlog message is written CST.QUESTLOG), and all of them for the detail.
function CST.messagesAre(messages, lines)
	local got = messages.messages
	local ok = #got == #lines
	for i, line in ipairs(lines) do
		ok = ok and got[i] == line
	end
	return ok, "[" .. table.concat(got, " / ") .. "]"
end

--- A free walkable square inside the box from..to (same floor), nearest to its centre first.
function CST.squareIn(from, to)
	local best, bestDistance
	local cx, cy = (from.x + to.x) / 2, (from.y + to.y) / 2
	for x = from.x, to.x do
		for y = from.y, to.y do
			local pos = Position(x, y, from.z)
			if walkable(pos) then
				local distance = math.abs(x - cx) + math.abs(y - cy)
				if not best or distance < bestDistance then
					best, bestDistance = pos, distance
				end
			end
		end
	end
	return best
end

--- The ground ids of the riddle's five columns (row 1-5 of the white tile each), to put the grid back.
function CST.gridState()
	local rows = {}
	for i, lever in ipairs(CS.POS.levers) do
		rows[i] = CS.whiteRow(lever.x)
	end
	return rows
end

--- Puts the white tiles on the rows given (gridState's result) and the levers back to 9125.
function CST.setGrid(rows)
	for i, lever in ipairs(CS.POS.levers) do
		for row = 1, CS.POS.gridRows do
			local tile = Tile(Position(lever.x, CS.POS.gridTop + row - 1, 11))
			local ground = tile and tile:getGround()
			if ground then
				ground:transform(row == rows[i] and CS.ITEM.TILE_WHITE or CS.ITEM.TILE_STONE)
			end
		end
		local pulled = CST.itemAt(lever, CS.ITEM.LEVER_PULLED)
		if pulled then
			pulled:transform(CS.ITEM.LEVER)
		end
	end
end

return CST
