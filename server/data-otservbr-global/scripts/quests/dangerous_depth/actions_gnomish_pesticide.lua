-- LunarisOT (P0-H1, quest lane 1, 2026-10-14): "You have to use the pesticide on 20 dead Diremaws, but it will only work 10
-- seconds after the creature has been killed (as soon as it has become movable). When using the pesticides, an angry
-- Diremaw might appear to protect the eggs." (TibiaWiki's spoiler). OTServBR had it the wrong way round: it took the
-- fresh corpse (27494, its first 10 seconds) and refused the later stages (27495-27497) with the line meant for the
-- fresh one, and it turned the corpse into 30730, an id items.xml does not have. Now the later stages count, once each
-- (the corpse keeps its loot and decay, marked as neutralised); the fresh one is refused.
local FRESH = 27494
local LATER = { [27495] = true, [27496] = true, [27497] = true }
local NEUTRALISED = "diremaw-neutralised"

local dangerousDepthPesticide = Action()

function dangerousDepthPesticide.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not target or type(target) ~= "userdata" or not target:isItem() then
		return false
	end

	local id = target:getId()
	if id == FRESH then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Only half-decayed diremaw corpses can be neutralised with these pesticides.")
		return true
	end
	if not LATER[id] then
		return false
	end

	local K = Storage.Quest.U11_50.DangerousDepths.Scouts
	if player:getStorageValue(K.Diremaw) ~= 1 or player:getStorageValue(K.DiremawsCount) >= 20 then
		return false
	end
	if target:getCustomAttribute(NEUTRALISED) then
		-- (ours)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "This corpse has already been neutralised.")
		return true
	end

	local posTarget = target:getPosition()
	target:setCustomAttribute(NEUTRALISED, 1)
	player:setStorageValue(K.DiremawsCount, math.max(0, player:getStorageValue(K.DiremawsCount)) + 1)
	posTarget:sendMagicEffect(CONST_ME_POISONAREA)
	if math.random(1, 100) <= 50 then
		Game.createMonster("Diremaw", posTarget)
	end
	return true
end

dangerousDepthPesticide:id(27498)
dangerousDepthPesticide:register()
