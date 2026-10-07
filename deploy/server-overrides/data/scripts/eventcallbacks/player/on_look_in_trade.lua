local callback = EventCallback("PlayerOnLookInTradeBaseEvent")

function callback.playerOnLookInTrade(player, partner, item, distance)
	local text = "You see " .. item:getDescription(distance)
	-- LunarisOT: a Phase Regalia piece's finder (data/libs/systems/phase_regalia.lua)
	local found = PhaseRegalia and PhaseRegalia.lookText(item)
	if found then
		text = text .. "\n" .. found
	end
	player:sendTextMessage(MESSAGE_LOOK, text)
end

callback:register()
