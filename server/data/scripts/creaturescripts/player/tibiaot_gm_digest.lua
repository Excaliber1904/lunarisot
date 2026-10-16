-- TibiaOT: when a GM (group with access) logs in, one line says how many anti-bot flags and economy alerts wait on
-- the website (Admin > Anti-Bot, Admin > Economy; data/libs/systems/anti_bot.lua, economy.lua): the game raises them
-- at any hour, often with no GM online.
function TibiaOTGmDigest()
	local review, watch, alerts = 0, 0, 0
	local resultId = db.storeQuery("SELECT COALESCE(SUM(`level` >= 2), 0) AS `review`, COALESCE(SUM(`level` < 2), 0) AS `watch` FROM `lunaris_bot_flags` WHERE `status` = 'open'")
	if resultId then
		review, watch = Result.getNumber(resultId, "review"), Result.getNumber(resultId, "watch")
		Result.free(resultId)
	end
	resultId = db.storeQuery("SELECT COUNT(*) AS `n` FROM `lunaris_economy_alerts` WHERE `status` = 'open'")
	if resultId then
		alerts = Result.getNumber(resultId, "n")
		Result.free(resultId)
	end
	if review + watch + alerts == 0 then
		return nil
	end
	return string.format("[GM] On the website: %d anti-bot flag%s to review, %d to watch, %d economy alert%s to check.", review, review == 1 and "" or "s", watch, alerts, alerts == 1 and "" or "s")
end

local digest = CreatureEvent("TibiaOTGmDigest")

-- (the second quality backlog chat, 2026-10-15; finding (7), lesson L70: a Lua error in a login event refuses the
-- login, CreatureEvents::playerLogin; so the digest's queries run under pcall, and each distinct failure is logged once a
-- start or reload (at most 20))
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
			logger.error("[TibiaOTGmDigest] more errors of these events are not logged until the next start or reload")
		else
			logger.error("[TibiaOTGmDigest] {} for {}: {} (each distinct error is logged once until the next start or reload)", undone, player:getName(), tostring(result))
		end
	end
	return ok, result
end

function digest.onLogin(player)
	if player:getGroup():getAccess() then
		local read, text = guardedCall(player, "the GM's digest line was not sent", TibiaOTGmDigest)
		if read and type(text) == "string" then
			player:sendTextMessage(MESSAGE_ADMINISTRATOR, text)
		end
	end
	return true
end

digest:register()
