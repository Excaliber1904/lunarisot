-- Phase 3 (#3 B/C), after a restart of p3_daily_boosts.ps1: Canary loaded the pair we wrote (it keeps a row dated
-- today), whether the server save's pick (DailyBoosts.prepareNext) or, after p3_daily_boosts_missed, the start-up step's
-- own (D97: a start that missed the save no longer lets Canary pick), and start-up recorded it.
return function(t)
	local planned = tostring(KV.scoped("daily-boosts"):get("planned") or "")
	local day, creature, boss = planned:match("^(%d+)|([^|]*)|([^|]*)$")
	t.check(day == DailyBoosts.serverDay(), "a pick was planned for the server day (" .. planned .. ")")
	t.check(creature ~= nil and DailyBoosts.isCreatureCandidate(creature), "the planned creature passes the rules, attacking players included (" .. tostring(creature) .. ")")
	t.check(Game.getBoostedCreature() == creature, string.format("Canary boosted the planned creature: %s (planned %s)", Game.getBoostedCreature(), tostring(creature)))
	t.check(Game.getBoostedBoss() == boss, string.format("Canary boosted the planned boss: %s (planned %s)", Game.getBoostedBoss(), tostring(boss)))
	t.check(KV.scoped("daily-boosts"):get("recorded") == planned, "start-up handled the new pair (history, cooldown reset)")
	local h = DailyBoosts.history("creature")
	t.check(h[#h] == creature, "the creature joined the 30-day history")
	local mType = MonsterType(boss or "")
	local left = mType and db.storeQuery(string.format("SELECT COUNT(*) AS n FROM `kv_store` WHERE `key_name` LIKE 'player.%%.boss.cooldown.%d'", mType:raceId()))
	local n = left and Result.getNumber(left, "n")
	if left then
		Result.free(left)
	end
	t.check(n == 0, "every character's cooldown for " .. tostring(boss) .. " was reset (" .. tostring(n) .. " left)")
	t.done()
end
