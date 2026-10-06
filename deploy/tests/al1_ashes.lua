-- The Almanac of the Dark Orders, mission 1 (design 3.2, 4.3; test al1_ashes of section 11): Domizian says nothing of
-- the Almanac before An Ancient Feud is done; the level-130 gate (the bot's level faked); the offer, "no", the offer,
-- "yes" -> stage 1; his stage lines and "suhayla"; An Ancient Feud's other words keep CipSoft's thanks. The bone
-- shrine's ashes (its real items, aid 41100): before An Ancient Feud's fire the shrine is untouched (the use falls
-- through); after it, stage 0 splinters, stage 1 the scorched page (stage 2), stage 2 splinters while the page is held
-- and the page again when it is lost. Needs 1 bot (run.ps1 -Bots 1 -Seconds 70 al1_ashes).
local AL = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/al_lib.lua")
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local A = Almanac
local AF = AncientFeud
local S = A.STAGE
local L = A.LINES.domizian
local THANKS = "My king will consider to pardon me! Thank you again!"

local record, undoLevel

local function act(label, fn)
	return { act = fn, label = label, gap = 300 }
end

local function stageIs(n)
	return function(answers, bot)
		return A.stage(bot) == n, string.format("stage %d (%s)", A.stage(bot), table.concat(answers, " | "):sub(1, 80))
	end
end

local function both(text, n)
	return function(answers, bot)
		local ok = #answers == 1 and answers[1]:sub(1, #text) == text and A.stage(bot) == n
		return ok, string.format("stage %d: %s", A.stage(bot), table.concat(answers, " | "):sub(1, 120))
	end
end

-- the shrine's items, used through the registered action (the engine checks the reach before it calls the handler)
local function useShrine(t, bot)
	local use = AL.handlers(t, "data-otservbr-global/scripts/quests/almanac/almanac_items.lua")[A.AID.SHRINE]
	local item = A.itemsOn(Position(33200, 32440, 11), AF.SHRINE.items)[1] or A.itemsOn(Position(33201, 32441, 11), AF.SHRINE.items)[1]
	local messages = AL.captureMessages(bot)
	local result = use and item and use.onUse(bot, item, item:getPosition(), nil, item:getPosition(), false)
	messages.stop()
	return result, messages.messages
end

local function shrineCase(label, wantResult, wantMessage, extra)
	return act(label, function(t, bot)
		local result, messages = useShrine(t, bot)
		local message = messages[1]
		local ok = result == wantResult and message == wantMessage
		local detail = string.format("returned %s, said %s", tostring(result), tostring(message))
		if ok and extra then
			local good, more = extra(bot)
			ok, detail = good, detail .. "; " .. more
		end
		t.check(ok, label .. " (" .. detail .. ")")
	end)
end

return function(t)
	QW.run(t, {
		npcs = { Domizian = A.POS.domizian },
		setup = function(t, bot)
			record = AL.begin(bot)
		end,
		finish = function(t, bot)
			if undoLevel then
				undoLevel()
				undoLevel = nil
			end
			local fixed = AL.finish(bot, record)
			t.log("put back: " .. (fixed == "" and "nothing to fix" or fixed))
		end,
		steps = {
			-- before An Ancient Feud is done: no word of the Almanac
			act("An Ancient Feud at the ring", function(t, bot)
				bot:setStorageValue(AF.STORAGE.Questline, AF.STAGE.RING)
			end),
			{ npc = "Domizian", say = "hi", expect = "Greetings, traveller!" },
			{ npc = "Domizian", say = "mission", expect = function(answers, bot)
				return #answers == 1 and answers[1]:find("Please find Heliodor", 1, true) ~= nil and A.stage(bot) == 0, "An Ancient Feud's line, no Almanac: " .. table.concat(answers, " | "):sub(1, 90)
			end },
			{ npc = "Domizian", say = "suhayla", expect = L.suhayla },
			act("An Ancient Feud done", function(t, bot)
				bot:setStorageValue(AF.STORAGE.Questline, AF.STAGE.DONE)
			end),
			-- the level gate (Bot Tester 1 is level 48)
			{ npc = "Domizian", say = "mission", expect = both(L.tooWeak, 0) },
			act("level 130 (faked for the bot)", function(t, bot)
				undoLevel = AL.fake(bot, "getLevel", 130)
			end),
			{ npc = "Domizian", say = "mission", expect = both(L.offer[1], 0) },
			{ npc = "Domizian", say = "no", expect = both(L.no, 0) },
			{ npc = "Domizian", say = "yes", expect = stageIs(0) },
			{ npc = "Domizian", say = "mission", expect = both(L.offer[1], 0) },
			{ npc = "Domizian", say = "maybe", expect = both(L.no, 0) },
			{ npc = "Domizian", say = "mission", expect = both(L.offer[1], 0) },
			{ npc = "Domizian", say = "yes", expect = both(L.yes, S.ASHES) },
			{ npc = "Domizian", say = "mission", expect = both(L.ashes, S.ASHES) },
			{ npc = "Domizian", say = "king", expect = THANKS },
			{ npc = "Domizian", say = "curse", expect = THANKS },
			{ npc = "Domizian", say = "suhayla", expect = L.suhayla },
			-- the ashes
			act("the shrine before An Ancient Feud's fire", function(t, bot)
				bot:setStorageValue(AF.STORAGE.Questline, AF.STAGE.RITUAL)
			end),
			shrineCase("before the fire the shrine is untouched (the use falls through, nothing said)", false, nil),
			act("An Ancient Feud done, the Almanac not started", function(t, bot)
				bot:setStorageValue(AF.STORAGE.Questline, AF.STAGE.DONE)
				A.setStage(bot, 0)
			end),
			shrineCase("stage 0: splinters", true, A.MSG.ASHES_NOTHING),
			act("stage 1", function(t, bot)
				A.setStage(bot, S.ASHES)
			end),
			shrineCase("stage 1: the scorched page, stage 2", true, A.MSG.ASHES_PAGE, function(bot)
				local page = A.carried(bot, A.ITEMS.page.aid)
				return A.stage(bot) == S.PAGE and page ~= nil and page:getName() == "scorched page", "stage " .. A.stage(bot)
			end),
			shrineCase("stage 2 holding the page: splinters, no second page", true, A.MSG.ASHES_NOTHING, function(bot)
				return A.countCarried(bot, A.ITEMS.page.aid) == 1, A.countCarried(bot, A.ITEMS.page.aid) .. " page(s)"
			end),
			act("the page lost", function(t, bot)
				A.takeItem(bot, A.ITEMS.page.aid)
			end),
			shrineCase("stage 2 without it: the page again", true, A.MSG.ASHES_PAGE, function(bot)
				return A.countCarried(bot, A.ITEMS.page.aid) == 1 and A.stage(bot) == S.PAGE, A.countCarried(bot, A.ITEMS.page.aid) .. " page(s), stage " .. A.stage(bot)
			end),
			{ npc = "Domizian", say = "hi", expect = "Greetings, traveller!" },
			{ npc = "Domizian", say = "mission", expect = both(L.suhaylaStep, S.PAGE) },
			{ npc = "Domizian", say = "bye" },
		},
	})
end
