local moonlightCrystals = Action()

-- LunarisOT (the second quality backlog chat, 2026-10-15; finding (108), lesson L60): the crystals make the helmet's
-- resting form, as CipSoft's (the client's appearances: 22088 and 22113-22116 "expirestop", their worn forms 22127-22132
-- "expire"; TibiaWiki "Enchanted Werewolf Helmet (...)": 60 minutes), so its hour starts when it is put on: wearing it
-- turns it into the timed form (items.xml transformequipto), and the transform starts its decay. The script gave the
-- worn forms, whose time never started, and for the wrong choices: a sorcerer or druid got 24783 (an old item with no
-- use), a paladin the sword helmet, an axe knight the magic one, a sword knight the paladin's.
-- Maeryn's choice (WereHelmetEnchant, maeryn.lua) -> the helmet
local ENCHANTED_HELMETS = {
	[0] = 22088, -- sorcerer: magic level
	[1] = 22088, -- druid: magic level
	[2] = 22116, -- paladin: distance fighting
	[3] = 22114, -- knight, club fighting
	[4] = 22115, -- knight, axe fighting
	[5] = 22113, -- knight, sword fighting
}

function moonlightCrystals.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if target.itemid == 22060 then
		target:remove()
		player:addItem(22061, 1)
		item:remove(1)
		return true
	elseif target.itemid == 22062 then
		local helmet = ENCHANTED_HELMETS[player:getStorageValue(Storage.Quest.U10_80.GrimvaleQuest.WereHelmetEnchant)]
		if not helmet then
			return false
		end
		-- (the new helmet first: the werewolf helmet and the crystal go only when it was given; a worn werewolf helmet's
		-- enchanted one goes to the backpack, and its hour starts when it is put on)
		if not player:addItem(helmet, 1) then
			return false
		end
		target:remove()
		item:remove(1)
		return true
	end
	return false
end

moonlightCrystals:id(22083)
moonlightCrystals:register()
