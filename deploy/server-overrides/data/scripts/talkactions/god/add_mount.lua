local addmount = TalkAction("/addmount")

function addmount.onSay(player, words, param)
	-- Create log
	logCommand(player, words, param)

	if param == "" then
		player:sendCancelMessage("Command param required.")
		return true
	end

	local split = param:split(",")
	if #split < 2 then
		player:sendCancelMessage("Usage: /addmount <playername>, <mount id or 'all'>")
		return true
	end

	local playerName = split[1]
	local target = Player(playerName)

	if not target then
		player:sendCancelMessage("Player not found.")
		return true
	end

	local mountParam = string.trim(split[2])
	if mountParam == "all" then
		-- TibiaOT (A5): was ids 1-231, so the newer mounts 232-236 were missing; now every id in mounts.xml
		local file = io.open(CORE_DIRECTORY .. "/XML/mounts.xml", "r")
		local xml = file and file:read("*a") or ""
		if file then
			file:close()
		end
		local count = 0
		for mountId in xml:gmatch('<mount[^>]-%sid="(%d+)"') do
			target:addMount(tonumber(mountId))
			count = count + 1
		end
		if count == 0 then
			player:sendCancelMessage("Could not read " .. CORE_DIRECTORY .. "/XML/mounts.xml.")
			return true
		end

		target:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("%s has added all mounts to you.", player:getName()))
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("You have successfully added all mounts to player %s.", target:getName()))
	else
		local mountId = tonumber(mountParam)
		if not mountId then
			player:sendCancelMessage("Invalid mount ID.")
			return true
		end

		target:addMount(mountId)
		target:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("%s has added a new mount for you.", player:getName()))
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("You have successfully added mount %d to player %s.", mountId, target:getName()))
	end
	return true
end

addmount:separator(" ")
addmount:groupType("god")
addmount:register()
