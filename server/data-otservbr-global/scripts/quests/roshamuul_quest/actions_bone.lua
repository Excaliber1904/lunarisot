local function revertBone(position, itemId, transformId)
	local item = Tile(position):getItemById(itemId)
	if item then
		item:transform(transformId)
	end
end

local lowerRoshamuulBone = Action()
function lowerRoshamuulBone.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local rand = math.random(1, 100)
	if item.itemid == 20179 then
		-- LunarisOT (P0-G): TibiaWiki's message ("you find a large"); the chance (20%) is OTServBR's, no source gives one
		if rand <= 20 then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Amidst the pile of various bones you find a large, hollow part, similar to a pipe.")
			local horn = player:addItem(20055, 1)
			if horn then
				horn:decay() -- LunarisOT (P0-G): its 24 hours start now (player:addItem starts no decay)
			end
			item:transform(10336, 20179)
			addEvent(revertBone, 120000, toPosition, 10336, 20179)
			toPosition:sendMagicEffect(3)
		else
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You ransack the pile but fail to find any useful parts.")
			item:transform(10336, 20179)
			addEvent(revertBone, 120000, toPosition, 10336, 20179)
			toPosition:sendMagicEffect(3)
			doSummonCreature("Guzzlemaw", toPosition)
		end
	end
	return true -- LunarisOT (P0-G): nothing returned made the engine add "You cannot use this object."
end

lowerRoshamuulBone:id(20179)
lowerRoshamuulBone:register()
