-- An Ancient Feud: the stump on top of the Lion's Rock (owner 2026-10-02, D-AF15; ancient_feud_stump.lua,
-- AncientFeud.onStump). The stump (7958) is created at startup on the dry grass at 33136,32353,5, west of the arrival
-- square; the way up the rock to the lion statue (the shortcut, 33137,32352,5) stays open. Using it gives five lion's
-- manes (9691) once per character, only while Rhargu's demand is open; otherwise "The stump is empty."; without the
-- capacity the engine's own refusal. Bot Tester 1 uses the real stump item through its registered handler (the way up
-- is checked in a one-tick visit; the real client's use next to it is af13_stump_setup/check). Storages, items and capacity are put back. Needs 1 bot (run.ps1 -Bots 1 -Seconds 20
-- af13_stump). The real client's use: af13_stump_setup + "@use ..." + af13_stump_check.
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local AF = AncientFeud

local STUMP_FILE = "data-otservbr-global/scripts/quests/grimvale/ancient_feud_stump.lua"
local BESIDE = Position(33137, 32353, 5) -- next to the stump and the statue
local UP = Position(33141, 32362, 5) -- on the way up, south of the top

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local home = bot:getPosition()
	AFT.reset(bot)
	local snap = AFT.snapshot(bot)

	-- the map
	local tile = Tile(AF.POS.stump)
	local stump = tile and tile:getItemById(AF.ITEM.STUMP)
	t.check(stump ~= nil and tile:getItemById(9821) ~= nil, string.format("the stump (%d) stands on the dry grass at 33136,32353,5 (stack position %s)", AF.ITEM.STUMP, stump and tostring(tile:getThingIndex(stump)) or "-"))
	t.check(Tile(AF.POS.topStatue):getItemById(33085) ~= nil, "the lion statue (the shortcut) stands at 33137,32352,5")
	local blocks = tile:hasFlag(TILESTATE_BLOCKSOLID)
	local path = AFT.visit(bot, UP, home, function(v)
		return v:getPathTo(BESIDE, 0, 0, true, true, 30)
	end)
	t.check(path and #path > 0, string.format("the way up the rock to the statue is open: %d steps from 33141,32362,5 to the square in front of it (the stump %s)", path and #path or 0, blocks and "blocks its own square" or "can be walked over"))

	local _, byPos = AFT.handlers(t, STUMP_FILE)
	local handler = byPos[string.format("%d,%d,%d", AF.POS.stump.x, AF.POS.stump.y, AF.POS.stump.z)]
	if not t.check(handler ~= nil, "the stump's handler is registered on its square") then
		return t.done()
	end
	local cap = AFT.captureMessages(bot)
	local function use()
		cap.clear()
		local before = bot:getItemCount(AF.ITEM.LIONS_MANE)
		handler.onUse(bot, stump, AF.POS.stump, stump, AF.POS.stump, false)
		return bot:getItemCount(AF.ITEM.LIONS_MANE) - before, table.concat(cap.messages, " | ")
	end

	-- before Rhargu asked for food
	AF.setStage(bot, AF.STAGE.REPORTED)
	local got, text = use()
	t.check(got == 0 and text:find(AF.MSG.STUMP_EMPTY, 1, true) ~= nil, "before Rhargu's demand: nothing (" .. text .. ")")

	-- her demand open
	bot:setStorageValue(AF.STORAGE.RhargusDemand, 1)
	got, text = use()
	t.check(got == 5 and text:find(AF.MSG.STUMP_MANES, 1, true) ~= nil and bot:getStorageValue(AF.STORAGE.Stump) == 1 and AF.demandLog(bot):find("Five lion's manes: yes", 1, true) ~= nil, string.format("her demand open: %d lion's manes, \"%s\", the Quest Log ticks them", got, text))
	got, text = use()
	t.check(got == 0 and text:find(AF.MSG.STUMP_EMPTY, 1, true) ~= nil, "a second time: nothing (" .. text .. ")")

	-- once per character: also after the demand, and not again for one who had them
	bot:setStorageValue(AF.STORAGE.RhargusDemand, 2)
	bot:setStorageValue(AF.STORAGE.Stump, -1)
	got, text = use()
	t.check(got == 0 and text:find(AF.MSG.STUMP_EMPTY, 1, true) ~= nil, "after the food was given: nothing (" .. text .. ")")

	-- not enough capacity: the engine's refusal, nothing counted
	bot:setStorageValue(AF.STORAGE.RhargusDemand, 1)
	local capTotal, freeNow = bot:getCapacity(), bot:getFreeCapacity()
	bot:setCapacity(0)
	local base = capTotal - bot:getCapacity() -- setCapacity sets the base; gear, conditions and the wheel come on top
	bot:setCapacity(base - (freeNow - 100)) -- 1 oz free
	local cancels = {}
	local realCancel = rawget(Player, "sendCancelMessage")
	rawset(Player, "sendCancelMessage", function(self, message, ...)
		if self:getId() == bot:getId() then
			cancels[#cancels + 1] = tostring(message)
		end
		return realCancel(self, message, ...)
	end)
	got, text = use()
	rawset(Player, "sendCancelMessage", realCancel)
	local free = bot:getFreeCapacity()
	bot:setCapacity(base)
	t.check(got == 0 and #cancels == 1 and tonumber(cancels[1]) == RETURNVALUE_NOTENOUGHCAPACITY and bot:getStorageValue(AF.STORAGE.Stump) ~= 1, string.format("with %.2f oz free: \"not enough capacity\" (%s), nothing taken, still to be had", free / 100, table.concat(cancels, ",")))
	t.check(bot:getCapacity() == capTotal, "capacity back as it was")

	cap.stop()
	AFT.reset(bot)
	local fixed = AFT.restoreItems(bot, snap)
	t.check(bot:getPosition() == home, "Bot Tester 1 is home, storages reset, items put back (" .. (fixed ~= "" and fixed or "none") .. ")")
	t.done()
end
