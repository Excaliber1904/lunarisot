-- run.ps1 -Server 2 -Bots 1 -Seconds 20 j02_kv_logout_a ; then (no restart, no server save in between) run.ps1 -Server 2 -Seconds 20 j02_kv_logout_b
-- Engine chat J (2026-10-05), `j02-kv-saved-with-player` (LAUNCH-PLAN Quests finding (35)): a player's keys reach the
-- database with the player's own save (logout, player:save(), the server save's player saves) instead of waiting for
-- the server save's key-value write. Part a (Bot Tester 1 online): two keys under the bot, a player save writes both
-- (and not a global key); then one is removed and the other changed; the bot's client logs out after the run (its
-- real logout). Part b (bot offline): the database holds the changed value, the removed key's row is gone, the global
-- key is still not written (no server save ran in between). Test keys: player.<guid>.lunaris-j02-test.*,
-- lunaris-j02-test.sentinel; part b removes them.
J02 = J02 or {}

local function rows(key)
	local result = db.storeQuery("SELECT COUNT(*) AS `n` FROM `kv_store` WHERE `key_name` = " .. db.escapeString(key))
	if not result then
		return -1
	end
	local n = Result.getNumber(result, "n")
	Result.free(result)
	return n
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local guid = bot:getGuid()
	local prefix = "player." .. guid .. ".lunaris-j02-test."
	local kv = bot:kv():scoped("lunaris-j02-test")
	t.check(rows(prefix .. "kept") == 0 and rows(prefix .. "gone") == 0, "no test keys in the database before the test")

	local stamp = os.time()
	local accountId = bot:getAccountId()
	local accountKey = "account." .. accountId .. ".lunaris-j02-test"
	KV.scoped("lunaris-j02-test"):set("sentinel", stamp)
	kv:set("kept", 4242)
	kv:set("gone", 1)
	-- an account's key (none exist in the datapack today; the save takes "account.<id>.*" with the player)
	KV.scoped("account"):scoped(tostring(accountId)):set("lunaris-j02-test", 7)
	t.check(bot:save(), "the bot's save went through")
	t.check(rows(prefix .. "kept") == 1 and rows(prefix .. "gone") == 1, "a player save wrote the bot's two new keys at once")
	t.check(rows(accountKey) == 1, "and its account's key")
	t.check(rows("lunaris-j02-test.sentinel") == 0, "a player save writes no global key (they wait for the server save)")

	kv:remove("gone")
	kv:set("kept", 4343)
	t.check(kv:get("gone") == nil and kv:get("kept") == 4343, "in memory: gone removed, kept 4343")
	local listed = {}
	for _, key in ipairs(kv:keys() or {}) do
		listed[key] = true
	end
	t.check(listed.kept and not listed.gone, "keys() lists kept, not the removed gone (its row is still in the database until the next save)")
	J02.logout = { guid = guid, account = accountId, sentinel = stamp, at = os.time() }
	t.log("the bot's client logs out after this run; j02_kv_logout_b checks the database")
	t.done()
end
