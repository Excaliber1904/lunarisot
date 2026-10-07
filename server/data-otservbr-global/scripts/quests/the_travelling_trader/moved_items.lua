-- LunarisOT (P0-C2, quest lane 2, 2026-10-07): The Travelling Trader Quest's fragile and smelly wares, when the player
-- moves them (lib/quests/the_travelling_trader.lua):
-- * Briasol's fine vase breaks, in the backpack or from the floor (TibiaWiki "Fine Vase"; Briasol: "If it falls to the
--   floor, it will most likely shatter or break if you try to pick it up again");
-- * Miraia's scarab cheese put into a parcel loses its mark: Rashid does not take a cheese sent by parcel (TibiaWiki).
local movedItems = EventCallback("TravellingTraderMovedItems")

function movedItems.playerOnItemMoved(player, item, count, fromPosition, toPosition, fromCylinder, toCylinder)
	if TravellingTrader.isRashidVase(item) then
		TravellingTrader.breakVase(player, item)
	elseif item:getId() == TravellingTrader.CHEESE then
		TravellingTrader.onCheeseMoved(item)
	elseif item:isContainer() then
		TravellingTrader.onContainerMoved(item) -- a bag with the cheese in it, put into a parcel
	end
end

movedItems:register()
