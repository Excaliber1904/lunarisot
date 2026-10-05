-- Astra 02 X-01 (engine fix h01-coins-one-step): a coin change the website makes while the game changes the same
-- balance is kept. The engine read the balance and wrote back an absolute number, so a website transaction open at
-- that moment (Lunari bought, a refund taking coins back, VIP bought with Lunari) was overwritten when it committed.
-- p2_coins_one_step_locker.php plays the website: it adds 100 Lunari to Bot Tester 1's account in a transaction it keeps
-- open for 1.5 s, twice; meanwhile the game takes 50 (round 1) and adds 30 (round 2). Both must end with the +100 kept.
-- The balance read before each change is the committed one (without the +100), so the check passes only when the
-- change really ran while the website held the row (if it ran after the commit, "before" would include the 100).
-- Run with deploy\tests\p2_coins_one_step.ps1 (it starts the locker). The server stands still while the row is locked:
-- that is the fix (the game waits for the website's commit instead of overwriting it).
local SIGNAL = "coins"

local function signal()
	local resultId = db.storeQuery("SELECT `value` FROM `tibiaot_test_signal` WHERE `name` = " .. db.escapeString(SIGNAL))
	local value = resultId and Result.getString(resultId, "value") or ""
	if resultId then
		Result.free(resultId)
	end
	return value
end

local function setSignal(value)
	db.query("REPLACE INTO `tibiaot_test_signal` (`name`, `value`) VALUES (" .. db.escapeString(SIGNAL) .. ", " .. db.escapeString(value) .. ")")
end

return function(t)
	local p = Player("Bot Tester 1")
	if not t.check(p ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local accountId = p:getAccountId()
	local original = p:getTibiaCoins()
	if original < 50 then
		p:addTibiaCoins(50 - original)
	end
	db.query("CREATE TABLE IF NOT EXISTS `tibiaot_test_signal` (`name` VARCHAR(32) NOT NULL, `value` VARCHAR(64) NOT NULL, PRIMARY KEY (`name`)) ENGINE=InnoDB")

	local function finish(t)
		setSignal("done")
		local coins = p:getTibiaCoins()
		if coins > original then
			p:removeTibiaCoins(coins - original)
		elseif coins < original then
			p:addTibiaCoins(original - coins)
		end
		t.check(p:getTibiaCoins() == original, "Bot Tester 1's Lunari are back to " .. original)
		db.query("DROP TABLE IF EXISTS `tibiaot_test_signal`")
		t.done()
	end

	-- every 100 ms, up to 20 s, until the locker says it holds the row
	local function whenLocked(t, want, tries, fn)
		if signal() == want then
			return fn(t)
		end
		if tries >= 200 then
			t.check(false, "the locker never held the row (" .. want .. "): is p2_coins_one_step_locker.php running?")
			return finish(t)
		end
		t.after(100, function(t)
			whenLocked(t, want, tries + 1, fn)
		end)
	end

	local function race(t, number, what, change, delta, after)
		setSignal("ready" .. number .. ":" .. accountId)
		whenLocked(t, "locked" .. number, 0, function(t)
			local before = p:getTibiaCoins() -- committed: without the locker's +100
			local ok = change()
			local now = p:getTibiaCoins()
			t.check(ok == true and now == before + 100 + delta, string.format("round %d: the website adds 100 while the game %s: %d -> %d (want %d)", number, what, before, now, before + 100 + delta))
			after(t)
		end)
	end

	race(t, 1, "takes 50", function()
		return p:removeTibiaCoins(50)
	end, -50, function(t)
		race(t, 2, "adds 30", function()
			return p:addTibiaCoins(30)
		end, 30, finish)
	end)
end
