-- run.ps1 -Server 2 -Seconds 15 em21_spectators_range (engine-suite.ps1)
-- Engine chat M, m21 (part D3: C3's finding (5); deploy/ENGINE-NEXT-CHAT-PROMPT.md): Game.getSpectators and the engine's
-- own creature searches take a search's creatures from the spectators' cache when one covers it (Spectators::find, then
-- Spectators::checkCache). There a search for every kind of creature took every cached creature, in range or not, and
-- the range was read mirrored (as from the creature to the centre), so a search reaching further east than west missed
-- what lay east. A rat is made 3 squares east of a quiet square (forced: the square is in a protection zone) and removed
-- again in the same moment; a search with the default range first fills the cache, the others read it:
--   R1: the default range finds the rat (and fills the cache);
--   R2: a range of 1 does not find it (3 squares away);
--   R3: west 1, east 5 finds it;
--   R4: west 5, east 1 does not;
--   R5: the three searches of R2-R4 each without a cache (placing the rat again clears it): the same answers, from
--       Spectators::getSpectators, the engine's own reading.
--   R6, R7 and R8 (its reviews): a cache widened for a wider search answers only the asked range; a list made while a
--       cache exists is made for the cache's whole range; a widening drops the lists made for the old range.
-- On the engine before m21 (exe 1B9230E9) R2, R4, R6, R7 and R8 fail (R3 passed only because every cached creature
-- came back); R1 and R5 pass on both. No [error] line.
local EM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/em_lib.lua")

local function has(list, creature)
	for _, c in ipairs(list) do
		if c:getId() == creature:getId() then
			return true
		end
	end
	return false
end

-- a quiet square near the temple (EM.quietSpot's rules: no NPC within 8 squares) whose squares 3 east (R1-R5, R7, R8)
-- and 3 south (R6) are free for the rat: EM.quietSpot's first square depends on where the temple's NPCs walk, and once
-- it had a wall 3 east
local function freeFor(pos)
	local tile = Tile(pos)
	return tile ~= nil and tile:getGround() ~= nil and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:hasFlag(TILESTATE_TELEPORT) and not tile:getTopCreature()
end
local function quiet(pos)
	local tile = Tile(pos)
	if not (tile and tile:getGround() and tile:hasFlag(TILESTATE_PROTECTIONZONE) and not tile:getHouse() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:hasFlag(TILESTATE_TELEPORT) and not tile:getTopCreature() and #(tile:getItems() or {}) == 0) then
		return false
	end
	for _, c in ipairs(Game.getSpectators(pos, false, false, 9, 9, 9, 9)) do
		if c:isNpc() and c:getPosition():getDistance(pos) <= 8 then
			return false
		end
	end
	return true
end
local function findCenter()
	for radius = 0, 12 do
		for dx = -radius, radius do
			for dy = -radius, radius do
				if math.max(math.abs(dx), math.abs(dy)) == radius then
					local pos = Position(EM.CENTER.x + dx, EM.CENTER.y + dy, EM.CENTER.z)
					if freeFor(Position(pos.x + 3, pos.y, pos.z)) and freeFor(Position(pos.x, pos.y + 3, pos.z)) and quiet(pos) then
						return pos
					end
				end
			end
		end
	end
	return nil
end

return function(t)
	local center = findCenter()
	if not t.check(center ~= nil, "a quiet square near the temple with free squares 3 east and 3 south of it") then
		return t.done()
	end
	local ratPos = Position(center.x + 3, center.y, center.z)

	local function searches(label)
		local rat = Game.createMonster("Rat", ratPos, false, true)
		if not t.check(rat ~= nil and rat:getPosition() == ratPos, label .. ": a rat 3 squares east, at " .. ratPos:toString()) then
			return
		end
		local results = {
			wide = has(Game.getSpectators(center, false, false), rat),
			one = has(Game.getSpectators(center, false, false, 1, 1, 1, 1), rat),
			east = has(Game.getSpectators(center, false, false, 1, 5, 1, 1), rat),
			west = has(Game.getSpectators(center, false, false, 5, 1, 1, 1), rat),
		}
		rat:remove()
		return results
	end

	-- R1-R4: the first search fills the cache, the next three read it (nothing moves between them)
	local cached = searches("R1-R4")
	if cached then
		t.check(cached.wide, "R1: the default range finds the rat")
		t.check(not cached.one, "R2: a range of 1 does not find it (read from the cache)")
		t.check(cached.east, "R3: west 1, east 5 finds it (read from the cache)")
		t.check(not cached.west, "R4: west 5, east 1 does not find it (read from the cache)")
	end
	-- R5: each search on its own, without a cache (a creature added to a square clears it)
	local fresh = {}
	for _, key in ipairs({ "one", "east", "west" }) do
		local rat = Game.createMonster("Rat", ratPos, false, true)
		if rat then
			local ranges = ({ one = { 1, 1 }, east = { 1, 5 }, west = { 5, 1 } })[key]
			fresh[key] = has(Game.getSpectators(center, false, false, ranges[1], ranges[2], 1, 1), rat)
			rat:remove()
		end
	end
	t.check(fresh.one == false and fresh.east == true and fresh.west == false, string.format("R5: without a cache the engine reads the same: range 1 %s, east 5 %s, west 5 %s", tostring(fresh.one), tostring(fresh.east), tostring(fresh.west)))

	-- R6 (m21's review): a cache made wider answers only the range asked. A rat 3 squares south; a search of 5 every way
	-- makes the cache, then one of 8 east and west but 1 north and south widens it to 8 by 5: that search must not find
	-- the rat (it answered with all of the wider cache)
	local southPos = Position(center.x, center.y + 3, center.z)
	local southTile = Tile(southPos)
	if t.check(southTile ~= nil and southTile:getGround() ~= nil and not southTile:hasFlag(TILESTATE_BLOCKSOLID) and not southTile:getTopCreature(), "R6: a free square 3 south of " .. center:toString()) then
		local rat = Game.createMonster("Rat", southPos, false, true)
		if t.check(rat ~= nil and rat:getPosition() == southPos, "R6: a rat 3 squares south") then
			local first = has(Game.getSpectators(center, false, false, 5, 5, 5, 5), rat)
			local widened = has(Game.getSpectators(center, false, false, 8, 8, 1, 1), rat)
			rat:remove()
			t.check(first and not widened, string.format("R6: the search of 5 finds it (%s), the wider one of 8 by 1 does not (%s)", tostring(first), tostring(widened)))
		end
	end

	-- R7 (m21's review): a list made for a cache is made for the cache's whole range. A players-only search of 8 makes the
	-- cache; an every-kind search of 1 then made the every-kind list for 1 square only, and an every-kind search of 5 read
	-- that list and missed the rat 3 squares east
	local rat = Game.createMonster("Rat", ratPos, false, true)
	if t.check(rat ~= nil and rat:getPosition() == ratPos, "R7: a rat 3 squares east again") then
		Game.getSpectators(center, false, true, 8, 8, 8, 8)
		local near = has(Game.getSpectators(center, false, false, 1, 1, 1, 1), rat)
		local five = has(Game.getSpectators(center, false, false, 5, 5, 5, 5), rat)
		rat:remove()
		t.check(not near and five, string.format("R7: after a players-only search, the every-kind search of 1 does not find it (%s), the one of 5 does (%s)", tostring(near), tostring(five)))
	end
	-- R8 (the second review): a widening drops the lists made for the old range. A every-floor search of 1 makes the
	-- cache and its every-floor list; a one-floor search of 5 widens the cache; an every-floor search of 5 then read the
	-- old every-floor list, made for 1 square, as if it were made for 5, and missed the rat 3 squares east
	rat = Game.createMonster("Rat", ratPos, false, true)
	if t.check(rat ~= nil and rat:getPosition() == ratPos, "R8: a rat 3 squares east again") then
		Game.getSpectators(center, true, false, 1, 1, 1, 1)
		Game.getSpectators(center, false, false, 5, 5, 5, 5)
		local found = has(Game.getSpectators(center, true, false, 5, 5, 5, 5), rat)
		rat:remove()
		t.check(found, string.format("R8: after a widening, an every-floor search of 5 finds it (%s)", tostring(found)))
	end
	t.check(not Tile(ratPos):getTopCreature() and (southTile == nil or not southTile:getTopCreature()), "no rat is left")
	t.done()
end
