-- TibiaOT: trades that move a lot of gold (1kk or more, coins anywhere in the traded item) are logged for the GMs
-- (Admin > Economy; data/libs/systems/economy.lua, Economy.logTrade). The engine calls this when both players have
-- accepted, just before the items change hands. It never stops a trade.
local callback = EventCallback("TibiaOTTradeLog")

function callback.playerOnTradeAccept(player, target, item, targetItem)
	local ok, err = pcall(Economy.logTrade, player, target, item, targetItem)
	if not ok then
		logger.error("[Economy] trade log: {}", tostring(err))
	end
	return true
end

callback:register()
