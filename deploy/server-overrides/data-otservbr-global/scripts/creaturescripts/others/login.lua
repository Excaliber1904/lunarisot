local playerLogin = CreatureEvent("PlayerLogin")

-- LunarisOT (the second quality backlog chat, 2026-10-15; finding (7), lesson L70): a Lua error in any login event
-- refuses the login (CreatureEvents::playerLogin), so each part below runs under pcall, with TOWNS_LIST looked up when
-- it runs (the channels open without it); each distinct failure is logged once a start or reload (at most 20), with
-- what was left undone
local loggedErrors, loggedCount = {}, 0

local function guardedCall(player, undone, fn, ...)
	local ok, result = false, "its library is not loaded"
	if type(fn) == "function" then
		ok, result = pcall(fn, ...)
	end
	local text = undone .. ": " .. tostring(result)
	if not ok and not loggedErrors[text] and loggedCount <= 20 then
		loggedErrors[text] = true
		loggedCount = loggedCount + 1
		if loggedCount > 20 then
			logger.error("[PlayerLogin] more errors of these events are not logged until the next start or reload")
		else
			logger.error("[PlayerLogin] {} for {}: {} (each distinct error is logged once until the next start or reload)", undone, player:getName(), tostring(result))
		end
	end
	return ok, result
end

local function checkPremiumTown(player)
	-- Premium Ends Teleport to Temple, change addon (citizen) houseless
	local defaultTown = "Thais" -- default town where player is teleported if his home town is in premium area
	local freeTowns = { "Ab'Dendriel", "Carlin", "Kazordoon", "Thais", "Venore", "Rookgaard", "Dawnport", "Dawnport Tutorial", "Island of Destiny" } -- towns in free account area

	if not player:isPremium() and not table.contains(freeTowns, player:getTown():getName()) then
		local town = player:getTown()
		local sex = player:getSex()
		local home = getHouseByPlayerGUID(getPlayerGUID(player))
		town = table.contains(freeTowns, town:getName()) and town or Town(defaultTown)
		player:teleportTo(town:getTemplePosition())
		player:setTown(town)
		player:sendTextMessage(MESSAGE_FAILURE, "Your premium time has expired!")

		if sex == 1 then
			player:setOutfit({ lookType = 128, lookHead = 114, lookBody = 120, lookLegs = 132, lookFeet = 115, lookAddons = 0 })
		elseif sex == 0 then
			player:setOutfit({ lookType = 136, lookHead = 114, lookBody = 120, lookLegs = 132, lookFeet = 115, lookAddons = 0 })
		end

		if home and not player:isPremium() then
			setHouseOwner(home, 0)
			player:sendTextMessage(MESSAGE_GAME_HIGHLIGHT, "You have lost your house because you are no longer a premium account.")
			player:sendTextMessage(MESSAGE_GAME_HIGHLIGHT, "Your items from the house have been sent to your inbox.")
		end
	end
end

local function openChannels(player)
	local towns = TOWNS_LIST or {}
	if table.contains({ towns.DAWNPORT, towns.DAWNPORT_TUTORIAL }, player:getTown():getId()) then
		player:openChannel(3) -- World chat
	else
		player:openChannel(3) -- World chat
		player:openChannel(5) -- Advertsing main
		if player:getGuild() then
			player:openChannel(0x00) -- guild
		end
	end
end

function playerLogin.onLogin(player)
	guardedCall(player, "the free-account town check did not finish", checkPremiumTown, player)
	-- Open channels
	guardedCall(player, "the chat channels were not opened", openChannels, player)
	return true
end

playerLogin:register()
