-- The Almanac of the Dark Orders, the end (design 3.10, 5.7, 9; test al7d_end of section 11): Suhayla's last reading
-- on stage 10 with the almanac of the Dark Orders (a full Store inbox refused with nothing taken: her line; then the
-- almanac taken, the almanac of the moon bound in the Store inbox, 25 Moon Marks through MoonHunts.addMarks with a
-- "quest" row in the Moon Hunts log, "Bound to Fail", stage 11; afterwards "mission" gives her last line); the book's
-- full-moon line on a faked day 13 and the next full moon on a faked day 20 (GrimvaleMoon's real day rule); Domizian's
-- epilogue (stage 12, the Quest Log's last mission done, the Hall of Fame's quest subject reached: the call is
-- recorded, not written) and his line after it. (The lectern after the kill: al5c_inner_hall.) Bot Tester 1's Moon
-- Marks, log rows, Quest Log storages, inbox and achievement are put back. Needs 1 bot (run.ps1 -Bots 1 -Seconds 50
-- al7d_end).
local AL = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/al_lib.lua")
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local A = Almanac
local S = A.STAGE
local MH = MoonHunts
local HOF = HallOfFame
local LS, LD = A.LINES.suhayla, A.LINES.domizian

local record, startTime, mh, mhStorages, hadBound, inboxBefore, undoInbox
local reached = {}
local realReach, realIsFull, realShow
local shown = {}

local function first(text)
	return type(text) == "table" and text[1] or text
end

local function act(label, fn, gap)
	return { act = fn, label = label, gap = gap or 700 }
end

local function moonAlmanacs(bot)
	local list = {}
	local inbox = bot:getStoreInbox()
	for _, item in ipairs(inbox and inbox:getItems(true) or {}) do
		if item:getActionId() == A.ITEMS.moonAlmanac.aid then
			list[#list + 1] = item
		end
	end
	return list
end

local function count(query)
	local resultId = db.storeQuery(query)
	if not resultId then
		return 0
	end
	local n = Result.getNumber(resultId, "n")
	Result.free(resultId)
	return n
end

return function(t)
	QW.run(t, {
		npcs = { Suhayla = A.POS.suhayla, Domizian = A.POS.domizian },
		setup = function(t, bot)
			record = AL.begin(bot)
			startTime = os.time()
			A.setStage(bot, S.DESTROYED)
			A.giveItem(bot, "darkAlmanac")
			hadBound = bot:hasAchievement(A.ACHIEVEMENT.BOUND)
			local s = MH.state(bot) or MH.load(bot)
			mh = { marks = s.marks, earned = s.earned }
			mhStorages = { [MH.STORAGE_STARTED] = bot:getStorageValue(MH.STORAGE_STARTED) }
			for _, key in ipairs(MH.STORAGE_SLOTS) do
				mhStorages[key] = bot:getStorageValue(key)
			end
			inboxBefore = #moonAlmanacs(bot)
			-- the Hall of Fame's quest subject: recorded, not written (no Server Log line for a test)
			realReach = HOF.reach
			HOF.reach = function(player, subject, kind, text, ...)
				reached[#reached + 1] = { name = player:getName(), subject = subject, kind = kind, text = text }
				return nil
			end
			-- the book's text window
			realShow = rawget(Player, "showTextDialog")
			local botId = bot:getId()
			rawset(Player, "showTextDialog", function(self, id, text, ...)
				if self:getId() == botId then
					shown[#shown + 1] = text
					return true
				end
				return realShow(self, id, text, ...)
			end)
			realIsFull = GrimvaleMoon.isFull
		end,
		finish = function(t, bot)
			HOF.reach = realReach
			rawset(Player, "showTextDialog", realShow)
			GrimvaleMoon.isFull = realIsFull
			if undoInbox then
				undoInbox()
			end
			local removed = 0
			local list = moonAlmanacs(bot)
			for i = #list, inboxBefore + 1, -1 do
				list[i]:remove()
				removed = removed + 1
			end
			local s = MH.state(bot)
			if s then
				s.marks, s.earned = mh.marks, mh.earned
				MH.savePlayer(bot:getGuid())
			end
			db.query(string.format("DELETE FROM `lunaris_hunts_log` WHERE `player_id` = %d AND `kind` = 'quest' AND `subject` = 'almanac' AND `created_at` >= %d", bot:getGuid(), startTime))
			for key, value in pairs(mhStorages) do
				if bot:getStorageValue(key) ~= value then
					bot:setStorageValue(key, value)
				end
			end
			if not hadBound and bot:hasAchievement(A.ACHIEVEMENT.BOUND) then
				bot:removeAchievement(A.ACHIEVEMENT.BOUND)
			end
			local fixed = AL.finish(bot, record)
			t.log("put back: " .. removed .. " almanac of the moon from the inbox, Moon Marks " .. mh.marks .. "/" .. mh.earned .. "; " .. (fixed == "" and "nothing else to fix" or fixed))
			local after = MH.state(bot)
			t.check(after and after.marks == mh.marks and after.earned == mh.earned and #moonAlmanacs(bot) == inboxBefore and bot:hasAchievement(A.ACHIEVEMENT.BOUND) == hadBound,
				"the bot's Moon Marks, inbox and achievement as before")
		end,
		steps = {
			{ npc = "Suhayla", say = "hi" },
			-- a full Store inbox
			act("a full Store inbox", function(t, bot)
				undoInbox = AL.fake(bot, "addItemStoreInboxEx", false)
			end, 200),
			{ npc = "Suhayla", say = "almanac", expect = function(answers, bot)
				return #answers == 1 and answers[1]:sub(1, #first(LS.inboxFull)) == first(LS.inboxFull) and A.stage(bot) == S.DESTROYED and A.carries(bot, A.ITEMS.darkAlmanac.aid),
					"a full Store inbox: her line, nothing taken, stage 10 (" .. table.concat(answers, " | "):sub(1, 90) .. ")"
			end },
			act("the inbox has room again", function(t, bot)
				undoInbox()
				undoInbox = nil
			end, 200),
			{ npc = "Suhayla", say = "almanac", expect = function(answers, bot)
				local s = MH.state(bot)
				local ok = #answers == 1 and answers[1]:sub(1, #first(LS.lastReading)) == first(LS.lastReading)
				local book = moonAlmanacs(bot)[inboxBefore + 1]
				local good = ok and A.stage(bot) == S.COPY and not A.carries(bot, A.ITEMS.darkAlmanac.aid) and book ~= nil and book:getName() == A.ITEMS.moonAlmanac.name
					and s.marks == mh.marks + A.MOON_MARKS and s.earned == mh.earned + A.MOON_MARKS and bot:hasAchievement(A.ACHIEVEMENT.BOUND)
				return good, string.format("the last reading: the almanac taken, \"%s\" in the Store inbox, Moon Marks %d -> %d (earned %d -> %d), \"Bound to Fail\", stage %d",
					book and book:getName() or "no book", mh.marks, s.marks, mh.earned, s.earned, A.stage(bot))
			end },
			{ npc = "Suhayla", say = "mission", expect = first(LS.done) },
			{ npc = "Suhayla", say = "bye" },
			act("the book and the log", function(t, bot)
				local book = moonAlmanacs(bot)[inboxBefore + 1]
				local bound = book and tonumber(book:getAttribute(ITEM_ATTRIBUTE_STORE)) or 0
				t.check(book ~= nil and bound > 0, "the almanac of the moon in the Store inbox, bound (a Store item: it cannot be traded or sold)")
				GrimvaleMoon.isFull = function(time)
					return realIsFull(time or os.time({ year = 2026, month = 10, day = 13, hour = 12 }))
				end
				shown = {}
				A.readItem(bot, book)
				local full = shown[1] or ""
				GrimvaleMoon.isFull = function(time)
					return realIsFull(time or os.time({ year = 2026, month = 10, day = 20, hour = 12 }))
				end
				A.readItem(bot, book)
				local later = shown[2] or ""
				GrimvaleMoon.isFull = realIsFull
				t.check(full:sub(-#A.TEXT.moonFull) == A.TEXT.moonFull, "read on the 13th: \"" .. A.TEXT.moonFull .. "\"")
				t.check(later:sub(-#A.TEXT.moonNext) == A.TEXT.moonNext, "read on the 20th: \"" .. A.TEXT.moonNext .. "\"")
				t.check(count(string.format("SELECT COUNT(*) AS n FROM `lunaris_hunts_log` WHERE `player_id` = %d AND `kind` = 'quest' AND `subject` = 'almanac' AND `marks` = %d AND `created_at` >= %d", bot:getGuid(), A.MOON_MARKS, startTime)) == 1,
					"the Moon Hunts log: one \"quest\" row, almanac, 25 Moon Marks")
			end),
			-- Domizian's epilogue
			{ npc = "Domizian", say = "hi", expect = "Greetings, traveller!" },
			{ npc = "Domizian", say = "news", expect = function(answers, bot)
				local log = AL.questLog(bot)
				local questId = Game.getQuestIdByName("The Almanac of the Dark Orders")
				local m7 = log[7]
				local good = #answers == 1 and answers[1]:sub(1, #first(LD.epilogue)) == first(LD.epilogue) and A.stage(bot) == S.DONE
					and m7 ~= nil and m7.description == "The werehyaenas of Darama howl only at the moon again. Heliodor sent Domizian a messenger: not a pardon, not yet, but a question about his mane."
					and questId and bot:missionIsCompleted(questId, 7)
				return good, string.format("the epilogue, stage %d, mission 7 done: %s", A.stage(bot), m7 and m7.name or "?")
			end },
			act("the Hall of Fame", function(t, bot)
				local hit
				for _, r in ipairs(reached) do
					if r.subject == "quest:almanac" then
						hit = r
					end
				end
				t.check(hit ~= nil and hit.name == bot:getName() and hit.kind == "quest" and hit.text == "complete The Almanac of the Dark Orders",
					"stage 12 reaches the Hall of Fame's quest subject: \"complete The Almanac of the Dark Orders\"")
				t.check(#reached == 1, "once (" .. #reached .. ")")
			end),
			{ npc = "Domizian", say = "king", expect = first(LD.mane) },
			{ npc = "Domizian", say = "bye" },
		},
	})
end
