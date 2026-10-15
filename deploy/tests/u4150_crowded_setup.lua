-- run.ps1 -Server 2 -Seconds 20 u4150_crowded_setup (only through deploy\tests\upstream_ports.ps1, with "Gold Tester" offline)
-- Engine chat M, 00-upstream-4150 (part G; opentibiabr/canary#4150, open upstream on 2026-10-15): a player logging in on
-- a square where 10 or more things stand before it got a tile update in place of its own appear
-- (Player::sendCreatureAppear: stack position 10 or more), and the client stayed "connecting". Players stack where the
-- login puts them by force: when no square at or beside their position takes them, the temple's square
-- (ProtocolGame::login: placeCreature at the position, else at the temple with force). This part sets the tester's
-- saved position to an empty part of the map (100, 100, 7: no square there or beside it) and crowds its temple's square
-- with 9 rats placed by force; the runner then logs the tester in, and u4150_crowded_check takes the rats away.
local EM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/em_lib.lua")
local RATS = 9
local VOID = Position(100, 100, 7)

return function(t)
	if not t.check(EM.tester() == nil, "Gold Tester is offline") then
		return t.done()
	end
	local result = db.storeQuery("SELECT `id`, `town_id` FROM `players` WHERE `name` = " .. db.escapeString(EM.NAME))
	if not t.check(result ~= nil, "the tester's players row") then
		return t.done()
	end
	local guid, townId = Result.getNumber(result, "id"), Result.getNumber(result, "town_id")
	Result.free(result)
	local town = Town(townId)
	if not t.check(town ~= nil, "the tester's town (" .. townId .. ")") then
		return t.done()
	end
	local temple = town:getTemplePosition()
	t.check(Tile(VOID) == nil or Tile(VOID):getGround() == nil, "no square to stand on at " .. VOID:toString())
	t.check(db.query(string.format("UPDATE `players` SET `posx` = %d, `posy` = %d, `posz` = %d WHERE `id` = %d", VOID.x, VOID.y, VOID.z, guid)), "the tester's saved position set to " .. VOID:toString())
	local made = 0
	for _ = 1, RATS do
		if Game.createMonster("Rat", temple, false, true) then
			made = made + 1
		end
	end
	local tile = Tile(temple)
	t.check(made == RATS and tile and tile:getCreatureCount() >= RATS, string.format("%d rats on the temple's square %s (%d creatures there)", made, temple:toString(), tile and tile:getCreatureCount() or 0))
	t.done()
end
