local sellHouse = TalkAction("/gotohouse")

-- TibiaOT (A5): "/gotohouse <player>" teleported that player to their own house instead of taking the god there, and when
-- the player had no house it told the player "The player <god's name> not have house.". Now the god goes to the house
-- door of the named player (or of their own house without a name), and every answer goes to the god.
function sellHouse.onSay(player, words, param)
	-- create log
	logCommand(player, words, param)

	local name = param:trim()
	local house
	if name ~= "" then
		local targetPlayer = Player(name)
		if not targetPlayer then
			player:sendCancelMessage("Player " .. name .. " is not online.")
			return true
		end
		house = targetPlayer:getHouse()
		if not house then
			player:sendCancelMessage(targetPlayer:getName() .. " has no house.")
			return true
		end
	else
		house = player:getHouse()
		if not house then
			player:sendCancelMessage("You have no house. To go to a player's house: /gotohouse <player name>")
			return true
		end
	end

	player:teleportTo(house:getExitPosition())
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You are at the door of " .. house:getName() .. ".")
	return true
end

sellHouse:separator(" ")
sellHouse:groupType("god")
sellHouse:register()
