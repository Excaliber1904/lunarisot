-- Engine chat K (2026-10-07): shared helpers of the part A tests (`k01-kv-key-limits` .. `k04-kv-removed-keys`: a key the
-- database refuses never blocks a player's save; removed keys deleted in one statement and never sent again). Server 2
-- only (KTest.onServer2): k02's tests add triggers to its `kv_store` that act on their own test keys only (and drop them
-- again), and the tests save the whole server.
KTest = KTest or {}

-- server 2's database (deploy\tests\server2\setup-server2.ps1); run.ps1 without -Server 2 runs a test on server 1
KTest.SERVER2_DATABASE = "lunaris_test2"
function KTest.onServer2(t)
	local result = db.storeQuery("SELECT DATABASE() AS `d`")
	local name = result and Result.getString(result, "d") or "?"
	if result then
		Result.free(result)
	end
	return t.check(name == KTest.SERVER2_DATABASE, "the test runs on server 2 (database " .. name .. "; run.ps1 -Server 2)")
end

-- the first column `n` of a query, -1 when it returned nothing
function KTest.count(sql)
	local result = db.storeQuery(sql)
	if not result then
		return -1
	end
	local n = Result.getNumber(result, "n")
	Result.free(result)
	return n
end

function KTest.rows(key)
	return KTest.count("SELECT COUNT(*) AS `n` FROM `kv_store` WHERE `key_name` = " .. db.escapeString(key))
end

function KTest.rowsLike(pattern)
	return KTest.count("SELECT COUNT(*) AS `n` FROM `kv_store` WHERE `key_name` LIKE " .. db.escapeString(pattern))
end

-- the bank balance the database holds for a character (written by every save of it: proves a save went through)
function KTest.balanceInDb(guid)
	return KTest.count("SELECT `balance` AS `n` FROM `players` WHERE `id` = " .. guid)
end

-- a counter of this database session: Canary has one connection, shared by the saves and Lua (other threads' queries
-- count too, so tests compare against wide margins)
function KTest.status(name)
	local result = db.storeQuery("SHOW SESSION STATUS LIKE " .. db.escapeString(name))
	if not result then
		return -1
	end
	local n = tonumber(Result.getString(result, "Value")) or -1
	Result.free(result)
	return n
end

-- The test trigger: every key containing "lunaris-k02-test.refused" is refused with MariaDB's own "data too long" (1406,
-- what strict mode answers a key it can't hold); every key containing "lunaris-k02-test.full" with "the table is full"
-- (1114: an error that is no key's fault, like a full disk). No other key of anyone is touched.
KTest.TRIGGER = "lunaris_k02_refuse"
function KTest.addRefusingTrigger()
	db.query("DROP TRIGGER IF EXISTS `" .. KTest.TRIGGER .. "`")
	return db.query("CREATE TRIGGER `" .. KTest.TRIGGER .. "` BEFORE INSERT ON `kv_store` FOR EACH ROW BEGIN "
		.. "IF NEW.`key_name` LIKE '%lunaris-k02-test.refused%' THEN SIGNAL SQLSTATE '22001' SET MYSQL_ERRNO = 1406, MESSAGE_TEXT = 'lunaris k02 test: this key is refused'; END IF; "
		.. "IF NEW.`key_name` LIKE '%lunaris-k02-test.full%' THEN SIGNAL SQLSTATE 'HY000' SET MYSQL_ERRNO = 1114, MESSAGE_TEXT = 'lunaris k02 test: the table is full'; END IF; "
		.. "END")
end

function KTest.dropRefusingTrigger()
	return db.query("DROP TRIGGER IF EXISTS `" .. KTest.TRIGGER .. "`")
end

function KTest.triggerExists(name)
	return KTest.count("SELECT COUNT(*) AS `n` FROM `information_schema`.`TRIGGERS` WHERE `TRIGGER_SCHEMA` = DATABASE() AND `TRIGGER_NAME` = '" .. (name or KTest.TRIGGER) .. "'") == 1
end

-- a name that makes "<prefix><name>" exactly `length` characters long (ASCII)
function KTest.nameForLength(prefix, length, fill)
	return string.rep(fill or "a", length - #prefix)
end
