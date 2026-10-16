-- The Lua fixes chat (2026-10-16, part B1; engine chat M's finding (172), lessons L04 and L78): Player.removeMoneyBank
-- (data/libs/functions/player.lua) took the coins, then Bank.debit, then wrote the bank balance it had read before as
-- an absolute value, and answered true whatever the coins' removal or the debit did. The bank balance lives in the
-- online player's memory (Player::bankBalance, saved with the player), not in the database while the player plays, so
-- the race is inside the server: anything that credits the bank between the read and the write (since engine m02 the
-- change of a payment can go to the bank) was written over. Now it is the engine's own payment (player:removeMoney with
-- the bank, settled in one step since m02) and its answer.
-- The stand-in player models m02's Game::removeMoney: all or nothing, the bags' coins first, then the bank, the balance
-- changed relatively; a hook runs while the coins are taken (the credit "in between"), and a coin can be made one that
-- cannot be taken. Outside the server, with LuaJIT. Run by lf_remove_money_bank.php:
--   luajit lf_remove_money_bank.lua <player.lua>
local playerFile = assert(arg[1])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

local function extract(path, header)
	local f = assert(io.open(path, "rb"))
	local src = f:read("*a"):gsub("\r\n", "\n")
	f:close()
	local s = assert(src:find(header, 1, true), "no " .. header .. " in " .. path)
	local e = assert(src:find("\nend\n", s, true), "no end of " .. header)
	return src:sub(s, e + 4)
end

MESSAGE_TRADE = 99
function FormatNumber(number) -- functions.lua's
	local _, _, minus, int, fraction = tostring(number):find("([-]?)(%d+)([.]?%d*)")
	int = int:reverse():gsub("(%d%d%d)", "%1,")
	return minus .. int:reverse():gsub("^,", "") .. fraction
end

Player = {}
Player.__index = Player

-- the stand-in player: coins carried, the bank balance, the messages sent
local function newPlayer(coins, bank)
	return setmetatable({ coins = coins, bank = bank, messages = {}, removeCalls = 0 }, Player)
end

function Player:getMoney()
	return self.coins
end

function Player:getBankBalance()
	return self.bank
end

function Player:setBankBalance(balance)
	self.bank = balance
end

function Player:sendTextMessage(kind, text)
	self.messages[#self.messages + 1] = { kind = kind, text = text }
end

-- m02's Game::removeMoney(player, money, flags, useBank): settled first, then all or nothing (the Lua binding reads a
-- uint64, Lua::getNumber: a negative amount becomes 0, a fraction is cut off; removeMoney(0) is true)
function Player:removeMoney(money, flags, useBank)
	self.removeCalls = self.removeCalls + 1
	if useBank == nil then
		useBank = true
	end
	money = money < 0 and 0 or math.floor(money)
	if money == 0 then
		return true
	end
	local balance = useBank and self.bank or 0
	if self.coins + balance < money then
		return false
	end
	local fromCoins = math.min(self.coins, money)
	local fromBank = money - fromCoins
	if fromCoins > 0 and self.stuckCoin then
		return false -- a coin removeItemFromOwner would refuse: nothing paid (m02's canRemoveFromOwner)
	end
	if fromBank > 0 then
		self.bank = self.bank - fromBank
	end
	self.coins = self.coins - fromCoins
	if fromCoins > 0 and self.onTake then
		self.onTake(self) -- something the removal runs that credits the bank
	end
	return true
end

Bank = {
	debit = function(player, amount)
		if player.bank < amount then
			return false
		end
		player.bank = player.bank - amount
		return true
	end,
}

assert(loadstring(extract(playerFile, "function Player.removeMoneyBank("), "=removeMoneyBank"))()

local function pay(label, p, amount, wanted)
	local ok, got = pcall(Player.removeMoneyBank, p, amount)
	local fine = ok and got == wanted.answer and p.coins == wanted.coins and p.bank == wanted.bank
	local text = p.messages[#p.messages] and p.messages[#p.messages].text or nil
	if wanted.message ~= nil then
		fine = fine and (wanted.message == false and #p.messages == 0 or text == wanted.message)
	end
	return check(fine, string.format("%s: answer %s, coins %s, bank %s%s (wanted %s, %d, %d)", label, tostring(ok and got or ("error: " .. tostring(got))), p.coins, p.bank, text and (", \"" .. text .. "\"") or ", no message", tostring(wanted.answer), wanted.coins, wanted.bank))
end

-- the normal paths, as before
pay("the coins cover it", newPlayer(100, 0), 30, { answer = true, coins = 70, bank = 0, message = "Paid 30 gold from inventory." })
pay("the coins cover it exactly", newPlayer(30, 500), 30, { answer = true, coins = 0, bank = 500, message = "Paid 30 gold from inventory." })
pay("the coins and the bank", newPlayer(50, 1000), 300, { answer = true, coins = 0, bank = 750, message = "Paid 50 from inventory and 250 gold from bank account. Your account balance is now 750 gold." })
pay("the bank alone", newPlayer(0, 2500000), 1500000, { answer = true, coins = 0, bank = 1000000, message = "Paid 0 from inventory and 1,500,000 gold from bank account. Your account balance is now 1,000,000 gold." })
pay("the coins and the bank to the last coin", newPlayer(10, 20), 30, { answer = true, coins = 0, bank = 0 })
pay("not enough money", newPlayer(10, 10), 30, { answer = false, coins = 10, bank = 10, message = false })
pay("nothing to pay", newPlayer(10, 10), 0, { answer = true, coins = 10, bank = 10, message = false })

-- L04's class: a credit to the bank while the coins are taken stays
local p = newPlayer(50, 1000)
p.onTake = function(self)
	self.bank = self.bank + 500
end
pay("[race] a credit of 500 to the bank while the coins are taken", p, 300, { answer = true, coins = 0, bank = 1250 })

-- the engine's answer is the answer
p = newPlayer(50, 1000)
p.stuckCoin = true
pay("[answer] a coin that cannot be taken (coins and bank): nothing paid", p, 300, { answer = false, coins = 50, bank = 1000, message = false })
p = newPlayer(100, 0)
p.stuckCoin = true
pay("[answer] a coin that cannot be taken (coins alone): nothing paid", p, 30, { answer = false, coins = 100, bank = 0, message = false })
pay("[answer] a negative amount is refused (the engine made it 0: paid nothing, answered true)", newPlayer(100, 100), -5, { answer = false, coins = 100, bank = 100, message = false })
pay("not a number (NaN) is refused, never sent to the engine", newPlayer(100, 100), 0 / 0, { answer = false, coins = 100, bank = 100, message = false })
pay("[round] a price of 1.99 takes 2 gold (the engine cut it to 1)", newPlayer(100, 0), 1.99, { answer = true, coins = 98, bank = 0, message = "Paid 2 gold from inventory." })
pay("[round] a price of 30.5 from coins and bank takes 31", newPlayer(10, 100), 30.5, { answer = true, coins = 0, bank = 79, message = "Paid 10 from inventory and 21 gold from bank account. Your account balance is now 79 gold." })

p = newPlayer(50, 1000)
Player.removeMoneyBank(p, 300)
check(p.removeCalls == 1, "one payment call for coins and bank together (was " .. p.removeCalls .. ")")

print("DONE")
