-- The Almanac of the Dark Orders, the reward rule (design 9, 10.6; test al7c_reward_rule of section 11): Almanac.
-- onBossReward as the reward chest calls it, with no real kill (a real kill writes Hall of Fame and cooldown records):
-- the hook's line in reward_chest.lua; another boss: nothing; a normal fight: no extra roll, stage 9 -> 10, the kill
-- counted once per fight, no achievement; a full-moon fight where every bound werehyaena was freed: one more roll of
-- her equipment lines only (the loot roll forced to hit: all nine equipment lines and nothing else), "Once in a Full
-- Moon", "Off the Leash", the full-moon kill counted; a fight with one bound werehyaena killed: no "Off the Leash".
-- The three achievements: ids 4001-4003, secret, with the design's points. The website's race row for her. Bot Tester 1
-- stays home (nothing here moves it). Needs 1 bot (run.ps1 -Bots 1 -Seconds 20 al7c_reward_rule).
local AL = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/al_lib.lua")
local A = Almanac
local S = A.STAGE
local NAME = A.BOSS.name
-- her nine equipment lines (design 8.6)
local EQUIPMENT = { 3324, 22060, 22085, 22086, 22087, 7424, 5741, 32619, 22062 }

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local record = AL.begin(bot)
	local realFight = A.fight
	local kvBefore = { kills = A.kv(bot):get("kills"), full = A.kv(bot):get("fullmoon-kills") }
	local had = {}
	for key, name in pairs(A.ACHIEVEMENT) do
		had[key] = bot:hasAchievement(name)
	end
	local realRandom = getLootRandom
	local function fakeFight(full, called, freed, killed)
		A.fight = { full = full, called = called, freed = freed, killed = killed, adds = {}, credited = {}, ring = {}, packs = {}, over = true, bossId = 0 }
		return A.fight
	end
	local function count(loot)
		local n, ids = 0, {}
		for id, entry in pairs(loot) do
			if entry.count and entry.count > 0 then
				n = n + 1
				ids[id] = true
			end
		end
		return n, ids
	end

	local ok, err = pcall(function()
		-- the hook in the reward chest
		local file = io.open(CORE_DIRECTORY .. "/scripts/systems/reward_chest.lua", "r")
		local text = file and file:read("*a") or ""
		if file then
			file:close()
		end
		t.check(text:find("pcall(Almanac.onBossReward, monsterType, player, playerLoot, lootFactor)", 1, true) ~= nil, "the reward chest calls Almanac.onBossReward after the loot roll")
		local mType = MonsterType(NAME)
		-- another boss: nothing
		A.setStage(bot, S.BINDING)
		fakeFight(true, 2, 2, 0)
		local loot = {}
		A.onBossReward(MonsterType("Grand Master Oberon"), bot, loot, 1)
		t.check(next(loot) == nil and A.stage(bot) == S.BINDING and not bot:hasAchievement(A.ACHIEVEMENT.FULL_MOON), "another boss: nothing (no roll, stage 9, no achievement)")
		-- a normal fight, a bound werehyaena killed
		local kills = A.kv(bot):get("kills") or 0
		fakeFight(false, 4, 3, 1)
		loot = {}
		A.onBossReward(mType, bot, loot, 1)
		t.check(next(loot) == nil, "a normal fight: no extra roll")
		t.check(A.stage(bot) == S.DESTROYED and (A.kv(bot):get("kills") or 0) == kills + 1, "stage 9 -> 10, one kill counted")
		t.check(not bot:hasAchievement(A.ACHIEVEMENT.FULL_MOON) and not bot:hasAchievement(A.ACHIEVEMENT.OFF_THE_LEASH) or had.FULL_MOON or had.OFF_THE_LEASH, "no achievement (no full moon; one bound werehyaena killed)")
		A.onBossReward(mType, bot, loot, 1)
		t.check((A.kv(bot):get("kills") or 0) == kills + 1, "the same fight again: counted once")
		-- a full-moon fight, every bound werehyaena freed; the loot roll forced to hit
		A.setStage(bot, S.BINDING)
		local fullKills = A.kv(bot):get("fullmoon-kills") or 0
		fakeFight(true, 6, 6, 0)
		loot = {}
		getLootRandom = function()
			return 0
		end
		local rolled = pcall(A.onBossReward, mType, bot, loot, 1)
		getLootRandom = realRandom
		local n, ids = count(loot)
		local all = true
		for _, id in ipairs(EQUIPMENT) do
			all = all and ids[id] == true
		end
		t.check(rolled and n == #EQUIPMENT and all, string.format("a full-moon fight: one more roll of her equipment lines only (%d items, all nine: %s)", n, tostring(all)))
		t.check(bot:hasAchievement(A.ACHIEVEMENT.FULL_MOON) and bot:hasAchievement(A.ACHIEVEMENT.OFF_THE_LEASH), "\"Once in a Full Moon\" and \"Off the Leash\" (six bound, six freed, none killed)")
		t.check((A.kv(bot):get("fullmoon-kills") or 0) == fullKills + 1 and A.stage(bot) == S.DESTROYED, "the full-moon kill counted, stage 10")
		-- the achievements as registered
		local want = { [4001] = { A.ACHIEVEMENT.BOUND, 2, 5 }, [4002] = { A.ACHIEVEMENT.FULL_MOON, 2, 4 }, [4003] = { A.ACHIEVEMENT.OFF_THE_LEASH, 1, 2 } }
		for id, w in pairs(want) do
			local info = Game.getAchievementInfoById(id)
			t.check(info ~= nil and info.name == w[1] and (info.secret == true or info.secret == 1) and info.grade == w[2] and info.points == w[3], string.format("achievement %d \"%s\": secret, grade %d, %d points", id, w[1], w[2], w[3]))
		end
		-- the website's list of races (written at startup)
		local resultId = db.storeQuery("SELECT `name`, `boss_class`, `reward_boss` FROM `lunaris_monster_races` WHERE `race_id` = " .. A.BOSS.race)
		local row = nil
		if resultId then
			row = { name = Result.getString(resultId, "name"), class = Result.getString(resultId, "boss_class"), reward = Result.getNumber(resultId, "reward_boss") }
			Result.free(resultId)
		end
		t.check(row ~= nil and row.name == NAME and row.class:lower() == "archfoe" and row.reward == 1, "the website's race list: 10001 Antirra Grayhound, archfoe, a reward boss")
	end)
	getLootRandom = realRandom
	t.check(ok, "no Lua error" .. (ok and "" or (": " .. tostring(err))))
	A.fight = realFight
	for key, name in pairs(A.ACHIEVEMENT) do
		if not had[key] and bot:hasAchievement(name) then
			bot:removeAchievement(name)
		end
	end
	local kv = A.kv(bot)
	if kvBefore.kills == nil then
		kv:remove("kills")
	else
		kv:set("kills", kvBefore.kills)
	end
	if kvBefore.full == nil then
		kv:remove("fullmoon-kills")
	else
		kv:set("fullmoon-kills", kvBefore.full)
	end
	local fixed = AL.finish(bot, record)
	t.log("put back: " .. (fixed == "" and "nothing to fix" or fixed))
	local same = true
	for key, name in pairs(A.ACHIEVEMENT) do
		same = same and bot:hasAchievement(name) == had[key]
	end
	t.check(same, "the bot's achievements as before")
	t.done()
end
