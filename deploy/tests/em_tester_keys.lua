-- Part of deploy/tests/em_gold.ps1 and em_trade.ps1 (engine chat M, 2026-10-14; lesson L06): removes the throwaway
-- testers' key-value keys through the engine ("Gold Tester", "Trade Tester": those in the database), after their logout
-- and before em_tester.php deletes the characters. A running server keeps a logged-out player's keys in its cache and
-- writes the whole cache at the next save, so rows deleted only in the database come back as orphans (playtest chat C's
-- eq_tester_keys.lua, finding (158)). Run only through the runners.
local NAMES = { "Gold Tester", "Trade Tester" }

return function(t)
	local found = 0
	for _, name in ipairs(NAMES) do
		local id
		local query = db.storeQuery("SELECT `id` FROM `players` WHERE `name` = " .. db.escapeString(name))
		if query then
			id = Result.getNumber(query, "id")
			Result.free(query)
		end
		if id and id > 0 then
			found = found + 1
			if t.check(Player(name) == nil, name .. " is offline (logged out by the runner's client)") then
				local prefix = "player." .. id .. "."
				local keys = kv.keys(prefix)
				for _, key in ipairs(keys) do
					kv.remove(prefix .. key)
				end
				t.check(#kv.keys(prefix) == 0, string.format("%s: its %d keys removed through the engine (player.%d.*)", name, #keys, id))
			end
		end
	end
	t.check(found > 0, "a tester's character is in the database (" .. found .. ")")
	t.done()
end
