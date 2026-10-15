DailyRewardSystem = {
	Developer = "Westwol, Marcosvf132",
	Version = "1.3",
	lastUpdate = "12/10/2020 - 20:30",
	ToDo = "Move this system to CPP",
}

local ServerPackets = {
	ShowDialog = 0xED, -- universal
	DailyRewardCollectionState = 0xDE, -- undone
	OpenRewardWall = 0xE2, -- Done
	CloseRewardWall = 0xE3, -- is it necessary?
	DailyRewardBasic = 0xE4, -- Done
	DailyRewardHistory = 0xE5, -- Done
	-- RestingAreaState = 0xA9 -- Moved to cpp
}

local ClientPackets = {
	OpenRewardWall = 0xD8,
	OpenRewardHistory = 0xD9,
	SelectReward = 0xDA,
	CollectionResource = 0x14,
	JokerResource = 0x15,
}

--[[-- Constants
Please do not edit any of the next constants:
	]]

--[[ Overall ]]
--
local DAILY_REWARD_COUNT = 7
local REWARD_FROM_SHRINE = 0
local REWARD_FROM_PANEL = 1

--[[ Bonuses ]]
--
local DAILY_REWARD_NONE = 1
local DAILY_REWARD_HP_REGENERATION = 2
local DAILY_REWARD_MP_REGENERATION = 3
local DAILY_REWARD_STAMINA_REGENERATION = 4
local DAILY_REWARD_DOUBLE_HP_REGENERATION = 5
local DAILY_REWARD_DOUBLE_MP_REGENERATION = 6
local DAILY_REWARD_SOUL_REGENERATION = 7

--[[ Reward Types ]]
--

-- Server Types
local DAILY_REWARD_TYPE_ITEM = 1
local DAILY_REWARD_TYPE_STORAGE = 2
local DAILY_REWARD_TYPE_PREY_REROLL = 3
local DAILY_REWARD_TYPE_XP_BOOST = 4
local DAILY_REWARD_TYPE_BUNDLE = 5 -- LunarisOT: fixed items, nothing to pick (day 5)

-- Client Types
local DAILY_REWARD_SYSTEM_SKIP = 1
local DAILY_REWARD_SYSTEM_TYPE_ONE = 1
local DAILY_REWARD_SYSTEM_TYPE_TWO = 2
local DAILY_REWARD_SYSTEM_TYPE_OTHER = 1
local DAILY_REWARD_SYSTEM_TYPE_PREY_REROLL = 2
local DAILY_REWARD_SYSTEM_TYPE_XP_BOOST = 3

--[[ Account Status ]]
--
local DAILY_REWARD_STATUS_FREE = 0
local DAILY_REWARD_STATUS_PREMIUM = 1

-- LunarisOT (chat D, 2026-10-15): the reward streak's states in the Reward Wall packet, as CipSoft's 15.11 client
-- numbers them (its DailyRewardStreakState; 0 already collected and 3 frozen are never sent here)
local DAILY_REWARD_STREAK_EXPIRED = 1
local DAILY_REWARD_STREAK_RUNNING = 2
local DAILY_REWARD_STREAK_NEVER_COLLECTED = 4

-- LunarisOT (the reward wall chat, 2026-10-07; owner D98 (2); TibiaWiki "Daily Reward System": the runes and potions
-- the vocation can use): the potions each vocation can drink by data/scripts/actions/items/potions.lua (the rules of
-- 15.11). Great mana potions (238) were missing for paladins and monks, strong mana potions (237) for knights.
local DailyRewardItems = {
	[0] = { 266, 268 }, -- God/no vocation character
	[VOCATION.BASE_ID.PALADIN] = { 266, 236, 268, 237, 238, 7642, 23374, 3203, 3161, 3178, 3153, 3197, 3149, 3164, 3200, 3192, 3188, 3190, 3189, 3191, 3158, 3152, 3180, 3173, 3176, 3195, 3175, 3155, 3202 },
	[VOCATION.BASE_ID.DRUID] = { 266, 268, 237, 238, 23373, 3203, 3161, 3178, 3153, 3197, 3149, 3164, 3200, 3192, 3188, 3190, 3189, 3156, 3191, 3158, 3152, 3180, 3173, 3176, 3195, 3175, 3155, 3202 },
	[VOCATION.BASE_ID.SORCERER] = { 266, 268, 237, 238, 23373, 3203, 3161, 3178, 3153, 3197, 3149, 3164, 3200, 3192, 3188, 3190, 3189, 3191, 3158, 3152, 3180, 3173, 3176, 3195, 3175, 3155, 3202 },
	[VOCATION.BASE_ID.KNIGHT] = { 266, 236, 239, 7643, 23375, 268, 237, 3203, 3161, 3178, 3153, 3197, 3149, 3164, 3200, 3192, 3188, 3190, 3189, 3191, 3158, 3152, 3180, 3173, 3176, 3195, 3175, 3155, 3202 },
	[VOCATION.BASE_ID.MONK] = { 266, 236, 268, 237, 238, 7642, 23374, 3203, 3161, 3178, 3153, 3197, 3149, 3164, 3200, 3192, 3188, 3190, 3189, 3191, 3158, 3152, 3180, 3173, 3176, 3195, 3175, 3155, 3202 },
}

DailyReward = {
	testMode = false,
	serverTimeThreshold = (25 * 60 * 60), -- Counting down 24hours from last server save

	storages = {
		-- Player
		currentDayStreak = 14897,
		nextRewardTime = 14899,
		collectionTokens = 14901,
		staminaBonus = 14902,
		jokerTokens = 14903,
		-- Global
		lastServerSave = 14110,
		avoidDouble = 13412,
		notifyReset = 13413,
		avoidDoubleJoker = 13414,
	},

	strikeBonuses = {
		-- day
		[1] = { text = "No bonus for first day" },
		[2] = { text = "Allow Hit Point Regeneration" },
		[3] = { text = "Allow Mana Regeneration" },
		[4] = { text = "Stamina Regeneration" },
		[5] = { text = "Double Hit Point Regeneration" },
		[6] = { text = "Double Mana Regeneration" },
		[7] = { text = "Soul Point Regeneration" }, -- LunarisOT: the name in real Tibia (owner D98 (2); it said "Soul Points")
	},

	rewards = {
		-- day
		[1] = {
			type = DAILY_REWARD_TYPE_ITEM,
			systemType = DAILY_REWARD_SYSTEM_TYPE_ONE,
			freeAccount = 5,
			premiumAccount = 10,
		},
		[2] = {
			type = DAILY_REWARD_TYPE_ITEM,
			systemType = DAILY_REWARD_SYSTEM_TYPE_ONE,
			freeAccount = 5,
			premiumAccount = 10,
		},
		[3] = {
			type = DAILY_REWARD_TYPE_PREY_REROLL,
			systemType = DAILY_REWARD_SYSTEM_TYPE_TWO,
			freeAccount = 1,
			premiumAccount = 3, -- LunarisOT: three since 2020 (tibia.com news 5739; owner D98 (2)); it was 2
		},
		[4] = {
			type = DAILY_REWARD_TYPE_ITEM,
			systemType = DAILY_REWARD_SYSTEM_TYPE_ONE,
			freeAccount = 10,
			premiumAccount = 20,
		},
		-- LunarisOT (the reward wall chat, 2026-10-07; owner D98 (2); TibiaWiki "Daily Reward System", "Temple Teleport
		-- Scroll"): a temporary gold converter of 100 charges, and for premium a temple teleport scroll too, both into the
		-- Store inbox. It gave Prey Wildcards, a copy of day 3.
		[5] = {
			type = DAILY_REWARD_TYPE_BUNDLE,
			systemType = DAILY_REWARD_SYSTEM_TYPE_TWO,
			freeAccount = { { itemId = 25719, charges = 100 } },
			premiumAccount = { { itemId = 25719, charges = 100 }, { itemId = 25718, charges = 1 } },
			expiresInDays = 7, -- LunarisOT: days 5 to 7 last 7 days (DailyReward.stampExpiry)
		},
		[6] = {
			type = DAILY_REWARD_TYPE_ITEM,
			systemType = DAILY_REWARD_SYSTEM_TYPE_ONE,
			items = { 28540, 28541, 28542, 28543, 28544, 28545, 44064, 50292 },
			freeAccount = 1,
			premiumAccount = 2,
			itemCharges = 50,
			expiresInDays = 7, -- LunarisOT
		},
		[7] = {
			type = DAILY_REWARD_TYPE_XP_BOOST,
			systemType = DAILY_REWARD_SYSTEM_TYPE_TWO,
			freeAccount = 10,
			premiumAccount = 30,
			expiresInDays = 7, -- LunarisOT: the minutes not used by then
		},
		-- Storage reward template
		--[[[5] = {
			type = DAILY_REWARD_TYPE_STORAGE,
			systemType = DAILY_REWARD_SYSTEM_TYPE_TWO,
			freeCount = 1,
			premiumCount = 2,
			freeAccount = {
				things = {
					[1] = {
						name = "task boost",
						id = 1, -- this number can't be repeated
						quantity = 1,
						storages = {
							{storageId = 23454, value = 1},
							{storageId = 45141, value = 2},
							{storageId = 45141, value = 3}
						}
					}
				}
			},
			premiumAccount = {
				things = {
					[1] = {
						name = "task boostss",
						id = 2, -- this number can't be repeated
						quantity = 1,
						storages = {
							{storageId = 23454, value = 1}
						}
					},
					[2] = {
						name = "another task boost",
						id = 3, -- this number can't be repeated
						quantity = 2,
						storages = {
							{storageId = 23454, value = 1},
							{storageId = 45141, value = 2},
							{storageId = 45141, value = 3}
						}
					}
				}
			}
		},]]
	},
}

function onRecvbyte(player, msg, byte)
	if byte == ClientPackets.OpenRewardWall then
		DailyReward.loadDailyReward(player:getId(), REWARD_FROM_PANEL)
	elseif byte == ClientPackets.OpenRewardHistory then
		player:sendRewardHistory()
	elseif byte == ClientPackets.SelectReward then
		player:selectDailyReward(msg)
	end
end

-- Core functions
DailyReward.insertHistory = function(playerId, dayStreak, description)
	return db.query(string.format("INSERT INTO `daily_reward_history`(`player_id`, `daystreak`, `timestamp`, `description`) VALUES (%s, %s, %s, %s)", playerId, dayStreak, os.time(), db.escapeString(description)))
end

DailyReward.retrieveHistoryEntries = function(playerId)
	local player = Player(playerId)
	if not player then
		return false
	end

	local entries = {}
	local resultId = db.storeQuery("SELECT * FROM `daily_reward_history` WHERE `player_id` = " .. player:getGuid() .. " ORDER BY `timestamp` DESC LIMIT 15;")
	if resultId then
		repeat
			local entry = {
				description = Result.getString(resultId, "description"),
				timestamp = Result.getNumber(resultId, "timestamp"),
				daystreak = Result.getNumber(resultId, "daystreak"),
			}
			table.insert(entries, entry)
		until not Result.next(resultId)
		Result.free(resultId)
	end
	return entries
end

DailyReward.loadDailyReward = function(playerId, target)
	local player = Player(playerId)
	if not player then
		return false
	end

	if target == REWARD_FROM_SHRINE then -- if you receive 0 (shrine) send 1
		target = 1
	else
		target = 0 -- if you receive 1 (panel) send 0
	end

	player:sendCollectionResource(ClientPackets.JokerResource, player:getJokerTokens())
	player:sendCollectionResource(ClientPackets.CollectionResource, player:getCollectionTokens())
	player:sendDailyReward()
	player:sendOpenRewardWall(target)
	player:sendDailyRewardCollectionState(DailyReward.isRewardTaken(player:getId()) and DAILY_REWARD_COLLECTED or DAILY_REWARD_NOTCOLLECTED)
	return true
end

DailyReward.pickedReward = function(playerId, missed)
	local player = Player(playerId)
	if not player then
		return false
	end

	-- LunarisOT (the reward wall chat, 2026-10-07; owner D98 (2); TibiaWiki "Daily Reward System", tibia.com news 5808):
	-- the missed cycles are settled here, at the claim: a joker for each keeps the streak going, and without enough the
	-- streak starts again at 1 and the jokers stay. (It was done at the login: the streak, and with it the resting area
	-- bonuses, went at once, and too few jokers were all wiped.) The reward lane goes on either way (TibiaWiki: missed
	-- days do not move it). The claim counts them before its items are handed over (Player.selectDailyReward), so
	-- nothing here can fail between the items and the claim's mark. The two texts are ours.
	missed = missed or DailyReward.missedCycles(player)
	local streak = player:getStreakLevel()
	if missed > 0 and player:getJokerTokens() >= missed then
		player:setJokerTokens(player:getJokerTokens() - missed)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("You used %d Daily Reward Joker%s to keep your reward streak.", missed, missed == 1 and "" or "s"))
		streak = streak + 1
	elseif missed > 0 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You did not claim your daily reward in time, so your reward streak starts again.")
		streak = 1
	else
		streak = streak + 1
	end

	-- Reset day streak to 0 when reaches last reward
	if player:getDayStreak() ~= 6 then
		player:setDayStreak(player:getDayStreak() + 1)
	else
		player:setDayStreak(0)
	end

	player:setStreakLevel(streak)
	player:setStorageValue(DailyReward.storages.avoidDouble, DailyReward.cycleStart())
	player:setDailyReward(DAILY_REWARD_COLLECTED)
	-- LunarisOT: the next save plus an hour (the login counts a missed day once a later save stored its time, five
	-- minutes after the scheduled one). The day's start plus 25 hours was the next save itself on the day the clocks
	-- go back, a day of 25 hours: the day before's claims counted as missed after that save.
	player:setNextRewardTime(GetScheduledNextServerSave() + 60 * 60)
	player:getPosition():sendMagicEffect(CONST_ME_FIREWORK_YELLOW)
	return true
end

DailyReward.isShrine = function(target)
	if target ~= 0 then
		return false
	end
	return true
end

-- LunarisOT (reward wall chat, 2026-10-07; the owner: as real Tibia): a free claim counts only next to a reward shrine.
-- Real Tibia (TibiaWiki "Daily Reward System"): the reward is collected at a Reward Shrine, or anywhere with an Instant
-- Reward Access. Only the client said which (its claim's first byte), so a modified client claimed for free anywhere.
DailyReward.shrineIds = { 25720, 25721, 25722, 25723, 25802, 25803 }

-- (the player on a protection zone square, as every shrine stands in one: temples, depots, houses; a house's shrine
-- only from inside that house: not through its wall)
DailyReward.isNextToShrine = function(player)
	local center = player:getPosition()
	local own = Tile(center)
	if not own or not own:hasFlag(TILESTATE_PROTECTIONZONE) then
		return false
	end
	local ownHouse = own:getHouse()
	for dx = -1, 1 do
		for dy = -1, 1 do
			local tile = Tile(Position(center.x + dx, center.y + dy, center.z))
			if tile then
				for _, id in ipairs(DailyReward.shrineIds) do
					if tile:getItemById(id) then
						local house = tile:getHouse()
						if not house or (ownHouse and ownHouse:getId() == house:getId()) then
							return true
						end
					end
				end
			end
		end
	end
	return false
end

-- LunarisOT (the reward wall chat, 2026-10-07; the adversarial review): the reward day starts at the scheduled server
-- save (globalServerSaveTime by the clock), and a claim counts until the next one: its mark at or after the start. The
-- day started at the later of that and the time the save stored (14110), but the save stores its own time, five
-- minutes after the scheduled one (its warnings come first), and "/closeserver save" any time: a claim made in between
-- no longer matched its mark and could be made again. (14110 stays for the login's boss timers, login.lua.)
DailyReward.cycleStart = function()
	return GetScheduledLastServerSave()
end

DailyReward.isRewardTaken = function(playerId)
	local player = Player(playerId)
	if not player then
		return false
	end
	return player:getStorageValue(DailyReward.storages.avoidDouble) >= DailyReward.cycleStart()
end

-- LunarisOT (the reward wall chat, 2026-10-07): the cycle a time belongs to, as a day number: the date of the scheduled
-- save that started it (taken at noon, so a change of daylight saving time never moves it)
DailyReward.cycleIndex = function(time)
	local d = os.date("*t", GetScheduledLastServerSave(time))
	return math.floor((os.time({ year = d.year, month = d.month, day = d.day, hour = 12 }) or 0) / 86400)
end

-- the cycles missed since the last claim (none before a first claim), less those the server crashed in. (A mark from
-- the first two days of 1970 is no claim: the os.time of Windows can't work out a date before the epoch in the local
-- time zone, and nothing writes such marks.)
DailyReward.missedCycles = function(player)
	local mark = player:getStorageValue(DailyReward.storages.avoidDouble)
	if mark <= 2 * 86400 then
		return 0
	end
	local last = DailyReward.cycleIndex(mark)
	local current = DailyReward.cycleIndex(os.time())
	local missed = current - last - 1
	if DailyReward.forgiven == nil then
		DailyReward.loadForgiven()
	end
	for _, cycle in ipairs(DailyReward.forgiven) do
		if cycle > last and cycle < current then
			missed = missed - 1
		end
	end
	return math.max(0, missed)
end

-- LunarisOT (owner D98 (2); TibiaWiki "Daily Reward System", tibia.com news 5808): one joker per character at the first
-- server save of each month, at most 3, counted at the login as the months whose first save came since the last one
-- (one came at the first login of a month, however many had passed); a character made this month gets its first at the
-- next month's. A count above 3 (none so far) is never lowered. The month is kept as year * 100 + month (the old mark
-- was the month's number alone, and stays until a joker is due: the mark changes when the old code changed it, at the
-- first login of a new month). The old code took the calendar's month, so between midnight and the first save of a
-- month its mark is already the new month's: that one counts as given too.
DailyReward.jokerMonthMark = function(date)
	return date.year * 100 + date.month
end

DailyReward.grantJokers = function(player)
	local S = DailyReward.storages
	local now = os.date("*t", DailyReward.cycleStart())
	local stored = player:getStorageValue(S.avoidDoubleJoker)
	local months = 0
	if stored > 100 then
		months = (now.year * 12 + now.month) - (math.floor(stored / 100) * 12 + stored % 100)
	elseif stored >= 1 and stored <= 12 then
		months = (stored == now.month or stored == os.date("*t", os.time()).month) and 0 or 1
	else
		-- no mark (a new character) or one no code writes: this month counts as given
		player:setStorageValue(S.avoidDoubleJoker, DailyReward.jokerMonthMark(now))
		return 0
	end
	if months > 0 then
		local jokers = player:getJokerTokens()
		if jokers < 3 then
			player:setJokerTokens(math.min(3, jokers + months))
		end
		player:setStorageValue(S.avoidDoubleJoker, DailyReward.jokerMonthMark(now))
	end
	return months
end

-- LunarisOT (owner D98 (2); TibiaWiki "Daily Reward System": in case of a server reset you do not lose your streak and
-- have the chance to keep it even after the next server save): a run that ends without a clean stop (a crash, a kill, a
-- stop whose save never finished) costs nobody a streak. Global storage 14111 holds the cycle the running server is in
-- (written at the start and when a new cycle begins while it runs), 14115 the run's id (its start time). A clean stop
-- puts that id into the global KV (daily-reward-grace.clean-stop), which reaches the database only with the stop's own
-- save, its last step. A start that finds the run before it not stopped cleanly forgives every cycle from the one that
-- run was in to its own; the last three are kept (14112-14114). globalevents/tibiaot_daily_reward_grace.lua calls
-- these at the start, every 5 minutes and at a clean stop; the list in memory (DailyReward.forgiven) is read again when
-- this file is loaded again (a test's dofile). (The first version kept a flag, 2 while running: no cycle that old.)
DailyReward.runningKey = 14111
DailyReward.runIdKey = 14115
DailyReward.graceKeys = { 14112, 14113, 14114 }

DailyReward.loadForgiven = function()
	local list = {}
	for _, key in ipairs(DailyReward.graceKeys) do
		local cycle = RetrieveGlobalStorage(key)
		if cycle > 1 then
			list[#list + 1] = cycle
		end
	end
	DailyReward.forgiven = list
end

DailyReward.onServerStart = function()
	local now = os.time()
	local current = DailyReward.cycleIndex(now)
	local lastCycle = RetrieveGlobalStorage(DailyReward.runningKey)
	local lastRun = RetrieveGlobalStorage(DailyReward.runIdKey)
	local cleanStop = kv.scoped("daily-reward-grace"):get("clean-stop")
	-- (a cycle index is a day number: 20000 and more since 2024; anything less is no run of this code)
	if lastCycle >= 20000 and lastCycle <= current and cleanStop ~= lastRun then
		local cycles = {}
		for cycle = math.max(lastCycle, current - #DailyReward.graceKeys + 1), current do
			cycles[#cycles + 1] = cycle
		end
		local forgiven = #cycles
		for _, key in ipairs(DailyReward.graceKeys) do
			local cycle = RetrieveGlobalStorage(key)
			if cycle > 1 then
				cycles[#cycles + 1] = cycle
			end
		end
		table.sort(cycles, function(a, b)
			return a > b
		end)
		local kept = {}
		for _, cycle in ipairs(cycles) do
			if #kept < #DailyReward.graceKeys and cycle ~= kept[#kept] then
				kept[#kept + 1] = cycle
			end
		end
		for i, key in ipairs(DailyReward.graceKeys) do
			UpdateDailyRewardGlobalStorage(key, kept[i] or 0)
		end
		logger.info("[DailyReward] the last run ended without a clean stop: {} server save cycle(s) up to this one do not count as missed for a reward streak", forgiven)
	end
	DailyReward.runningCycle = current
	UpdateDailyRewardGlobalStorage(DailyReward.runningKey, current)
	UpdateDailyRewardGlobalStorage(DailyReward.runIdKey, now)
	DailyReward.loadForgiven()
end

-- (every 5 minutes: a new cycle while the server runs, when it does not stop at the daily save)
DailyReward.onCycleCheck = function()
	local current = DailyReward.cycleIndex(os.time())
	if current ~= DailyReward.runningCycle then
		DailyReward.runningCycle = current
		UpdateDailyRewardGlobalStorage(DailyReward.runningKey, current)
	end
end

DailyReward.onServerStop = function()
	kv.scoped("daily-reward-grace"):set("clean-stop", RetrieveGlobalStorage(DailyReward.runIdKey))
end

DailyReward.init = function(playerId)
	local player = Player(playerId)

	if not player then
		return false
	end

	-- LunarisOT (owner D98 (2)): the monthly jokers; a missed cycle is settled at the next claim (DailyReward.pickedReward),
	-- not here: the streak and its bonuses stay until then. Said once a cycle (the reward day's start; it was keyed to
	-- the save's stored time, 14110, and a manual save said it again). The texts are ours.
	DailyReward.grantJokers(player)
	local missed = DailyReward.missedCycles(player)
	if missed > 0 and player:getStorageValue(DailyReward.storages.notifyReset) ~= DailyReward.cycleStart() then
		player:setStorageValue(DailyReward.storages.notifyReset, DailyReward.cycleStart())
		if player:getJokerTokens() >= missed then
			player:sendTextMessage(MESSAGE_LOGIN, string.format("You did not claim your daily reward in time. When you claim the next one, %d Daily Reward Joker%s will keep your reward streak.", missed, missed == 1 and "" or "s"))
		else
			player:sendTextMessage(MESSAGE_LOGIN, "You did not claim your daily reward in time. Your reward streak starts again when you claim the next one.")
		end
	end

	-- Daily reward golden icon
	if DailyReward.isRewardTaken(player:getId()) then
		player:sendDailyRewardCollectionState(DAILY_REWARD_COLLECTED)
		player:setDailyReward(DAILY_REWARD_COLLECTED)
	else
		player:sendDailyRewardCollectionState(DAILY_REWARD_NOTCOLLECTED)
		player:setDailyReward(DAILY_REWARD_NOTCOLLECTED)
	end
	player:loadDailyRewardBonuses()
	-- LunarisOT: the rewards whose 7 days have passed (DailyReward.expireAtLogin); an error there never stops the login's
	-- reward state above
	local ok, err = pcall(DailyReward.expireAtLogin, player)
	if not ok then
		logger.error("[DailyReward] the expired rewards of {} were not checked: {}", player:getName(), tostring(err))
	end
end

DailyReward.processReward = function(playerId, target, missed)
	DailyReward.pickedReward(playerId, missed)
	DailyReward.loadDailyReward(playerId, target)
	local player = Player(playerId)
	if player then
		player:loadDailyRewardBonuses()
	end
	return true
end

function Player.sendOpenRewardWall(self, shrine)
	if self:getClient().version < 1200 then
		return true
	end

	local msg = NetworkMessage()
	msg:addByte(ServerPackets.OpenRewardWall) -- initial packet
	msg:addByte(shrine) -- isPlayer taking bonus from reward shrine (1) - taking it from a instant bonus reward (0)
	-- LunarisOT: both times are the next scheduled server save, when a new reward comes and the day to keep the streak
	-- ends (they were the last save's stored time plus 25 hours)
	if DailyReward.testMode or not (DailyReward.isRewardTaken(self:getId())) then
		msg:addU32(0)
	else
		msg:addU32(GetScheduledNextServerSave())
	end
	msg:addByte(self:getDayStreak()) -- current reward? day = 0, day 1, ... this should be resetted to 0 every week imo
	if DailyReward.isRewardTaken(self:getId()) then -- state (player already took reward? but just make sure noone wpe)
		msg:addByte(1)
		msg:addString("Sorry, you have already taken your daily reward or you are unable to collect it.", "Player.sendOpenRewardWall - Sorry, you have already taken your daily reward or you are unable to collect it.") -- Unknown message
		if self:getJokerTokens() > 0 then
			msg:addByte(1)
			msg:addU16(self:getJokerTokens())
		else
			msg:addByte(0)
		end
	else
		msg:addByte(0)
		-- LunarisOT (chat D, 2026-10-15): the streak's state and the jokers its next claim takes, as CipSoft's 15.11 client
		-- reads them (its DailyRewardStreakState: 1 expired, 2 running, 4 never collected; then "jokers needed for
		-- collecting"). It sent a fixed 2 and the joker count, so no client could show a missed day, and CipSoft's warned
		-- of one whenever the character owned a joker. The jokers owned go as the resource 0x15 (loadDailyReward).
		local missed = DailyReward.missedCycles(self)
		local state = DAILY_REWARD_STREAK_RUNNING
		-- (a first claim: no mark and no streak; the first marks were the last save's time, 0 or -1 before any save)
		if self:getStorageValue(DailyReward.storages.avoidDouble) <= 2 * 86400 and self:getStreakLevel() == 0 then
			state = DAILY_REWARD_STREAK_NEVER_COLLECTED
		elseif missed > 0 and self:getJokerTokens() < missed then
			state = DAILY_REWARD_STREAK_EXPIRED
		end
		msg:addByte(state)
		msg:addU32(GetScheduledNextServerSave()) --timeLeft to pickUp reward without loosing streak
		msg:addU16(math.min(missed, 0xFFFF))
	end
	msg:addU16(self:getStreakLevel()) -- day strike
	msg:sendToPlayer(self)
end

function Player.sendCollectionResource(self, byte, value)
	if self:getClient().version < 1200 then
		return true
	end

	-- TODO: Migrate to protocolgame.cpp
	local msg = NetworkMessage()
	msg:addByte(0xEE) -- resource byte
	msg:addByte(byte)
	msg:addU64(value)
	msg:sendToPlayer(self)
end

-- LunarisOT (the reward wall chat, 2026-10-08; owner D98 (2); TibiaWiki "Daily Reward System", "Temple Teleport
-- Scroll"): the rewards of days 5, 6 and 7 last 7 days. Each item gets the time it expires (a custom attribute, kept
-- with the item) and says so when looked at; it is gone when it is used after that time, and at the next login from the
-- Store inbox (bags in it too), the character's slots and a Store container worn in one (the Moon Hunts' Moon Backpack
-- takes reward items while it is in the inbox): the engine lets a Store item into no other container of the
-- character's (game.cpp, Game::checkMoveItemToCylinder). In a depot or a house it stays until it is used: then it is
-- gone. Day 7's XP boost: the minutes not yet used are taken back at the first login after their 7 days. The texts are
-- ours.
DailyReward.expiryKey = "daily-reward-expires"

-- (the items' own look sentence from items.xml, kept before ours: an item's description replaces it, and Lua can't read
-- it; ItemType:getDescription() gives the whole look text. The training weapons have none.)
local expiryLookText = {
	[25718] = "You bought this item in the Store or gained it as a daily reward. This item cannot be traded.",
	[25719] = "You bought this item in the Store or gained it as a daily reward. This item cannot be traded.",
}

DailyReward.expiryTime = function(dailyTable)
	return dailyTable.expiresInDays and (os.time() + dailyTable.expiresInDays * 24 * 60 * 60) or nil
end

DailyReward.expiryText = function(expires)
	return string.format("It expires on %d %s, US Eastern.", tonumber(os.date("%d", expires)), os.date("%B %Y at %H:%M", expires))
end

DailyReward.stampExpiry = function(item, expires)
	item:setCustomAttribute(DailyReward.expiryKey, expires)
	local own = expiryLookText[item:getId()]
	item:setAttribute(ITEM_ATTRIBUTE_DESCRIPTION, (own and (own .. " ") or "") .. DailyReward.expiryText(expires))
end

DailyReward.isExpired = function(item)
	local expires = item:getCustomAttribute(DailyReward.expiryKey)
	return type(expires) == "number" and expires > 0 and os.time() >= expires
end

-- (an item's use script: an expired reward is gone, and its use does nothing more)
DailyReward.removeIfExpired = function(player, item)
	if not DailyReward.isExpired(item) then
		return false
	end
	local name = item:getName()
	if item:remove() then
		player:sendTextMessage(MESSAGE_FAILURE, "Your " .. name .. " from the daily reward has expired.")
	end
	return true
end

DailyReward.expireAtLogin = function(player)
	local expired = {}
	local function scan(container)
		for _, item in ipairs(container:getItems(true)) do
			if DailyReward.isExpired(item) then
				expired[#expired + 1] = item
			end
		end
	end
	local inbox = player:getStoreInbox()
	if inbox then
		scan(inbox)
	end
	for slot = CONST_SLOT_HEAD, CONST_SLOT_AMMO do
		local item = player:getSlotItem(slot)
		if item then
			if DailyReward.isExpired(item) then
				expired[#expired + 1] = item
			end
			-- (a worn Store container; getSlotItem gives a container its Container methods, Item:getContainer() gives a
			-- userdata with none in Canary 3.6.1)
			if item:isContainer() and (tonumber(item:getAttribute(ITEM_ATTRIBUTE_STORE)) or 0) > 0 then
				scan(item)
			end
		end
	end
	for _, item in ipairs(expired) do
		local name = item:getName()
		if item:remove() then
			player:sendTextMessage(MESSAGE_FAILURE, "Your " .. name .. " from the daily reward has expired.")
		end
	end
	DailyReward.expireXpBoost(player)
	return #expired
end

-- (the minutes of day 7's boost not used within its 7 days: at the login, and before a new day 7 tops the boost up)
DailyReward.expireXpBoost = function(player)
	local playerKv = player:kv()
	local boostUntil = playerKv:get("daily-reward-xp-boost-expires")
	if type(boostUntil) ~= "number" then
		return false
	end
	-- (no boost left: the daily minutes are spent, so their keys go; the minutes KV can stay 1-2 above what is left,
	-- upstream's useStaminaXpBoost in data/events/scripts/player.lua, and would take a boost bought later)
	if player:getXpBoostTime() <= 0 then
		playerKv:remove("daily-reward-xp-boost")
		playerKv:remove("daily-reward-xp-boost-expires")
		return true
	end
	if os.time() < boostUntil then
		return false
	end
	-- (never more than the boost has)
	local left = math.min((playerKv:get("daily-reward-xp-boost") or 0) * 60, player:getXpBoostTime())
	if left > 0 then
		player:setXpBoostTime(player:getXpBoostTime() - left)
		player:sendTextMessage(MESSAGE_FAILURE, "The XP boost from your daily reward has expired.")
	end
	playerKv:remove("daily-reward-xp-boost")
	playerKv:remove("daily-reward-xp-boost-expires")
	return true
end

-- LunarisOT (reward wall chat, 2026-10-07): a reward's items into the Store inbox, all or nothing. The room was checked
-- for one item only, an item that did not fit was skipped while the reward still counted as taken, and a non-stackable
-- item picked twice (two training weapons of one kind) came once (addItem's count is the charges of such an item). Each
-- piece is its own item, never stacked onto one already in the inbox, as the Store delivers (gamestore purchases.lua,
-- B-08). FLAG_NOLIMIT: the Store inbox weighs nothing for the player (owner D19); without it a character near its
-- capacity was refused, as the Store's own delivery is not (Player:addItemStoreInboxEx). Returns the items, or nil
-- after telling the player why. expires: the time they expire (DailyReward.stampExpiry), or nil.
local function deliverToStoreInbox(player, pieces, expires)
	if #pieces == 0 then
		player:sendError("Please pick your reward items.")
		return nil
	end
	local inbox = player:getStoreInbox()
	if not inbox or #inbox:getItems(true) + #pieces > inbox:getMaxCapacity() then
		player:sendError("You do not have enough space in your store inbox.")
		return nil
	end
	local batchUpdate = BatchUpdate(player)
	batchUpdate:add(inbox)
	local delivered = {}
	for _, piece in ipairs(pieces) do
		local inboxItem = inbox:addItem(piece.itemId, piece.count, INDEX_WHEREEVER, FLAG_NOLIMIT + FLAG_IGNOREAUTOSTACK)
		if not inboxItem then
			for i = #delivered, 1, -1 do
				local id = delivered[i]:getId()
				if not delivered[i]:remove() then
					logger.error("[DailyReward] could not take back item {} from the Store inbox of {} after a failed claim", id, player:getName())
				end
			end
			batchUpdate:delete()
			player:sendError("You do not have enough space in your store inbox.")
			return nil
		end
		inboxItem:setAttribute(ITEM_ATTRIBUTE_STORE, systemTime())
		if expires then
			DailyReward.stampExpiry(inboxItem, expires)
		end
		delivered[#delivered + 1] = inboxItem
	end
	batchUpdate:delete()
	player:syncStoreInboxCapacity()
	return delivered
end

function Player.selectDailyReward(self, msg)
	local playerId = self:getId()

	if DailyReward.isRewardTaken(playerId) and not DailyReward.testMode then
		self:sendError("You have already collected your daily reward.")
		return false
	end

	local target = msg:getByte() -- 0 -> shrine / 1 -> tibia panel
	-- LunarisOT (reward wall chat, 2026-10-07): the Instant Reward Access is spent below, together with the reward and
	-- its mark; it was taken here, before the picks were checked, so a refused pick cost one. A free claim is checked
	-- against the shrines next to the player (DailyReward.isNextToShrine).
	local usesInstantAccess = not DailyReward.isShrine(target)
	if usesInstantAccess then
		if self:getCollectionTokens() < 1 then
			self:sendError("You do not have enough collection tokens to proceed.")
			return false
		end
	elseif not DailyReward.isNextToShrine(self) then
		self:sendError("You are too far away from a reward shrine.")
		return false
	end

	local dailyTable = DailyReward.rewards[self:getDayStreak() + 1]
	if not dailyTable then
		self:sendError("Something went wrong and we cannot process this request.")
		return false
	end
	-- LunarisOT: the missed cycles are counted before anything is handed over (DailyReward.pickedReward settles them)
	local missed = DailyReward.missedCycles(self)

	local rewardCount = dailyTable.freeAccount
	if (configManager.getBoolean(configKeys.VIP_SYSTEM_ENABLED) and self:isVip()) or self:isPremium() then
		rewardCount = dailyTable.premiumAccount
	end

	local dailyRewardMessage = false

	-- Items as reward
	if dailyTable.type == DAILY_REWARD_TYPE_ITEM then
		local items = {}
		local possibleItems = DailyRewardItems[self:getVocation():getBaseId()] or DailyRewardItems[0]
		if dailyTable.items then
			possibleItems = dailyTable.items
		end

		-- Creating items table
		local columnsPicked = msg:getByte() -- Columns picked
		local orderedCounter = 0
		local totalCounter = 0
		local notOnList = false
		for i = 1, columnsPicked do
			local itemId = msg:getU16()
			local count = msg:getByte()
			orderedCounter = orderedCounter + count
			local onList = false
			for index, val in ipairs(possibleItems) do
				if val == itemId then
					-- LunarisOT: in a list without holes (it was keyed by the column, so an id not on the list followed by
					-- one on it left a hole where ipairs stopped: the day was taken and nothing given)
					items[#items + 1] = { itemId = itemId, count = count }
					totalCounter = totalCounter + count
					onList = true
					break
				end
			end
			notOnList = notOnList or not onList
		end
		-- LunarisOT: an id not on the list refuses the claim (the client offers only the list; with a count of 0 such an
		-- id passed the check below)
		if notOnList then
			logger.warn("[DailyReward] {} picked an item that is not on the reward's list", self:getName())
			self:sendError("Please pick your reward items.")
			return false
		end

		if totalCounter > rewardCount then
			logger.info("Player with name {} is trying to get totalCounter: {} more than rewardCount: {}!", self:getName(), totalCounter, rewardCount)
			-- TibiaOT: this was only logged, so a modified client could pick more items than the reward allows
			self:sendError("You can pick at most " .. rewardCount .. " items.")
			return false
		end
		if totalCounter < 1 then -- TibiaOT: nothing valid picked; do not use up the day's reward
			self:sendError("Please pick your reward items.")
			return false
		end
		if totalCounter ~= orderedCounter then
			logger.error("Player with name {} is trying to get wrong daily reward", self:getName())
			return false
		end

		-- Adding items to store inbox (LunarisOT: all or nothing, deliverToStoreInbox)
		local pieces = {}
		for _, v in ipairs(items) do
			local itemType = ItemType(v.itemId)
			if itemType:isStackable() then
				local left = v.count
				while left > 0 do
					local n = math.min(left, itemType:getStackSize())
					pieces[#pieces + 1] = { itemId = v.itemId, count = n }
					left = left - n
				end
			else
				for _ = 1, v.count do
					pieces[#pieces + 1] = { itemId = v.itemId, count = dailyTable.itemCharges or 1 }
				end
			end
		end
		if not deliverToStoreInbox(self, pieces, DailyReward.expiryTime(dailyTable)) then
			return false
		end

		local description = ""
		for k, v in ipairs(items) do
			-- TibiaOT: the count of this item (was the reward's total for every item), and the separator by the items
			-- actually added (an item that was not allowed ended the list early and left a trailing comma)
			description = description .. (k > 1 and ", " or "") .. v.count .. "x " .. ItemType(v.itemId):getName()
		end
		dailyRewardMessage = "Picked items: " .. description .. "."
		self:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Your daily reward is in your Store inbox: " .. description .. ".")
	elseif dailyTable.type == DAILY_REWARD_TYPE_BUNDLE then
		-- LunarisOT: the day's fixed items (rewardCount is the list for the account), nothing to pick
		local pieces, names = {}, {}
		for _, entry in ipairs(rewardCount) do
			pieces[#pieces + 1] = { itemId = entry.itemId, count = entry.charges or 1 }
			local charges = (entry.charges or 1) > 1 and string.format(" (%d charges)", entry.charges) or ""
			names[#names + 1] = "1x " .. ItemType(entry.itemId):getName() .. charges
		end
		if not deliverToStoreInbox(self, pieces, DailyReward.expiryTime(dailyTable)) then
			return false
		end
		local description = table.concat(names, ", ")
		dailyRewardMessage = "Received items: " .. description .. "."
		self:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Your daily reward is in your Store inbox: " .. description .. ".")
	elseif dailyTable.type == DAILY_REWARD_TYPE_XP_BOOST then
		DailyReward.expireXpBoost(self) -- LunarisOT: an expired boost's minutes go before this one tops it up
		local rewardCountReviewed = rewardCount
		local xpBoostLeftMinutes = self:kv():get("daily-reward-xp-boost") or 0
		if xpBoostLeftMinutes > 0 then
			rewardCountReviewed = rewardCountReviewed - xpBoostLeftMinutes
		end

		self:setXpBoostTime(self:getXpBoostTime() + (rewardCountReviewed * 60))
		self:kv():set("daily-reward-xp-boost", rewardCount)
		self:setXpBoostPercent(50)
		-- LunarisOT: what is left of these minutes is taken back at the first login after 7 days (DailyReward.expireAtLogin)
		if dailyTable.expiresInDays then
			self:kv():set("daily-reward-xp-boost-expires", DailyReward.expiryTime(dailyTable))
		end
		dailyRewardMessage = "Picked reward: XP Bonus for " .. rewardCount .. " minutes."
	elseif dailyTable.type == DAILY_REWARD_TYPE_PREY_REROLL then
		self:addPreyCards(rewardCount)
		dailyRewardMessage = "Picked reward: " .. rewardCount .. "x Prey bonus reroll(s)."
	end

	if dailyRewardMessage then
		-- LunarisOT: an Instant Reward Access goes with the reward and its mark, in this same step, and the mark comes
		-- right after the reward (the history row was written first: an error there would have left the reward
		-- without its mark)
		local day = self:getDayStreak()
		if usesInstantAccess then
			self:setCollectionTokens(self:getCollectionTokens() - 1)
		end
		DailyReward.processReward(playerId, target, missed)
		-- Registering history
		DailyReward.insertHistory(self:getGuid(), day, "Claimed reward no. \z
			" .. day + 1 .. ". " .. dailyRewardMessage)
	end

	return true
end

function Player.sendError(self, error)
	local msg = NetworkMessage()
	msg:addByte(ServerPackets.ShowDialog)
	msg:addByte(0x14)
	msg:addString(error, "Player.sendError - error")
	msg:sendToPlayer(self)
end

function Player.sendDailyRewardCollectionState(self, state)
	if self:getClient().version < 1200 then
		return true
	end

	local msg = NetworkMessage()
	msg:addByte(ServerPackets.DailyRewardCollectionState)
	msg:addByte(state)
	msg:sendToPlayer(self)
end

function Player.sendRewardHistory(self)
	if self:getClient().version < 1200 then
		return true
	end

	local msg = NetworkMessage()
	msg:addByte(ServerPackets.DailyRewardHistory)

	local entries = DailyReward.retrieveHistoryEntries(self:getId())
	if #entries == 0 then
		self:sendError("You don't have any entries yet.")
		return false
	end

	msg:addByte(#entries)
	for k, entry in ipairs(entries) do
		msg:addU32(entry.timestamp)
		msg:addByte(0) -- (self:isPremium() and 0 or 0)
		msg:addString(entry.description, "Player.sendRewardHistory - entry.description")
		msg:addU16(entry.daystreak + 1)
	end
	msg:sendToPlayer(self)
end

function Player.readDailyReward(self, msg, currentDay, state)
	local dailyTable = DailyReward.rewards[currentDay]
	local type, systemType = dailyTable.type, dailyTable.systemType
	local rewards = nil
	local itemsToPick = dailyTable.freeAccount
	if state == DAILY_REWARD_STATUS_PREMIUM then
		itemsToPick = dailyTable.premiumAccount
	end

	if systemType == DAILY_REWARD_SYSTEM_TYPE_ONE then
		rewards = DailyRewardItems[self:getVocation():getBaseId()] or DailyRewardItems[0]
		if dailyTable.items then
			rewards = dailyTable.items
		end
	end

	msg:addByte(systemType)
	if systemType == DAILY_REWARD_SYSTEM_TYPE_ONE then
		if type == DAILY_REWARD_TYPE_ITEM then
			msg:addByte(itemsToPick)
			msg:addByte(#rewards)
			for i = 1, #rewards do
				local itemId = rewards[i]
				local itemType = ItemType(itemId)
				local itemName = itemType:getArticle() .. " " .. itemType:getName()
				local itemWeight = itemType:getWeight()
				msg:addU16(itemId)
				msg:addString(itemName, "Player.readDailyReward - itemName")
				msg:addU32(itemWeight)
			end
		end
	elseif systemType == DAILY_REWARD_SYSTEM_TYPE_TWO then
		if type == DAILY_REWARD_TYPE_STORAGE then
			-- msg:addByte(#rewards.things)
			-- for i = 1, #rewards.things do
			-- msg:addByte(DAILY_REWARD_SYSTEM_TYPE_OTHER) -- type
			-- msg:addU16(rewards.things[i].id * 100)
			-- msg:addString(rewards.things[i].name, "Player.readDailyReward - rewards.things[i].name")
			-- msg:addByte(rewards.things[i].quantity)
			-- end
		elseif type == DAILY_REWARD_TYPE_PREY_REROLL then
			msg:addByte(DAILY_REWARD_SYSTEM_SKIP)
			msg:addByte(DAILY_REWARD_SYSTEM_TYPE_PREY_REROLL)
			msg:addByte(itemsToPick)
		elseif type == DAILY_REWARD_TYPE_XP_BOOST then
			msg:addByte(DAILY_REWARD_SYSTEM_SKIP)
			msg:addByte(DAILY_REWARD_SYSTEM_TYPE_XP_BOOST)
			msg:addU16(itemsToPick)
		elseif type == DAILY_REWARD_TYPE_BUNDLE then
			-- LunarisOT: each item of the day (itemsToPick is the list): the type "item", its id, name and count
			msg:addByte(#itemsToPick)
			for _, entry in ipairs(itemsToPick) do
				msg:addByte(DAILY_REWARD_SYSTEM_TYPE_OTHER)
				msg:addU16(entry.itemId)
				msg:addString(ItemType(entry.itemId):getName(), "Player.readDailyReward - bundle item")
				msg:addByte(1)
			end
		end
	end
end

function Player.sendDailyReward(self)
	if self:getClient().version < 1200 then
		return true
	end

	local msg = NetworkMessage()
	msg:addByte(ServerPackets.DailyRewardBasic)
	msg:addByte(DAILY_REWARD_COUNT)
	for currentDay = 1, DAILY_REWARD_COUNT do
		self:readDailyReward(msg, currentDay, DAILY_REWARD_STATUS_FREE) -- Free rewards
		self:readDailyReward(msg, currentDay, DAILY_REWARD_STATUS_PREMIUM) -- Premium rewards
	end
	-- Resting area bonuses
	local maxBonus = 7
	msg:addByte(maxBonus - 1)
	for i = 2, maxBonus do
		msg:addString(DailyReward.strikeBonuses[i].text, "Player.sendDailyReward - DailyReward.strikeBonuses[i].text")
		msg:addByte(i)
	end
	msg:addByte(1) -- Unknown
	msg:sendToPlayer(self)
end
