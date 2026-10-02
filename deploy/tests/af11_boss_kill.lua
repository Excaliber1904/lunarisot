-- An Ancient Feud, one real boss kill end to end (D-AF5, deploy/LION-SANCTUM-DESIGN.md): Bot Tester 1, on the boss
-- step, walks onto Yirkas Blue Scales' slab (it reads as level 250 for that step only), lands in the boss room and the
-- boss the slab created dies in the same tick by the bot's hand (addTarget first: reward participants come from the
-- boss's target list). The bot stays until the death is processed (the next dispatcher task; the boss has no health
-- left to act) and is brought home right after. Then: the reward chest holds Yirkas' egg, the bot takes it, and the
-- statue takes it with the other three items. Everything the kill changed is recorded first and put back: experience,
-- the bosstiary kill (storage 61305000 + race id), the boss cooldown, the reward (emptied: an empty one is never saved), the quest storages, the items, every
-- key-value entry; boss points and the Hall of Fame must not change (a first kill crosses no bosstiary step; test
-- accounts never count). Needs 1 bot (run.ps1 -Bots 1 -Seconds 20 af11_boss_kill).
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local AF = AncientFeud

local BOSS = { name = "Yirkas Blue Scales", item = 34102, from = Position(33123, 32240, 12), dir = DIRECTION_NORTH, room = Position(33154, 32246, 12), area = Position(33157, 32251, 12) }
local SANCTUM = "data-otservbr-global/scripts/quests/grimvale/ancient_feud_sanctum.lua"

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

	-- everything the kill may change
	bot:save()
	local rec = { exp = bot:getExperience(), level = bot:getLevel(), storages = {}, items = AFT.snapshot(bot), kills = bot:getStorageValue(killKey), rewards = {}, kv = kvState(bot), stamina = bot:getStamina(), soul = bot:getSoul() }
	for _, key in ipairs(AFT.KEYS) do
		rec.storages[key] = bot:getStorageValue(key)
	end
	for _, id in ipairs(bot:getRewardList()) do
		rec.rewards[id] = true
	end
	rec.rewardRows = count("SELECT COUNT(*) AS `n` FROM `player_rewards` WHERE `player_id` = " .. bot:getGuid())
	rec.bossPoints = count("SELECT `boss_points` AS `n` FROM `players` WHERE `id` = " .. bot:getGuid())
	rec.hof = count("SELECT COUNT(*) AS `n` FROM `lunaris_hof_kills`")
	local killsBefore = math.max(rec.kills, 0)
	-- the bossRaceId() getter returns the bosstiary rarity (an engine quirk), raceId() the race
	t.check(mType:bossRaceId() == RARITY_ARCHFOE and raceId == 1982 and not table.contains({ 5, 20, 60 }, killsBefore + 1), string.format("Yirkas Blue Scales: race %d, archfoe; Bot Tester 1 has %d kills, the kill makes %d (steps at 5, 20, 60: none crossed)", raceId, killsBefore, killsBefore + 1))
	t.log(string.format("recorded: experience %d (level %d), %d rewards, boss points %d, Hall of Fame kills %d, %d key-value entries", rec.exp, rec.level, #bot:getRewardList(), rec.bossPoints, rec.hof, #(bot:kv():keys() or {})))

	-- the boss step
	AF.setStage(bot, AF.STAGE.STATUE)
	local realGetLevel = rawget(Player, "getLevel")
	rawset(Player, "getLevel", function(self)
		if self:getId() == botId then
			return 250
		end
		return realGetLevel(self)
	end)
	local ok, err = pcall(function()
		bot:addHealth(bot:getMaxHealth())
		bot:teleportTo(BOSS.from)
		bot:move(BOSS.dir)
	end)
	rawset(Player, "getLevel", realGetLevel)
	local landed = ok and bot:getPosition() == BOSS.room
	local boss
	for _, creature in ipairs(Game.getSpectators(BOSS.area, false, false, 8, 8, 10, 10)) do
		if creature:isMonster() and creature:getName() == BOSS.name then
			boss = creature
		end
	end
	if not t.check(landed and boss ~= nil, string.format("the slab took the bot into the boss room (%s) and created %s (%s)%s", tostring(landed), BOSS.name, tostring(boss ~= nil), ok and "" or (": " .. tostring(err)))) then
		bot:teleportTo(home)
		for key, value in pairs(rec.storages) do
			bot:setStorageValue(key, value)
		end
		bot:kv():remove("boss.cooldown." .. raceId)
		return t.done()
	end
	-- watch the reward roll's call to the quest rule (reward_chest.lua -> AncientFeud.addBossItem): did the roll already
	-- give the egg, or did the rule add it?
	local realAddBossItem, ruleSaw = AF.addBossItem, nil
	AF.addBossItem = function(monsterType, player, loot)
		local rolled = loot and loot[BOSS.item] and (loot[BOSS.item].count or 0) > 0
		local result = realAddBossItem(monsterType, player, loot)
		if player and player:getId() == botId then
			ruleSaw = rolled and "the roll itself gave it" or ((loot and loot[BOSS.item]) and "the quest rule added it (D-AF5)" or "neither")
		end
		return result
	end
	boss:addTarget(bot)
	doTargetCombatHealth(botId, boss, COMBAT_PHYSICALDAMAGE, -100000, -100000, CONST_ME_DRAWBLOOD)
	local hitDead = boss:getHealth() <= 0

	t.after(100, function(t)
		AF.addBossItem = realAddBossItem
		local bot = Player(botId)
		bot:teleportTo(home)
		bot:addHealth(bot:getMaxHealth())
		local gained = bot:getExperience() - rec.exp
		local alive = false
		for _, creature in ipairs(Game.getSpectators(BOSS.area, false, false, 8, 8, 10, 10)) do
			alive = alive or (creature:isMonster() and creature:getName() == BOSS.name)
		end
		t.check(hitDead and not alive and bot:getPosition() == home, string.format("%s died by the bot's hit; the bot is home again (%d experience gained)", BOSS.name, gained))

		-- the reward chest
		local new = {}
		for _, id in ipairs(bot:getRewardList()) do
			if not rec.rewards[id] then
				new[#new + 1] = id
			end
		end
		local reward = #new == 1 and bot:getReward(new[1], false)
		local contents = {}
		if reward then
			for _, item in ipairs(reward:getItems(true)) do
				contents[#contents + 1] = string.format("%dx %s (%d)", item:getCount(), item:getName(), item:getId())
			end
		end
		t.check(reward and reward:getItemCountById(BOSS.item) == 1 and ruleSaw ~= nil and ruleSaw ~= "neither", string.format("a new reward in the chest (%d), with Yirkas' egg (%s): %s", #new, tostring(ruleSaw), table.concat(contents, ", ")))
		t.check(bot:getBosstiaryKills(BOSS.name) == killsBefore + 1 and bot:getStorageValue(killKey) == killsBefore + 1, string.format("the bosstiary counts the kill: %d", bot:getBosstiaryKills(BOSS.name)))
		local cooldown = (bot:getBossCooldown(BOSS.name) or 0) - os.time()
		t.check(cooldown > 71900 and cooldown <= 72000, string.format("the cooldown from the slab: %d seconds", cooldown))

		-- the bot takes the egg out of the chest; the statue takes it with the other three
		local egg
		if reward then
			for _, item in ipairs(reward:getItems(true)) do
				if item:getId() == BOSS.item then
					egg = item
				end
			end
		end
		-- as a player drags it out of the chest: moved if Lua may, else the same item copied and removed from the reward
		local how = "not found"
		if egg then
			if egg:moveTo(bot:getSlotItem(CONST_SLOT_BACKPACK)) then
				how = "moved"
			else
				local copy = egg:clone()
				if copy and bot:getSlotItem(CONST_SLOT_BACKPACK):addItemEx(copy) == RETURNVALUE_NOERROR then
					egg:remove()
					how = "copied into the backpack and removed from the reward (Lua cannot move items out of a reward container)"
				end
			end
		end
		t.check(bot:getItemCount(BOSS.item) == 1 and reward:getItemCountById(BOSS.item) == 0, "the bot took Yirkas' egg out of the reward chest: " .. how)
		bot:addItem(34100, 1)
		bot:addItem(34101, 1)
		bot:addItem(34103, 1)
		local _, posHandlers = AFT.handlers(t, SANCTUM)
		local statueItem = Tile(AF.POS.statue):getItemById(34110)
		local cap = AFT.captureMessages(bot)
		posHandlers[string.format("%d,%d,%d", AF.POS.statue.x, AF.POS.statue.y, AF.POS.statue.z)].onUse(bot, statueItem, AF.POS.statue, statueItem, AF.POS.statue, false)
		cap.stop()
		local gone = bot:getItemCount(34100) + bot:getItemCount(34101) + bot:getItemCount(34102) + bot:getItemCount(34103) == 0
		t.check(gone and AF.stage(bot) == AF.STAGE.AUDIENCE and table.concat(cap.messages, " "):find(AF.MSG.STATUE_ITEMS, 1, true) ~= nil, "the statue takes the egg from the kill with the other three: \"" .. table.concat(cap.messages, " | ") .. "\", stage 11")

		-- everything back
		-- the test's reward: emptied (an empty reward is never saved; Lua removeReward reads the 64-bit reward id as
		-- 32 bits and cannot remove it)
		if reward then
			for _, item in ipairs(reward:getItems(false)) do
				item:remove()
			end
		end
		if gained > 0 then
			bot:removeExperience(gained, false)
		end
		bot:setStorageValue(killKey, rec.kills)
		for key, value in pairs(rec.storages) do
			bot:setStorageValue(key, value)
		end
		local fixed = AFT.restoreItems(bot, rec.items)
		bot:setStamina(rec.stamina)
		bot:addSoul(rec.soul - bot:getSoul())
		-- key-value entries: the boss cooldown and anything else the kill added or changed
		local now, kvFixed = kvState(bot), {}
		for key, value in pairs(now) do
			if rec.kv[key] == nil then
				bot:kv():remove(key)
				kvFixed[#kvFixed + 1] = "-" .. key
			elseif rec.kv[key] ~= value then
				kvFixed[#kvFixed + 1] = "~" .. key .. " (" .. rec.kv[key] .. " -> " .. value .. ")"
			end
		end
		t.log("put back: items " .. (fixed ~= "" and fixed or "none") .. "; key-value " .. (#kvFixed > 0 and table.concat(kvFixed, ", ") or "none"))
		local changed = {}
		for key, value in pairs(kvState(bot)) do
			if rec.kv[key] ~= value then
				changed[#changed + 1] = key
			end
		end
		for key in pairs(rec.kv) do
			if bot:kv():get(key) == nil then
				changed[#changed + 1] = key .. " (missing)"
			end
		end
		local rewardsBack = reward and reward:getSize() == 0
		t.check(bot:getExperience() == rec.exp and bot:getLevel() == rec.level and bot:getStorageValue(killKey) == rec.kills and rewardsBack and #changed == 0, string.format("Bot Tester 1 is back: experience %d, level %d, bosstiary %d, the test's reward empty (%s), key-value entries as before (%s)", bot:getExperience(), bot:getLevel(), bot:getStorageValue(killKey), tostring(rewardsBack), #changed == 0 and "yes" or table.concat(changed, ", ")))
		bot:save()
		t.check(count("SELECT `boss_points` AS `n` FROM `players` WHERE `id` = " .. bot:getGuid()) == rec.bossPoints and count("SELECT COUNT(*) AS `n` FROM `lunaris_hof_kills`") == rec.hof, string.format("boss points still %d, the Hall of Fame has no new kill (%d)", rec.bossPoints, rec.hof))
		local rewardRows = count("SELECT COUNT(*) AS `n` FROM `player_rewards` WHERE `player_id` = " .. bot:getGuid())
		t.check(rewardRows == rec.rewardRows, string.format("the saved reward chest has its %d rows from before (now %d)", rec.rewardRows, rewardRows))
		t.done()
	end)
end
