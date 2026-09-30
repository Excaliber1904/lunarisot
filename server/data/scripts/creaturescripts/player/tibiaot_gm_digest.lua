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

function digest.onLogin(player)
	if player:getGroup():getAccess() then
		local text = TibiaOTGmDigest()
		if text then
			player:sendTextMessage(MESSAGE_ADMINISTRATOR, text)
		end
	end
	return true
end

digest:register()
