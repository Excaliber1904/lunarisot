-- The base Dream Warden outfit at Eruaran (P0-G2, quest lane 1, 2026-10-14; truth sheet
-- deploy/quests/truth/dream-warden-outfits.md; npc/eruaran.lua, lib/quests/roshamuul.lua: RS.dreamWardenBase,
-- RS.dreamWardenWorthy, RS.checkDreamWarden): Bot Tester 1 on a quiet square, Eruaran brought to it (qw_lib bring mode).
-- The runner reads the run line below from the header's first 25 lines:
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 90 rs14_dream_warden
-- (a word in quotes must not begin the next line: the runner would read it as a second test)
-- Each of the four missions missing alone keeps the base outfit away (A Cup of Tea, Ancient Dreams handed in, Waters of
-- Life told to Morax, Mend What's Broken reported); the talk: outfit, yes, base refused without them; with them the
-- base outfit on both looks with the mask Eruaran kept, not the claw, no achievement; base again (had); the claw
-- handed in: its addon at once and the achievement Dream Warden; both addons kept before the base: all at once.
-- Puts back: every Roshamuul and Dream Warden storage, the claw, both Dream Warden looks (the bot has neither: checked
-- first), the achievement, Eruaran's place, the bot's place.
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local RSU = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rsu_lib.lua")
local K = RSU.K
local DW = Storage.Quest.U10_30.DreamWardenOutfits
local LOOKS = { 577, 578 }
local CLAW = 20275
local NPCS = { Eruaran = Position(33618, 32372, 5) }

local saved

local function act(label, fn)
	return { label = label, act = fn }
end

local function talk(say, expect)
	return { npc = "Eruaran", say = say, expect = expect }
end

-- the bot's own look (Canary's hasOutfit answers for the player's own sex's look only)
local function own(bot)
	return bot:getSex() == PLAYERSEX_FEMALE and LOOKS[2] or LOOKS[1]
end

local function worthy(bot)
	bot:setStorageValue(K.CupOfTea, 2)
	bot:setStorageValue(K.AncientDreamsNext, os.time() + 3600)
	bot:setStorageValue(K.WatersOfLife, 3)
	bot:setStorageValue(K.MendTimes, 1)
end

local function lookless(bot)
	for _, look in ipairs(LOOKS) do
		bot:removeOutfit(look)
	end
	if bot:hasAchievement("Dream Warden") then
		bot:removeAchievement("Dream Warden")
	end
end

return function(t)
	QW.run(t, {
		bring = true,
		npcs = NPCS,
		setup = function(t, bot)
			saved = { keys = RSU.saveKeys(bot), mask = bot:getStorageValue(DW.Mask), claw = bot:getStorageValue(DW.Claw), claws = bot:getItemCount(CLAW), had = bot:hasAchievement("Dream Warden") }
			t.check(Roshamuul and Roshamuul.dreamWardenBase ~= nil and Roshamuul.dreamWardenWorthy ~= nil, "the base outfit's code is loaded")
			if not t.check(not bot:hasOutfit(LOOKS[1]) and not bot:hasOutfit(LOOKS[2]) and not saved.had, "the bot has no Dream Warden outfit nor the achievement (the test removes them at the end)") then
				saved.notMine = true
				error("the bot has the outfit already")
			end
			RSU.clearKeys(bot)
			bot:setStorageValue(DW.Mask, -1)
			bot:setStorageValue(DW.Claw, -1)
			local spot = RSU.quietSpot(Position(33194, 32853, 8))
			t.check(spot ~= nil, "a quiet square in the Ankrahmun temple area")
			if spot then
				bot:teleportTo(spot)
			end
		end,
		finish = function(t, bot)
			if not saved.notMine then
				lookless(bot)
			end
			RSU.restoreKeys(bot, saved.keys)
			bot:setStorageValue(DW.Mask, saved.mask)
			bot:setStorageValue(DW.Claw, saved.claw)
			local n = bot:getItemCount(CLAW)
			if n > saved.claws then
				bot:removeItem(CLAW, n - saved.claws)
			end
		end,
		steps = {
			act("each mission needed", function(t, bot)
				local RS = Roshamuul
				t.check(not RS.dreamWardenWorthy(bot), "none done: not worthy")
				for _, missing in ipairs({ "CupOfTea", "AncientDreamsNext", "WatersOfLife", "MendTimes" }) do
					worthy(bot)
					bot:setStorageValue(K[missing], -1)
					t.check(not RS.dreamWardenWorthy(bot), "all but " .. missing .. ": not worthy")
				end
				-- the steps before the end: the tea started, Waters of Life with the essence taken but Morax not told
				worthy(bot)
				bot:setStorageValue(K.CupOfTea, 1)
				t.check(not RS.dreamWardenWorthy(bot), "A Cup of Tea only started: not worthy")
				worthy(bot)
				bot:setStorageValue(K.WatersOfLife, 2)
				t.check(not RS.dreamWardenWorthy(bot), "Waters of Life not told to Morax: not worthy")
				worthy(bot)
				t.check(RS.dreamWardenWorthy(bot), "all four: worthy")
				-- the talk first without them
				RSU.clearKeys(bot)
				bot:setStorageValue(DW.Mask, 1) -- the mask handed in before (kept for the base outfit)
			end),
			talk("hi", nil),
			talk("outfit", "For your noble deeds, I can offer you to make some of your dreams come true."),
			talk("yes", "The dream warden outfit! Let's see if you are worthy. Tell me: {base}, {claw} or {mask}?"),
			talk("base", "In order to get the dream warden outfit, you have to prove yourself worthy, Bot Tester 1."),
			act("not given without the missions", function(t, bot)
				t.check(not bot:hasOutfit(own(bot)), "no outfit")
				worthy(bot)
			end),
			talk("base", "Receive the base outfit, Bot Tester 1."),
			act("the base outfit with the mask", function(t, bot)
				t.check(bot:hasOutfit(own(bot)) and bot:hasOutfit(own(bot), 1) and not bot:hasOutfit(own(bot), 2), "the outfit with the mask's addon, not the claw's")
				t.check(not bot:hasAchievement("Dream Warden"), "no Dream Warden with one addon")
				bot:addItem(CLAW, 1)
			end),
			talk("base", "You already have the dream warden outfit, Bot Tester 1."),
			talk("claw", "Receive the claw, Bot Tester 1."),
			act("the claw: its addon at once, Dream Warden", function(t, bot)
				t.check(bot:hasOutfit(own(bot), 2) and bot:getItemCount(CLAW) == saved.claws and bot:getStorageValue(DW.Claw) == 1, "the claw taken, its addon on the outfit")
				t.check(bot:hasAchievement("Dream Warden"), "the achievement Dream Warden")
				-- both addons kept before the base: everything at once
				lookless(bot)
				t.check(not bot:hasOutfit(own(bot)) and not bot:hasAchievement("Dream Warden"), "outfit and achievement taken away for the next case")
				local r = Roshamuul.dreamWardenBase(bot)
				t.check(r == "given" and bot:hasOutfit(own(bot), 1) and bot:hasOutfit(own(bot), 2) and bot:hasAchievement("Dream Warden"), "both addons kept: the outfit with both and Dream Warden at once (" .. tostring(r) .. ")")
				t.check(Roshamuul.dreamWardenBase(bot) == "have", "again: had")
				-- the look held from elsewhere (a gamemaster's gift), both addons handed in: "base" answers had and awards
				-- Dream Warden
				lookless(bot)
				RSU.clearKeys(bot)
				bot:addOutfit(LOOKS[1])
				bot:addOutfit(LOOKS[2])
				local had = Roshamuul.dreamWardenBase(bot)
				t.check(had == "have" and bot:hasAchievement("Dream Warden"), "the look from elsewhere with both addons kept: Dream Warden (" .. tostring(had) .. ")")
			end),
			talk("bye", nil),
		},
	})
end
