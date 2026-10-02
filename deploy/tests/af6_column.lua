-- An Ancient Feud, step 6 (deploy/LION-SANCTUM-DESIGN.md): the Lion Ring can be worn (its ring slot, items.xml's
-- moveevent block); the lion column takes the bot down only with the ring worn (stage 9) or after the quest without
-- it, and back up always; the statue on top of the Lion's Rock only after the quest, the ante-room's statue back
-- always. The real script's handlers (by position) with the real column/statue items; every teleport is a one-tick
-- visit (in, use, out). Bot Tester 1's quest storages and items are reset before and after.
-- Needs 1 bot (run.ps1 -Bots 1 -Seconds 40 af6_column).
local AF = AncientFeud
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")

local SCRIPT = "data-otservbr-global/scripts/quests/grimvale/actions_ancient_feud_entrances.lua"

local function key(p)
	return string.format("%d,%d,%d", p.x, p.y, p.z)
end

-- uses the way at `from` while standing at `stand`; returns where the bot ended up (before it goes back home)
local function has(cap, text)
	for _, m in ipairs(cap.messages) do
		if m == text then
			return true
		end
	end
	return false
end

-- (leaving and entering the temple adds the stamina zone notices to the messages)
local function where(p, cap)
	return string.format(" [at %d,%d,%d; messages: %s]", p.x, p.y, p.z, table.concat(cap.messages, " | "))
end
local function use(bot, ways, from, stand, home)
	return AFT.visit(bot, stand, home, function(v)
		local tile = Tile(from)
		local item = tile and (tile:getItemById(33085) or tile:getItemById(33086) or tile:getTopTopItem())
		ways[key(from)].onUse(v, item, from, item, from, false)
		return v:getPosition()
	end)
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	AFT.reset(bot)
	local snap = AFT.snapshot(bot)
	local home = bot:getPosition()
	local _, ways = AFT.handlers(t, SCRIPT)
	t.check(ways[key(AF.POS.columnDown)] and ways[key(AF.POS.columnUp)] and ways[key(AF.POS.topStatue)] and ways[key(AF.POS.anteRoomStatue)], "the four ways are registered at the column, the column below, the top statue and the ante-room statue")
	local oldRing = bot:getSlotItem(CONST_SLOT_RING)
	if not t.check(oldRing == nil, "Bot Tester 1's ring slot is empty") then
		return t.done()
	end

	local cap = AFT.captureMessages(bot)
	local steps = {
		function(b)
			-- stage 9, the ring in the backpack: refused
			AF.setStage(b, AF.STAGE.RING)
			b:addItem(AF.ITEM.RING, 1)
			cap.clear()
			local at = use(b, ways, AF.POS.columnDown, AF.POS.upperSanctum, home)
			t.check(at == AF.POS.upperSanctum and has(cap, AF.MSG.NOT_WORTHY), "the ring in the backpack: refused, the bot stays" .. where(at, cap))
			-- the ring worn
			b:removeItem(AF.ITEM.RING, 1)
			b:addItem(AF.ITEM.RING, 1, false, 1, CONST_SLOT_RING)
			local worn = b:getSlotItem(CONST_SLOT_RING)
			t.check(worn ~= nil and worn:getId() == AF.ITEM.RING, "the Lion Ring sits in the ring slot (it can be worn)")
		end,
		function(b)
			cap.clear()
			local at = use(b, ways, AF.POS.columnDown, AF.POS.upperSanctum, home)
			t.check(at == AF.POS.lowerSanctum and not has(cap, AF.MSG.NOT_WORTHY), "wearing the ring at stage 9: the column takes the bot down to 33090,32280,12" .. where(at, cap))
		end,
		function(b)
			local at = use(b, ways, AF.POS.columnUp, AF.POS.lowerSanctum, home)
			t.check(at == AF.POS.upperSanctum, "the column below takes the bot back up to 33092,32315,11" .. where(at, cap))
			-- the ring worn but no quest: refused
			AF.setStage(b, AF.STAGE.KILLS)
			cap.clear()
			at = use(b, ways, AF.POS.columnDown, AF.POS.upperSanctum, home)
			t.check(at == AF.POS.upperSanctum and has(cap, AF.MSG.NOT_WORTHY), "the ring worn before Domizian gave it (stage 8): refused" .. where(at, cap))
		end,
		function(b)
			-- after the quest: no ring needed
			b:removeItem(AF.ITEM.RING, 1)
			AF.setStage(b, AF.STAGE.DONE)
			b:setStorageValue(AF.SHORTCUT, 1)
			local at = use(b, ways, AF.POS.columnDown, AF.POS.upperSanctum, home)
			t.check(at == AF.POS.lowerSanctum and b:getItemCount(AF.ITEM.RING) == 0, "after the quest, without the ring: the column takes the bot down" .. where(at, cap))
		end,
		function(b)
			-- the top statue: only after the quest
			b:setStorageValue(AF.SHORTCUT, -1)
			cap.clear()
			local at = use(b, ways, AF.POS.topStatue, AF.POS.lionsRockTop, home)
			t.check(at == AF.POS.lionsRockTop and has(cap, AF.MSG.NOT_WORTHY), "the statue on top of the Lion's Rock before the quest's end: refused" .. where(at, cap))
			b:setStorageValue(AF.SHORTCUT, 1)
			at = use(b, ways, AF.POS.topStatue, AF.POS.lionsRockTop, home)
			t.check(at == AF.POS.anteRoom, "after the quest: the statue takes the bot to the sanctum's ante-room 33117,32252,10" .. where(at, cap))
		end,
		function(b)
			-- the way back out works for anyone
			b:setStorageValue(AF.SHORTCUT, -1)
			AF.setStage(b, 0)
			local at = use(b, ways, AF.POS.anteRoomStatue, AF.POS.anteRoom, home)
			t.check(at == AF.POS.lionsRockTop, "the ante-room's statue takes anyone back to the top of the Lion's Rock")
			at = use(b, ways, AF.POS.columnUp, AF.POS.lowerSanctum, home)
			t.check(at == AF.POS.upperSanctum, "the column below takes anyone up")
			cap.stop()
			AFT.reset(b)
			local fixed = AFT.restoreItems(b, snap)
			t.check(b:getSlotItem(CONST_SLOT_RING) == nil and b:getPosition() == home, "storages reset, items back (" .. fixed .. "), the bot at home")
		end,
	}
	local function run(i)
		return function(t)
			local b = Player("Bot Tester 1")
			if not b then
				t.check(false, "Bot Tester 1 stayed online")
				return t.done()
			end
			if i > #steps then
				return t.done()
			end
			local ok, err = pcall(steps[i], b)
			if not ok then
				t.check(false, "Lua error: " .. tostring(err))
				cap.stop()
			end
			t.after(1300, run(i + 1))
		end
	end
	run(1)(t)
end
