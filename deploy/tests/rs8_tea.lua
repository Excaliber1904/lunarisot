-- A Cup of Tea (P0-G2, quest lane 1, 2026-10-08; truth sheet deploy/quests/truth/roshamuul-quest.md; npc/morax.lua,
-- lib/quests/roshamuul_tea.lua, scripts/quests/roshamuul_quest/actions_tea.lua): Bot Tester 1 on a quiet square, Morax
-- brought to it (qw_lib bring mode); the pottery, the brew, the bed and the dream's way out called with the real map
-- items, as the engine calls them.
-- The runner reads the run line below from the header's first 25 lines:
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 120 rs8_tea
-- (a word in quotes must not begin the next line: the runner would read it as a second test)
-- Morax's "tea" starts it (the Quest Log's "Private Investeagator"); the nine pottery pieces: a cup, leaves and a spoon
-- (QuestChest's messages), each kind once ("The broken pottery is empty."), none without room (only a quiver's slot free);
-- "cup" at Morax: the pottery gives a cup again; "spoon" (ours); the brew: the spoon on an unwatered cup does nothing, the
-- leaves on the cup (a filled cup), the filled cup on the Dream Sand River (the glue), again (nothing), the spoon (stirred,
-- the spoon used up); the bed: refused without an essence, refused while PvP-locked, with an essence into the dream (its
-- way in); the strange vortex: back beside the bed with the dream's hint (the bot's move there stubbed: monsters live
-- around the bed).
-- Puts back: every P0-G2 storage, the tea items and essences, the hooks, Morax's place, the bot's place.
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local RSU = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rsu_lib.lua")
local K = RSU.K
local CUP, LEAVES, SPOON, FILLED, DREAD, WISHFUL = 20094, 20190, 20189, 20210, 20138, 20139
local L = RoshamuulLines and RoshamuulLines.morax or {}
local NPCS = { Morax = Position(33628, 32344, 6) }
local POTTERY = { cup = Position(33682, 32264, 9), cup2 = Position(33674, 32280, 11), leaves = Position(33737, 32296, 6), spoon = Position(33729, 32380, 7) }
local RIVER = Position(33728, 32285, 6) -- the river's ground with a clip border (the stones' square 33729,32285 is tested too)
local RIVER_STONES = Position(33729, 32285, 6)
local BED = Position(33580, 32367, 5)
local VORTEX = Position(33663, 32224, 15)
local SPOON_OURS = "A spoon... <mumble> ...stirred... lost it... zzz..."
-- the engine's target for a plain Use (Lua::pushThing(nullptr): lesson L48)
local NO_TARGET = { uid = 0, itemid = 0, actionid = 0, type = 0 }

local saved, handlers, wakeHandler

local function act(label, fn)
	return { label = label, act = fn }
end

local function talk(say, expect)
	return { npc = "Morax", say = say, expect = expect }
end

local function line(lines)
	return lines and table.concat(lines, " ") or "(no such line in RoshamuulLines.morax)"
end

local function removeAll(bot, id)
	local n = bot:getItemCount(id)
	if n > 0 then
		bot:removeItem(id, n)
	end
end

-- the bot's messages while fn runs
local function heard(bot, fn)
	local said = {}
	local rawSend, realSend = rawget(Player, "sendTextMessage"), Player.sendTextMessage
	local botId = bot:getId()
	rawset(Player, "sendTextMessage", function(self, kind, text, ...)
		if self:getId() == botId then
			said[#said + 1] = text
		end
		return realSend(self, kind, text, ...)
	end)
	local ok, err = pcall(fn)
	rawset(Player, "sendTextMessage", rawSend)
	if not ok then
		error(err, 0)
	end
	return said[#said] or "(nothing)"
end

local function pottery(bot, pos)
	local item = Tile(pos) and Tile(pos):getItemById(20186)
	if not item then
		return "(no broken pottery at " .. pos:toString() .. ")"
	end
	return heard(bot, function()
		handlers.pottery.onUse(bot, item, pos, NO_TARGET, pos, false)
	end)
end

return function(t)
	QW.run(t, {
		bring = true,
		npcs = NPCS,
		setup = function(t, bot)
			saved = { keys = RSU.saveKeys(bot), items = RSU.saveItems(bot), pos = bot:getPosition() }
			t.check(RoshamuulLines ~= nil and Roshamuul.Tea ~= nil, "the tea's lines and library are loaded")
			local captured = t.capture("data-otservbr-global/scripts/quests/roshamuul_quest/actions_tea.lua")
			handlers = { pottery = captured[1], brew = captured[2], bed = captured[3], wake = captured[4] }
			-- what each registers: the pottery, the brew's three items, the bed by item id; the way out by its action id on step-in
			local function calls(h)
				local out = {}
				for _, c in ipairs(h and h.calls or {}) do
					out[#out + 1] = table.concat(c, ' ', 1, #c)
				end
				return table.concat(out, '; ')
			end
			t.check(calls(handlers.pottery):find('id 20186', 1, true) and calls(handlers.bed):find('id 20091', 1, true) and calls(handlers.brew):find('id 20190 20210 20189', 1, true) and calls(handlers.wake):find('type stepin', 1, true) and calls(handlers.wake):find('aid 41211', 1, true), 'the registrations: ' .. calls(handlers.pottery) .. ' | ' .. calls(handlers.brew) .. ' | ' .. calls(handlers.bed) .. ' | ' .. calls(handlers.wake))
			RSU.clearKeys(bot)
			for _, id in ipairs({ CUP, LEAVES, SPOON, FILLED, DREAD, WISHFUL }) do
				removeAll(bot, id)
			end
			local spot = RSU.quietSpot(Position(33194, 32853, 8))
			t.check(spot ~= nil, "a quiet square in the Ankrahmun temple area")
			if spot then
				bot:teleportTo(spot)
				saved.spot = spot
			end
		end,
		finish = function(t, bot)
			RSU.restoreKeys(bot, saved.keys)
			t.log("items put back: " .. RSU.restoreItems(bot, saved.items))
			if saved.spot and bot:getPosition() ~= saved.spot then
				bot:teleportTo(saved.spot)
			end
		end,
		steps = {
			talk("hi", line(L.greet)),
			talk("tea", line(L.tea)),
			act("started", function(t, bot)
				t.check(bot:getStorageValue(K.CupOfTea) == 1 and bot:getStorageValue(K.Questline) == 1, "A Cup of Tea started, the Quest Log's Roshamuul")
				local name, text = RSU.mission(bot, "Roshamuul", "Private Investeagator")
				t.check(name == "Private Investeagator" and text and text:find("broken pottery", 1, true) ~= nil, string.format("the Quest Log: %s: %s", tostring(name), tostring(text)))
			end),
			act("the pottery", function(t, bot)
				local rawSlots = rawget(Container, "getEmptySlots")
				rawset(Container, "getEmptySlots", function(self, recursive)
					return recursive and 1 or 0
				end)
				local okRoom, said = pcall(pottery, bot, POTTERY.cup)
				rawset(Container, "getEmptySlots", rawSlots)
				t.check(okRoom and bot:getItemCount(CUP) == 0 and said == "You have found a tea cup, but you have no room to take it.", "only a quiver's slot free: no cup (" .. tostring(said) .. ")")
				said = pottery(bot, POTTERY.cup)
				t.check(bot:getItemCount(CUP) == 1 and said == "You have found a tea cup.", "a tea cup: " .. said)
				said = pottery(bot, POTTERY.cup2)
				t.check(bot:getItemCount(CUP) == 1 and said == "The broken pottery is empty.", "another cup's pottery: " .. said)
				said = pottery(bot, POTTERY.leaves)
				t.check(bot:getItemCount(LEAVES) == 1 and said == "You have found a bowl of tea leaves.", "the leaves: " .. said)
				said = pottery(bot, POTTERY.spoon)
				t.check(bot:getItemCount(SPOON) == 1 and said == "You have found a tea spoon.", "the spoon: " .. said)
				t.check(bot:getStorageValue(K.TeaFinds) == 7, "the three found (" .. bot:getStorageValue(K.TeaFinds) .. ")")
				bot:removeItem(CUP, 1)
			end),
			talk("tea cup", line(L.cup)),
			act("a cup again", function(t, bot)
				local said = pottery(bot, POTTERY.cup2)
				t.check(bot:getItemCount(CUP) == 1 and said == "You have found a tea cup.", "after telling Morax: a cup again (" .. said .. ")")
			end),
			talk("spoon", SPOON_OURS),
			act("the brew", function(t, bot)
				local cup = bot:getItemById(CUP, true)
				local spoon = bot:getItemById(SPOON, true)
				local leaves = bot:getItemById(LEAVES, true)
				local river = Tile(RIVER) and Tile(RIVER):getGround()
				t.check(cup and spoon and leaves and river and river:getId() == 20137, "the cup, the spoon, the leaves, the river at " .. RIVER:toString())
				if not (cup and spoon and leaves and river) then
					return
				end
				t.check(handlers.brew.onUse(bot, spoon, bot:getPosition(), cup, cup:getPosition(), false) == false and bot:getItemCount(SPOON) == 1, "the spoon on the empty cup: nothing (the spoon kept)")
				handlers.brew.onUse(bot, leaves, bot:getPosition(), cup, cup:getPosition(), false)
				local filled = bot:getItemById(FILLED, true)
				t.check(filled ~= nil and bot:getItemCount(CUP) == 0 and bot:getItemCount(LEAVES) == 0, "the leaves in the cup: a filled cup")
				if not filled then
					return
				end
				t.check(handlers.brew.onUse(bot, spoon, bot:getPosition(), filled, filled:getPosition(), false) == false and bot:getItemCount(SPOON) == 1, "the spoon before the river: nothing")
				-- the river's square with stones on it: a "use with" there targets the stones
				local stones = Tile(RIVER_STONES) and Tile(RIVER_STONES):getItemById(1857)
				t.check(stones ~= nil, "stones on the river at " .. RIVER_STONES:toString())
				local said = heard(bot, function()
					handlers.brew.onUse(bot, filled, bot:getPosition(), stones or river, RIVER_STONES, false)
				end)
				t.check(said == "The water reacts with the leaves into a sort of tea glue." and filled:getCustomAttribute(Roshamuul.Tea.BREW_KEY) == 1 and filled:getAttribute(ITEM_ATTRIBUTE_DESCRIPTION) == Roshamuul.Tea.LOOK.watered, "the river (its stones' square): " .. said .. " (look: " .. tostring(filled:getAttribute(ITEM_ATTRIBUTE_DESCRIPTION)) .. ")")
				t.check(handlers.brew.onUse(bot, filled, bot:getPosition(), river, RIVER, false) == false, "the river again: nothing")
				said = heard(bot, function()
					handlers.brew.onUse(bot, spoon, bot:getPosition(), filled, filled:getPosition(), false)
				end)
				t.check(said == "That's quite a strong brew stirred up. The spoon stuck solid." and bot:getItemCount(SPOON) == 0 and Roshamuul.Tea.finishedTea(bot) ~= nil and filled:getAttribute(ITEM_ATTRIBUTE_DESCRIPTION) == Roshamuul.Tea.LOOK.stirred, "the spoon: " .. said)
			end),
			act("the bed", function(t, bot)
				local bed = Tile(BED) and Tile(BED):getItemById(20091)
				t.check(bed ~= nil, "Morax's bed at 33580,32367,5")
				if not bed then
					return
				end
				local home = bot:getPosition()
				local said = heard(bot, function()
					handlers.bed.onUse(bot, bed, BED, NO_TARGET, BED, false)
				end)
				t.check(bot:getPosition() == home and said:find("essence of dread", 1, true) ~= nil, "no essence: not into the dream (" .. said .. ")")
				bot:addItem(DREAD, 1)
				local rawLocked = rawget(Player, "isPzLocked")
				rawset(Player, "isPzLocked", function()
					return true
				end)
				local okLocked = pcall(handlers.bed.onUse, bot, bed, BED, NO_TARGET, BED, false)
				rawset(Player, "isPzLocked", rawLocked)
				t.check(okLocked and bot:getPosition() == home, "PvP-locked: not into the dream")
				-- the dream's map not loaded: the bed does nothing (and says so once in the log)
				local T = Roshamuul.Tea
				local realArrival, realWarned, realWarn = T.DREAM_ARRIVAL, T.warnedNoDream, logger.warn
				local warned = false
				T.DREAM_ARRIVAL, T.warnedNoDream = Position(1, 1, 7), nil
				logger.warn = function()
					warned = true
				end
				local okMissing = pcall(handlers.bed.onUse, bot, bed, BED, NO_TARGET, BED, false)
				T.DREAM_ARRIVAL, T.warnedNoDream, logger.warn = realArrival, realWarned, realWarn
				t.check(okMissing and bot:getPosition() == home and warned, "no dream map: the bed does nothing, a warning in the log")
				handlers.bed.onUse(bot, bed, BED, NO_TARGET, BED, false)
				local arrival = Roshamuul.Tea.DREAM_ARRIVAL
				t.check(bot:getPosition() == arrival, "with an essence: into the dream (" .. bot:getPosition():toString() .. ")")
				-- the way out: the bot's move beside the bed stubbed (monsters live around it)
				local vortex = Tile(VORTEX) and Tile(VORTEX):getItemById(20121)
				t.check(vortex ~= nil, "the strange vortex on the dream's island")
				if vortex then
					local rawTeleport, realTeleport = rawget(Player, "teleportTo"), Player.teleportTo
					local botId, sent = bot:getId(), nil
					rawset(Player, "teleportTo", function(self, pos, ...)
						if self:getId() == botId then
							sent = pos
							return true
						end
						return realTeleport(self, pos, ...)
					end)
					local okWake, wakeSaid = pcall(heard, bot, function()
						handlers.wake.onStepIn(bot, vortex, VORTEX, arrival)
					end)
					rawset(Player, "teleportTo", rawTeleport)
					t.check(okWake and sent == Roshamuul.Tea.WAKE_POSITION and tostring(wakeSaid):find("You wake up.", 1, true) == 1, "the vortex: back beside the bed, the hint (" .. tostring(wakeSaid) .. ")")
				end
				bot:teleportTo(saved.spot)
			end),
		},
	})
end
