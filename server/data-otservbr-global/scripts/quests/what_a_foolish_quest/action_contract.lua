local whatFoolishContract = Action()
function whatFoolishContract.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if target.itemid ~= 129 then
		return false
	end

	-- 0: Sam has handed out the contract (1 = the signed contract was returned to him)
	if player:getStorageValue(Storage.Quest.U8_1.WhatAFoolishQuest.Contract) ~= 0 then
		return false
	end

	player:say("You sign the contract", TALKTYPE_MONSTER_SAY)
	player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
	item:remove()
	target:transform(128)
	return true
end

whatFoolishContract:id(127)
whatFoolishContract:register()
