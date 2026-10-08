local lyre = Action()

-- LunarisOT (P0-F, 2026-10-08): the bag with Alyxo's ivory lyre behind the sealed door (lib/quests/kilmaresh_boards.lua;
-- the bag is startup/tables/item.lua's, the door's action id startup/tables/door_quest.lua's)
function lyre.onUse(player, item, frompos, item2, topos)
	return Kilmaresh.Boards.onLyreBag(player)
end

lyre:uid(57529)
lyre:register()
