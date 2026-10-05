-- Astra 02 A-11: the store balance poll (data/scripts/globalevents/tibiaot_store_balance.lua) notices a ledger row that
-- became visible only after a look although it was written before it (the website's transaction committed late). It
-- read only the rows since its last look, so such a row was never seen: no "Lunari arrived" and an open store kept
-- the old balance. A fresh copy of the poll looks once, then a row dated a second before that look appears (as a late
-- commit would), the next look must report it once, and a third look must not report it again.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 20 p2_store_balance_window
return function(t)
	local p = Player("Bot Tester 1")
	if not t.check(p ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local accountId = p:getAccountId()
	local poll = t.capture("data/scripts/globalevents/tibiaot_store_balance.lua")[1]
	if not t.check(poll and poll.onThink, "loaded a fresh copy of the store balance poll") then
		return t.done()
	end

	local realSend = Player.sendTextMessage
	local heard = {}
	local function look()
		Player.sendTextMessage = function(pl, kind, text, ...)
			if pl:getId() == p:getId() and tostring(text):find("Lunari arrived from the website", 1, true) then
				heard[#heard + 1] = text
				return true
			end
			return realSend(pl, kind, text, ...)
		end
		local ok, err = pcall(poll.onThink, 20000)
		Player.sendTextMessage = realSend
		return ok, err
	end

	t.after(2100, function(t)
		local firstLook = os.time()
		local ok = look() -- nothing new yet
		heard = {}
		-- a row the website wrote a second before that look, visible only now
		db.query(string.format("INSERT INTO `lunaris_coin_ledger` (`account_id`, `coins`, `balance_after`, `reason`, `note`, `created_at`) VALUES (%d, 7, %d, 'purchase', 'p2_store_balance_window', %d)", accountId, p:getTibiaCoins(), firstLook - 1))
		t.after(1100, function(t)
			local ok2, err2 = look()
			t.check(ok and ok2 and #heard == 1 and heard[1]:find("^7 Lunari arrived"), string.format("the next look reports the late row once (%d message(s): %s)%s", #heard, tostring(heard[1]), ok2 and "" or (": " .. tostring(err2))))
			heard = {}
			look()
			t.check(#heard == 0, "a third look does not report it again")
			db.query("DELETE FROM `lunaris_coin_ledger` WHERE `account_id` = " .. accountId .. " AND `note` = 'p2_store_balance_window'")
			t.done()
		end)
	end)
end
