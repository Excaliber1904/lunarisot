-- LunarisOT (P0-F, 2026-10-08): an empty honey glass on a honey palm (Midnight Rituals; Kilmaresh.Rituals.onHoneyGlass,
-- lib/quests/kilmaresh_rituals.lua): the glass used becomes a jar of honey, only when the jar can be carried.
local glass = Action()

function glass.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Kilmaresh.Rituals.onHoneyGlass(player, item, target)
end

glass:id(31331)
glass:register()
