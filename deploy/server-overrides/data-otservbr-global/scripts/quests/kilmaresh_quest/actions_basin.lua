-- LunarisOT (P0-F, 2026-10-08): the basin filled with blood in the Kilmaresh Catacombs, an omen of the Midnight
-- Pilgrimage: the Symbol of Sun and Sea into an empty ring slot, once, while the pilgrimage runs (TibiaWiki; a keepsake
-- the report does not need; Kilmaresh.Rituals.onBasin, lib/quests/kilmaresh_rituals.lua). OTServBR gave it only after
-- the bleeding tree, into the bags.
local basin = Action()

function basin.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Kilmaresh.Rituals.onBasin(player)
end

basin:position(Kilmaresh.Rituals.BASIN)
basin:register()
