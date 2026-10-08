-- The rewards that last 7 days, across a save and a real login (the reward wall chat, 2026-10-08; owner D98 (2)); the
-- first half. Bot Tester 3 claims day 5 beside a shrine (the converter and the scroll, each with its expiry and look
-- text), and is left with an expired training sword in its Store inbox and an expired day-7 boost (20 daily minutes of
-- 35). run.ps1 then logs the bot out (its save) and rw_expiry_relog_b logs it in again: the login's
-- DailyReward.expireAtLogin (in DailyReward.init, from the module this half loads from disk) must take the sword and
-- the 20 minutes, and the save must have kept the day-5 items' expiry and text and the boost's KV keys. The state to put
-- back is written to a file before anything changes (RwExpiryRelogLib); a leftover from a run cut short is put back
-- first; on a failure here everything is put back at once. Server 2.
-- Run: run.ps1 -Server 2 -Bots 3 -Seconds 20 rw_expiry_relog_a, then run.ps1 -Server 2 -Bots 3 -Seconds 20 rw_expiry_relog_b
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rw_crash_lib.lua")
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rw_expiry_relog_lib.lua")

return function(t)
	local p = Player("Bot Tester 3")
	if not t.check(p ~= nil, "Bot Tester 3 is online") then
		return t.done()
	end
	dofile("data/libs/systems/daily_reward.lua")
	dofile("data/modules/scripts/daily_reward/daily_reward.lua")
	local leftover = RwExpiryRelogLib.read()
	if leftover then
		RwExpiryRelogLib.putBack(p, leftover)
		t.log("a run cut short had left its state: put back first")
	end
	local state = RwExpiryRelogLib.save(p)
	if not t.check(RwExpiryRelogLib.write(state), "the state to put back is in its file") then
		return t.done()
	end
	local ok, err = pcall(function()
		if not t.check(DailyReward.expiryKey ~= nil and DailyReward.expiryText ~= nil, "the rewards know when they expire") then
			return
		end
		local key = DailyReward.expiryKey
		local spot = RwCrash.besideShrine(p)
		if not t.check(spot ~= nil, "a free square beside a reward shrine") then
			return
		end
		p:teleportTo(spot)
		-- day 5, open (yesterday's cycle claimed)
		local S = DailyReward.storages
		p:setStorageValue(S.avoidDouble, GetScheduledLastServerSave() - 86400)
		p:setStorageValue(S.currentDayStreak, 4)
		local i, values = 0, { 0 }
		local function nextValue()
			i = i + 1
			return values[i] or 0
		end
		p:selectDailyReward({ getByte = nextValue, getU16 = nextValue })
		for _, item in ipairs(RwCrash.inboxSince(p, state.since)) do
			state.five[#state.five + 1] = { id = item:getId(), expires = item:getCustomAttribute(key), look = tostring(item:getAttribute(ITEM_ATTRIBUTE_DESCRIPTION)) }
		end
		if not t.check(#state.five >= 1 and type(state.five[1].expires) == "number", "day 5 claimed: " .. #state.five .. " items with their expiry") then
			return
		end
		-- an expired training sword in the inbox (its delivery mark: rw_expiry_relog_b finds it, if it is still there)
		local sword = p:getStoreInbox():addItem(28540, 50, INDEX_WHEREEVER, FLAG_NOLIMIT + FLAG_IGNOREAUTOSTACK)
		if not t.check(sword and true or false, "an expired training sword in the inbox") then
			return
		end
		sword:setAttribute(ITEM_ATTRIBUTE_STORE, systemTime())
		sword:setCustomAttribute(key, os.time() - 60)
		-- an expired day-7 boost: 20 daily minutes of 35
		p:setXpBoostTime(35 * 60)
		p:kv():set("daily-reward-xp-boost", 20)
		p:kv():set("daily-reward-xp-boost-expires", os.time() - 60)
		state.ready = true
	end)
	if not ok then
		t.check(false, "error: " .. tostring(err))
	end
	if state.ready and t.check(RwExpiryRelogLib.write(state), "left for the save and the login: " .. #state.five .. " day-5 items, an expired sword, an expired boost") then
		return t.done()
	end
	-- (a failure here: everything put back at once, the file with it)
	RwExpiryRelogLib.putBack(p, state)
	t.after(1600, function(t)
		t.check(RwExpiryRelogLib.home(state), "Bot Tester 3 is back in a protection zone")
		t.done()
	end)
end
