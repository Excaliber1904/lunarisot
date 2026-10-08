-- The daily reward's claim (reward wall chat, 2026-10-07; the owner: "as real Tibia"). Real Tibia (TibiaWiki "Daily
-- Reward System", "Instant Reward Access"): the reward is collected next to a Reward Shrine, or anywhere for one Instant
-- Reward Access; once per server save cycle. Checks, through the real handler (Player.selectDailyReward, as a client's
-- claim packet reaches it):
--   * a free ("at a shrine") claim next to a shrine works; away from every shrine it is refused (the client said
--     "shrine" and was believed: a modified client claimed for free anywhere)
--   * an Instant Reward Access is spent only with the reward: a refused pick keeps it (it was spent first)
--   * a second claim in the same cycle is refused, also right after the first in the same tick (two packets)
--   * two training weapons of one kind are two items with 50 charges each (one came)
--   * all or nothing: no room for every piece, or a piece the inbox refuses: nothing kept, the day still open
--   * (from the adversarial review) a pick list with a hole is refused (the day was taken, nothing given); a character
--     with no free capacity gets the reward all the same (the Store inbox weighs nothing, D19); no free claim from a
--     square outside a protection zone, nor beside a house's shrine from outside that house
-- The module is loaded from disk at the start (dofile), so an old copy of the file can be tested without a restart.
-- Uses Bot Tester 3 on server 2; puts its daily reward state, inbox, place and history rows back.
-- Run: run.ps1 -Server 2 -Bots 3 -Seconds 40 rw_claim
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rw_crash_lib.lua")

return function(t)
	local p = Player("Bot Tester 3")
	if not t.check(p ~= nil, "Bot Tester 3 is online") then
		return t.done()
	end
	dofile("data/modules/scripts/daily_reward/daily_reward.lua")

	local S = DailyReward.storages
	local saved = {
		avoidDouble = p:getStorageValue(S.avoidDouble),
		day = p:getStorageValue(S.currentDayStreak),
		next = p:getStorageValue(S.nextRewardTime),
		tokens = p:getStorageValue(S.collectionTokens),
		jokers = p:getStorageValue(S.jokerTokens),
		streak = p:kv():scoped("daily-reward"):get("streak") or false,
		pos = p:getPosition(),
	}
	local historyId = 0
	local rid = db.storeQuery("SELECT MAX(`id`) AS `id` FROM `daily_reward_history`")
	if rid then
		historyId = Result.getNumber(rid, "id")
		Result.free(rid)
	end
	local inbox = p:getStoreInbox()
	local inboxBefore = {}
	for _, item in ipairs(inbox:getItems(true)) do
		inboxBefore[item] = true
	end
	local realContainer = { addItem = rawget(Container, "addItem"), getMaxCapacity = rawget(Container, "getMaxCapacity") }

	local function putBack()
		for name, fn in pairs(realContainer) do
			rawset(Container, name, fn)
		end
		local p2 = Player("Bot Tester 3")
		if not p2 then
			return
		end
		for _, item in ipairs(p2:getStoreInbox():getItems(true)) do
			if not inboxBefore[item] then
				item:remove()
			end
		end
		db.query("DELETE FROM `daily_reward_history` WHERE `id` > " .. historyId .. " AND `player_id` = " .. p2:getGuid())
		p2:setStorageValue(S.avoidDouble, saved.avoidDouble)
		p2:setStorageValue(S.currentDayStreak, saved.day)
		p2:setStorageValue(S.nextRewardTime, saved.next)
		p2:setStorageValue(S.collectionTokens, saved.tokens)
		p2:setStorageValue(S.jokerTokens, saved.jokers)
		if saved.streak == false then
			p2:kv():scoped("daily-reward"):remove("streak")
		else
			p2:kv():scoped("daily-reward"):set("streak", saved.streak)
		end
		RwCrash.syncCollected(p2)
	end

	-- a claim as the client sends it: the byte "shrine" (0) or "panel" (1), then the picked items (id, count)
	local function claim(fromShrine, columns)
		local values = { fromShrine and 0 or 1, #columns }
		for _, c in ipairs(columns) do
			values[#values + 1] = c[1]
			values[#values + 1] = c[2]
		end
		local i = 0
		local function nextValue()
			i = i + 1
			return values[i]
		end
		return p:selectDailyReward({ getByte = nextValue, getU16 = nextValue })
	end
	local function count(id, charges)
		local n = 0
		for _, item in ipairs(inbox:getItems(true)) do
			if not inboxBefore[item] and item:getId() == id then
				n = n + (charges and 1 or item:getCount())
				if charges and item:getCharges() ~= charges then
					n = n - 1000
				end
			end
		end
		return n
	end
	local function newItems()
		local n = 0
		for _, item in ipairs(inbox:getItems(true)) do
			if not inboxBefore[item] then
				n = n + 1
			end
		end
		return n
	end
	-- a fresh day (claimable): yesterday's claim
	local function openDay(day)
		p:setStorageValue(S.avoidDouble, GetDailyRewardLastServerSave() - 86400)
		p:setStorageValue(S.currentDayStreak, day)
		p:setStorageValue(S.nextRewardTime, GetDailyRewardLastServerSave() + DailyReward.serverTimeThreshold)
	end

	-- a reward shrine in a town's temple, a free square beside it, and one three squares away (the shrines' ids as the
	-- shrine's action registers them: daily_reward_shrine.lua; here, so an old module without the list can be tested)
	local shrineIds = { 25720, 25721, 25722, 25723, 25802, 25803 }
	local shrine, beside, away
	for _, town in ipairs(Game.getTowns()) do
		local temple = town:getTemplePosition()
		for dx = -12, 12 do
			for dy = -12, 12 do
				local pos = Position(temple.x + dx, temple.y + dy, temple.z)
				local tile = Tile(pos)
				if not shrine and tile then
					for _, id in ipairs(shrineIds) do
						if tile:getItemById(id) then
							shrine = pos
						end
					end
				end
			end
		end
		if shrine then
			break
		end
	end
	local function free(pos)
		local tile = Tile(pos)
		return tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:getHouse()
			and tile:getCreatureCount() == 0 and tile:queryAdd(p, FLAG_IGNOREFIELDDAMAGE) == RETURNVALUE_NOERROR
	end
	if shrine then
		for _, d in ipairs({ { 0, 1 }, { 1, 0 }, { 0, -1 }, { -1, 0 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
			local pos = Position(shrine.x + d[1], shrine.y + d[2], shrine.z)
			if not beside and free(pos) then
				beside = pos
			end
		end
		for _, d in ipairs({ { 0, 3 }, { 3, 0 }, { 0, -3 }, { -3, 0 }, { 3, 3 }, { -3, 3 }, { 3, -3 }, { -3, -3 } }) do
			local pos = Position(shrine.x + d[1], shrine.y + d[2], shrine.z)
			if not away and free(pos) then
				away = pos
			end
		end
	end
	local function where(pos)
		return pos and pos:toString() or "none"
	end
	if not t.check(shrine and beside and away, "a reward shrine with a free square beside it and one 3 squares away: "
		.. where(shrine) .. ", " .. where(beside) .. ", " .. where(away)) then
		putBack()
		return t.done()
	end

	local ok, err = pcall(function()
		-- 1. away from every shrine, a free claim is refused: nothing given, the day still open
		p:teleportTo(away)
		openDay(0)
		p:setStorageValue(S.collectionTokens, 0)
		claim(true, { { 266, 5 }, { 268, 5 } })
		t.check(newItems() == 0 and not DailyReward.isRewardTaken(p:getId()),
			"a free claim three squares from the shrine is refused (" .. newItems() .. " items given)")
	end)
	if not ok then
		t.check(false, "error: " .. tostring(err))
		putBack()
		return t.done()
	end

	t.after(1600, function(t)
		local ok2, err2 = pcall(function()
			p = Player("Bot Tester 3")
			inbox = p:getStoreInbox()
			-- 2. next to the shrine it is free and works; a second claim in the same tick is refused
			p:teleportTo(beside)
			openDay(0)
			p:setStorageValue(S.collectionTokens, 0)
			claim(true, { { 266, 5 }, { 268, 5 } })
			claim(true, { { 266, 5 }, { 268, 5 } })
			t.check(count(266) == 5 and count(268) == 5 and DailyReward.isRewardTaken(p:getId()),
				"a free claim beside the shrine works once; the second in the same tick is refused (health " .. count(266)
				.. ", mana " .. count(268) .. ")")
			t.check(p:getStorageValue(S.currentDayStreak) == 1, "the lane moved on to day 2")

			-- 3. an Instant Reward Access: a refused pick (too many items) keeps it; a good one spends exactly one
			for _, item in ipairs(inbox:getItems(true)) do
				if not inboxBefore[item] then
					item:remove()
				end
			end
			openDay(0)
			p:setStorageValue(S.collectionTokens, 2)
			claim(false, { { 266, 8 }, { 268, 8 } })
			t.check(p:getCollectionTokens() == 2 and newItems() == 0 and not DailyReward.isRewardTaken(p:getId()),
				"a refused pick keeps the Instant Reward Access (" .. p:getCollectionTokens() .. " of 2 left, " .. newItems() .. " items)")
			claim(false, { { 266, 4 }, { 268, 6 } })
			t.check(p:getCollectionTokens() == 1 and count(266) == 4 and count(268) == 6 and DailyReward.isRewardTaken(p:getId()),
				"a claim with an Instant Reward Access spends one (" .. p:getCollectionTokens() .. " left) and gives the reward")
			claim(false, { { 266, 4 }, { 268, 6 } })
			t.check(p:getCollectionTokens() == 1 and count(266) == 4, "a second claim in the same cycle is refused and costs nothing")

			-- 4. day 6: two training swords are two items with 50 charges each
			for _, item in ipairs(inbox:getItems(true)) do
				if not inboxBefore[item] then
					item:remove()
				end
			end
			openDay(5)
			claim(true, { { 28540, 2 } })
			t.check(count(28540, 50) == 2, "two training swords are two items with 50 charges each (" .. count(28540, 50) .. ")")

			-- 5. all or nothing: one free slot for two pieces
			for _, item in ipairs(inbox:getItems(true)) do
				if not inboxBefore[item] then
					item:remove()
				end
			end
			local inboxId = inbox:getId()
			rawset(Container, "getMaxCapacity", function(self, ...)
				if self:getId() == inboxId and self:getTopParent() == p then
					return #self:getItems(true) + 1
				end
				return realContainer.getMaxCapacity(self, ...)
			end)
			openDay(0)
			claim(true, { { 266, 5 }, { 268, 5 } })
			rawset(Container, "getMaxCapacity", realContainer.getMaxCapacity)
			t.check(newItems() == 0 and not DailyReward.isRewardTaken(p:getId()),
				"one free slot for two pieces: nothing given, the day still open (" .. newItems() .. " items)")

			-- 6. all or nothing: the inbox refuses the second piece
			local calls = 0
			rawset(Container, "addItem", function(self, ...)
				if self:getTopParent() == p and self:getId() == inboxId then
					calls = calls + 1
					if calls == 2 then
						return nil
					end
				end
				return realContainer.addItem(self, ...)
			end)
			claim(true, { { 266, 5 }, { 268, 5 } })
			rawset(Container, "addItem", realContainer.addItem)
			t.check(newItems() == 0 and not DailyReward.isRewardTaken(p:getId()),
				"a piece the inbox refuses: the first taken back, the day still open (" .. newItems() .. " items)")

			-- 7. (the adversarial review) a list with a hole: an id not on the list, then one on it: refused, the day open
			claim(true, { { 9999, 0 }, { 266, 5 } })
			t.check(newItems() == 0 and not DailyReward.isRewardTaken(p:getId()) and p:getStorageValue(S.currentDayStreak) == 0,
				"an id not on the list before one on it: refused, the day still open (" .. newItems() .. " items)")

			-- 8. no free capacity: the Store inbox weighs nothing (D19), so the reward comes all the same
			local total = p:getCapacity()
			p:setCapacity(0)
			local base = total - p:getCapacity()
			openDay(5)
			local ok3, err3 = pcall(claim, true, { { 28540, 2 } })
			p:setCapacity(base)
			p:syncStoreInboxCapacity()
			t.check(ok3 and count(28540, 50) == 2 and DailyReward.isRewardTaken(p:getId()),
				"no free capacity: two training swords all the same (" .. count(28540, 50) .. ", " .. tostring(err3) .. ")")
			for _, item in ipairs(inbox:getItems(true)) do
				if not inboxBefore[item] then
					item:remove()
				end
			end
			p:syncStoreInboxCapacity()

			-- 9. no free claim from a square outside a protection zone, nor beside a house's shrine from outside the house
			local here = p:getPosition()
			local realTile = { hasFlag = rawget(Tile, "hasFlag"), getHouse = rawget(Tile, "getHouse") }
			local fakeHouse = { getId = function()
				return 999999
			end }
			local function stubbed(fn)
				local okS, errS = pcall(fn)
				rawset(Tile, "hasFlag", realTile.hasFlag)
				rawset(Tile, "getHouse", realTile.getHouse)
				if not okS then
					t.check(false, "error: " .. tostring(errS))
				end
			end
			openDay(0)
			stubbed(function()
				rawset(Tile, "hasFlag", function(self, flag, ...)
					if flag == TILESTATE_PROTECTIONZONE and self:getPosition() == here then
						return false
					end
					return realTile.hasFlag(self, flag, ...)
				end)
				claim(true, { { 266, 5 }, { 268, 5 } })
			end)
			t.check(newItems() == 0 and not DailyReward.isRewardTaken(p:getId()), "beside the shrine but on no protection zone square: refused")
			stubbed(function()
				rawset(Tile, "getHouse", function(self, ...)
					if self:getPosition() == shrine then
						return fakeHouse
					end
					return realTile.getHouse(self, ...)
				end)
				claim(true, { { 266, 5 }, { 268, 5 } })
			end)
			t.check(newItems() == 0 and not DailyReward.isRewardTaken(p:getId()), "beside a house's shrine from outside the house: refused")
		end)
		for name, fn in pairs(realContainer) do
			rawset(Container, name, fn)
		end
		if not ok2 then
			t.check(false, "error: " .. tostring(err2))
		end
		t.after(1600, function(t)
			local p3 = Player("Bot Tester 3")
			-- back where it was, but never among monsters: a square outside a protection zone means its temple
			-- (server 2's Bot Tester 3 was saved in the Thais sewers once, where cave rats kept it from logging out)
			local tile = Tile(saved.pos)
			local home = (tile and tile:hasFlag(TILESTATE_PROTECTIONZONE)) and saved.pos or (p3 and p3:getTown():getTemplePosition())
			if p3 then
				p3:teleportTo(home)
			end
			putBack()
			t.check(p3 and p3:getPosition() == home, "Bot Tester 3 is back where it was, or in its temple if that was no protection zone ("
				.. (home and home:toString() or "?") .. ")")
			t.done()
		end)
	end)
end
