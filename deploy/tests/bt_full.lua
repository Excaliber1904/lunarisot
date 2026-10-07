-- The Barbarian Test Quest walked through (P0-D, quest lane 1, 2026-10-07; truth sheet deploy/quests/truth/barbarian-test.md),
-- Bot Tester 1 (qw_lib bring mode), Sven's lines and the quest's own scripts on the real map items:
--   "barbarian", "test", "yes", "yes"; a honeycomb for 20 sips, ten in a row at the mead bucket (the sips' luck held:
--   the chance itself is the script's); the mead horn filled at the bucket, the sleeping bear knocked out and hugged
--   (Bearhugger); drunk, the mammoth knocked over; "mammoth": Honorary Barbarian; Sven after the test. The bucket, the
--   bears and the mammoth get a plain Use's target, as Canary sends it (a table, not nil and not an item).
-- Puts back: the test's and The Ice Islands' storages, items, gold, the achievements, the drunk condition, the bear and
-- the mammoth as the map has them, every NPC's place.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 180 bt_full
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local ES_T = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/es_lib.lua")
local B = Storage.Quest.U8_0.BarbarianTest
local KEYS = { B.Questline, B.Mission01, B.Mission02, B.Mission03, B.MeadTotalSips, B.MeadSuccessSips, Storage.Quest.U8_0.TheIceIslands.Questline, Storage.Quest.U8_0.BarbarianArena.Arena }
assert(#KEYS == 8, "the Barbarian Test's storage keys")
-- what Canary passes as the target of a plain "Use" (the bucket, the bears and the mammoth are not multi-use):
-- Lua::pushThing(nullptr) pushes this table, not nil
local PLAIN_USE = { uid = 0, itemid = 0, actionid = 0, type = 0 }
local ITEMS = { 5902, 7140, 7141 }
local ACHIEVEMENTS = { "Bearhugger", "Honorary Barbarian" }
local BUCKET, BEAR, MAMMOTH = Position(32201, 31154, 7), Position(32253, 31049, 5), Position(32154, 31028, 5)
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

-- the map's bear and mammoth as they were (the script transforms them; their decay brings them back later)
local function putBack(position, id, changed)
	local tile = Tile(position)
	for _, other in ipairs(changed) do
		local item = tile and tile:getItemById(other)
		if item then
			item:transform(id)
		end
	end
end

return function(t)
	local horn = t.capture("data-otservbr-global/scripts/quests/barbarian_test/action_horn.lua")[1]
	local mead = t.capture("data-otservbr-global/scripts/quests/barbarian_test/action_mead.lua")[1]

	QW.run(t, {
		bring = true,
		npcs = NPCS,
		setup = function(t, bot)
			saved = { keys = {}, items = {}, money = bot:getMoney(), achievements = {}, spot = bot:getPosition() }
			for _, key in ipairs(KEYS) do
				saved.keys[key] = bot:getStorageValue(key)
				bot:setStorageValue(key, -1)
			end
			for _, id in ipairs(ITEMS) do
				saved.items[id] = bot:getItemCount(id)
			end
			for _, name in ipairs(ACHIEVEMENTS) do
				saved.achievements[name] = bot:hasAchievement(name)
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
			for name, had in pairs(saved.achievements) do
				if not had and bot:hasAchievement(name) then
					bot:removeAchievement(name)
				end
			end
			bot:removeCondition(CONDITION_DRUNK)
			putBack(BEAR, 7174, { 7175 })
			putBack(MAMMOTH, 7176, { 7177 })
			t.log("put back")
			bot:teleportTo(saved.spot)
		end,
		steps = {
			talk("Sven", "hi", "Be greeted, Bot Tester 1! What brings you {here}?"),
			talk("Sven", "barbarian", "A true barbarian is something special among our people."),
			talk("Sven", "test", "All of our juveniles have to take the barbarian test to become a true member of our community."),
			talk("Sven", "yes", "That's the spirit! The barbarian test consists of a few tasks you will have to fulfill."),
			talk("Sven", "yes", "Good, but to make barbarian mead we need some honey which is rare here."),
			act("a honeycomb", function(t, bot)
				is(t, bot, B.Questline, 1, "the test")
				is(t, bot, Storage.Quest.U8_0.TheIceIslands.Questline, 1, "The Ice Islands")
				bot:addItem(5902, 1)
			end),
			talk("Sven", "mead", "Do you have some honey with you?"),
			talk("Sven", "yes", "Good, for this honeycomb I allow you 20 sips from the mead bucket over there."),
			act("ten sips in a row (luck held)", function(t, bot)
				t.check(bot:getItemCount(5902) == saved.items[5902], "the honeycomb taken")
				local bucket = Tile(BUCKET) and Tile(BUCKET):getItemById(7142)
				t.check(bucket ~= nil, "the mead bucket (7142) behind Sven")
				local realRandom = math.random
				math.random = function(...)
					return select("#", ...) == 1 and select(1, ...) or realRandom(...)
				end
				local ok, err = pcall(function()
					for _ = 1, 10 do
						mead.onUse(bot, bucket, BUCKET, PLAIN_USE, BUCKET, false)
					end
				end)
				math.random = realRandom
				t.check(ok, "the sips: " .. tostring(err))
				is(t, bot, B.Questline, 3, "ten in a row")
			end),
			talk("Sven", "mead", "An impressive start. Here, take your own mead horn"),
			act("the horn filled at the bucket; the bear knocked out and hugged", function(t, bot)
				local empty = bot:getItemById(7140, true)
				local bucket = Tile(BUCKET):getItemById(7142)
				t.check(empty ~= nil, "the mead horn")
				horn.onUse(bot, empty, bot:getPosition(), bucket, BUCKET, false)
				local full = bot:getItemById(7141, true)
				t.check(full ~= nil, "the horn filled")
				local bear = Tile(BEAR) and Tile(BEAR):getItemById(7174)
				t.check(bear ~= nil, "the sleeping bear (7174)")
				if full and bear then
					horn.onUse(bot, full, bot:getPosition(), bear, BEAR, false)
				end
				local knocked = Tile(BEAR):getItemById(7175)
				t.check(knocked ~= nil, "the bear unconscious")
				if knocked then
					local ok, err = pcall(horn.onUse, bot, knocked, BEAR, PLAIN_USE, BEAR, false)
					t.check(ok, "the hug, a plain Use on the bear: " .. tostring(err))
				end
				is(t, bot, B.Questline, 5, "the bear hugged")
				t.check(bot:hasAchievement("Bearhugger"), "the achievement Bearhugger")
			end),
			talk("Sven", "hug", "Amazing. That was as clever and brave as a barbarian is supposed to be."),
			act("drunk, the mammoth knocked over", function(t, bot)
				local drunk = Condition(CONDITION_DRUNK)
				drunk:setParameter(CONDITION_PARAM_TICKS, 30000)
				bot:addCondition(drunk)
				local mammoth = Tile(MAMMOTH) and Tile(MAMMOTH):getItemById(7176)
				t.check(mammoth ~= nil, "the mammoth (7176)")
				if mammoth then
					local ok, err = pcall(horn.onUse, bot, mammoth, MAMMOTH, PLAIN_USE, MAMMOTH, false)
					t.check(ok, "a plain Use on the mammoth: " .. tostring(err))
				end
				is(t, bot, B.Questline, 7, "the mammoth knocked over")
				bot:removeCondition(CONDITION_DRUNK)
				putBack(MAMMOTH, 7176, { 7177 })
			end),
			talk("Sven", "mammoth", "As you have passed all three tests, I welcome you in our town as an honorary barbarian."),
			act("an honorary barbarian", function(t, bot)
				is(t, bot, B.Questline, 8, "the test passed")
				t.check(bot:hasAchievement("Honorary Barbarian"), "the achievement Honorary Barbarian")
			end),
			talk("Sven", "barbarian", "A true barbarian is something special among our people."),
			talk("Sven", "mammoths", "You have braved all three tests and are now an honorary barbarian."),
			talk("Sven", "bye", "May wind and weather be with you, Bot Tester 1."),
			talk("Halvar", "hi", nil),
			talk("Halvar", "fight", function(answers)
				local text = table.concat(answers, " ")
				return #answers > 0 and not text:find("Only those who passed", 1, true), text
			end),
		},
	})
end
