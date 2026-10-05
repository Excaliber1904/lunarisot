-- The Ancient Tombs' lever rooms: Thalas (aid 12121), Dipthrah (12122) and Ashmunrah (12123). TibiaOT (P0-E,
-- 2026-10-05): the rules live in lib/quests/the_ancient_tombs.lua (TheAncientTombs.useLever), as TibiaWiki describes
-- each room; the Quest Log steps are set where the teleports let the player through.
local theAncientActiveTeleport = Action()

function theAncientActiveTeleport.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return TheAncientTombs.useLever(player, item, toPosition)
end

for _, room in ipairs({ TheAncientTombs.THALAS, TheAncientTombs.DIPTHRAH, TheAncientTombs.ASHMUNRAH }) do
	theAncientActiveTeleport:aid(room.aid)
end
theAncientActiveTeleport:register()
