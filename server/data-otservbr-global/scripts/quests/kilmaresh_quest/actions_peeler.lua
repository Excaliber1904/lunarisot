-- LunarisOT (P0-F, 2026-10-08): the Bark Peeler in the crates of the small house by the harbour (Midnight Rituals;
-- Kilmaresh.Rituals.onToolPlace, lib/quests/kilmaresh_rituals.lua): for whoever carries none while the mission runs.
-- OTServBR gave it once, only after the scissors, with its own words.
local peeler = Action()

function peeler.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Kilmaresh.Rituals.onToolPlace(player, Kilmaresh.Rituals.ITEM.PEELER)
end

-- the crates in the small house near the harbour (TibiaWiki: 33898,31477,7), by the unique ids startup/tables/item.lua
-- gives the top crate of each of their three squares (57518 was OTServBR's, on no map item), never by the squares:
-- players can stand on them, and Canary finds no Action for the items a player carries on a square that has one (their
-- potions, runes and food would do nothing there)
peeler:uid(57518, 57519, 57520)
peeler:register()
