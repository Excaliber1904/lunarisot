-- Dipthrah's door riddle (TibiaOT P0-E2, 2026-10-05): eight walls of three doors on floor 15; walking through the door
-- of the poem's next word counts, any other door starts over, and his room's teleport (uid 40083,
-- movements_enter_diprath_room.lua) takes only a player who walked all eight (TheAncientTombs.walkDoor, the rules and
-- the sources in lib/quests/the_ancient_tombs.lua). OTServBR had the player use the eight signs instead
-- (actions_dipthrah_signs_doors.lua, now empty). Registered on the 24 door squares: `item` is nil for position events.
local riddleDoors = MoveEvent()

function riddleDoors.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if player then
		TheAncientTombs.walkDoor(player, position)
	end
	return true
end

riddleDoors:type("stepin")
for _, wall in ipairs(TheAncientTombs.DOORS.walls) do
	for _, x in ipairs(TheAncientTombs.DOORS.xs) do
		riddleDoors:position(Position(x, wall.y, TheAncientTombs.DOORS.z))
	end
end
riddleDoors:register()
