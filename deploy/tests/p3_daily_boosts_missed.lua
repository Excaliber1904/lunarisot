-- D97 (owner, 2026-10-07), the start-up gap: makes the database look like a start that missed the server save (both
-- boost rows dated another day of the month, the last planned pick an old server day). p3_daily_boosts.ps1 then
-- restarts Canary and p3_daily_boosts_after checks that our start-up step (DailyBoosts.prepareStart, run from
-- data-otservbr-global/npc/tibiaot_daily_boosts_start.lua) picked by our rules and Canary kept that pick; before D97
-- Canary picked its own at such a start (any bestiary creature: the Horse on 3 Oct 2026). The runner also reads the
-- start's log. Nothing is put back: the restart's pick is the day's pair, as after a real missed save.
-- Server 2 only (R1, the beta readiness chat, 2026-10-15; RUNNER-GROUPING.md section 15): it re-dates the server's real
-- boosted pair (both rows, no WHERE); on another database it stops before any write.
return function(t)
	if configManager.getString(configKeys.MYSQL_DB) ~= "lunaris_test2" then
		t.check(false, "runs on server 2 only (database lunaris_test2, not " .. configManager.getString(configKeys.MYSQL_DB) .. "): nothing was written")
		return t.done()
	end
	local other = tonumber(os.date("%d")) % 28 + 1 -- a day of the month that is not today
	local creature, boss = Game.getBoostedCreature(), Game.getBoostedBoss()
	db.query(string.format("UPDATE `boosted_creature` SET `date` = '%d'", other))
	db.query(string.format("UPDATE `boosted_boss` SET `date` = '%d'", other))
	KV.scoped("daily-boosts"):set("planned", "20000101|" .. creature .. "|" .. boss)
	local dated = 0
	for _, tableName in ipairs({ "boosted_creature", "boosted_boss" }) do
		local resultId = db.storeQuery("SELECT `date` FROM `" .. tableName .. "`")
		if resultId then
			dated = dated + (Result.getNumber(resultId, "date") == other and 1 or 0)
			Result.free(resultId)
		end
	end
	t.check(dated == 2, string.format("both boost rows dated day %d, not today: Canary would pick its own at the next start", other))
	t.check(KV.scoped("daily-boosts"):get("planned") == "20000101|" .. creature .. "|" .. boss, "the last planned pick is an old server day (no save before the next start)")
	t.done()
end
