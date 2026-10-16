-- TibiaOT: plain replies, and any other word says how to use it (before, only an empty word was answered).
local flask = TalkAction("!flask")

function flask.onSay(player, words, param)
	param = param:trim():lower()
	-- (LunarisOT, the Lua fixes chat, 2026-10-16: the potions' copy of the setting, actions/items/potions.lua, follows)
	PotionFlasks = PotionFlasks or {}
	if param == "on" then
		player:kv():set("talkaction.potions.flask", true)
		PotionFlasks[player:getId()] = true
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Empty flasks now vanish when you drink a potion.")
		player:getPosition():sendMagicEffect(CONST_ME_REDSMOKE)
	elseif param == "off" then
		player:kv():remove("talkaction.potions.flask")
		PotionFlasks[player:getId()] = false
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You keep the empty flasks again.")
		player:getPosition():sendMagicEffect(CONST_ME_REDSMOKE)
	else
		player:sendCancelMessage("Say !flask on (empty flasks vanish) or !flask off (you keep them).")
	end
	return true
end

flask:separator(" ")
flask:groupType("normal")
flask:register()
