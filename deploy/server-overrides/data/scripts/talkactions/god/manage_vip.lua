local vipGod = TalkAction("/vip")

local config = {
	minDays = 1, -- minimum number of days that can be added
	maxDays = 90, -- maximum days that can be added
}

function vipGod.onSay(player, words, param)
	-- TibiaOT: LunarisOT VIP is VIP time on the account (accounts.vip_until, data/libs/systems/vip.lua), not premium days
	if not (VipPerks and VipPerks.enabled) then
		player:sendCancelMessage("Vip System are not enabled!")
		return true
	end

	-- create log
	logCommand(player, words, param)

	local params = param:split(",")
	-- TibiaOT (A5): without a name (or without anything) this raised a Lua error instead of showing the usage
	local action = params[1] and params[1]:trim():lower() or ""
	local targetName = params[2] and params[2]:trim() or ""
	if action == "" or targetName == "" then
		player:sendTextMessage(MESSAGE_LOOK, "Command invalid.\nUsage:\n/vip <action>, <name>, [, <value>]\n\nAvailable actions:\ncheck, adddays, removedays, remove")
		return true
	end

	local target = Player(targetName)
	if not target then
		player:sendTextMessage(MESSAGE_LOOK, string.format('Player "%s" is not online or does not exist!', targetName))
		return true
	end

	local targetVipDays = target:getVipDays()
	targetName = target:getName()

	if action == "check" then
		player:sendTextMessage(MESSAGE_STATUS, string.format('"%s" has %s VIP day(s) left.', targetName, (targetVipDays == 0xFFFF and "infinite" or targetVipDays)))
	elseif action == "adddays" then
		local amount = tonumber(params[3])
		if not amount or amount <= 0 then
			player:sendCancelMessage("<value> has to be a numeric value.")
			return true
		end

		if amount < config.minDays or amount > config.maxDays then
			player:sendTextMessage(MESSAGE_LOOK, string.format("You can only add %d to %d VIP days at a time.", config.minDays, config.maxDays))
			return true
		end

		-- TibiaOT (D78): a GM's gift, so no addVipDaysBought: it doesn't count for loyalty
		if not target:addVipDays(amount) then
			player:sendTextMessage(MESSAGE_LOOK, "The database refused the change. Nothing was added.")
			return true
		end
		target:onAddVip(amount)
		target:getPosition():sendMagicEffect(CONST_ME_HOLYAREA)
		player:sendTextMessage(MESSAGE_STATUS, string.format('"%s" received %d VIP day(s) and now has %d VIP day(s)', targetName, amount, target:getVipDays()))
	elseif action == "removedays" then
		local amount = tonumber(params[3])
		if not amount or amount <= 0 then
			player:sendTextMessage(MESSAGE_LOOK, "<value> has to be a numeric value.")
			return true
		end
		-- TibiaOT (Astra 02 question 3, A-29): always one relative update, and "all removed" only when the account's VIP
		-- really ended. It wrote back the cached time minus the days, and chose "remove all" from the cached day count, so
		-- VIP bought on the website within the last minute went too.
		if not target:removeVipDays(amount) then
			player:sendTextMessage(MESSAGE_LOOK, "The database refused the change. Nothing was removed.")
			return true
		end
		if target:isVip() then
			player:sendTextMessage(MESSAGE_STATUS, string.format("%s lost %s VIP day(s) and now has %s VIP day(s).", targetName, amount, target:getVipDays()))
		else
			target:onRemoveVip()
			target:getPosition():sendMagicEffect(CONST_ME_MAGIC_RED)
			player:sendTextMessage(MESSAGE_STATUS, string.format("You removed all VIP days from %s.", targetName))
		end
	elseif action == "remove" then
		target:setVipUntil(0)
		target:onRemoveVip()
		target:getPosition():sendMagicEffect(CONST_ME_MAGIC_RED)
		player:sendTextMessage(MESSAGE_STATUS, string.format("You removed all VIP days from %s.", targetName))
	else
		player:sendTextMessage(MESSAGE_LOOK, "Action is required.\nUsage:\n/vip <action>, <name>, [, <value>]\n\nAvailable actions:\ncheck, adddays, removedays, remove")
		return true
	end
	return true
end

vipGod:separator(" ")
vipGod:groupType("god")
vipGod:register()
