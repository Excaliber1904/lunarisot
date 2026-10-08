-- The daily rewards of days 5, 6 and 7 last 7 days (the reward wall chat, 2026-10-08; owner D98 (2); TibiaWiki "Daily
-- Reward System", "Temple Teleport Scroll"): the items of days 5 and 6 get the time they expire (a custom attribute) and
-- say so when looked at, after the item's own sentence; day 1's potions do not expire; day 7's XP boost gets its 7 days,
-- and an earlier day 7's minutes whose 7 days are over go before the new boost tops it up (bought minutes stay); an
-- expired item is gone when it is used (DailyReward.removeIfExpired; the items' use scripts are rw_expiry_hooks) and at
-- the next login from the Store inbox, a bag in it and the character's slots (a ring stands in for a reward held in a
-- hand: Bot Tester 3's hands are full, the slot code is the same), while one that has not expired stays; the login takes
-- the boost's unused minutes only after its 7 days. Through the real claims beside a shrine and the real login step
-- (DailyReward.init). The module is loaded from disk (dofile), so an old copy can be tested without a restart. Bot Tester
-- 3 on server 2; its state, jokers, inbox, slots, XP boost, place and history rows are put back. The save and a real
-- login: rw_expiry_relog_a/b.
-- Run: run.ps1 -Server 2 -Bots 3 -Seconds 30 rw_expiry
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rw_crash_lib.lua")

local OWN_SENTENCE = "You bought this item in the Store or gained it as a daily reward. This item cannot be traded."

return function(t)
	local p = Player("Bot Tester 3")
	if not t.check(p ~= nil, "Bot Tester 3 is online") then
		return t.done()
	end
	dofile("data/libs/systems/daily_reward.lua")
	dofile("data/modules/scripts/daily_reward/daily_reward.lua")
	local S = DailyReward.storages
	local saved = {
		avoidDouble = p:getStorageValue(S.avoidDouble),
		day = p:getStorageValue(S.currentDayStreak),
		next = p:getStorageValue(S.nextRewardTime),
		notify = p:getStorageValue(S.notifyReset),
		jokerMonth = p:getStorageValue(S.avoidDoubleJoker),
		jokers = p:getStorageValue(S.jokerTokens),
		streak = p:kv():scoped("daily-reward"):get("streak") or false,
		boostTime = p:getXpBoostTime(),
		boostPercent = p:getXpBoostPercent(),
		boostLeft = p:kv():get("daily-reward-xp-boost") or false,
		boostUntil = p:kv():get("daily-reward-xp-boost-expires") or false,
		prey = p:getPreyCards(),
		pos = p:getPosition(),
	}
	local historyId = 0
	local rid = db.storeQuery("SELECT MAX(`id`) AS `id` FROM `daily_reward_history`")
	if rid then
		historyId = Result.getNumber(rid, "id")
		Result.free(rid)
	end
	local inbox = p:getStoreInbox()
	-- (the claims' items: those delivered from now on, RwCrash.inboxSince; the items the test adds itself are kept in
	-- `made`, by their own references: never told apart by their userdata)
	local since = systemTime()
	local function newItems()
		return RwCrash.inboxSince(p, since)
	end
	local made = {}
	local function add(container, id, count)
		local item = container:addItem(id, count, INDEX_WHEREEVER, FLAG_NOLIMIT + FLAG_IGNOREAUTOSTACK)
		made[#made + 1] = item
		return item
	end
	-- an open day at a lane index (yesterday's cycle claimed)
	local function open(index)
		p:setStorageValue(S.avoidDouble, GetScheduledLastServerSave() - 86400)
		p:setStorageValue(S.currentDayStreak, index)
	end
	local function claim(values)
		local i = 0
		local function nextValue()
			i = i + 1
			return values[i] or 0
		end
		return p:selectDailyReward({ getByte = nextValue, getU16 = nextValue })
	end
	local function near(value, want)
		return type(value) == "number" and math.abs(value - want) <= 5
	end
	local week = 7 * 24 * 60 * 60
	local premium = (configManager.getBoolean(configKeys.VIP_SYSTEM_ENABLED) and p:isVip()) or p:isPremium()
	local boostKv = p:kv()

	local spot = RwCrash.besideShrine(p)
	local ok, err = pcall(function()
		if not t.check(spot ~= nil, "a free square beside a reward shrine") then
			return
		end
		p:teleportTo(spot)
		if not t.check(DailyReward.expiryKey ~= nil and DailyReward.expiryText ~= nil, "the rewards know when they expire") then
			return
		end
		local key = DailyReward.expiryKey
		local fixed = DailyReward.expiryText(os.time({ year = 2026, month = 10, day = 15, hour = 6, min = 0, sec = 0 }))
		t.check(fixed == "It expires on 15 October 2026 at 06:00, US Eastern.", "the expiry's words (" .. fixed .. ")")

		-- day 5: both items expire in 7 days and say so after their own sentence
		open(4)
		local claimed = os.time()
		claim({ 0 })
		local five = newItems()
		local stamped, looks = #five == (premium and 2 or 1), {}
		for _, item in ipairs(five) do
			local expires = item:getCustomAttribute(key)
			stamped = stamped and near(expires, claimed + week)
			local look = tostring(item:getAttribute(ITEM_ATTRIBUTE_DESCRIPTION))
			looks[#looks + 1] = look
			stamped = stamped and type(expires) == "number" and look == OWN_SENTENCE .. " " .. DailyReward.expiryText(expires)
		end
		t.check(stamped, "day 5: the converter and the scroll expire in 7 days and say so (" .. #five .. " items: " .. table.concat(looks, " / ") .. ")")
		for _, item in ipairs(five) do
			item:remove()
		end

		-- day 6: two training weapons, each with its 7 days (they have no sentence of their own)
		open(5)
		claim({ 0, 1, 28540, 2 })
		local six = newItems()
		local sixStamped, sixLook = #six == 2, ""
		for _, item in ipairs(six) do
			local expires = item:getCustomAttribute(key)
			sixLook = tostring(item:getAttribute(ITEM_ATTRIBUTE_DESCRIPTION))
			sixStamped = sixStamped and near(expires, claimed + week) and type(expires) == "number" and sixLook == DailyReward.expiryText(expires)
		end
		t.check(sixStamped, "day 6: each training weapon expires in 7 days and says so (" .. #six .. " items: " .. sixLook .. ")")
		for _, item in ipairs(six) do
			item:remove()
		end

		-- day 1: potions do not expire
		open(0)
		claim({ 0, 1, 266, 5 })
		local one = newItems()
		local oneLook = one[1] and one[1]:getAttribute(ITEM_ATTRIBUTE_DESCRIPTION)
		t.check(#one >= 1 and one[1]:getCustomAttribute(key) == nil and (oneLook == nil or oneLook == ""), "day 1: the potions do not expire")
		for _, item in ipairs(one) do
			item:remove()
		end

		-- day 7, with an earlier day 7's 20 minutes whose 7 days are over, beside 15 bought minutes: the 20 go first
		local reward = premium and DailyReward.rewards[7].premiumAccount or DailyReward.rewards[7].freeAccount
		p:setXpBoostTime(35 * 60)
		boostKv:set("daily-reward-xp-boost", 20)
		boostKv:set("daily-reward-xp-boost-expires", os.time() - 60)
		open(6)
		claim({ 0 })
		t.check(p:getXpBoostTime() == (15 + reward) * 60 and boostKv:get("daily-reward-xp-boost") == reward and near(boostKv:get("daily-reward-xp-boost-expires"), claimed + week),
			"day 7: the old day 7's unused minutes go, the bought ones stay, the new " .. reward .. " minutes get 7 days (" .. p:getXpBoostTime() .. " s)")

		-- an expired item is gone when used (the use scripts call this first)
		local scroll = add(inbox, 25718, 1)
		scroll:setCustomAttribute(key, os.time() - 1)
		t.check(DailyReward.removeIfExpired(p, scroll) and scroll:getParent() == nil, "an expired scroll is gone when used")
		local fresh = add(inbox, 25718, 1)
		fresh:setCustomAttribute(key, os.time() + 3600)
		t.check(not DailyReward.removeIfExpired(p, fresh) and fresh:getParent() ~= nil, "one that has not expired is used as usual")

		-- the login: expired items go from the inbox, a bag in it and a slot; others stay; the boost's 7 days are not over
		local inBox = add(inbox, 25719, 100)
		inBox:setCustomAttribute(key, os.time() - 60)
		local bag = add(inbox, 2853, 1)
		local inBag = bag and add(bag, 28540, 50)
		if inBag then
			inBag:setCustomAttribute(key, os.time() - 60)
		end
		local ring
		if not p:getSlotItem(CONST_SLOT_RING) then
			ring = Game.createItem(3063, 1)
			if ring and p:addItemEx(ring, false, CONST_SLOT_RING) == RETURNVALUE_NOERROR then
				made[#made + 1] = ring
				ring:setCustomAttribute(key, os.time() - 60)
			else
				ring = nil
			end
		end
		-- a worn Store container (the Moon Hunts' Moon Backpack takes reward items while it is in the inbox): a Store-marked
		-- bag stood in for in the ammo slot (Bot Tester 3's backpack slot is its own backpack's)
		local worn = Game.createItem(2853, 1)
		local inWorn = worn and worn:addItem(28540, 50, INDEX_WHEREEVER, FLAG_NOLIMIT)
		if worn then
			worn:setAttribute(ITEM_ATTRIBUTE_STORE, systemTime())
		end
		if inWorn then
			inWorn:setCustomAttribute(key, os.time() - 60)
		end
		local realSlotItem = rawget(Player, "getSlotItem")
		local boostBefore = p:getXpBoostTime()
		rawset(Player, "getSlotItem", function(self, slot, ...)
			if worn and slot == CONST_SLOT_AMMO and self:getId() == p:getId() then
				return worn
			end
			return realSlotItem(self, slot, ...)
		end)
		local okInit, errInit = pcall(DailyReward.init, p:getId())
		rawset(Player, "getSlotItem", realSlotItem)
		if not okInit then
			error(errInit, 0)
		end
		t.check(inBox:getParent() == nil and fresh:getParent() ~= nil, "the login takes the expired converter from the inbox and leaves the scroll that has not expired")
		t.check(inBag ~= nil and inBag:getParent() == nil and bag:getParent() ~= nil, "and the expired training sword from a bag in the inbox (the bag stays)")
		t.check(ring ~= nil and ring:getParent() == nil and p:getSlotItem(CONST_SLOT_RING) == nil, "and the expired item from a slot (a ring in the ring slot)")
		t.check(inWorn and inWorn:getParent() == nil, "and the expired training sword from a worn Store container")
		t.check(p:getXpBoostTime() == boostBefore and boostKv:get("daily-reward-xp-boost") == reward, "and leaves day 7's boost before its 7 days are over (" .. p:getXpBoostTime() .. " s)")

		-- the login after the boost's 7 days: its unused minutes go, the bought ones stay
		boostKv:set("daily-reward-xp-boost-expires", os.time() - 1)
		DailyReward.init(p:getId())
		t.check(p:getXpBoostTime() == 15 * 60 and boostKv:get("daily-reward-xp-boost") == nil and boostKv:get("daily-reward-xp-boost-expires") == nil,
			"the login after its 7 days takes the boost's unused minutes and keeps the bought ones (" .. p:getXpBoostTime() .. " s)")

		-- no boost left, but the daily minutes' keys stayed (the KV can stay 1-2 minutes above what is left): the login
		-- clears them, so a boost bought later is never taken for them
		p:setXpBoostTime(0)
		boostKv:set("daily-reward-xp-boost", 2)
		boostKv:set("daily-reward-xp-boost-expires", os.time() + 3600)
		DailyReward.init(p:getId())
		t.check(p:getXpBoostTime() == 0 and boostKv:get("daily-reward-xp-boost") == nil and boostKv:get("daily-reward-xp-boost-expires") == nil,
			"with no boost left, the login clears the daily minutes' keys")
	end)
	if not ok then
		t.check(false, "error: " .. tostring(err))
	end
	-- put back: the items of the test, the history rows, the state, the jokers, the boost, the place
	for _, item in ipairs(newItems()) do
		item:remove()
	end
	for i = #made, 1, -1 do
		local item = made[i]
		if item and item:getParent() then
			item:remove()
		end
	end
	db.query("DELETE FROM `daily_reward_history` WHERE `id` > " .. historyId .. " AND `player_id` = " .. p:getGuid())
	p:setStorageValue(S.avoidDouble, saved.avoidDouble)
	p:setStorageValue(S.currentDayStreak, saved.day)
	p:setStorageValue(S.nextRewardTime, saved.next)
	p:setStorageValue(S.notifyReset, saved.notify)
	p:setStorageValue(S.avoidDoubleJoker, saved.jokerMonth)
	p:setStorageValue(S.jokerTokens, saved.jokers)
	if saved.streak == false then
		p:kv():scoped("daily-reward"):remove("streak")
	else
		p:kv():scoped("daily-reward"):set("streak", saved.streak)
	end
	p:setXpBoostTime(saved.boostTime)
	p:setXpBoostPercent(saved.boostPercent)
	for name, value in pairs({ ["daily-reward-xp-boost"] = saved.boostLeft, ["daily-reward-xp-boost-expires"] = saved.boostUntil }) do
		if value == false then
			boostKv:remove(name)
		else
			boostKv:set(name, value)
		end
	end
	RwCrash.syncCollected(p)
	t.check(p:getPreyCards() == saved.prey and p:getXpBoostTime() == saved.boostTime and p:getStorageValue(S.jokerTokens) == saved.jokers,
		"Bot Tester 3's wildcards, XP boost and jokers are as before")
	t.after(1600, function(t)
		local p2 = Player("Bot Tester 3")
		local tile = Tile(saved.pos)
		local home = (tile and tile:hasFlag(TILESTATE_PROTECTIONZONE)) and saved.pos or (p2 and p2:getTown():getTemplePosition())
		if p2 then
			p2:teleportTo(home)
		end
		t.check(p2 and p2:getPosition() == home, "Bot Tester 3 is back in a protection zone")
		t.done()
	end)
end
