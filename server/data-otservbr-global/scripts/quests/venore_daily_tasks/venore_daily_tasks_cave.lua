-- LunarisOT (2026-10-04): the Venore Daily Tasks' hidden mud hole south of the rope spot below the southern production
-- site: it takes a player on the sabotage job into the little corym charlatans' cave (VenoreDailyTasks.onMudHole,
-- deploy/quests/norman-the-foreman.md). Nobody could enter the cave before.
local mudHole = MoveEvent()

function mudHole.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if player then
		VenoreDailyTasks.onMudHole(player)
	end
	return true
end

mudHole:type("stepin")
mudHole:position(VenoreDailyTasks.POS.mudHole)
mudHole:register()
