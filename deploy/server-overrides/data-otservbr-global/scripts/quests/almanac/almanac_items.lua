-- LunarisOT (2026-10-05): The Almanac of the Dark Orders, the objects players use (data-otservbr-global/lib/quests/
-- almanac.lua; the design deploy/quests/almanac-of-the-dark-orders.md 7.4). Actions only (tests load this file with
-- t.capture). A handler whose conditions do not hold returns false: the object then does what it always did (a
-- scroll shows its text, a bookcase opens).

-- the quest items: their text (the scorched page, the star key, the slip, Antaly's chart, the two almanacs)
local items = Action()

function items.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Almanac.readItem(player, item)
end

for aid = Almanac.AID.ITEMS_FIRST, Almanac.AID.ITEMS_LAST do
	items:aid(aid)
end
items:register()

-- Suhayla's telescope on the palace gallery
local telescope = Action()

function telescope.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Almanac.onTelescope(player)
end

telescope:aid(Almanac.AID.TELESCOPE)
telescope:register()
