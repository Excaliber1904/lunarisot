-- LunarisOT (P0-F, 2026-10-08): the Ritual Scissors on veldt flowers, snake maws, wild desert roses and large spider webs
-- (Midnight Rituals; Kilmaresh.Rituals.onScissors, lib/quests/kilmaresh_rituals.lua). OTServBR cut unlimited shreds
-- from every web and only on the member's step, with its own words.
local scissors = Action()

function scissors.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Kilmaresh.Rituals.onScissors(player, item, target, toPosition)
end

scissors:id(31327)
scissors:register()
