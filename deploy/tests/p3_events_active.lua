-- Phase 3: the engine applies every event key LunarisOT's calendar uses. Run by p3_events_active.ps1, which starts
-- Canary with a test events.json whose events cover today (written in the calendar's own format: month/day/year,
-- server save to server save), then puts the real calendar back.
return function(t)
	t.check(SCHEDULE_EXP_RATE == 200, "exprate 200 reached the experience formula (" .. tostring(SCHEDULE_EXP_RATE) .. ")")
	t.check(SCHEDULE_SKILL_RATE == 200, "skillrate 200 reached the skill formula (" .. tostring(SCHEDULE_SKILL_RATE) .. ")")
	t.check(EventsScheduler.getSpawnMonsterSchedule() == 150, "spawnrate 150 reached the spawns (" .. tostring(EventsScheduler.getSpawnMonsterSchedule()) .. ")")
	local kv = KV.scoped("eventscheduler")
	t.check(kv:get("double-bestiary") == true, "doublebestiary is on")
	t.check(kv:get("double-bosstiary") == true, "doublebosstiary is on")
	t.check(kv:get("fast-exercise") == true, "fastexercise is on")
	t.check(kv:get("forge-chance") == 120, "forgechance 120 (forge success 50% -> 70%): " .. tostring(kv:get("forge-chance")))
	t.check(kv:get("boss-cooldown") == nil, "no boss cooldown event")
	t.check(SCHEDULE_LOOT_RATE == 100 and SCHEDULE_BOSS_LOOT_RATE == 100, "loot unchanged")
	t.done()
end
