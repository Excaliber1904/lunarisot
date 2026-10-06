-- Sanctuary of the Lizard God Quest (Dawnport's legion helmet) end to end (P0-A2 Dawnport start, quest lane 1,
-- 2026-10-05; truth: TibiaWiki "Sanctuary of the Lizard God Quest/Spoiler", deploy/quests/truth/dawnport-quest.md).
-- Bot Tester 1 through the quest's own handlers on the map's items: a pick on Some Cracks (32099,31930,7) leads down,
-- the sacred snakes carry their eggs, the teleport (uid 35010) sends a stranger back with its line, an egg on the altar
-- opens it (one egg taken), the dead human (uid 6006) gives the legion helmet once, then "empty". The bot's moves into
-- the cave and the sanctuary are recorded, not done (it never stands among the snakes); its items, the KV and the
-- quest KV are put back.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 30 dp3_sanctuary
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local DPT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/dp_lib.lua")

local EGG, HELMET, PICK = 21469, 3374, 3456
local CRACKS, BELOW = Position(32099, 31930, 7), Position(32099, 31930, 8)
local ALTAR, GATE, INSIDE = Position(32111, 31933, 8), Position(32112, 31936, 8), Position(32124, 31938, 8)
local CORPSE = Position(32143, 31910, 8)

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local items = AFT.snapshot(bot, { EGG, HELMET, PICK })
	local kv = bot:kv():scoped("lizard-god-teleport")
	local hadKey, hadQuest = kv:get("discovered") or false, bot:questKV("legiondawnport"):get("completed") or false
	kv:remove("discovered")
	bot:questKV("legiondawnport"):remove("completed")
	local capture = AFT.captureMessages(bot)
	local BACK = Position(GATE.x, GATE.y + 1, GATE.z) -- where a stranger is sent back to: a square of the snake cave
	local went = DPT.recordTeleports(bot, { BELOW, INSIDE, BACK })
	local ok, err = pcall(function()
		-- the way down
		local pick = bot:addItem(PICK, 1)
		local cracks = Tile(CRACKS):getItemById(6298)
		t.check(cracks ~= nil, "Some Cracks (6298) lie at 32099,31930,7")
		onUsePick(bot, pick, bot:getPosition(), cracks, CRACKS, false)
		t.check(went[1] == "32099,31930,8", "a pick on them leads down (" .. tostring(went[1]) .. ")")
		-- the eggs
		local drops = false
		for _, loot in ipairs(MonsterType("Sacred Snake"):getLoot()) do
			drops = drops or loot.itemId == EGG
		end
		t.check(drops, "sacred snakes carry Eggs of a Sacred Snake (21469)")
		-- the teleport before and after the offering
		local altar = DPT.handler(t, "data-otservbr-global/scripts/quests/dawnport/actions_legion_helmet.lua", "Action")
		local gate = DPT.handler(t, "data-otservbr-global/scripts/quests/dawnport/movements_legion_helmet.lua", "MoveEvent")
		local teleport = Tile(GATE):getItemById(1949)
		t.check(teleport and teleport:getUniqueId() == 35010, "the sanctuary's teleport (32112,31936,8) carries uid 35010")
		capture.clear()
		gate.onStepIn(bot, teleport, GATE, BACK)
		t.check(went[2] == "32112,31937,8" and capture.messages[1] == "Offer the lives of the yet unborn to the lizard god if you want to enter the sanctuary.", "before the offering it sends you back: " .. tostring(capture.messages[1]))
		local egg = bot:addItem(EGG, 2)
		altar.onUse(bot, egg, egg:getPosition(), nil, ALTAR, false)
		t.check(bot:getItemCount(EGG) == items[EGG] + 1 and kv:get("discovered") == true, "an egg on the altar: one egg taken, the god accepts")
		gate.onStepIn(bot, teleport, GATE, BACK)
		t.check(went[3] == "32124,31938,8", "then the teleport lets you in (" .. tostring(went[3]) .. ")")
		-- the dead human
		local corpse = Tile(CORPSE):getItemById(4240)
		t.check(corpse and corpse:getUniqueId() == 6006, "the dead human (32143,31910,8) carries uid 6006")
		local chest = DPT.handler(t, "data-otservbr-global/scripts/actions/system/quest_reward_common.lua", "Action")
		capture.clear()
		chest.onUse(bot, corpse, CORPSE, nil, CORPSE, false)
		t.check(bot:getItemCount(HELMET) == items[HELMET] + 1, "it gives the legion helmet: " .. tostring(capture.messages[1]))
		capture.clear()
		chest.onUse(bot, corpse, CORPSE, nil, CORPSE, false)
		t.check(bot:getItemCount(HELMET) == items[HELMET] + 1, "once only: " .. tostring(capture.messages[1]))
	end)
	t.check(ok, "no Lua error" .. (ok and "" or (": " .. tostring(err))))
	capture.stop()
	DPT.undoAll()
	local fixed = AFT.restoreItems(bot, items)
	if hadKey then
		kv:set("discovered", hadKey)
	else
		kv:remove("discovered")
	end
	if hadQuest then
		bot:questKV("legiondawnport"):set("completed", hadQuest)
	else
		bot:questKV("legiondawnport"):remove("completed")
	end
	t.check(AFT.restoreItems(bot, items) == "", "the bot's items and keys are as before (put back: " .. (fixed == "" and "none" or fixed) .. ")")
	t.done()
end
