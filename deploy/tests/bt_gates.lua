-- The Barbarian Test's gates and fixes (P0-D, quest lane 1, 2026-10-07; truth sheet deploy/quests/truth/barbarian-test.md):
--   the mead horn fills only at the mead bucket and knocks out only the sleeping bear (both worked on anything: the
--   script looked at the bucket's and the bear's squares, not at the target), and the knocked-out bear wakes up by
--   itself; Halvar's arena only for honorary barbarians; Sven answers "barbarian", "quest" and "mammoths" after the
--   test, says goodbye with the name, and "barbarian mead" (his own lines ask for it) still reaches the mead step; a
--   player who refused the husky compensation and takes the test again keeps The Ice Islands Quest's progress.
-- Puts back: the test's and The Ice Islands' storages, items, every NPC's place, the bear as the map has it.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 150 bt_gates
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local ES_T = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/es_lib.lua")
local B = Storage.Quest.U8_0.BarbarianTest
local II = Storage.Quest.U8_0.TheIceIslands
local KEYS = { B.Questline, B.Mission01, B.Mission02, B.Mission03, B.MeadTotalSips, B.MeadSuccessSips, II.Questline, II.HuskyKillStatus, II.HuskyKill }
assert(#KEYS == 9, "the Barbarian Test's storage keys")
local ITEMS = { 7140, 7141 }
local BEAR = Position(32253, 31049, 5)
local NPCS = { Sven = Position(32202, 31153, 7), Halvar = Position(32231, 31097, 7) }

local saved

local function act(label, fn)
	return { label = label, act = fn }
end

local function talk(npc, say, expect)
	return { npc = npc, say = say, expect = expect }
end

local function is(t, bot, key, want, label)
	local got = bot:getStorageValue(key)
	t.check(got == want, string.format("%s: %s (want %s)", label, tostring(got), tostring(want)))
end

return function(t)
	local horn = t.capture("data-otservbr-global/scripts/quests/barbarian_test/action_horn.lua")[1]

	QW.run(t, {
		bring = true,
		npcs = NPCS,
		setup = function(t, bot)
			saved = { keys = {}, items = {}, spot = bot:getPosition() }
			for _, key in ipairs(KEYS) do
				saved.keys[key] = bot:getStorageValue(key)
				bot:setStorageValue(key, -1)
			end
			for _, id in ipairs(ITEMS) do
				saved.items[id] = bot:getItemCount(id)
			end
			local spot = ES_T.quietSpot(Position(33194, 32853, 8))
			t.check(spot ~= nil, "a quiet square in the Ankrahmun temple area")
			if spot then
				bot:teleportTo(spot)
			end
		end,
		finish = function(t, bot)
			for key, value in pairs(saved.keys) do
				bot:setStorageValue(key, value)
			end
			for id, before in pairs(saved.items) do
				local now = bot:getItemCount(id)
				if now > before then
					bot:removeItem(id, now - before, -1, false)
				elseif now < before then
					bot:addItem(id, before - now)
				end
			end
			local knocked = Tile(BEAR) and Tile(BEAR):getItemById(7175)
			if knocked then
				knocked:transform(7174)
			end
			t.log("put back")
			bot:teleportTo(saved.spot)
		end,
		steps = {
			-- Halvar: the arena only for honorary barbarians
			talk("Halvar", "hi", nil),
			talk("Halvar", "fight", "Only those who passed the barbarian test may fight in our arena. Ask our jarl Sven about it."),
			-- the horn: filled only at the bucket, the bear knocked out only by a full horn used on it
			act("the empty horn used on something else", function(t, bot)
				local empty = bot:addItem(7140, 1)
				local ground = Tile(bot:getPosition()):getGround()
				horn.onUse(bot, empty, bot:getPosition(), ground, bot:getPosition(), false)
				t.check(bot:getItemCount(7140) - saved.items[7140] == 1 and bot:getItemCount(7141) - saved.items[7141] == 0, "the horn still empty")
				bot:removeItem(7140, 1)
				local full = bot:addItem(7141, 1)
				horn.onUse(bot, full, bot:getPosition(), ground, bot:getPosition(), false)
				local bear = Tile(BEAR) and Tile(BEAR):getItemById(7174)
				t.check(bear ~= nil, "the bear still asleep (a full horn used on the ground)")
			end),
			-- the knocked-out bear wakes up by itself (items.xml: 7175 decays to 7174 after 5 s)
			{ label = "the full horn on the bear", gap = 7000, act = function(t, bot)
				local full = bot:getItemById(7141, true)
				local bear = Tile(BEAR) and Tile(BEAR):getItemById(7174)
				t.check(full ~= nil and bear ~= nil, "a full horn and the sleeping bear")
				if full and bear then
					horn.onUse(bot, full, bot:getPosition(), bear, BEAR, false)
				end
				t.check(Tile(BEAR):getItemById(7175) ~= nil, "the bear unconscious")
			end },
			act("7 s later", function(t, bot)
				t.check(Tile(BEAR):getItemById(7174) ~= nil and Tile(BEAR):getItemById(7175) == nil, "the bear woke up")
			end),
			-- The Ice Islands' progress kept: the test taken again after a refused husky compensation
			act("The Ice Islands at 20, the test lost (-1)", function(t, bot)
				bot:setStorageValue(II.Questline, 20)
				bot:setStorageValue(B.Questline, -1)
			end),
			talk("Sven", "hi", "Be greeted, Bot Tester 1!"),
			talk("Sven", "test", "All of our juveniles have to take the barbarian test"),
			talk("Sven", "yes", "That's the spirit!"),
			talk("Sven", "yes", "Good, but to make barbarian mead we need some honey which is rare here."),
			act("The Ice Islands kept", function(t, bot)
				is(t, bot, B.Questline, 1, "the test started again")
				is(t, bot, II.Questline, 20, "The Ice Islands")
			end),
			-- "barbarian mead", as Sven's own lines ask for it, reaches the mead step, not his "barbarian" topic
			talk("Sven", "barbarian mead", "Do you have some honey with you?"),
			act("the honey passed (questline 3)", function(t, bot)
				bot:setStorageValue(B.Questline, 3)
			end),
			talk("Sven", "barbarian mead", "An impressive start. Here, take your own mead horn"),
			act("the horn given", function(t, bot)
				is(t, bot, B.Questline, 4, "the bear next")
			end),
			-- Sven after the test
			act("an honorary barbarian", function(t, bot)
				bot:setStorageValue(B.Questline, 8)
			end),
			talk("Sven", "barbarian", "A true barbarian is something special among our people."),
			talk("Sven", "quest", "You have braved all three tests and are now an honorary barbarian."),
			talk("Sven", "mammoths", "You have braved all three tests and are now an honorary barbarian."),
			talk("Sven", "bye", "May wind and weather be with you, Bot Tester 1."),
		},
	})
end
