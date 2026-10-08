-- LunarisOT (P0-F, 2026-10-08): the Ritual Scissors in the sarcophagus of the catacombs below the library (Midnight
-- Rituals; Kilmaresh.Rituals.onToolPlace, lib/quests/kilmaresh_rituals.lua): for whoever carries none while the mission
-- runs. OTServBR gave them once, only before the bark peeler, with its own words. A Shark in Need's greasy wool needs
-- them too: also while that mission runs (Kilmaresh.Shark.onSarcophagus, lib/quests/kilmaresh_shark.lua). The sarcophagus
-- cannot be walked on, so a position Action is safe here.
local scissors = Action()

function scissors.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Kilmaresh.Rituals.onToolPlace(player, Kilmaresh.Rituals.ITEM.SCISSORS) or Kilmaresh.Shark.onSarcophagus(player)
end

-- the sarcophagus (two tiles) in the catacombs below the library (TibiaWiki: 33873,31446,8)
scissors:position(Position(33872, 31446, 8))
scissors:position(Position(33873, 31446, 8))
scissors:register()
