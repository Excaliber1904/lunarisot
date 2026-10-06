-- run.ps1 -Server 2 -Bots 3 -Seconds 30 j02_parallel_save
-- Engine chat J (2026-10-05), `j01-transaction-lock` + `j02-kv-saved-with-player`: the server save saves the online
-- players in parallel on the thread pool (one database connection): each player's save writes its own keys in its own
-- transaction, then the key-value store's write runs. Bot Tester 1-3 get 50 keys each, one of them removed again;
-- saveServer(); every key is in the database with the value memory holds, the removed ones are not, and a second
-- round of changes is there after another save. Test keys: player.<guid>.lunaris-j02-test.parallel.*, removed.
local N = 50

local function rowsLike(pattern)
	local result = db.storeQuery("SELECT COUNT(*) AS `n` FROM `kv_store` WHERE `key_name` LIKE " .. db.escapeString(pattern))
	if not result then
		return -1
	end
	local n = Result.getNumber(result, "n")
	Result.free(result)
	return n
end

return function(t)
	local bots = {}
	for i = 1, 3 do
		local bot = Player("Bot Tester " .. i)
		if bot then
			table.insert(bots, bot)
		end
	end
	if not t.check(#bots == 3, "Bot Tester 1-3 are online (" .. #bots .. ")") then
		return t.done()
	end

	local function setRound(value)
		for _, bot in ipairs(bots) do
			local kv = bot:kv():scoped("lunaris-j02-test"):scoped("parallel")
			for i = 1, N do
				kv:set("k" .. i, value + i)
			end
			kv:remove("k" .. N)
		end
	end

	local function checkRound(label, value)
		for _, bot in ipairs(bots) do
			local guid = bot:getGuid()
			local kv = KV.scoped("player"):scoped(tostring(guid)):scoped("lunaris-j02-test"):scoped("parallel")
			local rows = rowsLike("player." .. guid .. ".lunaris-j02-test.parallel.%")
			local good = 0
			for i = 1, N - 1 do
				-- (a forced load reads the database's value)
				if kv:get("k" .. i, true) == value + i then
					good = good + 1
				end
			end
			t.check(rows == N - 1 and good == N - 1, string.format("%s: %s has %d of %d keys in the database with their values (%d rows)", label, bot:getName(), good, N - 1, rows))
		end
	end

	setRound(1000)
	saveServer()
	checkRound("after the first server save", 1000)
	setRound(2000)
	saveServer()
	checkRound("after the second server save", 2000)

	for _, bot in ipairs(bots) do
		local kv = bot:kv():scoped("lunaris-j02-test"):scoped("parallel")
		for i = 1, N do
			kv:remove("k" .. i)
		end
	end
	saveServer()
	local left = 0
	for _, bot in ipairs(bots) do
		left = left + rowsLike("player." .. bot:getGuid() .. ".lunaris-j02-test.parallel.%")
	end
	t.check(left == 0, "the test keys are gone from the database after the third save (" .. left .. " left)")
	t.done()
end
