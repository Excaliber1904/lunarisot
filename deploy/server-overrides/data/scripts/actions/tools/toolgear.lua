local toolGear = Action()

function toolGear.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if math.random(100) > 5 then
		-- LunarisOT (P0-F): the Kilmaresh Quest's Wanted (data-otservbr-global/lib/quests/kilmaresh_wanted.lua) - a secret
		-- agent tool scratches the soot off the blackened hand mirror, carried or on the floor: before the chain, whose
		-- machete part (onDestroyItem) refuses any item in a bag
		if target and target.itemid == 36876 and Kilmaresh and Kilmaresh.Wanted then
			return Kilmaresh.Wanted.onScratch(player, item, target)
		end
		return onUseRope(player, item, fromPosition, target, toPosition, isHotkey)
			or onUseShovel(player, item, fromPosition, target, toPosition, isHotkey)
			or onUsePick(player, item, fromPosition, target, toPosition, isHotkey)
			or onUseMachete(player, item, fromPosition, target, toPosition, isHotkey)
			or onUseCrowbar(player, item, fromPosition, target, toPosition, isHotkey)
			or onUseSpoon(player, item, fromPosition, target, toPosition, isHotkey)
			or onUseScythe(player, item, fromPosition, target, toPosition, isHotkey)
			or onUseKitchenKnife(player, item, fromPosition, target, toPosition, isHotkey)
	else
		player:say("Oh no! Your tool is jammed and can't be used for a minute.", TALKTYPE_MONSTER_SAY)
		player:addAchievementProgress("Bad Timing", 10)
		item:transform(item.itemid + 1)
		item:decay()
	end
	return true
end

toolGear:id(9594, 9596, 9598)
toolGear:register()
