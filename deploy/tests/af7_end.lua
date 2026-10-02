-- An Ancient Feud, step 8 (deploy/LION-SANCTUM-DESIGN.md): the goblin zombie cask comes alive when used and turns back
-- after 3 seconds; the door from the Hyaena Lairs into the sanctum stays sealed until the quest's end and opens with
-- the shortcut key (one-tick visits); Domizian: no trade before the end, then his reward (both lion mosaics, the
-- shortcuts, stage 13, the Quest Log), his trade, his thanks for "curse"/"king"/"sanctum", a new Lion Ring after the
-- quest. Bot Tester 1's quest storages and items are reset before and after.
-- Needs 1 bot (run.ps1 -Bots 1 -Seconds 60 af7_end).
local AF = AncientFeud
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")

local LAIRS_DOOR = Position(33159, 32322, 12)
local LAIRS_SIDE = Position(33159, 32323, 12)
local REWARD = "You found Heliodor and told him about the werehyaenas? He will consider to pardon me? I don't know how I could thank you! Take this as a small compensation for your efforts!"
local THANKS = "My king will consider to pardon me! Thank you again!"
local NEW_RING = "Take this ring, it will allow you to enter the lower part of the sanctum. Wear it while you touch one of the lion columns in the centre of the sanctum's upper floor. Then you will reach the lower part."

local snap

local function one(text, extra)
	return function(answers, bot)
		local ok = #answers == 1 and answers[1] == text
		local detail = table.concat(answers, " | ")
		if ok and extra and bot then
			local good, more = extra(bot)
			ok, detail = good, detail .. " (" .. more .. ")"
		end
		return ok, detail
	end
end

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Domizian", lines = {
		{ "hi", "Greetings, traveller!" },
		{ "trade", function(answers, bot)
			return #answers == 0 and AF.stage(bot) == AF.STAGE.HELIODOR, "no trade before the end (" .. table.concat(answers, " | ") .. ")"
		end },
		{ "mission", one(REWARD, function(bot)
			local mosaics = bot:getItemCount(AF.ITEM.MOSAIC_MANE) == 1 and bot:getItemCount(AF.ITEM.MOSAIC_HEAD) == 1
			local log = AF.questLog(bot)
			return mosaics and bot:getStorageValue(AF.SHORTCUT) == 1 and AF.stage(bot) == AF.STAGE.DONE and log:find("trades with you", 1, true) ~= nil,
				"Lion Mosaic (Mane) and (Head), the shortcuts, stage 13, the Quest Log tells about the trade and the shortcuts"
		end) },
		{ "trade", "Of course, let me see what you have." },
		{ "curse", one(THANKS) },
		{ "king", one(THANKS) },
		{ "sanctum", one(THANKS) },
		{ "lost lion ring", one(NEW_RING, function(bot)
			return bot:getItemCount(AF.ITEM.RING) == 1, "a new Lion Ring after the quest"
		end) },
		{ "bye", function(answers, bot)
			AFT.reset(bot)
			local fixed = AFT.restoreItems(bot, snap)
			return #answers == 1 and answers[1] == "Farewell.", table.concat(answers, " | ") .. " (storages reset; items: " .. fixed .. ")"
		end },
	} },
})

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	AFT.reset(bot)
	snap = AFT.snapshot(bot)
	local home = bot:getPosition()
	local items = AFT.handlers(t, AFT.ITEMS_SCRIPT)
	local door = AFT.handlers(t, "data/scripts/actions/doors/quest_door.lua")

	-- the goblin zombie cask
	bot:addItem(AF.ITEM.GOBLIN_CASK, 1)
	local cask = bot:getItemById(AF.ITEM.GOBLIN_CASK, true)
	items[AF.ITEM.GOBLIN_CASK].onUse(bot, cask, cask:getPosition(), cask, cask:getPosition(), false)
	t.check(bot:getItemCount(AF.ITEM.GOBLIN_CASK_ACTIVE) == 1 and bot:getItemCount(AF.ITEM.GOBLIN_CASK) == 0, "the goblin zombie cask, used: it comes alive (34078)")

	-- the Lairs door: sealed before the end, open with the shortcut key
	local cap = AFT.captureMessages(bot)
	local sealed = AFT.visit(bot, LAIRS_SIDE, home, function(v)
		local d = Tile(LAIRS_DOOR):getItemById(31570)
		door[31570].onUse(v, d, LAIRS_DOOR, d, LAIRS_DOOR, false)
		return Tile(LAIRS_DOOR):getItemById(31570) ~= nil and v:getPosition() == LAIRS_SIDE
	end)
	local sealedText = false
	for _, m in ipairs(cap.messages) do
		sealedText = sealedText or m == "The door seems to be sealed against unwanted intruders."
	end
	cap.stop()
	t.check(sealed and sealedText, "the door from the Hyaena Lairs before the quest's end: sealed")

	t.after(1300, function(t)
		local b = Player("Bot Tester 1")
		b:setStorageValue(AF.SHORTCUT, 1)
		local opened = AFT.visit(b, LAIRS_SIDE, home, function(v)
			local d = Tile(LAIRS_DOOR):getItemById(31570)
			door[31570].onUse(v, d, LAIRS_DOOR, d, LAIRS_DOOR, false)
			return Tile(LAIRS_DOOR):getItemById(31571) ~= nil and v:getPosition() == LAIRS_DOOR
		end)
		local closed = Tile(LAIRS_DOOR):getItemById(31570) ~= nil
		if not closed and Tile(LAIRS_DOOR):getItemById(31571) then
			Tile(LAIRS_DOOR):getItemById(31571):transform(31570)
		end
		b:setStorageValue(AF.SHORTCUT, -1)
		t.check(opened and closed, string.format("with the shortcut key: the door opens and the bot steps in (%s), closed again behind it (%s)", tostring(opened), tostring(closed)))
		t.after(3000, function(t)
			local c = Player("Bot Tester 1")
			t.check(c:getItemCount(AF.ITEM.GOBLIN_CASK) == 1 and c:getItemCount(AF.ITEM.GOBLIN_CASK_ACTIVE) == 0, "after 3 seconds the cask is back to 33948 (items.xml decay)")
			AF.setStage(c, AF.STAGE.HELIODOR)
			dialogue(t)
		end)
	end)
end
