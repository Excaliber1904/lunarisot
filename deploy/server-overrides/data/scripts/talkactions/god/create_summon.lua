-- TibiaOT override of Canary's /s: says when the monster name doesn't exist (with suggestions) or the
-- spot is a protection zone, instead of "There is not enough room." for every failure.
-- Helpers are in tibiaot_monster_lookup.lua.
local createSummon = TalkAction("/s")

function createSummon.onSay(player, words, param)
	-- create log
	logCommand(player, words, param)

	if param == "" then
		player:sendCancelMessage("Command param required.")
		return true
	end

	local monsterType = TibiaOTCheckMonsterName(player, param)
	if not monsterType then
		player:getPosition():sendMagicEffect(CONST_ME_POFF)
		return true
	end

	local position = player:getPosition()
	local summon = Game.createMonster(monsterType:name(), position, true, false, player)
	if not summon then
		TibiaOTPlacementFailed(player, position)
		return true
	end

	if summon:getOutfit().lookType == 0 then
		summon:setOutfit({ lookType = player:getFamiliarLooktype() })
	end
	position:sendMagicEffect(CONST_ME_MAGIC_BLUE)
	summon:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	return true
end

createSummon:separator(" ")
createSummon:groupType("god")
createSummon:register()
