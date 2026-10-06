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

-- mission 1: the ashes of the bone shrine (its five items; An Ancient Feud's torch is used *with* the shrine, so the
-- torch's own action runs and this one never interferes)
local ashes = Action()

function ashes.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Almanac.onAshes(player, item)
end

ashes:aid(Almanac.AID.SHRINE)
ashes:register()

-- mission 3: Antaly's scroll and Antirra's bookcase, used while the star key is carried
local scroll = Action()

function scroll.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Almanac.onScroll(player, item)
end

scroll:aid(Almanac.AID.SCROLL)
scroll:register()

local bookcase = Action()

function bookcase.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Almanac.onBookcase(player, item)
end

bookcase:aid(Almanac.AID.BOOKCASE)
bookcase:register()

-- Suhayla's telescope on the palace gallery
local telescope = Action()

function telescope.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Almanac.onTelescope(player)
end

telescope:aid(Almanac.AID.TELESCOPE)
telescope:register()
