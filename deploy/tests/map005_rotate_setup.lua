-- MAP-005 (setup): puts the furniture whose rotation was wrong on the squares around the god, at 33380,31537,11.
-- run.ps1 then rotates each with a client packet ("@rotate x,y,z,id,1") and map005_rotate_check checks the result:
--   $r = "33379,31536,11,26096","33380,31536,11,26097","33381,31536,11,26098","33379,31537,11,26099","33381,31537,11,35181",
--        "33379,31538,11,33039","33380,31538,11,33033","33381,31538,11,34276" | % { "@rotate $_,1" }
--   $r2 = "33379,31540,11,37782","33381,31540,11,17358" | % { "@rotate $_,1" }
--   powershell -File deploy\tests\run.ps1 -Seconds 22 map005_rotate_setup @r map005_rotate_move @r2 map005_rotate_check
local CENTER = Position(33380, 31537, 11)
MAP005_ITEMS = {
	{ id = 26096, rotated = 26098, dx = -1, dy = -1 }, { id = 26097, rotated = 26099, dx = 0, dy = -1 },
	{ id = 26098, rotated = 26096, dx = 1, dy = -1 }, { id = 26099, rotated = 26097, dx = -1, dy = 0 },
	{ id = 35181, rotated = 35182, dx = 1, dy = 0 }, { id = 33039, rotated = 33036, dx = -1, dy = 1 },
	{ id = 33033, rotated = 33032, dx = 0, dy = 1 }, { id = 34276, rotated = 34278, dx = 1, dy = 1 },
	-- these two go around a second centre, 33380,31540,11 (map005_rotate_move takes the god there)
	{ id = 37782, rotated = 37783, dx = -1, dy = 3 }, { id = 17358, rotated = 17357, dx = 1, dy = 3 },
}

return function(t)
	t.player:teleportTo(CENTER)
	for _, e in ipairs(MAP005_ITEMS) do
		local pos = Position(CENTER.x + e.dx, CENTER.y + e.dy, CENTER.z)
		for _, item in ipairs(Tile(pos):getItems() or {}) do
			item:remove()
		end
		Game.createItem(e.id, 1, pos)
		e.pos = pos
	end
	t.done()
end
