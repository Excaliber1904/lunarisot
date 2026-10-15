-- run.ps1 -Server 2 -Seconds 15 em13_kv_prefix (engine-suite.ps1)
-- Engine chat M, m13 (engine chat J's finding (47), 2026-10-15; deploy/ENGINE-NEXT-CHAT-PROMPT.md part B4): a scope's
-- keys() read the database's keys with `key_name LIKE '<prefix>%'` (KVSQL::loadPrefix), the prefix as it was: its "_"
-- matched any letter, its "%" any text, a "\" was taken as LIKE's escape, and the table compares without case; and the
-- prefix was taken out of each key wherever it stood (replaceString), not only at its start. The test writes rows
-- straight into kv_store (keys() reads only their names, and loads no value into memory) and asks the scopes' keys():
--   P1: "_" in a scope: another scope's key, a letter different there, is not listed;
--   P2: "%" in a scope: another scope's key, more letters there, is not listed;
--   P3: "\" in a scope: its own key is listed;
--   P4: a key whose name holds its scope's prefix twice keeps the second;
--   P5: another scope's key whose name differs only in case is not listed;
--   P6: a scope without such letters lists its keys as before;
--   P7 (m13's review): "!" in a scope (m13's own escape letter): its own key is listed;
--   P8 (m13's review): MariaDB reads the new query's rows by the primary key (EXPLAIN: a range of PRIMARY), not the
--       whole table: keys() runs in every player's save (WeaponProficiency::saveAll).
-- On the engine before m13 (exe 584BCA4B) P1-P5 fail and P6 passes (P7 and P8 came after that run: they check m13's own
-- escape letter and query); on m13's build (FDC787D6) all pass. Server 2 only. No [error] line.
-- The rows are deleted at the start and at the end.
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/k_kv_lib.lua")

local ROWS = {
	"lunaris_m13_a.k1", -- P1: the scope's own key
	"lunaris_m13xa.k2", -- P1: "_" would take it
	"lunaris%m13p.k3", -- P2: the scope's own key
	"lunarisZZm13p.k4", -- P2: "%" would take it
	"lunaris\\m13b.k5", -- P3: its scope holds a "\"
	"lunaris-m13-twice.lunaris-m13-twice.k6", -- P4
	"lunaris-m13-case.k9a", -- P5: the scope's own key
	"LUNARIS-M13-CASE.k9", -- P5: another scope's key, the table compares without case
	"lunaris-m13-plain.k7", -- P6
	"lunaris-m13-plain.sub.k8", -- P6
	"lunaris!m13c.k10", -- P7: its scope holds a "!"
}

local function inList()
	local names = {}
	for i, name in ipairs(ROWS) do
		names[i] = db.escapeString(name)
	end
	return "(" .. table.concat(names, ", ") .. ")"
end

local function deleteRows()
	return db.query("DELETE FROM `kv_store` WHERE `key_name` IN " .. inList())
end

local function rowsLeft()
	return KTest.count("SELECT COUNT(*) AS `n` FROM `kv_store` WHERE `key_name` IN " .. inList())
end

-- a scope's keys() as one sorted line
local function keysOf(scope)
	local list = kv.scoped(scope):keys()
	table.sort(list)
	return table.concat(list, " ")
end

return function(t)
	if not KTest.onServer2(t) then
		return t.done()
	end
	deleteRows()
	local values = {}
	for i, name in ipairs(ROWS) do
		values[i] = "(" .. db.escapeString(name) .. ", 0, '')"
	end
	local written = db.query("INSERT INTO `kv_store` (`key_name`, `timestamp`, `value`) VALUES " .. table.concat(values, ", "))
	if not t.check(written and rowsLeft() == #ROWS, "the test rows are in kv_store") then
		deleteRows()
		return t.done()
	end

	local ok, err = pcall(function()
		local got = keysOf("lunaris_m13_a")
		t.check(got == "k1", 'P1: the scope "lunaris_m13_a" lists only its key: ' .. got)
		got = keysOf("lunaris%m13p")
		t.check(got == "k3", 'P2: the scope "lunaris%m13p" lists only its key: ' .. got)
		got = keysOf("lunaris\\m13b")
		t.check(got == "k5", 'P3: the scope "lunaris\\m13b" lists its key: ' .. got)
		got = keysOf("lunaris-m13-twice")
		t.check(got == "lunaris-m13-twice.k6", "P4: a key that holds its scope's prefix twice keeps the second: " .. got)
		got = keysOf("lunaris-m13-case")
		t.check(got == "k9a", "P5: the scope lists only its key, not one in capitals: " .. got)
		got = keysOf("lunaris-m13-plain")
		t.check(got == "k7 sub.k8", "P6: a plain scope lists its keys: " .. got)
		got = keysOf("lunaris!m13c")
		t.check(got == "k10", 'P7: the scope "lunaris!m13c" lists its key: ' .. got)
		-- P8: the query m13 sends (KVSQL::loadPrefix), for a scope every player's save reads
		local plan = db.storeQuery("EXPLAIN SELECT `key_name` FROM `kv_store` WHERE `key_name` LIKE " .. db.escapeString("player.1.weapon-proficiency.%") .. " ESCAPE '!'")
		local kind, key = "?", "?"
		if plan then
			kind, key = Result.getString(plan, "type"), Result.getString(plan, "key")
			Result.free(plan)
		end
		t.check(kind == "range" and key == "PRIMARY", string.format("P8: the database reads the rows by its primary key (EXPLAIN: type %s, key %s)", kind, key))
	end)
	t.check(ok, "the checks ran" .. (ok and "" or (": " .. tostring(err))))

	deleteRows()
	t.check(rowsLeft() == 0, "no test row is left")
	t.done()
end
