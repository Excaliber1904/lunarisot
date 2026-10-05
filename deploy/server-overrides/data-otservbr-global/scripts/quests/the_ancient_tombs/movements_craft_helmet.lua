-- TibiaOT (P0-E, 2026-10-05): the seven helmet pieces from the pharaohs' sarcophagi (TibiaWiki: "Put all 7 pieces of
-- the Helmet of the Ancients on the small stone table"); it asked for the seven pass items the pharaohs drop instead
-- (blue note, ornamented ankh, ancient rune, crystal arrow, burning heart, cobrafang dagger, sword hilt), so a player
-- with the pieces could not make the helmet and one with seven farmed pass items could.
local helmetIds = {
	3228, -- helmet adornment (Omruc)
	3223, -- gem holder (Thalas)
	3226, -- damaged helmet (Dipthrah)
	3222, -- helmet ornament (Mahrdis)
	3225, -- left horn (Vashresamun)
	3224, -- right horn (Morguthis)
	3227, -- helmet piece (Rahemos)
}

local craftHelmet = MoveEvent()

function craftHelmet.onAddItem(moveitem, tileitem, position)
	if moveitem.itemid == 3030 then
		local tile = Tile(position):getItemById(3229)
		if not tile then
			return true
		end

		tile:transform(3230)
		tile:decay()
		position:sendMagicEffect(CONST_ME_FIREAREA)
		Item(moveitem.uid):remove(1)
		return true
	end

	if not table.contains(helmetIds, moveitem.itemid) then
		return true
	end

	local tile, helmetItems = Tile(position), {}
	local helmetItem
	for i = 1, #helmetIds do
		helmetItem = tile:getItemById(helmetIds[i])
		if not helmetItem then
			return true
		end

		helmetItems[#helmetItems + 1] = helmetItem
	end

	for i = 1, #helmetItems do
		helmetItems[i]:remove()
	end

	Game.createItem(3229, 1, position)
	position:sendMagicEffect(CONST_ME_FIREAREA)
	return true
end

craftHelmet:type("additem")
craftHelmet:aid(40040)
craftHelmet:register()
