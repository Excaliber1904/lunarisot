-- Q1-029: Chayenne's lever flips itself (it transformed the removed wall) and the wall is removed.
return function(t)
	local action = t.capture("data-otservbr-global/scripts/quests/chayenne_realm/actions_lever.lua")[1]
	local savedTime = Game.getStorageValue(Storage.ChayenneKeyTime)
	Game.setStorageValue(Storage.ChayenneKeyTime, 0)
	t.player:addItem(14682, 1)
	local wallPos = Position(33075, 32591, 3)
	if not Tile(wallPos):getItemById(2129) then
		Game.createItem(2129, 1, wallPos)
	end
	local flipped
	local lever = { itemid = 2772, transform = function(_, id) flipped = id end }
	local result = action.onUse(t.player, lever, t.player:getPosition(), nil, t.player:getPosition())
	t.check(flipped == 2773, "the lever flipped to 2773")
	t.check(not Tile(wallPos):getItemById(2129), "the wall is gone")
	t.check(result == true, "onUse returns true")
	t.player:removeItem(14682, 1)
	Game.setStorageValue(Storage.ChayenneKeyTime, savedTime)
	t.done()
end
