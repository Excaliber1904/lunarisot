local config = {
	enabled = true,
	messageStyle = MESSAGE_LOOK,
}

if not config.enabled then
	return
end

-- TibiaOT: a whole number of gold coins above 0. The checks below read "not amount or amount <= 0 and
-- isValidMoney(amount)", so "!withdraw -100" passed and answered "You have withdrawn -100 gold coins" (the engine moved
-- nothing), and "!withdraw 10.5" was accepted too.
local function validAmount(amount)
	return isValidMoney(amount) and amount % 1 == 0
end

local balance = TalkAction("!balance")

function balance.onSay(player, words, param)
	player:sendTextMessage(config.messageStyle, "Your current bank balance is " .. FormatNumber(Bank.balance(player)) .. ".")
	return true
end

balance:separator(" ")
balance:groupType("normal")
balance:register()

local deposit = TalkAction("!deposit")

function deposit.onSay(player, words, param)
	local amount
	if param == "all" then
		amount = player:getMoney()
		if amount <= 0 then
			player:sendTextMessage(config.messageStyle, "You don't have any gold to deposit.")
			return true
		end
	else
		amount = tonumber(param)
		if not validAmount(amount) then
			player:sendTextMessage(config.messageStyle, "Invalid amount.")
			return true
		end
	end

	if not Bank.deposit(player, amount) then
		player:sendTextMessage(config.messageStyle, "You don't have enough money.")
		return true
	end

	player:sendTextMessage(config.messageStyle, "You have deposited " .. FormatNumber(amount) .. " gold coins.")
	return true
end

deposit:separator(" ")
deposit:groupType("normal")
deposit:register()

local withdraw = TalkAction("!withdraw")

function withdraw.onSay(player, words, param)
	local amount = tonumber(param)
	if not validAmount(amount) then
		player:sendTextMessage(config.messageStyle, "Invalid amount.")
		return true
	end

	-- TibiaOT: say how much really reached the inventory. When the coins don't all fit (capacity, room), the engine
	-- hands over what fits, puts the rest back and says why; before, this answered "You have withdrawn <full amount>"
	-- (or "You don't have enough money" when nothing fit).
	local before = Bank.balance(player)
	if before < amount then
		player:sendTextMessage(config.messageStyle, "There is not enough gold on your account. Your balance is " .. FormatNumber(before) .. " gold.")
		return true
	end

	Bank.withdraw(player, amount)
	local withdrawn = before - Bank.balance(player)
	if withdrawn <= 0 then
		player:sendTextMessage(config.messageStyle, "No gold was withdrawn.")
	elseif withdrawn < amount then
		player:sendTextMessage(config.messageStyle, "You have withdrawn " .. FormatNumber(withdrawn) .. " gold coins. The other " .. FormatNumber(amount - withdrawn) .. " stay in the bank.")
	else
		player:sendTextMessage(config.messageStyle, "You have withdrawn " .. FormatNumber(amount) .. " gold coins.")
	end
	return true
end

withdraw:separator(" ")
withdraw:groupType("normal")
withdraw:register()

local transfer = TalkAction("!transfer")

function transfer.onSay(player, words, param)
	local split = param:split(",")
	local amount = tonumber(split[2])
	if not validAmount(amount) then
		player:sendTextMessage(config.messageStyle, "Invalid amount.")
		return true
	end

	local name = split[1]
	if not name then
		player:sendTextMessage(config.messageStyle, "Invalid name.")
		return true
	end
	name = name:trim()
	local normalizedName = Game.getNormalizedPlayerName(name)
	if not normalizedName then
		player:sendTextMessage(config.messageStyle, "A player with name " .. name .. " does not exist.")
		return true
	end
	name = normalizedName

	-- TibiaOT: say why a transfer is refused (before, every refusal answered "You don't have enough money"). The checks
	-- are the engine's own (Bank::transferTo): the Sample characters can't receive gold, and gold can't move between
	-- Rookgaard/Dawnport (town ids below minTownIdToBankTransferFromMain) and the main continent.
	if name:lower() == player:getName():lower() then
		player:sendTextMessage(config.messageStyle, "You can't transfer gold to yourself.")
		return true
	end
	local balance = Bank.balance(player)
	if balance < amount then
		player:sendTextMessage(config.messageStyle, "There is not enough gold on your account. Your balance is " .. FormatNumber(balance) .. " gold.")
		return true
	end
	local deniedNames = { accountmanager = true, rooksample = true, druidsample = true, sorcerersample = true, knightsample = true, paladinsample = true }
	if deniedNames[name:lower():gsub(" ", "")] then
		player:sendTextMessage(config.messageStyle, "A player with name " .. name .. " does not exist.")
		return true
	end
	local targetTown
	local target = Player(name)
	if target then
		targetTown = target:getTown():getId()
	else
		local resultId = db.storeQuery("SELECT `town_id` FROM `players` WHERE `name` = " .. db.escapeString(name))
		if resultId then
			targetTown = Result.getNumber(resultId, "town_id")
			Result.free(resultId)
		end
	end
	local mainFrom = configManager.getNumber(configKeys.MIN_TOWN_ID_TO_BANK_TRANSFER_FROM_MAIN)
	if targetTown and (player:getTown():getId() < mainFrom) ~= (targetTown < mainFrom) then
		player:sendTextMessage(config.messageStyle, "You can't transfer gold to " .. name .. ". Gold can't move between Rookgaard or Dawnport and the main continent.")
		return true
	end

	if not player:transferMoneyTo(name, amount) then
		player:sendTextMessage(config.messageStyle, "You cannot transfer gold to " .. name .. ".")
		return true
	end

	player:sendTextMessage(config.messageStyle, "You have transferred " .. FormatNumber(amount) .. " gold coins to " .. name .. ".")
	return true
end

transfer:separator(" ")
transfer:groupType("normal")
transfer:register()
