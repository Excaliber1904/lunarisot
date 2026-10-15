-- The Almanac of the Dark Orders, mission 2 (design 3.3, 4.1; test al2_reading of section 11): Suhayla's two greetings
-- (with and without the scorched page), her quest words before the quest and by stage, the reading (six messages:
-- the page taken, the star key given, stage 3), "star key"/"key", "lost star key" (no answer while one is held, a new
-- key when none is), her stage-3 topics (antirra, antaly, howls) that are silent before. (Her plain topics:
-- n3_almanac; Shalmar's and Kazzan's "suhayla": al3n_npcs.) Needs 1 bot (run.ps1 -Bots 1 -Seconds 80 al2_reading).
local AL = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/al_lib.lua")
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local A = Almanac
local AF = AncientFeud
local S = A.STAGE
local L = A.LINES.suhayla

local record

local function act(label, fn)
	return { act = fn, label = label, gap = 300 }
end

local function greet(text)
	return text:gsub("|PLAYERNAME|", "Bot Tester 1")
end

local function both(text, check, label)
	return function(answers, bot)
		local said = #answers >= 1 and answers[1]:sub(1, #text) == text
		local good, more = check(bot)
		return said and good, (label or "") .. " " .. (more or "") .. ": " .. table.concat(answers, " | "):sub(1, 110)
	end
end

local function stage(n)
	return act("stage " .. n, function(t, bot)
		A.setStage(bot, n)
	end)
end

return function(t)
	QW.run(t, {
		npcs = { Suhayla = A.POS.suhayla },
		setup = function(t, bot)
			record = AL.begin(bot)
		end,
		finish = function(t, bot)
			local fixed = AL.finish(bot, record)
			t.log("put back: " .. (fixed == "" and "nothing to fix" or fixed))
		end,
		steps = {
			-- before the quest (An Ancient Feud not done, then done but not started)
			act("An Ancient Feud not done", function(t, bot)
				bot:setStorageValue(AF.STORAGE.Questline, AF.STAGE.KILLS)
			end),
			{ npc = "Suhayla", say = "hi", expect = greet(L.greet) },
			{ npc = "Suhayla", say = "mission", expect = L.noTask },
			{ npc = "Suhayla", say = "domizian", expect = L.domizianBefore },
			{ npc = "Suhayla", say = "almanac", expect = L.almanac },
			{ npc = "Suhayla", say = "antirra", expect = false },
			{ npc = "Suhayla", say = "page", expect = false },
			act("An Ancient Feud done", function(t, bot)
				bot:setStorageValue(AF.STORAGE.Questline, AF.STAGE.DONE)
			end),
			{ npc = "Suhayla", say = "quest", expect = L.noTask },
			stage(S.ASHES),
			{ npc = "Suhayla", say = "mission", expect = L.ashes },
			{ npc = "Suhayla", say = "domizian", expect = L.domizianAfter },
			stage(S.PAGE),
			{ npc = "Suhayla", say = "page", expect = L.noPage },
			{ npc = "Suhayla", say = "mission", expect = L.noPage },
			{ npc = "Suhayla", say = "almanac", expect = L.almanac },
			{ npc = "Suhayla", say = "bye", expect = greet(L.farewell) },
			-- the second greeting: the page in the bag
			act("the scorched page", function(t, bot)
				A.giveItem(bot, "page")
			end),
			{ npc = "Suhayla", say = "hi", expect = greet(L.greetPage) },
			{ npc = "Suhayla", say = "page", expect = both(L.reading[1], function(bot)
				return A.stage(bot) == S.SEARCH and not A.carries(bot, A.ITEMS.page.aid) and A.countCarried(bot, A.ITEMS.key.aid) == 1,
					string.format("stage %d, page %d, key %d", A.stage(bot), A.countCarried(bot, A.ITEMS.page.aid), A.countCarried(bot, A.ITEMS.key.aid))
			end, "the reading: page taken, star key given, stage 3") },
			{ npc = "Suhayla", say = "bye", expect = greet(L.farewell) },
			{ npc = "Suhayla", say = "hi", expect = greet(L.greet) },
			{ npc = "Suhayla", say = "star key", expect = L.starKey },
			{ npc = "Suhayla", say = "key", expect = L.starKey },
			{ npc = "Suhayla", say = "lost star key", expect = false },
			act("the star key lost", function(t, bot)
				A.takeItem(bot, A.ITEMS.key.aid)
			end),
			{ npc = "Suhayla", say = "lost star key", expect = both(L.lostKey, function(bot)
				return A.countCarried(bot, A.ITEMS.key.aid) == 1, A.countCarried(bot, A.ITEMS.key.aid) .. " key(s)"
			end, "a new star key") },
			{ npc = "Suhayla", say = "antirra", expect = L.antirra },
			{ npc = "Suhayla", say = "grayhound", expect = L.antirra },
			{ npc = "Suhayla", say = "antaly", expect = L.antaly },
			{ npc = "Suhayla", say = "howls", expect = L.howls },
			{ npc = "Suhayla", say = "mission", expect = L.search },
			{ npc = "Suhayla", say = "domizian", expect = L.domizianAfter },
			{ npc = "Suhayla", say = "telescope", expect = "Careful. That lens came all the way from {Venore}" },
			-- after the hall: "mission" by stage
			stage(S.ROAD),
			{ npc = "Suhayla", say = "mission", expect = L.road },
			stage(S.ECHO),
			{ npc = "Suhayla", say = "mission", expect = L.afterRoad },
			stage(S.BINDING),
			{ npc = "Suhayla", say = "mission", expect = L.afterRoad },
			{ npc = "Suhayla", say = "almanac", expect = L.almanac },
			stage(S.DESTROYED),
			{ npc = "Suhayla", say = "almanac", expect = L.noAlmanac },
			stage(S.COPY),
			{ npc = "Suhayla", say = "mission", expect = L.done },
			{ npc = "Suhayla", say = "lost star key", expect = false },
			{ npc = "Suhayla", say = "bye", expect = greet(L.farewell) },
		},
	})
end
