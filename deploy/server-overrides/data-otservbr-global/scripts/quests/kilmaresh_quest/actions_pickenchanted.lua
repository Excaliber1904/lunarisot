-- LunarisOT (P0-F, 2026-10-08): Yonan's enchanted pick on a veined stone (Midnight Rituals; Kilmaresh.Rituals.onPick,
-- lib/quests/kilmaresh_rituals.lua): three tagralt nuggets, then five minutes' rest (TibiaWiki). OTServBR's worked on
-- one of the ten stone ids, without a rest.
local pick = Action()

function pick.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Kilmaresh.Rituals.onPick(player, item, target)
end

pick:id(31613)
pick:register()
