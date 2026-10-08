-- LunarisOT (P0-F, 2026-10-08): the Hand Auger on a flowering cactus (Midnight Rituals; Kilmaresh.Rituals.onAuger,
-- lib/quests/kilmaresh_rituals.lua). OTServBR's took only one of the cacti's ids.
local auger = Action()

function auger.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Kilmaresh.Rituals.onAuger(player, item, target)
end

auger:id(31334)
auger:register()
