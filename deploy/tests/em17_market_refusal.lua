-- run.ps1 -Server 2 -Seconds 30 em17_market_refusal (only through deploy\tests\em_gold.ps1, which logs "Gold Tester" in as a real client)
-- Engine chat M, m17 (part D1: S2's finding (9), lesson L17; deploy/ENGINE-NEXT-CHAT-PROMPT.md): an item the server does
-- not trade on the Market (no ware id; the clients may still list it, as they list the paused Phase Regalia items) got
-- no answer to a browse, and an offer for it was refused with an [error] line ("had an error on init offer on the
-- market") and no word to the player. The test uses gold coins (3031: stackable, no ware id, ItemType:isStowable() false)
-- with the tester in the Market (Player:openMarket):
--   K1: the client browses gold: the player reads "This item cannot be traded on the Market.";
--   K2: the client offers gold for sale: refused, the player reads the same, and nothing is logged (em_gold.ps1 fails
--       the run on any [error] line);
--   K3, the control: a browse of an item with a ware id (a health potion: stackable and stowable) shows no such message.
-- On the engine before m17 (exe 1B9230E9, 2026-10-15) K1 and K2 fail, and the run's log check fails on K2's [error].
local EM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/em_lib.lua")
local NOT_TRADED = "This item cannot be traded on the Market."
local POTION = 266 -- a health potion (stackable, stowable: it has a ware id)

return function(t)
	local p = EM.tester()
	if not t.check(p ~= nil, "Gold Tester is online (the runner's client)") then
		return t.done()
	end
	local gold = ItemType(EM.GOLD)
	if not t.check(gold:isStackable() and not gold:isStowable() and ItemType(POTION):isStowable(), "gold coins have no ware id (stackable, not stowable), a health potion has one") then
		return t.done()
	end
	local spot = EM.quietSpot(EM.CENTER)
	if not t.check(spot ~= nil, "a quiet square near the temple") then
		return t.done()
	end
	p:teleportTo(spot)
	EM.clear(p, spot)

	local n
	local steps = {
		function()
			-- (the Market opens at a depot: Player::sendMarketEnter needs the last depot used, set by getDepotChest)
			local tester = EM.tester()
			tester:getDepotChest(1, true)
			tester:openMarket()
			return 1000
		end,
		-- K1: a browse of gold
		function()
			n = EM.send("marketbrowse", { item = EM.GOLD })
			return 1600
		end,
		function()
			local texts = EM.textsOf(n) or {}
			t.check(EM.hasText(texts, NOT_TRADED), "K1: a browse of gold: the player reads \"" .. NOT_TRADED .. "\" (" .. table.concat(texts, " | ") .. ")")
		end,
		-- K2: an offer to sell gold (1.5 s after the browse: the Market's exhaustion is 1 s)
		function()
			n = EM.send("sell", { id = EM.GOLD, amount = 1, price = 100 })
			return 1600
		end,
		function()
			local texts = EM.textsOf(n) or {}
			t.check(EM.hasText(texts, NOT_TRADED), "K2: an offer of gold is refused, and the player reads \"" .. NOT_TRADED .. "\" (" .. table.concat(texts, " | ") .. ")")
			return 600
		end,
		-- K3, the control: a browse of a health potion (it has a ware id)
		function()
			n = EM.send("marketbrowse", { item = POTION })
			return 1600
		end,
		function()
			local texts = EM.textsOf(n) or {}
			t.check(not EM.hasText(texts, NOT_TRADED), "K3: a browse of a health potion gives no such message (" .. table.concat(texts, " | ") .. ")")
			EM.send("leavemarket")
			return 1500
		end,
		function()
			t.done()
		end,
	}
	EM.run(t, steps, 500)
end
