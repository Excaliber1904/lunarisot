-- The reward wall chat (2026-10-07): shared steps of the daily reward's crash test rw_crash_a/b/c (deploy\tests\
-- rw_claim_crash.ps1, server 2 only). The reward (two training swords in the Store inbox), its "claimed" mark, the lane's
-- day and the streak are all kept in the player's memory and saved together by the player's save (one transaction since
-- j02): a crash between the claim and that save loses all of them, a save keeps all of them, never one without the
-- other. Bot Tester 3's state before the test is kept in a file (a kill loses the Lua state between the parts).
RwCrash = {
	SWORD = 28540, -- training sword (day 6's pick, 50 charges)
	DAY = 5, -- the lane's index of day 6
	STREAK = 4,
	FILE = os.getenv("TIBIAOT_TEST_DIR") .. "/../../logs/server2/rw_crash_state.txt",
	SHRINES = { 25720, 25721, 25722, 25723, 25802, 25803 },
}

function RwCrash.swords(bot)
	local n = 0
	for _, item in ipairs(bot:getStoreInbox():getItems(true)) do
		if item:getId() == RwCrash.SWORD then
			n = n + 1
		end
	end
	return n
end

function RwCrash.state(bot)
	local S = DailyReward.storages
	return {
		taken = DailyReward.isRewardTaken(bot:getId()),
		day = bot:getStorageValue(S.currentDayStreak),
		streak = bot:kv():scoped("daily-reward"):get("streak") or 0,
		swords = RwCrash.swords(bot),
	}
end

-- a free square beside a reward shrine in a town's temple
function RwCrash.besideShrine(bot)
	for _, town in ipairs(Game.getTowns()) do
		local temple = town:getTemplePosition()
		for dx = -12, 12 do
			for dy = -12, 12 do
				local tile = Tile(Position(temple.x + dx, temple.y + dy, temple.z))
				local found = false
				if tile then
					for _, id in ipairs(RwCrash.SHRINES) do
						found = found or tile:getItemById(id) ~= nil
					end
				end
				if found then
					for _, d in ipairs({ { 0, 1 }, { 1, 0 }, { 0, -1 }, { -1, 0 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
						local pos = Position(temple.x + dx + d[1], temple.y + dy + d[2], temple.z)
						local square = Tile(pos)
						if square and square:getGround() and not square:getHouse() and square:getCreatureCount() == 0
							and square:queryAdd(bot, FLAG_IGNOREFIELDDAMAGE) == RETURNVALUE_NOERROR then
							return pos
						end
					end
				end
			end
		end
	end
	return nil
end

-- day 6 claimed at the shrine: two training swords, as the client sends it (byte 0 = shrine, then the picks)
function RwCrash.claim(bot)
	local values = { 0, 1, RwCrash.SWORD, 2 }
	local i = 0
	local function nextValue()
		i = i + 1
		return values[i]
	end
	return bot:selectDailyReward({ getByte = nextValue, getU16 = nextValue })
end

-- the open day: yesterday's claim, the lane at day 6, streak 4
function RwCrash.openDay(bot)
	local S = DailyReward.storages
	bot:setStorageValue(S.avoidDouble, GetDailyRewardLastServerSave() - 86400)
	bot:setStorageValue(S.currentDayStreak, RwCrash.DAY)
	bot:setStorageValue(S.nextRewardTime, GetDailyRewardLastServerSave() + DailyReward.serverTimeThreshold)
	bot:kv():scoped("daily-reward"):set("streak", RwCrash.STREAK)
end

function RwCrash.saveOriginal(bot)
	local S = DailyReward.storages
	local f = io.open(RwCrash.FILE, "wb")
	if not f then
		return false
	end
	local streak = bot:kv():scoped("daily-reward"):get("streak")
	local pos = bot:getPosition()
	f:write(string.format("%d %d %d %d %d %s %d %d %d\n", bot:getStorageValue(S.avoidDouble), bot:getStorageValue(S.currentDayStreak),
		bot:getStorageValue(S.nextRewardTime), bot:getStorageValue(S.collectionTokens), bot:getStorageValue(S.jokerTokens),
		streak == nil and "none" or tostring(streak), pos.x, pos.y, pos.z))
	f:close()
	return true
end

-- the reward's "collected" flag as the put-back mark says (players.isreward: every login and every server start set it
-- again; a test's claim left it "collected", and the bot's snapshot saw it)
function RwCrash.syncCollected(bot)
	bot:setDailyReward(DailyReward.isRewardTaken(bot:getId()) and DAILY_REWARD_COLLECTED or DAILY_REWARD_NOTCOLLECTED)
end

-- puts the bot back (part c, or by hand after an interrupted run): no test sword, its daily reward state as before
function RwCrash.restore(t, bot)
	for _, item in ipairs(bot:getStoreInbox():getItems(true)) do
		if item:getId() == RwCrash.SWORD then
			item:remove()
		end
	end
	local f = io.open(RwCrash.FILE, "rb")
	local line = f and f:read("*l")
	if f then
		f:close()
	end
	local a, d, n, tok, j, s, x, y, z = (line or ""):match("^(%-?%d+) (%-?%d+) (%-?%d+) (%-?%d+) (%-?%d+) (%S+) (%d+) (%d+) (%d+)$")
	if a then
		local S = DailyReward.storages
		bot:setStorageValue(S.avoidDouble, tonumber(a))
		bot:setStorageValue(S.currentDayStreak, tonumber(d))
		bot:setStorageValue(S.nextRewardTime, tonumber(n))
		bot:setStorageValue(S.collectionTokens, tonumber(tok))
		bot:setStorageValue(S.jokerTokens, tonumber(j))
		if s == "none" then
			bot:kv():scoped("daily-reward"):remove("streak")
		else
			bot:kv():scoped("daily-reward"):set("streak", tonumber(s))
		end
		RwCrash.syncCollected(bot)
		-- (back where it was, but never among monsters: a square outside a protection zone means its temple)
		local pos = Position(tonumber(x), tonumber(y), tonumber(z))
		local tile = Tile(pos)
		bot:teleportTo((tile and tile:hasFlag(TILESTATE_PROTECTIONZONE)) and pos or bot:getTown():getTemplePosition())
		os.remove(RwCrash.FILE)
	end
	t.check(a ~= nil, "the bot's daily reward state and place from before the test are put back (" .. tostring(line) .. ")")
	t.check(RwCrash.swords(bot) == 0, "no training sword of the test is left in the bot's Store inbox")
	bot:save()
end
