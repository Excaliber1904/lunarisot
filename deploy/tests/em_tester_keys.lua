-- Part of deploy/tests/em_gold.ps1 (engine chat M, 2026-10-14; lesson L06): removes the throwaway "Gold Tester"'s
-- key-value keys through the engine, after its logout and before em_tester.php deletes the character. A running server
-- keeps a logged-out player's keys in its cache and writes the whole cache at the next save, so rows deleted only in the
-- database come back as orphans (playtest chat C's eq_tester_keys.lua, finding (158)). Run only through the runner.
return function(t)
	if not t.check(Player("Gold Tester") == nil, "Gold Tester is offline (logged out by the runner's client)") then
		return t.done()
	end
	local id
	local query = db.storeQuery("SELECT `id` FROM `players` WHERE `name` = " .. db.escapeString("Gold Tester"))
	if query then
		id = Result.getNumber(query, "id")
		Result.free(query)
	end
	if not t.check(id ~= nil and id > 0, "the tester's character is in the database") then
		return t.done()
	end
	local prefix = "player." .. id .. "."
	local keys = kv.keys(prefix)
	for _, key in ipairs(keys) do
		kv.remove(prefix .. key)
	end
	t.check(#kv.keys(prefix) == 0, string.format("its %d keys removed through the engine (player.%d.*)", #keys, id))
	t.done()
end
