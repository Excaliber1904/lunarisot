-- TibiaOT: plain replies, and any other word says how to use it (before, only an empty word was answered). "on" hides
-- the items an NPC only buys while you carry none of them (protocolgame.cpp sendShop).
local talkaction = TalkAction("!hiddenshop")

function talkaction.onSay(player, words, param)
	param = param:trim():lower()
	if param == "on" then
		player:kv():set("npc-shop-hidden-sell-item", true)
		player:sendTextMessage(MESSAGE_LOOK, "NPC sell lists now show only the items you carry.")
	elseif param == "off" then
		player:kv():set("npc-shop-hidden-sell-item", false)
		player:sendTextMessage(MESSAGE_LOOK, "NPC sell lists show every item again.")
	else
		player:sendCancelMessage("Say !hiddenshop on (sell lists show only what you carry) or !hiddenshop off.")
	end
	return true
end

talkaction:separator(" ")
talkaction:groupType("normal")
talkaction:register()
