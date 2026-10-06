-- The Almanac of the Dark Orders, mission 3 (design 3.4; test al3_library of section 11): Antaly's scroll and Antirra's
-- bookcase (their real items, aids 41101/41102) through the registered actions: without the star key, or on another
-- stage, the handlers return false (the scroll shows its canon text, the bookcase opens); with the key the scroll
-- gives the slip (once, and again only when it is lost) and the bookcase tells of the empty binding; the Library bits
-- and the Quest Log's checklist follow. (The guards on both objects: al0c_objects.) Needs 1 bot
-- (run.ps1 -Bots 1 -Seconds 30 al3_library).
local AL = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/al_lib.lua")
local A = Almanac
local S = A.STAGE

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local record = AL.begin(bot)
	local ok, err = pcall(function()
		local handlers = AL.handlers(t, "data-otservbr-global/scripts/quests/almanac/almanac_items.lua")
		local scroll = A.itemsOn(A.POS.scroll, { 639 })[1]
		local bookcase = A.itemsOn(A.POS.bookcase, { 6367 })[1]
		t.check(handlers[A.AID.SCROLL] ~= nil and handlers[A.AID.BOOKCASE] ~= nil and scroll ~= nil and bookcase ~= nil, "the scroll's and the bookcase's actions and items exist")
		local function use(aid, item)
			local messages = AL.captureMessages(bot)
			local result = handlers[aid].onUse(bot, item, item:getPosition(), nil, item:getPosition(), false)
			messages.stop()
			return result, messages.messages[1]
		end
		local function library()
			return A.value(bot, "Library")
		end

		A.setStage(bot, S.SEARCH)
		local r, m = use(A.AID.SCROLL, scroll)
		t.check(r == false and m == nil and A.countCarried(bot, A.ITEMS.slip.aid) == 0, "stage 3 without the star key: the scroll reads as always (the handler returns false)")
		r, m = use(A.AID.BOOKCASE, bookcase)
		t.check(r == false and m == nil and library() == 0, "stage 3 without the star key: the bookcase opens as always")

		A.giveItem(bot, "key")
		r, m = use(A.AID.SCROLL, scroll)
		t.check(r == true and m == A.MSG.SCROLL_SLIP and A.countCarried(bot, A.ITEMS.slip.aid) == 1 and library() == 1, "with the star key: the chart is cut out, the slip, Library bit 1")
		r, m = use(A.AID.SCROLL, scroll)
		t.check(r == true and m == A.MSG.SCROLL_AGAIN and A.countCarried(bot, A.ITEMS.slip.aid) == 1, "again: \"The chart has been cut out of this scroll.\" and no second slip")
		A.takeItem(bot, A.ITEMS.slip.aid)
		r, m = use(A.AID.SCROLL, scroll)
		t.check(r == true and m == A.MSG.SCROLL_SLIP and A.countCarried(bot, A.ITEMS.slip.aid) == 1 and library() == 1, "the slip lost: the scroll gives it again")
		r, m = use(A.AID.BOOKCASE, bookcase)
		t.check(r == true and m == A.MSG.BOOKCASE_FOUND and library() == 3, "the bookcase: the treatise's empty binding, Library bit 2")
		r, m = use(A.AID.BOOKCASE, bookcase)
		t.check(r == true and m == A.MSG.BOOKCASE_AGAIN and library() == 3, "again: \"Antirra's treatise is an empty binding.\"")
		local questLog = A.questLog(bot, 3)
		t.check(questLog:find("Antaly's chart: found\nAntirra's treatise: found", 1, true) ~= nil, "the Quest Log's checklist: both found")

		-- other stages: the objects are what they always were, also with the key
		for _, stage in ipairs({ S.PAGE, S.CHART, S.DONE }) do
			A.setStage(bot, stage)
			local r1 = use(A.AID.SCROLL, scroll)
			local r2 = use(A.AID.BOOKCASE, bookcase)
			t.check(r1 == false and r2 == false, string.format("stage %d with the key: both fall through", stage))
		end
		t.check(scroll:getId() == 639 and scroll:getPosition() == A.POS.scroll and bookcase:getPosition() == A.POS.bookcase, "the scroll and the bookcase are where they were")
	end)
	t.check(ok, "no Lua error" .. (ok and "" or (": " .. tostring(err))))
	local fixed = AL.finish(bot, record)
	t.log("put back: " .. (fixed == "" and "nothing to fix" or fixed))
	t.done()
end
