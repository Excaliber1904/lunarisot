-- run.ps1 -Server 2 -Seconds 60 j01_transaction_lock
-- Engine chat J (2026-10-05), `j01-transaction-lock` (LAUNCH-PLAN Phase 2 row "Astra 02 X-02"): Canary's
-- Database::beginTransaction sent "BEGIN" and only then took the connection's lock, so a query from another thread (the
-- thread pool shares the one connection) could run between the two, inside the transaction, and be committed or rolled
-- back with it. This test races async inserts (thread pool) against the god's save (a transaction on the dispatcher):
-- each insert records @@in_transaction, which is 1 only when it ran inside another transaction. With j01 it is always 0
-- (the lock is held from before "BEGIN" to the commit); every insert must arrive. The table is dropped at the end.
local ROUNDS, PER_ROUND = 150, 6

local function count(where)
	local result = db.storeQuery("SELECT COUNT(*) AS `n` FROM `j01_race`" .. (where or ""))
	if not result then
		return -1
	end
	local n = Result.getNumber(result, "n")
	Result.free(result)
	return n
end

return function(t)
	local god = t.player
	if not t.check(db.query("CREATE TABLE IF NOT EXISTS `j01_race` (`id` INT NOT NULL AUTO_INCREMENT PRIMARY KEY, `round` INT NOT NULL, `in_trx` INT NOT NULL) ENGINE=InnoDB"), "the test table exists") then
		return t.done()
	end
	db.query("TRUNCATE TABLE `j01_race`")
	local probe = db.storeQuery("SELECT @@in_transaction AS `v`")
	if not t.check(probe ~= nil, "the database knows @@in_transaction") then
		db.query("DROP TABLE `j01_race`")
		return t.done()
	end
	Result.free(probe)

	local sent, saves = 0, 0
	local started = os.clock() -- (systemTime() stands still inside one Lua call)
	for round = 1, ROUNDS do
		for _ = 1, PER_ROUND do
			db.asyncQuery(string.format("INSERT INTO `j01_race` (`round`, `in_trx`) VALUES (%d, @@in_transaction)", round))
			sent = sent + 1
		end
		if god:save() then
			saves = saves + 1
		end
	end
	t.log(string.format("%d async inserts raced against %d saves of the god (%d ms)", sent, saves, math.floor((os.clock() - started) * 1000)))
	t.check(saves == ROUNDS, "every save of the god went through (" .. saves .. " of " .. ROUNDS .. ")")

	local tries = 0
	local function finish(t)
		local arrived = count()
		tries = tries + 1
		if arrived < sent and tries < 10 then
			return t.after(1000, finish)
		end
		local inside = count(" WHERE `in_trx` <> 0")
		t.check(arrived == sent, string.format("every async insert arrived (%d of %d)", arrived, sent))
		t.check(inside == 0, string.format("no async insert ran inside the god's save transaction (%d did)", inside))
		db.query("DROP TABLE `j01_race`")
		t.done()
	end
	t.after(2000, finish)
end
