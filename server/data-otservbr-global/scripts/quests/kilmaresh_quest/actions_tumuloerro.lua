-- LunarisOT (P0-F, 2026-10-08): The Revenge of the Ogres, the Scorpion Grave's right side, the trap Saideh warns of
-- ("The handle in the front of the sarcophagus is just for distraction and could wound somebody who touches it"):
-- half the user's health as fire damage (TibiaWiki "Kilmaresh Quest/Spoiler"). OTServBR's version only printed a text
-- and its unique id was on no map item.
local O = Kilmaresh.Ogres
local graveRight = Action()

function graveRight.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if item:getId() ~= O.GRAVE_RIGHT.id then
		return false
	end
	local damage = math.floor(player:getMaxHealth() / 2)
	doTargetCombatHealth(0, player, COMBAT_FIREDAMAGE, -damage, -damage, CONST_ME_HITBYFIRE)
	return true
end

graveRight:position(O.GRAVE_RIGHT.pos)
graveRight:register()
