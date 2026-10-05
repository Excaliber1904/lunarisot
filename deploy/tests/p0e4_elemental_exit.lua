-- P0-E, 2026-10-05: the way out of the Elemental Spheres. Action id 9029's script (a dead hook: no map item carries
-- 9029) is an empty stub now; the exits are the map's own magic forcefields (1949) at the four hallway ends and the
-- middle room's corners, each a teleport to 33265,31838,10 below the Edron academy (TibiaWiki "Elemental Spheres
-- Quest/Spoiler": "Exit through the teleport"). No bot needed.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Seconds 20 p0e4_elemental_exit
local EXIT = Position(33265, 31838, 10)
local FORCEFIELDS = {
	Position(33267, 31806, 12), Position(33297, 31835, 12), Position(33267, 31865, 12), Position(33238, 31835, 12), -- the hallway ends
	Position(33261, 31829, 12), Position(33274, 31829, 12), Position(33261, 31842, 12), Position(33274, 31842, 12), -- the middle room
}

return function(t)
	for _, pos in ipairs(FORCEFIELDS) do
		local tile = Tile(pos)
		local field = tile and tile:getItemById(1949)
		local teleport = field and Teleport(field.uid)
		local dest = teleport and teleport:getDestination()
		t.check(dest ~= nil and dest == EXIT, string.format("the forcefield at %d,%d,%d leads out%s", pos.x, pos.y, pos.z, dest and string.format(" (to %d,%d,%d)", dest.x, dest.y, dest.z) or ": no teleport"))
	end
	local exit = Tile(EXIT)
	t.check(exit ~= nil and exit:getGround() ~= nil and not exit:hasFlag(TILESTATE_BLOCKSOLID), "the exit square below the academy is walkable")
	t.done()
end
