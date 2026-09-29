-- TibiaOT: Lunari bought (or spent) on the website reach the in-game store of a character that is online. The client
-- only learns its coin balance when the store is opened, so a store left open (or opened before the purchase) kept
-- the old balance and the client would not let the player buy with the new coins. Every few seconds this looks at the
-- website's coin ledger (lunaris_coin_ledger, website/plugins/lunaris-payments) and sends the new balance to the
-- online characters of the accounts that changed, with a message for coins that arrived.
local INTERVAL = 20 * 1000
local lastCheck = os.time()
local ledgerExists = false

-- the same packets as the store's sendUpdatedStoreBalances (data/libs/gamestore/senders.lua, not loaded in this Lua
-- state): "balance updating" (0xF2) then the balance (0xDF): usable coins, transferable coins, reserved auction coins
local function sendStoreBalance(player)
	local transferable = player:getTransferableCoins()
	local total = player:getTibiaCoins() + transferable
	local msg = NetworkMessage()
	msg:addByte(0xF2)
	msg:addByte(0x01)
	msg:addByte(0xDF)
	msg:addByte(0x01)
	msg:addU32(total)
	msg:addU32(transferable)
	if player:getClient().version >= 1200 then
		msg:addU32(0)
	end
	msg:sendToPlayer(player)
end

local storeBalance = GlobalEvent("TibiaOT Store Balance")

function storeBalance.onThink(interval)
	if not ledgerExists then
		local resultId = db.storeQuery("SELECT 1 FROM `information_schema`.`tables` WHERE `table_schema` = DATABASE() AND `table_name` = 'lunaris_coin_ledger'")
		if not resultId then
			return true
		end
		Result.free(resultId)
		ledgerExists = true
	end

	local now = os.time()
	local changed = {} -- account id -> Lunari that arrived from the website (0 = only spent or taken back)
	local resultId = db.storeQuery(string.format("SELECT `account_id`, SUM(CASE WHEN `coins` > 0 AND `reason` <> 'founder' THEN `coins` ELSE 0 END) AS `arrived` FROM `lunaris_coin_ledger` WHERE `created_at` >= %d AND `created_at` < %d GROUP BY `account_id`", lastCheck, now))
	lastCheck = now
	if not resultId then
		return true
	end
	repeat
		changed[Result.getNumber(resultId, "account_id")] = Result.getNumber(resultId, "arrived")
	until not Result.next(resultId)
	Result.free(resultId)

	for _, player in ipairs(Game.getPlayers()) do
		local arrived = changed[player:getAccountId()]
		if arrived then
			sendStoreBalance(player)
			if arrived > 0 then
				player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("%s Lunari arrived from the website. You have %s now.", FormatNumber(arrived), FormatNumber(player:getTibiaCoins())))
			end
		end
	end
	return true
end

storeBalance:interval(INTERVAL)
storeBalance:register()
