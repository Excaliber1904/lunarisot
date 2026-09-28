local cobraBastion = Action()

function cobraBastion.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not player then
		return false
	end
	player:teleportTo(Position(33394, 32650, 2))
	return true
end

cobraBastion:position(Position(33395, 32651, 1))
cobraBastion:register()

-- The underground area below this crack is not on the map (33014,32983,8 does not exist), so the teleport failed
-- and the player got "You cannot use this object.". Only go down once the area exists; the other Oskayaat
-- entrances (movements/teleport/oskayaat.lua) work.
local oskayaatDestination = Position(33014, 32983, 8)

local oskayaat = Action()
function oskayaat.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not player then
		return false
	end
	if not Tile(oskayaatDestination) then
		player:sendCancelMessage("The crack is too narrow to climb down.")
		return true
	end
	player:teleportTo(oskayaatDestination)
	oskayaatDestination:sendMagicEffect(CONST_ME_TELEPORT)
	return true
end

oskayaat:position(Position(33014, 32983, 7))
oskayaat:register()