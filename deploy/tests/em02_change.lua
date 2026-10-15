-- run.ps1 -Server 2 -Seconds 120 em02_change (only through deploy\tests\em_gold.ps1, which logs "Gold Tester" in as a real client)
-- Engine chat M, m02 (finding (110), 2026-10-14; deploy/ENGINE-NEXT-CHAT-PROMPT.md part A1): a payment's change was paid
-- twice when part of it did not fit. Game::removeMoney gave the change before it took the coin, and deliverChange's
-- second Game::addMoney (FLAG_DROPONMAP) paid the WHOLE change again, while the coins the first call had placed stayed
-- (quest lane 2's probe, 2026-10-08: one crystal coin, 10.00 oz free, 950 paid: 18,050 gold of change). With m02 the
-- payment is settled first (which coins, how many, the change), then the coins are taken (all of them or none), then
-- the change is given once: what fits in the bags goes there and the rest is credited to the bank with the message the
-- game already uses, "N gold coins transferred to your bank." (owner, 2026-10-14: the bank, not the floor).
-- Each case gives "Gold Tester" (a throwaway level-25 knight, deploy/tests/em_tester.php, logged in by a real client) a
-- backpack, a free capacity and coins, pays through the engine (player:removeMoney, Bank.deposit, and an NPC purchase
-- through the client's own buy packet 0x7A), and counts the gold carried, on its square and in its bank before and
-- after: never more, never less. The texts are what the client got. No second database connection is needed: a payment
-- runs on the dispatcher in one tick, and the bank balance lives with the online player. The last case leaves a state for
-- em02_relog (the runner logs the tester out and in again: the change survives the save).
-- On the engine before m02 (exe 79C7FE86) B1, B5, B6, B7, B8 and B9 pay change twice, and B2, B3 and B12 put it on the
-- floor; B4, B10 and B11 pass on both (what must not change). Every case keeps the tester's store inbox (EM.clear; m01's review).
local EM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/em_lib.lua")

local STATE = os.getenv("TIBIAOT_TEST_DIR") .. "/../../logs/em02-state-" .. (configManager.getNumber(configKeys.GAME_PORT) == 7272 and "2" or "1") .. ".txt"
local SHOP_NPC, RUNE, RUNE_PRICE = "Xodet", 3147, 10 -- Thais' magic shop; a blank rune costs 10 gold there

return function(t)
	local p = EM.tester()
	if not t.check(p ~= nil, "Gold Tester is online (the runner's client)") then
		return t.done()
	end
	os.remove(STATE)
	local spot = EM.quietSpot(EM.CENTER)
	if not t.check(spot ~= nil, "a quiet square near the temple") then
		return t.done()
	end
	local base = EM.baseCapacity(p)
	p:teleportTo(spot)
	if not t.check(p:getPosition() == spot, "the tester stands on the quiet square " .. spot:toString()) then
		return t.done()
	end
	local GW, PW, CW = ItemType(EM.GOLD):getWeight(), ItemType(EM.PLATINUM):getWeight(), ItemType(EM.CRYSTAL):getWeight()
	if not t.check(GW == 10 and PW == 10 and CW == 10, string.format("every coin weighs 0.10 oz (gold %d, platinum %d, crystal %d): the cases' numbers rest on it", GW, PW, CW)) then
		return t.done()
	end

	local function fresh(free)
		local tester = EM.tester()
		EM.clear(tester, spot)
		EM.setFree(tester, 100000)
		return tester
	end

	local function packed(case, tester, stacks, fill)
		local bp, why = EM.pack(tester, stacks, fill)
		t.check(bp ~= nil, case .. ": the backpack is set up" .. (bp and "" or " (" .. tostring(why) .. ")"))
		return bp
	end

	-- one payment case: setup() sets the tester up and answers nil to skip; pay(tester) pays and answers its result;
	-- expect = { result, carried, bank } after the payment, `price` the gold that must leave the tester in all
	local listening, before, case = nil, nil, nil
	local function payment(name, setup, pay, price, expect)
		return {
			function()
				case = nil
				local tester = fresh()
				if not setup(tester) then
					return
				end
				case = name
				listening = EM.send("noop") -- the client keeps the server's texts of the next second
				return 300
			end,
			function()
				if case ~= name then
					return
				end
				local tester = EM.tester()
				before = EM.money(tester, spot)
				local result = pay(tester)
				local after = EM.money(tester, spot)
				t.check(result == expect.result, string.format("%s: the payment answers %s (%s)", name, tostring(expect.result), tostring(result)))
				t.check(after.total == before.total - price, string.format("%s: exactly %d gold left the tester in all (%s -> %s)", name, price, EM.describe(before), EM.describe(after)))
				t.check(after.floor == 0, name .. ": nothing lies on the square (" .. after.floor .. ")")
				t.check(after.carried == expect.carried and after.bank == expect.bank, string.format("%s: carried %d and bank %d (%d and %d)", name, expect.carried, expect.bank, after.carried, after.bank))
				return 1500
			end,
			function()
				if case ~= name then
					return
				end
				local texts = EM.textsOf(listening) or {}
				local bankGain = expect.bank - (expect.deposit or 0)
				-- one message per payment whose change reached the bank (B8 pays twice)
				local amounts = expect.bankTexts or (bankGain > 0 and { bankGain } or {})
				if #amounts > 0 then
					local wanted = {}
					for _, amount in ipairs(amounts) do
						local text = EM.bankText(amount)
						wanted[text] = (wanted[text] or 0) + 1
					end
					for text, count in pairs(wanted) do
						local seen = 0
						for _, got in ipairs(texts) do
							if got == text then
								seen = seen + 1
							end
						end
						t.check(seen == count, string.format("%s: the player reads \"%s\" %d time(s) (%d: %s)", name, text, count, seen, table.concat(texts, " | ")))
					end
				else
					local none = true
					for _, text in ipairs(texts) do
						if text:find("transferred to your bank", 1, true) then
							none = false
						end
					end
					t.check(none, name .. ": no bank message (" .. table.concat(texts, " | ") .. ")")
				end
			end,
		}
	end

	local function removeMoney(amount)
		return function(tester)
			return tester:removeMoney(amount, 0, false)
		end
	end

	local steps = {}
	local function add(list)
		for _, step in ipairs(list) do
			steps[#steps + 1] = step
		end
	end

	-- B1, quest lane 2's probe: one crystal coin, 10.00 oz free, 950 paid: 90 platinum coins fit, 50 gold coins do not
	add(payment("B1", function(tester)
		if not packed("B1", tester, { { EM.CRYSTAL, 1 } }, 1) then
			return false
		end
		return EM.setFree(tester, 1000) == 1000
	end, removeMoney(950), 950, { result = true, carried = 9000, bank = 50 }))
	-- B2: nothing has room (a full backpack; the crystal stack of 2 keeps its slot): all the change to the bank
	add(payment("B2", function(tester)
		return packed("B2", tester, { { EM.CRYSTAL, 2 } }, 20) ~= nil
	end, removeMoney(950), 950, { result = true, carried = 10000, bank = 9050 }))
	-- B3: no capacity for the change: all of it to the bank
	add(payment("B3", function(tester)
		if not packed("B3", tester, { { EM.CRYSTAL, 1 } }, 1) then
			return false
		end
		return EM.setFree(tester, 0) == 0
	end, removeMoney(950), 950, { result = true, carried = 0, bank = 9050 }))
	-- B4: all of it fits: all in the bags, no bank message
	add(payment("B4", function(tester)
		return packed("B4", tester, { { EM.CRYSTAL, 1 } }, 1) ~= nil
	end, removeMoney(950), 950, { result = true, carried = 9050, bank = 0 }))
	-- B5: capacity for the change only once the crystal coin is taken (13.90 oz free, the change weighs 14.00): the coin
	-- is taken before the change is given, so all of it fits
	add(payment("B5", function(tester)
		if not packed("B5", tester, { { EM.CRYSTAL, 1 } }, 1) then
			return false
		end
		return EM.setFree(tester, 90 * PW + 50 * GW - CW) == 1390
	end, removeMoney(950), 950, { result = true, carried = 9050, bank = 0 }))
	-- B5b: one unit less: the platinum coins fit, the gold coins go to the bank
	add(payment("B5b", function(tester)
		if not packed("B5b", tester, { { EM.CRYSTAL, 1 } }, 1) then
			return false
		end
		return EM.setFree(tester, 90 * PW + 50 * GW - CW - 1) == 1389
	end, removeMoney(950), 950, { result = true, carried = 9000, bank = 50 }))
	-- B6: a full backpack whose platinum stack (95) is paid away first: the change's platinum takes its slot, the gold
	-- coins have no room (the payment's old second call merged into the first call's new stack and destroyed 80 coins)
	add(payment("B6", function(tester)
		return packed("B6", tester, { { EM.PLATINUM, 95 }, { EM.CRYSTAL, 2 } }, 20) ~= nil
	end, removeMoney(10450), 10450, { result = true, carried = 19000, bank = 50 }))
	-- B7: Bank.deposit (removeMoney, then the bank credited): the deposit and the change that does not fit both reach
	-- the bank
	add(payment("B7", function(tester)
		if not packed("B7", tester, { { EM.CRYSTAL, 1 } }, 1) then
			return false
		end
		return EM.setFree(tester, 1000) == 1000
	end, function(tester)
		return Bank.deposit(tester, 950)
	end, 0, { result = true, carried = 9000, bank = 1000, deposit = 950 }))
	-- B8: two payments in one tick: 950 from the crystal stack, then 950 from the platinum change of the first
	add(payment("B8", function(tester)
		if not packed("B8", tester, { { EM.CRYSTAL, 2 } }, 1) then
			return false
		end
		return EM.setFree(tester, 1000) == 1000
	end, function(tester)
		return tester:removeMoney(950, 0, false) and tester:removeMoney(950, 0, false)
	end, 1900, { result = true, carried = 18000, bank = 100, bankTexts = { 50, 50 } }))
	-- B10: the bank pays the part the coins do not (5 platinum coins carried, 1,000 in the bank, 1,200 paid): no change,
	-- no bank message
	add(payment("B10", function(tester)
		if not packed("B10", tester, { { EM.PLATINUM, 5 } }, 1) then
			return false
		end
		tester:setBankBalance(1000)
		return tester:getBankBalance() == 1000
	end, function(tester)
		return tester:removeMoney(1200, 0, true)
	end, 1200, { result = true, carried = 0, bank = 300, bankTexts = {} }))
	-- B11: one gold coin short (949 carried, 950 paid without the bank): refused, nothing changes
	add(payment("B11", function(tester)
		return packed("B11", tester, { { EM.PLATINUM, 9 }, { EM.GOLD, 49 } }, 2) ~= nil
	end, removeMoney(950), 0, { result = false, carried = 949, bank = 0, bankTexts = {} }))
	-- B12: a change of one gold coin with no room for it (a full backpack whose stack of 2 platinum coins keeps its slot, 99
	-- paid): the coin goes to the bank, and the message says "coin" (m02's review)
	add(payment("B12", function(tester)
		return packed("B12", tester, { { EM.PLATINUM, 2 } }, 20) ~= nil
	end, removeMoney(99), 99, { result = true, carried = 100, bank = 1 }))

	-- B9: an NPC purchase through the client's buy packet (0x7A: Game::playerBuyItem, the NPC's Lua onBuyItem, npc:sellItem,
	-- which adds the rune first and then pays): one crystal coin pays a blank rune of 10 gold; the 99 platinum coins of the
	-- change fit, the 90 gold coins do not (room for 45 by capacity, and a stack goes in whole or not at all)
	local npc, npcHome, runeWeight, buyN
	steps[#steps + 1] = function()
		case = nil
		npc = Npc(SHOP_NPC)
		if not t.check(npc ~= nil, "B9: " .. SHOP_NPC .. " is in the world") then
			return
		end
		npcHome = npc:getPosition()
		local tester = fresh()
		local beside = EM.freeBeside(npcHome)
		if not t.check(beside ~= nil, "B9: a free square beside " .. SHOP_NPC) then
			return
		end
		tester:teleportTo(beside)
		if not t.check(tester:getPosition() == beside, "B9: the tester stands beside " .. SHOP_NPC .. " " .. beside:toString()) then
			return
		end
		if not packed("B9", tester, { { EM.CRYSTAL, 1 } }, 1) then
			return
		end
		runeWeight = ItemType(RUNE):getWeight()
		local free = runeWeight + 99 * PW + 45 * GW - CW
		if not t.check(EM.setFree(tester, free) == free, "B9: free capacity for the rune, 99 platinum and 45 gold coins once the crystal coin is taken (" .. free .. ")") then
			return
		end
		npc:setMoveLocked(true)
		if not t.check(npc:openShopWindow(tester), "B9: " .. SHOP_NPC .. "'s shop window is open for the tester") then
			return
		end
		case = "B9"
		before = EM.money(tester, beside)
		buyN = EM.send("npcbuy", { id = RUNE, count = 1, amount = 1 })
		return 1600
	end
	steps[#steps + 1] = function()
		if case ~= "B9" then
			return
		end
		local tester = EM.tester()
		local here = tester:getPosition()
		local after = EM.money(tester, here)
		local texts = EM.textsOf(buyN) or {}
		t.check(EM.count(tester, RUNE) == 1, "B9: the blank rune is in the tester's backpack (" .. EM.count(tester, RUNE) .. ")")
		t.check(after.total == before.total - RUNE_PRICE, string.format("B9: exactly %d gold left the tester in all (%s -> %s)", RUNE_PRICE, EM.describe(before), EM.describe(after)))
		t.check(after.floor == 0, "B9: nothing lies on the square (" .. after.floor .. ")")
		t.check(after.carried == 9900 and after.bank == 90, string.format("B9: 99 platinum coins carried and 90 gold coins in the bank (carried %d, bank %d)", after.carried, after.bank))
		t.check(EM.hasText(texts, EM.bankText(90)), "B9: the player reads \"" .. EM.bankText(90) .. "\" (" .. table.concat(texts, " | ") .. ")")
		-- back to the quiet square, the shop closed, the NPC free again; the state the relog checks
		npc:closeShopWindow(tester)
		npc:setMoveLocked(false)
		tester:teleportTo(spot)
		local state = assert(io.open(STATE, "w"))
		state:write(string.format("carried=%d\nbank=%d\nrunes=%d\n", tester:getMoney(), tester:getBankBalance(), EM.count(tester, RUNE)))
		state:close()
		t.check(tester:getPosition() == spot, "B9: the tester is back on the quiet square, its state kept for the relog (carried 9900, bank 90, the rune)")
	end
	-- the end: the client logs the tester out (its save); em02_relog checks what the save kept
	steps[#steps + 1] = function()
		local tester = EM.tester()
		if tester then
			tester:setCapacity(base)
		end
		if npc and not npc:isRemoved() then
			npc:setMoveLocked(false)
		end
		EM.send("quit")
		t.done()
	end
	EM.run(t, steps, 400)
end
