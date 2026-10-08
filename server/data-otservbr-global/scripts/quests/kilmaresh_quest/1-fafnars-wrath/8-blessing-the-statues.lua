-- LunarisOT (P0-F, 2026-10-08): Fafnar's Wrath, the Sceptre of Sun and Sea on the five statues of Fafnar in the
-- catacombs (lib/quests/kilmaresh_fafnar.lua). OTServBR's version stopped with a Lua error when the sceptre was used on
-- anything but a statue, and counted a statue only after all four masks were found.
local sceptre = Action()

function sceptre.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Kilmaresh.Fafnar.onSceptre(player, item, target)
end

sceptre:id(Kilmaresh.Fafnar.ITEM.SCEPTRE)
sceptre:register()
