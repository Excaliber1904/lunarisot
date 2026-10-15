-- The Curse Spreads, the brew (deploy/quests/the-curse-spreads.md, cs3; the truth sheet
-- deploy/quests/truth/grimvale-quest.md). The pick (onUsePick, the veins first) on the real veins: nothing on stage 0;
-- on stage 1 the gold nuggets with our line and no questlog message (the stage-1 Quest Log does not list them); on stage
-- 3 the silver nuggets with CipSoft's line and then "Your questlog has been updated." (the brewing step's Quest Log lists
-- the ingredients), a second time refused while held, a vein elsewhere (the decoy before the Corym Ratter) not the
-- quest's; the nuggets on the academy's grinder (created at startup) and on the one at 33689,32189,7: the dust, the
-- grinding lines (CipSoft's for silver), no questlog message (nuggets or dust: the same Quest Log line); each of the four
-- shadow bite plants (three on the map, the Earth Elemental cave's made at startup): the berries once, with the
-- questlog message; the north weird machine: a wrong ingredient our line, then crimson, silver, gold, berries with the
-- four messages, each followed by the questlog message (Distillate 1-2-3-0), and the distillate. Then Daniel: "potion"
-- without the distillate nothing, with it DP and stage 4. Everything put back. Needs 1 bot (run.ps1 -Bots 1 -Seconds 90
-- cs3_brew).
local CS = CurseSpreads
local CST = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/cs_lib.lua")
local I = CS.ITEM
local T = CS.T

local DECOY = Position(32997, 32019, 12)
local OTHER_GRINDER = Position(33689, 32189, 7)
-- the shadow bite plants: the three of the map (the lycanthrope cave under Edron) and the one made at startup
local PLANTS = { Position(33070, 31924, 9), Position(33069, 31986, 9), Position(33122, 31955, 9), CS.POS.plant }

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
	t.check(mine(gold, I.GOLD_NUGGET) == true and CST.messagesAre(messages, { CS.OURS.mineGold }) and bot:getItemCount(I.GOLD_NUGGETS) == 1, "stage 1: gold nuggets, our line, no questlog message " .. select(2, CST.messagesAre(messages, { CS.OURS.mineGold })))
	mine(gold, I.GOLD_NUGGET)
	t.check(bot:getItemCount(I.GOLD_NUGGETS) == 1, "again while holding them: nothing")
	CS.setStage(bot, CS.STAGE.BREW)
	local silverMined = mine(silver, I.SILVER_NUGGET) == true
	local ok, got = CST.messagesAre(messages, { T["S:quarrySilver"], CST.QUESTLOG })
	t.check(silverMined and ok and bot:getItemCount(I.SILVER_NUGGETS) == 1 and CS.questLog(bot):find("Silver nuggets or dust: yes", 1, true) ~= nil, "stage 3: silver nuggets, CipSoft's line, the questlog message, the Quest Log's line " .. got)
	local decoy = CST.itemAt(DECOY, I.SILVER_NUGGET)
	t.check(decoy ~= nil and CS.onMine(bot, decoy, Position(DECOY)) == false, "the decoy vein (a silver vein too) is not the quest's")
	-- the grinders
	local academy = CST.itemAt(CS.POS.grinder, I.GRINDER)
	local other = CST.itemAt(OTHER_GRINDER, I.GRINDER)
	messages.clear()
	t.check(academy and grind.onUse(bot, bot:getItemById(I.GOLD_NUGGETS, true), bot:getPosition(), academy, CS.POS.grinder, false) == true and CST.messagesAre(messages, { CS.OURS.grindGold }) and bot:getItemCount(I.GOLD_DUST) == 1 and bot:getItemCount(I.GOLD_NUGGETS) == 0, "the academy's grinder: gold dust, our line, no questlog message")
	messages.clear()
	t.check(other and grind.onUse(bot, bot:getItemById(I.SILVER_NUGGETS, true), bot:getPosition(), other, OTHER_GRINDER, false) == true and CST.messagesAre(messages, { T["S:grindSilver"] }) and bot:getItemCount(I.SILVER_DUST) == 1, "another grinder: silver dust, CipSoft's line")
	-- the plants
	for i, pos in ipairs(PLANTS) do
		local plantItem = CST.itemAt(pos, I.PLANT)
		messages.clear()
		local plucked = plantItem ~= nil and plant.onUse(bot, plantItem, bot:getPosition(), nil, pos, false) == true and bot:getItemCount(I.BERRIES) == 1
		local good, said = CST.messagesAre(messages, { T["S:shadowBite"], CST.QUESTLOG })
		local again = plantItem ~= nil and plant.onUse(bot, plantItem, bot:getPosition(), nil, pos, false) == false
		t.check(plucked and good and again, string.format("plant %d at %s: shadow bite berries and the questlog message %s, again while holding them nothing", i, pos:toString(), said))
		if i < #PLANTS then
			bot:removeItem(I.BERRIES, 1)
		end
	end
	-- the device
	bot:addItem(I.CRIMSON, 1)
	local device = CST.itemAt(CS.POS.device, I.DEVICE)
	local function add(id)
		messages.clear()
		return alchemy.onUse(bot, bot:getItemById(id, true), bot:getPosition(), device, CS.POS.device, false)
	end
	t.check(device ~= nil, "the weird machine at " .. CS.POS.device:toString())
	t.check(add(I.SILVER_DUST) == true and last() == CS.OURS.wrongIngredient and #messages.messages == 1 and bot:getItemCount(I.SILVER_DUST) == 1, "silver dust first: not the next ingredient (kept)")
	local steps = { { I.CRIMSON, "S:alchemy1", 1, "Crimson nightshade blossoms: added" }, { I.SILVER_DUST, "S:alchemy2", 2, "Silver nuggets or dust: added" }, { I.GOLD_DUST, "S:alchemy3", 3, "Gold nuggets or dust: added" }, { I.BERRIES, "S:alchemy4", 0, "You have the nightshade distillate." } }
	for _, s in ipairs(steps) do
		local added = add(s[1]) == true
		local said, got2 = CST.messagesAre(messages, { T[s[2]], CST.QUESTLOG })
		t.check(added and said and bot:getStorageValue(CS.STORAGE.Distillate) == s[3] and CS.questLog(bot):find(s[4], 1, true) ~= nil, s[2] .. ": its message and the questlog message, Distillate " .. s[3] .. ", the Quest Log: " .. s[4] .. " " .. got2)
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
			return #answers == 0 and CS.stage(bot) == CS.STAGE.BREW, "without the distillate: nothing (" .. table.concat(answers, " | ") .. "); now with it"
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
