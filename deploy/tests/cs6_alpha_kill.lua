-- The Curse Spreads, one real alpha leader kill end to end (deploy/quests/the-curse-spreads.md, cs6, as af11): Bot
-- Tester 1, on the leaders' step, walks onto Sharpclaw's slab (33128,31971,9, from the square south of it), lands in
-- his room and the Sharpclaw the slab created dies in the same tick by the bot's hand (addTarget first: the reward
-- chest's participants come from the boss's target list). The bot stays until the death is processed and is brought
-- home right after. Then: Sharpclaw's bit is set (the reward chest called CurseSpreads.onAlphaKill). Everything the kill
-- changed is put back: experience, the bosstiary kill, the boss cooldown and every other key-value entry, the reward
-- (emptied), items, storages, stamina, soul; boss points and the Hall of Fame must not change. Needs 1 bot
-- (run.ps1 -Bots 1 -Seconds 20 cs6_alpha_kill).
local CS = CurseSpreads
local CST = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/cs_lib.lua")

local BOSS = { name = "Sharpclaw", from = Position(33128, 31972, 9), dir = DIRECTION_NORTH, room = Position(33121, 31998, 9), area = Position(33120, 32000, 9), bit = 4 }

local function serialize(v)
	if type(v) ~= "table" then
		return tostring(v)
	end
	local keys = {}
	for k in pairs(v) do
		keys[#keys + 1] = tostring(k)
	end
	table.sort(keys)
	local parts = {}
	for _, k in ipairs(keys) do
		local value = v[k]
		if value == nil then
			value = v[tonumber(k)]
		end
		parts[#parts + 1] = k .. "=" .. serialize(value)
	end
	return "{" .. table.concat(parts, ",") .. "}"
end

local function kvState(player)
	local state = {}
	for _, key in ipairs(player:kv():keys() or {}) do
		state[key] = serialize(player:kv():get(key))
	end
	return state
end

local function count(query)
	local resultId = db.storeQuery(query)
	local n = -1
	if resultId then
		n = Result.getNumber(resultId, "n")
		Result.free(resultId)
	end
	return n
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId, home = bot:getId(), bot:getPosition()
	local mType = MonsterType(BOSS.name)
	local raceId = mType:raceId()
	local killKey = 61305000 + raceId

	bot:save()
	local rec = CST.record(bot)
	rec.level, rec.kills, rec.rewards, rec.kv, rec.stamina, rec.soul = bot:getLevel(), bot:getStorageValue(killKey), {}, kvState(bot), bot:getStamina(), bot:getSoul()
	for _, id in ipairs(bot:getRewardList()) do
		rec.rewards[id] = true
	end
	rec.rewardRows = count("SELECT COUNT(*) AS `n` FROM `player_rewards` WHERE `player_id` = " .. bot:getGuid())
	rec.bossPoints = count("SELECT `boss_points` AS `n` FROM `players` WHERE `id` = " .. bot:getGuid())
	rec.hof = count("SELECT COUNT(*) AS `n` FROM `lunaris_hof_kills`")
	local killsBefore = math.max(rec.kills, 0)
	t.check(mType:bossRaceId() == RARITY_ARCHFOE and raceId == 1562 and not table.contains({ 5, 20, 60 }, killsBefore + 1), string.format("Sharpclaw: race %d, archfoe; Bot Tester 1 has %d kills, the kill makes %d (steps at 5, 20, 60: none crossed)", raceId, killsBefore, killsBefore + 1))

	CST.reset(bot)
	CS.setStage(bot, CS.STAGE.ALPHAS)
	local ok, err = pcall(function()
		bot:addHealth(bot:getMaxHealth())
		bot:teleportTo(BOSS.from)
		bot:move(BOSS.dir)
	end)
	local landed = ok and bot:getPosition() == BOSS.room
	local boss
	for _, creature in ipairs(Game.getSpectators(BOSS.area, false, false, 8, 8, 10, 10)) do
		if creature:isMonster() and creature:getName() == BOSS.name then
			boss = creature
		end
	end
	if not t.check(landed and boss ~= nil, string.format("the slab took the bot into Sharpclaw's room (%s) and created him (%s)%s", tostring(landed), tostring(boss ~= nil), ok and "" or (": " .. tostring(err)))) then
		bot:teleportTo(home)
		CST.restore(bot, rec)
		bot:kv():remove("boss.cooldown." .. raceId)
		return t.done()
	end
	boss:addTarget(bot)
	doTargetCombatHealth(botId, boss, COMBAT_PHYSICALDAMAGE, -100000, -100000, CONST_ME_DRAWBLOOD)
	local hitDead = boss:getHealth() <= 0

	t.after(100, function()
		local b = Player(botId)
		b:teleportTo(home)
		b:addHealth(b:getMaxHealth())
		t.check(hitDead and b:getPosition() == home, "Sharpclaw died by the bot's hit; the bot is home again")
		t.check(CS.hasBit(b:getStorageValue(CS.STORAGE.Alphas), BOSS.bit), "the reward chest counted Sharpclaw for the quest (bit 4)")

		-- everything back: the test's reward emptied (an empty reward is never saved)
		local reward
		for _, id in ipairs(b:getRewardList()) do
			if not rec.rewards[id] then
				reward = b:getReward(id, false)
			end
		end
		if reward then
			for _, item in ipairs(reward:getItems(false)) do
				item:remove()
			end
		end
		b:setStorageValue(killKey, rec.kills)
		local fixed = CST.restore(b, rec)
		b:setStamina(rec.stamina)
		b:addSoul(rec.soul - b:getSoul())
		for key, value in pairs(kvState(b)) do
			if rec.kv[key] == nil then
				b:kv():remove(key)
			end
		end
		local changed = {}
		for key, value in pairs(kvState(b)) do
			if rec.kv[key] ~= value then
				changed[#changed + 1] = key
			end
		end
		t.check(b:getExperience() == rec.exp and b:getLevel() == rec.level and b:getStorageValue(killKey) == rec.kills and (not reward or reward:getSize() == 0) and #changed == 0, string.format("Bot Tester 1 is back (%s): experience %d, level %d, bosstiary %d, key-value entries as before (%s)", fixed == "" and "nothing else to fix" or fixed, b:getExperience(), b:getLevel(), b:getStorageValue(killKey), #changed == 0 and "yes" or table.concat(changed, ", ")))
		b:save()
		t.check(count("SELECT `boss_points` AS `n` FROM `players` WHERE `id` = " .. b:getGuid()) == rec.bossPoints and count("SELECT COUNT(*) AS `n` FROM `lunaris_hof_kills`") == rec.hof, string.format("boss points still %d, the Hall of Fame has no new kill (%d)", rec.bossPoints, rec.hof))
		t.check(count("SELECT COUNT(*) AS `n` FROM `player_rewards` WHERE `player_id` = " .. b:getGuid()) == rec.rewardRows, "the saved reward chest has its rows from before")
		t.done()
	end)
end
