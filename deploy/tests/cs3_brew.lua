-- The Curse Spreads, the brew (deploy/quests/the-curse-spreads.md, cs3). The pick (onUsePick, the veins first) on the
-- real veins: nothing on stage 0; on stage 1 gold and silver nuggets with our lines, a second time refused while held,
-- a vein elsewhere (the decoy before the Corym Ratter) not the quest's; the nuggets on the academy's grinder (created
-- at startup) and on the one at 33689,32189,7: the dust; the shadow bite plant: the berries once; the north weird
-- machine: a wrong ingredient our line, then crimson, silver, gold, berries with the four messages (Distillate 1-2-3-0)
-- and the distillate. Then Daniel: "potion" without the distillate nothing, with it DP and stage 4. Everything put
-- back. Needs 1 bot (run.ps1 -Bots 1 -Seconds 90 cs3_brew).
local CS = CurseSpreads
local CST = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/cs_lib.lua")
local I = CS.ITEM
local T = CS.T

local DECOY = Position(32997, 32019, 12)
local OTHER_GRINDER = Position(33689, 32189, 7)
local PLANT = Position(33070, 31924, 9)

local rec, messages

local function last()
	return messages.messages[#messages.messages] or "(none)"
end

local function workshop(t, bot)
	local byId = CST.handlers(t, CST.ITEMS_SCRIPT)
	local grind, plant, alchemy = byId[I.GOLD_NUGGETS], byId[I.PLANT], byId[I.CRIMSON]
	t.check(grind and plant and alchemy, "the grinder's, the plant's and the device's handlers")
	local gold, silver = CS.POS.goldVeins[1], CS.POS.silverVeins[1]
	local function mine(pos, id)
		messages.clear()
		return onUsePick(bot, nil, bot:getPosition(), CST.itemAt(pos, id), Position(pos), false)
	end
	-- the veins
	t.check(CST.itemAt(gold, I.GOLD_NUGGET) and CST.itemAt(silver, I.SILVER_NUGGET), "the gold and silver veins")
	mine(gold, I.GOLD_NUGGET)
	t.check(bot:getItemCount(I.GOLD_NUGGETS) == rec.items[I.GOLD_NUGGETS], "stage 0: the pick takes nothing")
	CS.setStage(bot, CS.STAGE.MILOS)
	t.check(mine(gold, I.GOLD_NUGGET) == true and last() == CS.OURS.mineGold and bot:getItemCount(I.GOLD_NUGGETS) == 1, "stage 1: gold nuggets, our line")
	mine(gold, I.GOLD_NUGGET)
	t.check(bot:getItemCount(I.GOLD_NUGGETS) == 1, "again while holding them: nothing")
	t.check(mine(silver, I.SILVER_NUGGET) == true and last() == CS.OURS.mineSilver and bot:getItemCount(I.SILVER_NUGGETS) == 1, "silver nuggets, our line")
	local decoy = CST.itemAt(DECOY, I.SILVER_NUGGET)
	t.check(decoy ~= nil and CS.onMine(bot, decoy, Position(DECOY)) == false, "the decoy vein (a silver vein too) is not the quest's")
	-- the grinders
	local academy = CST.itemAt(CS.POS.grinder, I.GRINDER)
	local other = CST.itemAt(OTHER_GRINDER, I.GRINDER)
	messages.clear()
	t.check(academy and grind.onUse(bot, bot:getItemById(I.GOLD_NUGGETS, true), bot:getPosition(), academy, CS.POS.grinder, false) == true and last() == CS.OURS.grindGold and bot:getItemCount(I.GOLD_DUST) == 1 and bot:getItemCount(I.GOLD_NUGGETS) == 0, "the academy's grinder: gold dust")
	messages.clear()
	t.check(other and grind.onUse(bot, bot:getItemById(I.SILVER_NUGGETS, true), bot:getPosition(), other, OTHER_GRINDER, false) == true and last() == CS.OURS.grindSilver and bot:getItemCount(I.SILVER_DUST) == 1, "another grinder: silver dust")
	-- the plant
	local plantItem = CST.itemAt(PLANT, I.PLANT)
	messages.clear()
	t.check(plantItem and plant.onUse(bot, plantItem, bot:getPosition(), nil, PLANT, false) == true and last() == T["S:shadowBite"] and bot:getItemCount(I.BERRIES) == 1, "the plant: shadow bite berries")
	t.check(plant.onUse(bot, plantItem, bot:getPosition(), nil, PLANT, false) == false, "again while holding them: nothing")
	-- the device
	bot:addItem(I.CRIMSON, 1)
	local device = CST.itemAt(CS.POS.device, I.DEVICE)
	local function add(id)
		messages.clear()
		return alchemy.onUse(bot, bot:getItemById(id, true), bot:getPosition(), device, CS.POS.device, false)
	end
	t.check(device ~= nil, "the weird machine at " .. CS.POS.device:toString())
	t.check(add(I.SILVER_DUST) == true and last() == CS.OURS.wrongIngredient and bot:getItemCount(I.SILVER_DUST) == 1, "silver dust first: not the next ingredient (kept)")
	local steps = { { I.CRIMSON, "S:alchemy1", 1 }, { I.SILVER_DUST, "S:alchemy2", 2 }, { I.GOLD_DUST, "S:alchemy3", 3 }, { I.BERRIES, "S:alchemy4", 0 } }
	for _, s in ipairs(steps) do
		t.check(add(s[1]) == true and last() == T[s[2]] and bot:getStorageValue(CS.STORAGE.Distillate) == s[3], s[2] .. ": its message, Distillate " .. s[3])
	end
	t.check(bot:getItemCount(I.DISTILLATE) == 1, "the nightshade distillate")
end

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Daniel Steelsoul", lines = {
		{ "hi", function(answers, bot)
			bot:removeItem(I.DISTILLATE, 1)
			return #answers == 1, table.concat(answers, " | ") .. " (now without the distillate)"
		end },
		{ "potion", function(answers, bot)
			bot:addItem(I.DISTILLATE, 1)
			return #answers == 0 and CS.stage(bot) == CS.STAGE.MILOS, "without the distillate: nothing (" .. table.concat(answers, " | ") .. "); now with it"
		end },
		{ "potion", function(answers, bot)
			local ok = #answers == 1 and answers[1] == table.concat(CS.LINES.DP, " ")
			return ok and CS.stage(bot) == CS.STAGE.YOEM and bot:getItemCount(I.DISTILLATE) == 0, table.concat(answers, " | ") .. " (stage 4, the distillate taken)"
		end },
		{ "bye", function(answers)
			return #answers == 1, table.concat(answers, " | ")
		end },
	} },
})

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	rec = CST.record(bot)
	CST.reset(bot)
	CST.clearItems(bot) -- the handlers refuse while nuggets, dust or berries are held (restore gives them back)
	messages = CST.captureMessages(bot)
	local ok, err = pcall(workshop, t, bot)
	t.check(ok, "no Lua error" .. (ok and "" or (": " .. tostring(err))))
	local finish = t.done
	t.done = function()
		messages.stop()
		local b = Player("Bot Tester 1")
		if b then
			local fixed = CST.restore(b, rec)
			t.check(CST.statsKept(b, rec), "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
		end
		t.done = finish
		finish()
	end
	if not ok then
		return t.done()
	end
	return dialogue(t)
end
