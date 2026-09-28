local function revertItem(position, itemId, transformId)
	local item = Tile(position):getItemById(itemId)
	if item then
		item:transform(transformId)
	end
end

local ferumbrasAscendantGraveFlower = Action()

function ferumbrasAscendantGraveFlower.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	item:transform(22874)
	player:addItem(3661, 1)
	addEvent(revertItem, 2 * 60 * 1000, toPosition, 22874, 22873) -- the picked patch grows back (it looked for 25530, a reserved sprite)
	return true
end

ferumbrasAscendantGraveFlower:id(22873)
ferumbrasAscendantGraveFlower:register()
