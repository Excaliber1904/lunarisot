-- LunarisOT (P0-F, 2026-10-08): the Bark Peeler in the crates of the small house by the harbour (Midnight Rituals;
-- Kilmaresh.Rituals.onToolPlace, lib/quests/kilmaresh_rituals.lua): for whoever carries none while the mission runs.
-- OTServBR gave it once, only after the scissors, with its own words.
local peeler = Action()

function peeler.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Kilmaresh.Rituals.onToolPlace(player, Kilmaresh.Rituals.ITEM.PEELER)
end

-- the crates in the small house near the harbour (TibiaWiki: 33898,31477,7); uid 57518 is on no map item
peeler:position(Position(33895, 31477, 7))
peeler:position(Position(33896, 31477, 7))
peeler:position(Position(33897, 31477, 7))
peeler:register()
