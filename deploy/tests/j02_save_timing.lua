-- run.ps1 -Server 2 -Bots 1 -Seconds 30 j02_save_timing
-- Engine chat J (2026-10-05), `j02-kv-saved-with-player`: what a player's save (the same function as its logout save)
-- costs before and after j02. Bot Tester 1: 20 saves with nothing changed; then 300 new keys, 300 changed, 300 removed,
-- one save each (j02 writes them; the exe before wrote none); then one server save. Times with os.clock() (wall time on
-- Windows; systemTime() stands still inside one Lua call). Test keys: player.<guid>.lunaris-j02-test.timing.*, removed.
local N = 300

local function timed(fn)
	local started = os.clock()
	local ok = fn()
	return (os.clock() - started) * 1000, ok
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local kv = bot:kv():scoped("lunaris-j02-test"):scoped("timing")

	local total = 0
	for _ = 1, 20 do
		total = total + timed(function()
			return bot:save()
		end)
	end
	t.log(string.format("a save with no key changed: %.2f ms (average of 20)", total / 20))

	for i = 1, N do
		kv:set("k" .. i, i)
	end
	local ms = timed(function()
		return bot:save()
	end)
	t.log(string.format("a save after %d new keys: %.2f ms", N, ms))

	for i = 1, N do
		kv:set("k" .. i, i + 1)
	end
	ms = timed(function()
		return bot:save()
	end)
	t.log(string.format("a save after %d changed keys: %.2f ms", N, ms))

	for i = 1, N do
		kv:remove("k" .. i)
	end
	ms = timed(function()
		return bot:save()
	end)
	t.log(string.format("a save after %d removed keys: %.2f ms", N, ms))

	ms = timed(function()
		saveServer()
		return true
	end)
	t.log(string.format("a server save: %.2f ms", ms))

	local result = db.storeQuery("SELECT COUNT(*) AS `n` FROM `kv_store` WHERE `key_name` LIKE " .. db.escapeString("player." .. bot:getGuid() .. ".lunaris-j02-test.%"))
	local left = result and Result.getNumber(result, "n") or -1
	if result then
		Result.free(result)
	end
	t.check(left == 0, "no test key left in the database (" .. left .. ")")
	t.done()
end
