-- Store offers are paid with any Tibia Coins, non-transferable first (data/libs/gamestore/player.lua, store.lua).
-- Owner report 2026-09-28: the client said "You do not have enough Transferable Tibia Coins" for every offer, because
-- Canary made every offer transferable-only; Lunari bought on the website are non-transferable. "Bot Tester 10" buys a
-- Prey Wildcard (10 coins) through the real purchase code with different coin mixes. Run through
-- deploy\tests\p2_payments.ps1 (it logs Bot Tester 10 in).
local BOT = "Bot Tester 10"

return function(t)
	local p = Player(BOT)
	if not t.check(p ~= nil, BOT .. " is online") then
		return t.done()
	end

	local transferableOnly = {}
	for _, category in ipairs(GameStore.Categories) do
		for _, offer in ipairs(category.offers or {}) do
			if offer.coinType ~= GameStore.CoinType.Coin then
				transferableOnly[#transferableOnly + 1] = offer.name
			end
		end
	end
	t.check(#transferableOnly == 0, "every store offer takes any Tibia Coins (transferable only: " .. (#transferableOnly == 0 and "none" or table.concat(transferableOnly, ", ", 1, math.min(5, #transferableOnly))) .. ")")

	local offer = GameStore.getOfferById(1)
	if not t.check(offer ~= nil and offer.price == 10, "offer 1 is the 10-coin Prey Wildcard") then
		return t.done()
	end

	local function setCoins(regular, transferable)
		p:removeTibiaCoins(p:getTibiaCoins())
		p:removeTransferableCoins(p:getTransferableCoins())
		if regular > 0 then
			p:addTibiaCoins(regular)
		end
		if transferable > 0 then
			p:addTransferableCoins(transferable)
		end
	end
	local function buy()
		p:kv():set(GameStore.Kv.purchaseCooldown, 0)
		local values, i = { offer.id, 0 }, 0
		local function nextValue()
			i = i + 1
			return values[i]
		end
		parseBuyStoreOffer(p:getId(), { getU32 = nextValue, getByte = nextValue, getU16 = nextValue, getString = nextValue })
		return p:getTibiaCoins(), p:getTransferableCoins()
	end
	local wildcards = p:getPreyCards()

	setCoins(100, 0)
	local r, tr = buy()
	t.check(r == 90 and tr == 0, string.format("non-transferable coins only (website Lunari): 100 -> %d", r))
	setCoins(0, 100)
	r, tr = buy()
	t.check(r == 0 and tr == 90, string.format("transferable coins only: 100 -> %d", tr))
	setCoins(4, 100)
	r, tr = buy()
	t.check(r == 0 and tr == 94, string.format("mixed: the 4 non-transferable go first, then 6 transferable (%d / %d)", r, tr))
	setCoins(3, 5)
	r, tr = buy()
	t.check(r == 3 and tr == 5, "8 coins in all: refused, nothing taken")
	t.check(p:getPreyCards() == wildcards + 3, "three Prey Wildcards delivered")

	setCoins(0, 0)
	t.done()
end
