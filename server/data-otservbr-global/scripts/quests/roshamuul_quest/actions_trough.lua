local lowerRoshamuulTrough = Action()

function lowerRoshamuulTrough.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not target or type(target) ~= "userdata" or not target:isItem() then
		return false
	end

	if target:getId() == 20216 then
		item:transform(2873, 0)
		toPosition:sendMagicEffect(10)
		-- LunarisOT (P0-G): the message (TibiaWiki BR's screenshot); the troughs are placed at startup (lib/quests/roshamuul.lua)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You fill the trough with the mortar from your bucket.")
		-- (P0-G2: counted through RS.addCount, which also starts the Quest Log's Lower Roshamuul entry)
		Roshamuul.addCount(player, "Roshamuul_Mortar_Thrown")
	end
	return true
end

lowerRoshamuulTrough:id(20170)
lowerRoshamuulTrough:register()
