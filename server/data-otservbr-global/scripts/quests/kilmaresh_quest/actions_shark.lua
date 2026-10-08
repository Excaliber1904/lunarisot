-- LunarisOT (P0-F, 2026-10-08): A Shark in Need (lib/quests/kilmaresh_shark.lua): the book with the recipe in the tomb
-- (by its unique id: players can stand on its square), the ashes with the box with balm, the greasy wool worked into the
-- balm. (The Ritual Scissors on a sheep are in actions_scissorsfun.lua, their sarcophagus in actions_scissors.lua: an
-- item has one Action.)
local book = Action()

function book.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Kilmaresh.Shark.onBook(player)
end

book:uid(Kilmaresh.Shark.BOOK_UID)
book:register()

local ashes = Action()

function ashes.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Kilmaresh.Shark.onAshes(player)
end

ashes:position(Kilmaresh.Shark.ASHES)
ashes:register()

local wool = Action()

function wool.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Kilmaresh.Shark.onWool(player, item, target)
end

wool:id(Kilmaresh.Shark.ITEM.WOOL)
wool:register()
