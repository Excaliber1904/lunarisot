-- LunarisOT (P0-F, 2026-10-08): the Bark Peeler on a honey palm (Midnight Rituals; Kilmaresh.Rituals.onPeeler,
-- lib/quests/kilmaresh_rituals.lua). OTServBR's took only one of the two palm ids.
local peeler = Action()

function peeler.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Kilmaresh.Rituals.onPeeler(player, item, target)
end

peeler:id(31328)
peeler:register()
