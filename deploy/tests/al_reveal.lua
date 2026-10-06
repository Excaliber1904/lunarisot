-- The Almanac of the Dark Orders, the story turn (design 3.6, 4.1; test al_reveal of section 11): on stage 3 Suhayla
-- names the first thing missing (neither slip nor pieces, the treatise not looked at, no slip, not both pieces), sends
-- a player who found nothing yet to the libraries, and with everything gives the reveal (four messages): the slip and
-- both pieces taken, Antaly's chart given, stage 4. Then "mission" on stage 4, and "lost chart" (no answer while the
-- chart is held or once the crypt knows the player; a copy otherwise). Needs 1 bot (run.ps1 -Bots 1 -Seconds 60 al_reveal).
local AL = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/al_lib.lua")
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local A = Almanac
local S = A.STAGE
local L = A.LINES.suhayla

local record

local function act(label, fn)
	return { act = fn, label = label, gap = 300 }
end

local function counts(bot)
	return string.format("slip %d, pieces %d, chart %d, stage %d", A.countCarried(bot, A.ITEMS.slip.aid), A.countCarried(bot, A.ITEMS.piece.aid), A.countCarried(bot, A.ITEMS.chart.aid), A.stage(bot))
end

local function line(text, check)
	return function(answers, bot)
		local said = #answers >= 1 and answers[1]:sub(1, #text) == text
		local good = not check or check(bot)
		return said and good, counts(bot) .. ": " .. table.concat(answers, " | "):sub(1, 100)
	end
end

return function(t)
	QW.run(t, {
		npcs = { Suhayla = A.POS.suhayla },
		setup = function(t, bot)
			record = AL.begin(bot)
			A.setStage(bot, S.SEARCH)
			A.giveItem(bot, "key")
		end,
		finish = function(t, bot)
			local fixed = AL.finish(bot, record)
			t.log("put back: " .. (fixed == "" and "nothing to fix" or fixed))
		end,
		steps = {
			{ npc = "Suhayla", say = "hi" },
			{ npc = "Suhayla", say = "mission", expect = L.search },
			{ npc = "Suhayla", say = "slip", expect = L.missingAll },
			act("both pieces, the treatise not yet found", function(t, bot)
				A.giveItem(bot, "piece", "north")
				A.giveItem(bot, "piece", "south")
			end),
			{ npc = "Suhayla", say = "chart", expect = L.missingTreatise },
			act("the treatise found (Library bit 2)", function(t, bot)
				A.addBit(bot, "Library", 2)
			end),
			{ npc = "Suhayla", say = "pieces", expect = L.missingSlip },
			act("the slip, one piece gone", function(t, bot)
				A.giveItem(bot, "slip")
				A.addBit(bot, "Library", 1)
				A.takeItem(bot, A.ITEMS.piece.aid, "south")
			end),
			{ npc = "Suhayla", say = "mission", expect = L.missingPieces },
			act("two north pieces (still not both hills)", function(t, bot)
				A.giveItem(bot, "piece", "north")
			end),
			{ npc = "Suhayla", say = "slip", expect = line(L.missingPieces, function(bot)
				return A.stage(bot) == S.SEARCH
			end) },
			act("the south piece back", function(t, bot)
				A.takeItem(bot, A.ITEMS.piece.aid, "north")
				A.giveItem(bot, "piece", "south")
			end),
			{ npc = "Suhayla", say = "mission", expect = line(L.reveal[1], function(bot)
				return A.stage(bot) == S.CHART and A.countCarried(bot, A.ITEMS.slip.aid) == 0 and A.countCarried(bot, A.ITEMS.piece.aid) == 0 and A.countCarried(bot, A.ITEMS.chart.aid) == 1
			end) },
			{ npc = "Suhayla", say = "mission", expect = L.chart },
			{ npc = "Suhayla", say = "lost chart", expect = false },
			act("the chart lost", function(t, bot)
				A.takeItem(bot, A.ITEMS.chart.aid)
			end),
			{ npc = "Suhayla", say = "lost chart", expect = line(L.lostChart, function(bot)
				return A.countCarried(bot, A.ITEMS.chart.aid) == 1
			end) },
			act("the chart lost again, but the crypt knows the player (Seal 1)", function(t, bot)
				A.takeItem(bot, A.ITEMS.chart.aid)
				bot:setStorageValue(A.STORAGE.Seal, 1)
			end),
			{ npc = "Suhayla", say = "lost chart", expect = function(answers, bot)
				return #answers == 0 and A.countCarried(bot, A.ITEMS.chart.aid) == 0, "no answer, no chart: " .. table.concat(answers, " | ")
			end },
			{ npc = "Suhayla", say = "lost star key", expect = false },
			{ npc = "Suhayla", say = "bye" },
		},
	})
end
