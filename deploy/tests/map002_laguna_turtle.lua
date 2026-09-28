-- MAP-002: Marina's sea turtle on Meriana (uid 3206) takes players with access to the Laguna Islands.
local ACCESS = Storage.Quest.U7_8.TheShatteredIsles.AccessToLagunaIsland
local TURTLE = Position(32340, 32537, 7)

return function(t)
	local turtle = Tile(TURTLE):getItemById(5756)
	if not t.check(turtle ~= nil and turtle:getUniqueId() == 3206, "sea turtle 5756 at 32340,32537,7 has uid 3206") then
		return t.done()
	end
	local saved = t.player:getStorageValue(ACCESS)
	local handler = t.capture("data-otservbr-global/scripts/movements/teleport/turtles.lua")[1]

	t.player:setStorageValue(ACCESS, -1)
	handler.onStepIn(t.player, turtle, TURTLE, TURTLE)
	t.check(t.player:getPosition() == Position(32340, 32540, 7), "without access: sent back next to the turtle")

	t.after(1500, function(t) -- the engine limits teleports in a row
		t.player:setStorageValue(ACCESS, 1)
		handler.onStepIn(t.player, turtle, TURTLE, TURTLE)
		t.check(t.player:getPosition() == Position(32359, 32901, 7), "with access: carried to the Laguna Islands")
		t.player:setStorageValue(ACCESS, saved)
		t.after(1500, function(t)
			t.player:teleportTo(Player(t.playerId):getTown():getTemplePosition())
			t.done()
		end)
	end)
end
