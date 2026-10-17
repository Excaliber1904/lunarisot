-- TibiaOT player commands: !uptime, and for guilds !b (a message to every member online) and !outfit (the leader's
-- outfit colours for every member online). Guild ranks: 1 member, 2 vice-leader, 3 leader.
TibiaOTGuildCommands = {
	BROADCAST_COOLDOWN = 30, -- seconds, per guild
	BROADCAST_MAX_LENGTH = 200,
	OUTFIT_COOLDOWN = 5 * 60, -- seconds, per guild
	lastBroadcast = {},
	lastOutfit = {},
}

local function duration(seconds)
	seconds = math.max(0, math.floor(seconds))
	local days, hours, minutes = math.floor(seconds / 86400), math.floor(seconds % 86400 / 3600), math.floor(seconds % 3600 / 60)
	if days > 0 then
		return string.format("%d day%s %d h %d min", days, days == 1 and "" or "s", hours, minutes)
	end
	return string.format("%d h %d min", hours, minutes)
end

function TibiaOTUptimeText()
	local text = SERVER_NAME .. " has been online for " .. duration(getWorldUpTime()) .. "."
	local saveTime = configManager.getString(configKeys.GLOBAL_SERVER_SAVE_TIME)
	local ok, nextSave = pcall(GetNextOccurrence, saveTime)
	if ok and nextSave then
		local zone = TibiaOTServerInfo and TibiaOTServerInfo.timeZone and TibiaOTServerInfo.timeZone() or os.date("%Z")
		text = text .. string.format(" Next server save at %s %s, in %s.", saveTime:sub(1, 5), zone, duration(nextSave - os.time()))
	end
	return text
end

local uptime = TalkAction("!uptime")

function uptime.onSay(player, words, param)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, TibiaOTUptimeText())
	return true
end

uptime:groupType("normal")
uptime:register()

local broadcast = TalkAction("!b")

function broadcast.onSay(player, words, param)
	local cfg = TibiaOTGuildCommands
	local guild = player:getGuild()
	if not guild then
		player:sendCancelMessage("You are not in a guild.")
		return true
	end
	if player:getGuildLevel() < 2 then
		player:sendCancelMessage("Only the guild leader and vice-leaders can send guild messages.")
		return true
	end
	local text = param:trim()
	if text == "" then
		player:sendCancelMessage("Usage: !b <message>")
		return true
	end
	if #text > cfg.BROADCAST_MAX_LENGTH then
		player:sendCancelMessage("The message is too long (at most " .. cfg.BROADCAST_MAX_LENGTH .. " letters).")
		return true
	end
	local now = os.time()
	local wait = (cfg.lastBroadcast[guild:getId()] or 0) + cfg.BROADCAST_COOLDOWN - now
	if wait > 0 then
		player:sendCancelMessage(string.format("Your guild can send the next message in %d seconds.", wait))
		return true
	end
	cfg.lastBroadcast[guild:getId()] = now
	local message = string.format("[%s] %s: %s", guild:getName(), player:getName(), text)
	local members = guild:getMembersOnline()
	for _, member in ipairs(members) do
		member:sendTextMessage(MESSAGE_EVENT_ADVANCE, message)
	end
	logger.info("[guild broadcast] {} ({}): {}", player:getName(), guild:getName(), text)
	return true
end

broadcast:separator(" ")
broadcast:groupType("normal")
broadcast:register()

local guildOutfit = TalkAction("!outfit")

function guildOutfit.onSay(player, words, param)
	local cfg = TibiaOTGuildCommands
	local guild = player:getGuild()
	if not guild then
		player:sendCancelMessage("You are not in a guild.")
		return true
	end
	if player:getGuildLevel() < 3 then
		player:sendCancelMessage("Only the guild leader can set the guild colours.")
		return true
	end
	local now = os.time()
	local wait = (cfg.lastOutfit[guild:getId()] or 0) + cfg.OUTFIT_COOLDOWN - now
	if wait > 0 then
		player:sendCancelMessage(string.format("You can set the guild colours again in %d:%02d minutes.", math.floor(wait / 60), wait % 60))
		return true
	end
	cfg.lastOutfit[guild:getId()] = now
	local colours = player:getOutfit()
	local changed = 0
	for _, member in ipairs(guild:getMembersOnline()) do
		-- LunarisOT (cloud T2-05): getOutfit is the outfit shown now and setOutfit writes the saved one, so a member under
		-- a disguise (an illusion, a costume, a quest's look) kept it for good as a monster's or an item's look: only a
		-- member wearing an outfit of their own, with no outfit condition, is dressed
		local outfit = member:getOutfit()
		if member:getId() ~= player:getId() and not member:isInGhostMode() and not member:hasCondition(CONDITION_OUTFIT) and member:hasOutfit(outfit.lookType, outfit.lookAddons) then
			-- only the colours: each member keeps their own outfit, addons and mount
			outfit.lookHead, outfit.lookBody, outfit.lookLegs, outfit.lookFeet = colours.lookHead, colours.lookBody, colours.lookLegs, colours.lookFeet
			member:setOutfit(outfit)
			member:sendTextMessage(MESSAGE_EVENT_ADVANCE, player:getName() .. " dressed the guild in its colours. Change them back any time.")
			changed = changed + 1
		end
	end
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("Your outfit colours were given to %d guild member%s online.", changed, changed == 1 and "" or "s"))
	return true
end

guildOutfit:groupType("normal")
guildOutfit:register()
