-- LunarisOT (the Lua fixes chat, 2026-10-16; the quality gate chat's (4)): the sub-ids by the engine's names (AttrSubId_*,
-- lua_enums.cpp). The bare names (JeanPierreMelee, ...) are nil in Lua, so every one of these buffs had sub-id 0 and
-- replaced the others: a carrot cake ended a berserk potion. One per skill, as TibiaWiki says (a bullseye potion and a
-- carrot cake do not stack).
local magicLevelCondition = Condition(CONDITION_ATTRIBUTES)
magicLevelCondition:setParameter(CONDITION_PARAM_SUBID, AttrSubId_JeanPierreMagic)
magicLevelCondition:setParameter(CONDITION_PARAM_BUFF_SPELL, 1)
magicLevelCondition:setParameter(CONDITION_PARAM_TICKS, 60 * 60 * 1000)
magicLevelCondition:setParameter(CONDITION_PARAM_STAT_MAGICPOINTS, 5)
magicLevelCondition:setParameter(CONDITION_PARAM_FORCEUPDATE, true)

local tropicalFriedTerrorbird = Action()

function tropicalFriedTerrorbird.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if player:hasExhaustion("special-foods-cooldown") then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You need to wait before using it again.")
		return true
	end

	player:updateFood(item:getId(), 3600)
	player:addCondition(magicLevelCondition)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You feel smarter.")
	player:say("Chomp.", TALKTYPE_MONSTER_SAY)
	player:getPosition():sendMagicEffect(CONST_ME_MAGIC_RED)
	player:setExhaustion("special-foods-cooldown", 10 * 60)
	item:remove(1)
	return true
end

tropicalFriedTerrorbird:id(9082)
tropicalFriedTerrorbird:register()
