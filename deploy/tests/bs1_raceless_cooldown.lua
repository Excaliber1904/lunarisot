-- Raceless bosses keep their own cooldowns (C1 Almanac design finding 1, 2026-10-05): Player:get/setBossCooldown key a
-- boss without a Bosstiary race id by its name (boss.cooldown.<name>), a boss with a race id by the id as before
-- (boss.cooldown.<raceId>: the Bosstiary timer and daily_boosts.lua read it). BossLever:kvScope() gives the same key.
-- GOD's own cooldowns are used and put back exactly as they were (run.ps1 bs1_raceless_cooldown).
return function(t)
	local god = t.player

	-- two raceless reward bosses and one boss with a race id, found in the loaded monster types
	local raceless = {}
	for _, mType in pairs(Game.getMonsterTypes()) do
		if mType:raceId() == 0 and mType:isRewardBoss() then
			raceless[#raceless + 1] = mType:name()
		end
	end
	table.sort(raceless)
	if not t.check(#raceless >= 2, "at least two raceless reward bosses exist (" .. #raceless .. ")") then
		return t.done()
	end
	local a, b, raced = raceless[1], raceless[2], "Eradicator"
	t.check(MonsterType(raced):raceId() == 1226, raced .. " keeps its race id 1226")

	-- the keys
	t.check(Player.bossCooldownScope(a) == "boss.cooldown." .. toKey(a), a .. ": keyed by its name (" .. tostring(Player.bossCooldownScope(a)) .. ")")
	t.check(Player.bossCooldownScope(b) ~= Player.bossCooldownScope(a), "two raceless bosses get two keys")
	t.check(Player.bossCooldownScope(raced) == "boss.cooldown.1226", raced .. ": keyed by its race id as before")
	t.check(Player.bossCooldownScope(a) ~= "boss.cooldown.0", "no raceless boss uses boss.cooldown.0 any more")

	-- BossLever builds the same key (a lever object is not registered, only its method used)
	local lever = setmetatable({ name = a:lower() }, { __index = BossLever })
	t.check(lever:kvScope() == Player.bossCooldownScope(a), "BossLever:kvScope() matches Player's key")

	-- set and read back, with the old values saved first
	local kv = god:kv()
	local keys = { Player.bossCooldownScope(a), Player.bossCooldownScope(b), Player.bossCooldownScope(raced), "boss.cooldown.0" }
	local saved = {}
	for i, key in ipairs(keys) do
		saved[i] = kv:get(key)
	end

	local now = os.time()
	god:setBossCooldown(a, now + 3600)
	god:setBossCooldown(b, 0)
	god:setBossCooldown(raced, now + 7200)
	t.check(god:getBossCooldown(a) == now + 3600, a .. ": its cooldown is set")
	t.check(god:getBossCooldown(b) == 0, b .. ": untouched by " .. a .. "'s cooldown")
	t.check(god:canFightBoss(b) and not god:canFightBoss(a), "canFightBoss: " .. b .. " yes, " .. a .. " no")
	t.check(god:getBossCooldown(raced) == now + 7200, raced .. ": its race-id cooldown is set")
	t.check(kv:get("boss.cooldown.1226") == now + 7200, raced .. ": stored under boss.cooldown.1226 (the Bosstiary timer's key)")
	t.check(kv:get("boss.cooldown.0") == saved[4], "boss.cooldown.0 was not written")

	-- BossLever's player messages use the boss's own spelling (the source reads monsterName, not the lower-case name)
	local source = io.open(CORE_DIRECTORY .. "/libs/functions/boss_lever.lua", "r")
	local text = source and source:read("*a") or ""
	if source then
		source:close()
	end
	t.check(text:find('" to face " .. monsterName', 1, true) ~= nil, "the cooldown message names the boss as written")
	t.check(MonsterType(a).getName ~= nil, "MonsterType:getName exists (BossLever's monsterName uses it)")

	-- put every value back
	for i, key in ipairs(keys) do
		if saved[i] == nil then
			kv:remove(key)
		else
			kv:set(key, saved[i])
		end
	end
	god:sendBosstiaryCooldownTimer()
	t.check(kv:get(keys[1]) == saved[1] and kv:get(keys[3]) == saved[3], "GOD's cooldowns are back as they were")
	t.done()
end
