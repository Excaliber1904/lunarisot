-- The use scripts of the daily rewards that last 7 days (the reward wall chat, 2026-10-08; owner D98 (2)): an expired
-- temple teleport scroll, temporary gold converter or training weapon is gone when it is used, with a message, and the
-- use does nothing more (the code before teleported, converted the coins, or went on to the dummy check); one that has
-- not expired works as before, and the converter's last charge takes it away. The module (DailyReward) and each script
-- are loaded from disk, the scripts with a stand-in for Action() (as rw_scroll_rules), so an old copy can be tested
-- without a restart; each is called with Bot Tester 3 and real items: the scroll in its temple (a protection zone, no
-- fight), the converter on 100 gold coins in its backpack, the training sword with no target. Bot Tester 3's place,
-- money and the test's items are put back. Server 2.
-- Run: run.ps1 -Server 2 -Bots 3 -Seconds 20 rw_expiry_hooks
dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rw_crash_lib.lua")

-- the script's onUse, from its file on disk
local function loadUse(path)
	local captured
	local env = setmetatable({
		Action = function()
			local action = {}
			function action.id() end
			function action.allowFarUse() end
			function action.register() end
			captured = action
			return action
		end,
	}, { __index = _G })
	local chunk = assert(loadfile(path))
	setfenv(chunk, env)
	chunk()
	return captured and captured.onUse
end

return function(t)
	local p = Player("Bot Tester 3")
	if not t.check(p ~= nil, "Bot Tester 3 is online") then
		return t.done()
	end
	dofile("data/libs/systems/daily_reward.lua")
	dofile("data/modules/scripts/daily_reward/daily_reward.lua")
	local key = DailyReward.expiryKey or "daily-reward-expires"
	local scrollUse = loadUse("data-otservbr-global/scripts/actions/other/temple_scroll.lua")
	local converterUse = loadUse("data/scripts/actions/items/gold_converter.lua")
	local trainingUse = loadUse("data/scripts/actions/items/exercise_training_weapons.lua")
	if not t.check(scrollUse and converterUse and trainingUse, "the three use scripts are loaded") then
		return t.done()
	end
	local home = p:getPosition()
	local temple = p:getTown():getTemplePosition()
	local stand = Position(temple.x + 1, temple.y, temple.z) -- in the temple: a protection zone, not the temple square
	local inbox = p:getStoreInbox()
	-- (getSlotItem gives a container its Container methods; Item:getContainer() gives a userdata with none in Canary 3.6.1)
	local backpack = p:getSlotItem(CONST_SLOT_BACKPACK)
	if backpack and not backpack:isContainer() then
		backpack = nil
	end
	local money = p:getMoney()
	local platinum = p:getItemCount(ITEM_PLATINUM_COIN)
	local made = {}
	local said = {}
	local function add(container, id, count, expires)
		local item = container:addItem(id, count, INDEX_WHEREEVER, FLAG_NOLIMIT + FLAG_IGNOREAUTOSTACK)
		made[#made + 1] = item
		if item and expires then
			item:setCustomAttribute(key, expires)
		end
		return item
	end
	local function use(onUse, item, target)
		said = {}
		local ok, result = pcall(onUse, p, item, p:getPosition(), target, target and target:getPosition() or p:getPosition(), false)
		if not ok then
			t.check(false, "error: " .. tostring(result))
		end
		return result
	end
	local function told(text)
		return table.concat(said, " | "):find(text, 1, true) ~= nil
	end
	local realSend = rawget(Player, "sendTextMessage")
	local ok, err = pcall(function()
		rawset(Player, "sendTextMessage", function(self, kind, text, ...)
			if self:getId() == p:getId() then
				said[#said + 1] = tostring(text)
			end
			return realSend(self, kind, text, ...)
		end)
		if not t.check(backpack ~= nil, "Bot Tester 3 has a backpack") then
			return
		end
		p:teleportTo(stand)

		-- the temple teleport scroll
		local scroll = add(inbox, 25718, 1, os.time() - 60)
		use(scrollUse, scroll)
		t.check(scroll:getParent() == nil and p:getPosition() == stand and told("Your temple teleport scroll from the daily reward has expired."),
			"an expired scroll: gone, no teleport (" .. table.concat(said, " | ") .. ")")
		local fresh = add(inbox, 25718, 1, os.time() + 3600)
		use(scrollUse, fresh)
		t.check(fresh:getParent() == nil and p:getPosition() == temple, "one that has not expired: to the temple, used up (" .. p:getPosition():toString() .. ")")

		-- the temporary gold converter, on 100 gold coins
		local coins = add(backpack, ITEM_GOLD_COIN, 100)
		local converter = add(backpack, 25719, 100, os.time() - 60)
		use(converterUse, converter, coins)
		t.check(converter:getParent() == nil and coins:getParent() ~= nil and coins:getCount() == 100 and told("Your temporary gold converter from the daily reward has expired."),
			"an expired converter: gone, the coins as they were (" .. table.concat(said, " | ") .. ")")
		local good = add(backpack, 25719, 100, os.time() + 3600)
		local platinumBefore = p:getItemCount(ITEM_PLATINUM_COIN)
		use(converterUse, good, coins)
		t.check(coins:getParent() == nil and p:getItemCount(ITEM_PLATINUM_COIN) == platinumBefore + 1 and good:getCharges() == 99,
			"one that has not expired: 100 gold coins to 1 platinum coin, 99 charges left (" .. tostring(good:getParent() and good:getCharges()) .. ")")
		-- its last charge: the coins converted, and the converter gone with it (100 charges are 100 uses)
		local lastCoins = add(backpack, ITEM_GOLD_COIN, 100)
		local last = add(backpack, 25719, 1, os.time() + 3600)
		use(converterUse, last, lastCoins)
		t.check(lastCoins:getParent() == nil and last:getParent() == nil, "its last charge: the coins converted and the converter gone")

		-- a training weapon (no target: the code before went on to the dummy check and kept it)
		local sword = add(backpack, 28540, 50, os.time() - 60)
		use(trainingUse, sword, nil)
		t.check(sword:getParent() == nil and told("Your training sword from the daily reward has expired."), "an expired training sword: gone (" .. table.concat(said, " | ") .. ")")
		local keep = add(backpack, 28540, 50, os.time() + 3600)
		use(trainingUse, keep, nil)
		t.check(keep:getParent() ~= nil and keep:getCharges() == 50, "one that has not expired: kept, with its 50 charges")
	end)
	rawset(Player, "sendTextMessage", realSend)
	if not ok then
		t.check(false, "error: " .. tostring(err))
	end
	for _, item in ipairs(made) do
		if item and item:getParent() then
			item:remove()
		end
	end
	-- (the platinum coin the converter made)
	local extra = p:getItemCount(ITEM_PLATINUM_COIN) - platinum
	if extra > 0 then
		p:removeItem(ITEM_PLATINUM_COIN, extra)
	end
	t.check(p:getMoney() == money, "Bot Tester 3's money is as before (" .. p:getMoney() .. ")")
	-- (a moment for the teleport limit, then back where it was: a protection zone, or its temple)
	t.after(1600, function(t)
		local p2 = Player("Bot Tester 3")
		local tile = Tile(home)
		local back = (tile and tile:hasFlag(TILESTATE_PROTECTIONZONE)) and home or temple
		if p2 then
			p2:teleportTo(back)
		end
		t.check(p2 and p2:getPosition() == back, "Bot Tester 3 is back")
		t.done()
	end)
end
