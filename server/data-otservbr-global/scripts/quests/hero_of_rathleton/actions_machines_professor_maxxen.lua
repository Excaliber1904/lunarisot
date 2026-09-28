-- The strange machine is a teleport-type item, so every change between 21743 and 21744 (also 21744's own decay
-- back after 5 minutes) makes a new item without the action id: give it back, or the machine is dead until restart.
local function revertMachine(position, itemId, transformId, actionId)
	local tile = Tile(position)
	local item = tile and (tile:getItemById(itemId) or tile:getItemById(transformId))
	if item then
		item:transform(transformId)
		item:setActionId(actionId)
	end
	Game.setStorageValue(GlobalStorage.HeroRathleton.ThirdMachines, Game.getStorageValue(GlobalStorage.HeroRathleton.ThirdMachines) - 1)
end

local heroRathletonProfessor = Action()
function heroRathletonProfessor.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if item.itemid ~= 21743 then
		return false
	end

	if Game.getStorageValue(GlobalStorage.HeroRathleton.MaxxenRunning) >= 1 then
		player:say("Impossible to turn on this machine for now!", TALKTYPE_MONSTER_SAY, false, nil, toPosition)
		return true
	end

	if Game.getStorageValue(GlobalStorage.HeroRathleton.ThirdMachines) == 7 then
		player:say("All machines are working, now is possible to use the teleport at east.", TALKTYPE_MONSTER_SAY)
	end

	local actionId = item:getActionId()
	item:transform(21744)
	addEvent(revertMachine, 10 * 60 * 1000, toPosition, 21744, 21743, actionId)
	Game.setStorageValue(GlobalStorage.HeroRathleton.ThirdMachines, Game.getStorageValue(GlobalStorage.HeroRathleton.ThirdMachines) + 1)
	player:say("~Zzzz~\n The machine is working!", TALKTYPE_MONSTER_SAY, false, nil, toPosition)
	return true
end

heroRathletonProfessor:aid(24867)
heroRathletonProfessor:register()
