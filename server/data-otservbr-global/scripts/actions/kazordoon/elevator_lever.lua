-- Each lever moves the player standing in its lift cabin to the other end. (The second lift, levers 50013/50014,
-- had no script; the cabin was looked up west of the lever, which is wrong for the floor-8 lever, and the lift only
-- moved on every second pull.)
local config = {
	[50011] = { cabin = Position(32636, 31881, 7), destination = Position(32636, 31881, 2) },
	[50012] = { cabin = Position(32636, 31881, 2), destination = Position(32636, 31881, 7) },
	[50013] = { cabin = Position(32633, 31939, 8), destination = Position(32633, 31939, 2) },
	[50014] = { cabin = Position(32633, 31939, 2), destination = Position(32633, 31939, 8) },
}

local elevatorLever = Action()

function elevatorLever.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local lift = config[item.actionid]
	if not lift then
		return true
	end

	item:transform(item.itemid == 2772 and 2773 or 2772)

	local tile = Tile(lift.cabin)
	local creature = tile and tile:getTopCreature()
	if not creature or not creature:isPlayer() then
		return true
	end

	creature:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	creature:teleportTo(lift.destination)
	lift.destination:sendMagicEffect(CONST_ME_TELEPORT)
	return true
end

elevatorLever:aid(50011, 50012, 50013, 50014)
elevatorLever:register()