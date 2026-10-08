-- Ancient Dreams in the Roshamuul Mines (P0-G2, quest lane 1, 2026-10-08; truth sheet deploy/quests/truth/roshamuul-quest.md;
-- scripts/quests/roshamuul_quest/actions_mines.lua, lib/quests/roshamuul_morax.lua). Bot Tester 1 stays on its own square
-- (the mines are full of terrorsleeps): the scripts' handlers are called with the real map items, as the engine calls them.
-- The runner reads the run line below from the header's first 25 lines:
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 40 rs7_mines
-- The box (placed at startup with unique id 41200, beside the rope ladder): no room for the nebuliser (only a quiver's
-- slot free: nothing given, no wait), a nebuliser, then "The box is empty." for 3 hours; a fog lantern: lit, the user
-- veiled for 10 seconds (invisible), lit lanterns refuse, back after 2.5 minutes (its timer run at once); the nebuliser on
-- a trace: unveiled (a puff, the trace kept), a dream (the message, the dream, the trace regrowing, back after 5
-- minutes), a creature (a feversleep or terrorsleep at the trace), a second creature while the first lives (the dream
-- blasted instead), no creature where none can appear (blasted), the dream blasted (the remains, melting), an older
-- regrowth timer that leaves a later use's 5 minutes alone, no room for a dream (nothing used), a nebuliser with nine
-- dreams breaks into a dream sand. The kill count: a terrorsleep's death counts for each player who hurt it, not for a
-- shared-experience party member who did not (tracker finding (90)); a feversleep's death counts for nobody.
-- Puts back: the storages (the god's count too), the items, the party, the creatures, the lantern and the trace the test
-- changed (their timers run; a lantern or trace someone else changed meanwhile stays), the dice, the hooks, the veil.
local RSU = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rsu_lib.lua")
local K = RSU.K
local BOX_POS = Position(33691, 32346, 8)
local LANTERN_POS = Position(33706, 32343, 9) -- an unlit fog lantern (20095) on the mines' wall
local TRACE_POS = Position(33672, 32350, 8) -- a trace of an ancient dream (20051)
local KILL_SPOT = Position(32312, 32122, 7) -- outside any protection zone (the creatures live within this one call)
local NEBULISER, DREAM, SAND, REMAINS = 20049, 20047, 20030, 20129

local function key(p)
	return p.x .. "," .. p.y .. "," .. p.z
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local god = t.player
	local M = Roshamuul.Morax
	local saved = { keys = RSU.saveKeys(bot), items = RSU.saveItems(bot), godKills = god:getStorageValue(K.TerrorsleepKills) }
	local handlers = t.capture("data-otservbr-global/scripts/quests/roshamuul_quest/actions_mines.lua")
	local box, lanterns, nebuliser = handlers[1], handlers[2], handlers[3]
	local messages = {}
	local rawSend, realSend = rawget(Player, "sendTextMessage"), Player.sendTextMessage
	local botId = bot:getId()
	rawset(Player, "sendTextMessage", function(self, kind, text, ...)
		if self:getId() == botId then
			messages[#messages + 1] = text
		end
		return realSend(self, kind, text, ...)
	end)
	local created, noCreature = {}, false
	local realCreate = Game.createMonster
	Game.createMonster = function(name, pos, ...)
		if noCreature then
			return nil
		end
		local m = realCreate(name, pos, ...)
		if m then
			created[#created + 1] = m:getId()
		end
		return m
	end
	local rawSlots = rawget(Container, "getEmptySlots")
	local party
	local tokens = { lantern = {}, trace = {} } -- what this test lit and set regrowing (for the put-back)

	local function last()
		return messages[#messages] or "(nothing)"
	end

	-- the nebuliser on the trace with the dice on `face`; its regrowth timers caught (their tokens remembered)
	local function nebulise(neb, trace, face)
		local result
		local timers = RSU.catchEvents("roshamuul_morax.lua", function()
			RSU.withDice(face, function()
				result = M.useNebuliser(bot, neb, trace)
			end)
		end)
		for _, ev in ipairs(timers) do
			tokens.trace[#tokens.trace + 1] = ev.args[2]
		end
		return result, timers
	end

	local ok, err = pcall(function()
		-- the box
		local tile = Tile(BOX_POS)
		local boxItem = tile and tile:getItemById(2469)
		t.check(boxItem ~= nil and boxItem:getUniqueId() == 41200, "the mines' box at 33691,32346,8 with unique id 41200")
		RSU.clearKeys(bot)
		if boxItem then
			-- the only free slot a quiver's: the bags count it (QuestChest), a stack of anything else finds no room
			rawset(Container, "getEmptySlots", function(self, recursive)
				return recursive and 1 or 0
			end)
			local okBox, errBox = pcall(box.onUse, bot, boxItem, BOX_POS, nil, BOX_POS, false)
			rawset(Container, "getEmptySlots", rawSlots)
			t.check(okBox and bot:getItemCount(NEBULISER) == saved.items[NEBULISER] and last() == "You have found a dream nebuliser, but you have no room to take it.", "only a quiver's slot free: no nebuliser (" .. last() .. (okBox and "" or (", " .. tostring(errBox))) .. ")")
			t.check(bot:getStorageValue(K.NebuliserNext) == -1, "and no wait started")
			box.onUse(bot, boxItem, BOX_POS, nil, BOX_POS, false)
			t.check(bot:getItemCount(NEBULISER) == saved.items[NEBULISER] + 1 and last() == "You have found a dream nebuliser.", "the box: a nebuliser (" .. last() .. ")")
			local next = bot:getStorageValue(K.NebuliserNext) - os.time()
			t.check(next > 3 * 3600 - 60 and next <= 3 * 3600, "the box again in 3 hours (" .. next .. " s)")
			box.onUse(bot, boxItem, BOX_POS, nil, BOX_POS, false)
			t.check(bot:getItemCount(NEBULISER) == saved.items[NEBULISER] + 1 and last() == "The box is empty.", "the box within 3 hours: " .. last())
		end
		local neb = bot:getItemById(NEBULISER, true)

		-- a fog lantern: lit, the veil, the timer
		local lantern = Tile(LANTERN_POS) and Tile(LANTERN_POS):getItemById(20095)
		t.check(lantern ~= nil, "an unlit fog lantern at 33706,32343,9")
		local lanternTimers = {}
		if lantern then
			lanternTimers = RSU.catchEvents("roshamuul_morax.lua", function()
				t.check(lanterns.onUse(bot, lantern, LANTERN_POS, nil, LANTERN_POS, false) == true, "the lantern used")
			end)
			for _, ev in ipairs(lanternTimers) do
				tokens.lantern[#tokens.lantern + 1] = ev.args[3]
			end
			local lit = Tile(LANTERN_POS):getItemById(20096)
			t.check(lit ~= nil and M.isVeiled(bot), "the lantern lit, the user veiled")
			local veil = bot:getCondition(CONDITION_INVISIBLE, CONDITIONID_COMBAT, M.VEIL_SUBID)
			t.check(veil ~= nil and veil:getTicks() > 9000 and veil:getTicks() <= 10000, "the veil lasts 10 seconds (" .. tostring(veil and veil:getTicks()) .. " ms)")
			t.check(lit and M.useLantern(bot, lit) == false, "a lit lantern refuses")
			t.check(#lanternTimers == 1 and lanternTimers[1].delay == 150000, "the lantern's timer: 2.5 minutes (" .. tostring(lanternTimers[1] and lanternTimers[1].delay) .. ")")
		end

		-- the nebuliser on a trace
		local trace = Tile(TRACE_POS) and Tile(TRACE_POS):getItemById(20051)
		t.check(trace ~= nil and neb ~= nil, "a trace at 33672,32350,8 and the bot's nebuliser")
		if trace and neb then
			bot:removeCondition(CONDITION_INVISIBLE, CONDITIONID_COMBAT, M.VEIL_SUBID)
			local before = #messages
			t.check(nebuliser.onUse(bot, neb, bot:getPosition(), trace, TRACE_POS, false) == true and #messages == before, "unveiled: nothing happens (no message)")
			t.check(Tile(TRACE_POS):getItemById(20051) ~= nil, "unveiled: the trace kept")
			t.check(nebuliser.onUse(bot, neb, bot:getPosition(), { uid = 0, itemid = 0, actionid = 0, type = 0 }, TRACE_POS, false) == false, "a plain Use (no target) is not the nebuliser's")
			local veil = Condition(CONDITION_INVISIBLE, CONDITIONID_COMBAT, M.VEIL_SUBID)
			veil:setParameter(CONDITION_PARAM_TICKS, 60000)
			bot:addCondition(veil)
			-- a dream
			local result, timers = nebulise(neb, trace, 1)
			t.check(result == "dream" and last() == "You successfully removed an Ancient Dream from the rock." and bot:getItemCount(DREAM) == saved.items[DREAM] + 1, "a dream: " .. last())
			t.check(Tile(TRACE_POS):getItemById(20128) ~= nil and #timers == 1 and timers[1].delay == 300000, "the trace regrowing, back in 5 minutes")
			t.check(neb:getCustomAttribute(M.NEBULISER_KEY) == 1, "the nebuliser counts one dream")
			if timers[1] then
				RSU.runCaught(timers[1])
			end
			trace = Tile(TRACE_POS):getItemById(20051)
			t.check(trace ~= nil, "the trace regrown")
			-- a creature; a second one while the first lives: the dream blasted instead
			local first
			if trace then
				result = nebulise(neb, trace, M.ODDS.dream + 1)
				first = created[#created] and Creature(created[#created])
				t.check(result == "creature" and last() == "The nebuliser accidentally liberated hostile living energy." and first ~= nil and (first:getName() == "Feversleep" or first:getName() == "Terrorsleep") and first:getPosition():getDistance(TRACE_POS) <= 1, "a creature: " .. last() .. " (" .. tostring(first and first:getName()) .. ")")
				Tile(TRACE_POS):getItemById(20128):transform(20051)
				trace = Tile(TRACE_POS):getItemById(20051)
			end
			if trace and first then
				local count = #created
				result = nebulise(neb, trace, M.ODDS.dream + 1)
				t.check(result == "blasted" and #created == count and last() == "You blasted the dream to pieces.", "a second creature while the first lives: blasted instead (" .. tostring(result) .. ", " .. last() .. ")")
				first:remove()
				Tile(TRACE_POS):getItemById(20128):transform(20051)
				trace = Tile(TRACE_POS):getItemById(20051)
			end
			-- no creature where none can appear: blasted, no word of a creature
			if trace then
				noCreature = true
				local okNone, resultNone = pcall(nebulise, neb, trace, M.ODDS.dream + 1)
				noCreature = false
				t.check(okNone and resultNone == "blasted" and last() == "You blasted the dream to pieces.", "no creature could appear: blasted (" .. tostring(resultNone) .. ", " .. last() .. ")")
				Tile(TRACE_POS):getItemById(20128):transform(20051)
				trace = Tile(TRACE_POS):getItemById(20051)
			end
			-- blasted
			if trace then
				local remainsBefore = bot:getItemCount(REMAINS)
				result = nebulise(neb, trace, 90)
				local remains = bot:getItemById(REMAINS, true)
				t.check(result == "blasted" and last() == "You blasted the dream to pieces." and bot:getItemCount(REMAINS) == remainsBefore + 1, "blasted: " .. last())
				t.check(remains ~= nil and remains:getAttribute(ITEM_ATTRIBUTE_DECAYSTATE) ~= 0, "the remains melt (their decay runs)")
			end
			-- an older regrowth timer (the blasted trace put back early, then used again) leaves the later use's 5 minutes
			-- alone: the blast's timer, still pending, runs after the new use
			local regrowing = Tile(TRACE_POS):getItemById(20128)
			local blastToken = tokens.trace[#tokens.trace]
			if regrowing then
				regrowing:transform(20051)
				trace = Tile(TRACE_POS):getItemById(20051)
			end
			if trace then
				local _, again = nebulise(neb, trace, 90)
				t.check(#again == 1 and blastToken ~= nil and again[1].args[2] ~= nil and again[1].args[2] ~= blastToken, "a new regrowth with its own token")
				if again[1] then
					RSU.runCaught({ callback = again[1].callback, args = { again[1].args[1], blastToken }, n = 2 })
					t.check(Tile(TRACE_POS):getItemById(20128) ~= nil, "the older timer leaves the trace regrowing")
					RSU.runCaught(again[1])
				end
				trace = Tile(TRACE_POS):getItemById(20051)
				t.check(trace ~= nil, "its own timer regrows it")
			end
			-- no room for a dream: nothing used
			if trace then
				local realRoom = Roshamuul.room
				Roshamuul.room = function(player, itemId, count)
					if itemId == DREAM then
						return false, RETURNVALUE_NOTENOUGHROOM
					end
					return realRoom(player, itemId, count)
				end
				local okRoom, resultRoom = pcall(nebulise, neb, trace, 1)
				Roshamuul.room = realRoom
				t.check(okRoom and resultRoom == "room" and Tile(TRACE_POS):getItemById(20051) ~= nil and neb:getCustomAttribute(M.NEBULISER_KEY) == 1, "no room for a dream: nothing used (" .. tostring(resultRoom) .. ")")
			end
			-- the ninth dream, then the break
			neb:setCustomAttribute(M.NEBULISER_KEY, 9)
			t.check(M.useNebuliser(bot, neb, trace) == "broken" and bot:getItemCount(NEBULISER) == saved.items[NEBULISER] and bot:getItemCount(SAND) == saved.items[SAND] + 1, "after nine dreams the nebuliser breaks into a dream sand")
		end

		-- the lantern's timer: unlit again
		if lanternTimers[1] then
			RSU.runCaught(lanternTimers[1])
			t.check(Tile(LANTERN_POS):getItemById(20095) ~= nil, "the lantern back to unlit after its timer")
		end

		-- the kill count: the bot and the god in a party sharing experience; the bot hurts the creature, the god does not
		local kills = t.capture("data-otservbr-global/scripts/quests/roshamuul_quest/creaturescripts_lower_roshamuul.lua")[1]
		party = Party(god)
		t.check(party ~= nil and party:addInvite(bot) ~= false and party:addMember(bot) == true, "a party: the god leads, the bot joined")
		if party then
			party:setSharedExperience(true)
			t.check(party:isSharedExperienceActive(), "the party shares experience")
		end
		local m = Game.createMonster("Terrorsleep", KILL_SPOT, false, true)
		t.check(m ~= nil, "a terrorsleep created outside a protection zone (and removed at once)")
		if m then
			local registered = false
			for _, name in ipairs(m:getEvents(CREATURE_EVENT_DEATH) or {}) do
				registered = registered or name == "RoshamuulKillsDeath"
			end
			t.check(registered, "a terrorsleep carries the kill counter's death event (monster.events)")
			m:remove()
		end
		-- the deaths themselves with stand-ins whose damage maps hold the bot only (rs4_walls' way: the bot may stand
		-- in a protection zone, where it cannot hurt a real one)
		local function standIn(name)
			return { getName = function()
				return name
			end, getDamageMap = function()
				return { [botId] = { total = 1000, ticks = 0 } }
			end }
		end
		bot:setStorageValue(K.TerrorsleepKills, 7)
		god:setStorageValue(K.TerrorsleepKills, 3)
		kills.onDeath(standIn("Terrorsleep"), nil, bot, bot)
		t.check(bot:getStorageValue(K.TerrorsleepKills) == 8, "a terrorsleep's death counted for the bot, who hurt it (" .. bot:getStorageValue(K.TerrorsleepKills) .. ")")
		t.check(god:getStorageValue(K.TerrorsleepKills) == 3, "and not for the party's leader, who did not (" .. god:getStorageValue(K.TerrorsleepKills) .. ")")
		kills.onDeath(standIn("Feversleep"), nil, bot, bot)
		t.check(bot:getStorageValue(K.TerrorsleepKills) == 8, "a feversleep's death counts for nobody (" .. bot:getStorageValue(K.TerrorsleepKills) .. ")")
	end)
	t.check(ok, "the steps ran" .. (ok and "" or (": " .. tostring(err))))

	-- put back: the hooks, the party, the creatures, the veil, what the test lit or set regrowing, the storages, the items
	rawset(Player, "sendTextMessage", rawSend)
	rawset(Container, "getEmptySlots", rawSlots)
	Game.createMonster = realCreate
	if party then
		party:disband()
	end
	for _, id in ipairs(created) do
		local c = Creature(id)
		if c then
			c:remove()
		end
	end
	bot:removeCondition(CONDITION_INVISIBLE, CONDITIONID_COMBAT, M.VEIL_SUBID)
	local lanternKey = key(LANTERN_POS)
	for _, token in ipairs(tokens.lantern) do
		if M.litLanterns[lanternKey] == token then
			M.litLanterns[lanternKey] = nil
			local lit = Tile(LANTERN_POS):getItemById(20096)
			if lit then
				lit:transform(20095)
			end
		end
	end
	local traceKey = key(TRACE_POS)
	-- (nil-safe: an old-code run has neither table, and the put-back must still finish)
	for _, token in ipairs(tokens.trace) do
		if M.regrowing and M.regrowing[traceKey] == token then
			M.regrowing[traceKey] = nil
			local regrowing = Tile(TRACE_POS):getItemById(20128)
			if regrowing then
				regrowing:transform(20051)
			end
		end
	end
	if M.traceCreatures then
		M.traceCreatures[traceKey] = nil
	end
	RSU.restoreKeys(bot, saved.keys)
	god:setStorageValue(K.TerrorsleepKills, saved.godKills)
	t.log("items put back: " .. RSU.restoreItems(bot, saved.items))
	t.done()
end
