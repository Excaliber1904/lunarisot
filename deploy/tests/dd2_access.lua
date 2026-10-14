-- Dangerous Depths: the warzones' access and the lava pumps behind the bosses (P0-H1, quest lane 1, 2026-10-14; truth
-- sheet deploy/quests/truth/dangerous-depths.md; lib/quests/dangerous_depths.lua, scripts/quests/dangerous_depth/
-- movements_energy_entrance.lua, actions_crude_lava_pump.lua, movements_warzone_entrance.lua,
-- actions_crude_lava_pump_achievements.lua, startup/tables/item.lua).
-- The runner reads the run line below from the header's first 25 lines:
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 40 dd2_access
-- (a word in quotes must not begin the next line: the runner would read it as a second test)
-- Bot Tester 1 beside Gnomus (the hub), its moves recorded instead of made (it never stands in a warzone): the map's nine
-- access pumps (not usable: TibiaWiki; their map action id does nothing), the fragile lava funnel south of each with its
-- warzone's action id, and the three warzone entrances; the three energy portals (refused below the access cost and sent back the
-- way the player came, open at 15 points, at 10 after Bigfoot's Burden's warzones, no points spent, the way back);
-- Warzone IV's real funnel (refused below the cost, broken for the cost by its user only, fixed again after its two
-- minutes, still the warzone's; "still accessible" without a second charge; a broken funnel does nothing), the warzone
-- entrance (8 hours from the first entry, entered again freely, refused after them), the dwarves' and the scouts'
-- funnels; the three lava pumps behind the bosses (registered by their squares; Buried the Baron, His Days are
-- Counted, Duked It Out, then Death in the Depths).
-- Puts back: every Dangerous Depths storage, Bigfoot's Burden's WarzoneStatus, the achievements, the stubs, the
-- funnels whole, the bot's place.
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local BBT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/bb_lib.lua")
local DDT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/dd_lib.lua")
local DD = DangerousDepths
local K = DDT.K
local DIR = "data-otservbr-global/scripts/quests/dangerous_depth/"
local GNOMUS = Position(33753, 32165, 14)
local WARZONE_STATUS = Storage.Quest.U9_60.BigfootsBurden.WarzoneStatus
local PUMP, FUNNEL, BROKEN = 27500, 27501, 27502

-- the pumps by their warzone's action id (the funnel is one square south of each)
local PUMPS = {
	[57300] = { Position(33982, 31982, 14), Position(34002, 31986, 14), Position(34033, 32000, 14) },
	[57301] = { Position(34027, 32245, 14), Position(33947, 32258, 14), Position(33993, 32264, 14) },
	[57302] = { Position(33898, 32338, 14), Position(33927, 32338, 14), Position(33958, 32338, 14) },
}
local FUNNEL_IV = Position(34027, 32246, 14)
local FUNNEL_V = Position(33898, 32339, 14)
local FUNNEL_VI = Position(33982, 31983, 14)
-- the energy portals: the faction, the portal, the square the player came from, where a refusal sends them, where the
-- portal leads; then the way back
local PORTALS = {
	{ faction = "scouts", at = Position(33831, 32138, 14), from = Position(33831, 32139, 14), back = Position(33831, 32140, 14), to = Position(34023, 32037, 14), exit = Position(34021, 32037, 14), exitTo = Position(33831, 32141, 14) },
	{ faction = "dwarves", at = Position(33784, 32205, 14), from = Position(33783, 32205, 14), back = Position(33782, 32205, 14), to = Position(33921, 32401, 14), exit = Position(33921, 32402, 14), exitTo = Position(33782, 32205, 14) },
	{ faction = "gnomes", at = Position(33829, 32187, 14), from = Position(33829, 32186, 14), back = Position(33829, 32185, 14), to = Position(33982, 32236, 14), exit = Position(33982, 32234, 14), exitTo = Position(33829, 32186, 14) },
}
local ENTRANCE_IV = Position(33827, 32172, 14)
local WARZONE_IV = Position(33534, 32184, 15)
local BOSS_PUMPS = {
	{ Position(33673, 32303, 15), "Buried the Baron" },
	{ Position(33679, 32309, 15), "His Days are Counted" },
	{ Position(33685, 32303, 15), "Duked It Out" },
}

local saved

local function act(label, fn, gap)
	return { label = label, act = fn, gap = gap }
end

local function heardSince(text)
	return BBT.heardText(text, saved.heardAt)
end

local function mark()
	saved.heardAt = #BBT.heard + 1
end

local function samePos(a, b)
	return a ~= nil and b ~= nil and a.x == b.x and a.y == b.y and a.z == b.z
end

local function where(p)
	return p and string.format("%d,%d,%d", p.x, p.y, p.z) or "nowhere"
end

-- a square a refused player can be sent to (ground, nothing solid)
local function walkable(p)
	local tile = p and Tile(p)
	return tile ~= nil and tile:getGround() ~= nil and not tile:hasFlag(TILESTATE_BLOCKSOLID)
end

-- an item with this action id on a square
local function byAid(pos, aid)
	local tile = Tile(pos)
	if not tile then
		return nil
	end
	local ground = tile:getGround()
	if ground and ground:getActionId() == aid then
		return ground
	end
	for _, item in ipairs(tile:getItems() or {}) do
		if item:getActionId() == aid then
			return item
		end
	end
	return nil
end

-- the funnel on a square, whole or broken (found again: a transform may hand back another object)
local function funnelAt(pos)
	local tile = Tile(pos)
	return tile and (tile:getItemById(FUNNEL) or tile:getItemById(BROKEN))
end

-- the funnel used by the bot; its timers come back instead of running
local function useFunnel(t, bot, pos)
	local handler = t.capture(DIR .. "actions_crude_lava_pump.lua")[1]
	local item = funnelAt(pos)
	local result
	local timers = DDT.withTimers(function()
		result = handler.onUse(bot, item, item:getPosition(), nil, item:getPosition(), false)
	end)
	return result, timers
end

-- a broken funnel's two minutes, run now
local function fixNow(timers)
	for _, timer in ipairs(timers or {}) do
		timer.fn(unpack(timer.args))
	end
end

-- a step onto the warzone IV entrance from the square south of it
local function enterIV(t, bot)
	local handler = t.capture(DIR .. "movements_warzone_entrance.lua")[1]
	local fake = {
		getPosition = function()
			return Position(ENTRANCE_IV.x, ENTRANCE_IV.y, ENTRANCE_IV.z)
		end,
	}
	DDT.moves = {}
	mark()
	handler.onStepIn(bot, fake, ENTRANCE_IV, Position(ENTRANCE_IV.x, ENTRANCE_IV.y + 1, ENTRANCE_IV.z))
end

local steps = {
	act("the map", function(t, bot)
		-- (the map file puts the warzone's action id on the pump too: the access acts on the funnel only)
		local access = t.capture(DIR .. "actions_crude_lava_pump.lua")[1]
		bot:setStorageValue(K.Gnomes.Points, 15)
		bot:setStorageValue(K.Dwarves.Points, 15)
		bot:setStorageValue(K.Scouts.Points, 15)
		for aid, list in pairs(PUMPS) do
			for _, pos in ipairs(list) do
				local pump = Tile(pos) and Tile(pos):getItemById(PUMP)
				local below = Position(pos.x, pos.y + 1, pos.z)
				local funnel = Tile(below) and Tile(below):getItemById(FUNNEL)
				-- (its timers recorded, never run; anything it changed put back at once: the map's real pump)
				local used
				DDT.withTimers(function()
					used = pump and access.onUse(bot, pump, pos, nil, pos, false)
				end)
				local changed = Tile(pos) and not Tile(pos):getItemById(PUMP) and Tile(pos):getItemById(BROKEN)
				if changed then
					changed:transform(PUMP)
				end
				t.check(pump ~= nil and used == false and not changed, "a crude lava pump at " .. where(pos) .. ": using it does nothing")
				t.check(funnel ~= nil and funnel:getActionId() == aid, "its fragile lava funnel at " .. where(below) .. " with action id " .. aid .. " (" .. tostring(funnel and funnel:getActionId()) .. ")")
			end
		end
		t.check(DD.points(bot, "gnomes") == 15 and DD.points(bot, "dwarves") == 15 and DD.points(bot, "scouts") == 15 and bot:getStorageValue(K.Access.LavaPumpWarzoneIV) ~= 1, "no points spent, no access from a pump")
		bot:setStorageValue(K.Gnomes.Points, -1)
		bot:setStorageValue(K.Dwarves.Points, -1)
		bot:setStorageValue(K.Scouts.Points, -1)
		local calls = access.calls
		local aids = {}
		for _, call in ipairs(calls) do
			if call[1] == "aid" then
				for i = 2, #call do
					aids[#aids + 1] = call[i]
				end
			end
		end
		table.sort(aids)
		t.check(table.concat(aids, ",") == "57300,57301,57302", "the access is the three warzones' action ids (" .. table.concat(aids, ",") .. ")")
		for _, pos in ipairs({ Position(33829, 32128, 14), Position(33777, 32192, 14), ENTRANCE_IV }) do
			t.check(byAid(pos, 57230) ~= nil, "a warzone entrance at " .. where(pos))
		end
		for _, entry in ipairs(BOSS_PUMPS) do
			t.check(Tile(entry[1]) and Tile(entry[1]):getItemById(PUMP) ~= nil, "a lava pump behind the boss at " .. where(entry[1]))
		end
	end),

	act("the energy portals", function(t, bot)
		local portal = t.capture(DIR .. "movements_energy_entrance.lua")[1]
		for _, p in ipairs(PORTALS) do
			local key = DD.FACTIONS[p.faction].Points
			for _, case in ipairs({ { status = -1, points = 14, open = false }, { status = -1, points = 15, open = true }, { status = 4, points = 9, open = false }, { status = 4, points = 10, open = true } }) do
				bot:setStorageValue(WARZONE_STATUS, case.status)
				bot:setStorageValue(key, case.points)
				DDT.moves, DDT.at = {}, p.at
				mark()
				portal.onStepIn(bot, nil, p.at, p.from)
				DDT.at = nil
				local label = string.format("%s portal, %d points, cost %d", p.faction, case.points, case.status == 4 and 10 or 15)
				if case.open then
					t.check(samePos(DDT.lastMove(), p.to) and not heardSince("You can not use this portal yet."), label .. ": open (sent to " .. where(DDT.lastMove()) .. ")")
				else
					t.check(samePos(DDT.lastMove(), p.back) and walkable(p.back) and heardSince("You can not use this portal yet."), label .. ": refused, sent back to " .. where(DDT.lastMove()))
				end
				t.check(DD.points(bot, p.faction) == case.points, label .. ": no points spent")
			end
			DDT.moves, DDT.at = {}, p.exit
			portal.onStepIn(bot, nil, p.exit, p.exit)
			DDT.at = nil
			t.check(samePos(DDT.lastMove(), p.exitTo), p.faction .. " portal: the way back leads to " .. where(DDT.lastMove()))
			bot:setStorageValue(key, -1)
		end
		bot:setStorageValue(WARZONE_STATUS, -1)
	end),

	act("a funnel below the cost", function(t, bot)
		if not t.check(funnelAt(FUNNEL_IV) and funnelAt(FUNNEL_IV):getId() == FUNNEL, "Warzone IV's funnel at " .. where(FUNNEL_IV) .. " is whole") then
			return
		end
		bot:setStorageValue(K.Gnomes.Points, 14)
		mark()
		useFunnel(t, bot, FUNNEL_IV)
		t.check(heardSince("You have not yet proven your worth to the gnomes of this outpost.") and DD.points(bot, "gnomes") == 14, "14 points: refused, nothing spent")
		t.check(bot:getStorageValue(K.Access.LavaPumpWarzoneIV) ~= 1 and funnelAt(FUNNEL_IV):getId() == FUNNEL, "no access, the funnel whole")
	end),
	act("the funnel broken", function(t, bot)
		bot:setStorageValue(K.Gnomes.Points, 20)
		mark()
		local _, timers = useFunnel(t, bot, FUNNEL_IV)
		t.check(DD.points(bot, "gnomes") == 5 and bot:getStorageValue(K.Access.LavaPumpWarzoneIV) == 1, "15 points spent, Zone IV open (" .. DD.points(bot, "gnomes") .. " left)")
		t.check(heardSince("With the pump destroyed, the lava stream has been stopped. Zone IV is accessible now!"), "its line")
		t.check(funnelAt(FUNNEL_IV) and funnelAt(FUNNEL_IV):getId() == BROKEN, "the funnel broken")
		t.check(#timers == 1 and timers[1].delay == 120000, "it fixes itself in two minutes (" .. (timers[1] and timers[1].delay or "no timer") .. ")")
		fixNow(timers)
		t.check(funnelAt(FUNNEL_IV) and funnelAt(FUNNEL_IV):getId() == FUNNEL and funnelAt(FUNNEL_IV):getActionId() == 57301, "the funnel whole again, still the warzone's (action id " .. tostring(funnelAt(FUNNEL_IV) and funnelAt(FUNNEL_IV):getActionId()) .. ")")
	end),
	act("a second use and the warzone entrance", function(t, bot)
		mark()
		useFunnel(t, bot, FUNNEL_IV)
		t.check(heardSince("You can still enter Zone IV.") and DD.points(bot, "gnomes") == 5, "still accessible: nothing spent")
		enterIV(t, bot)
		local left = bot:getStorageValue(K.Access.TimerWarzoneIV) - os.time()
		t.check(samePos(DDT.lastMove(), WARZONE_IV) and heardSince("Entering the warzone (you can enter freely for 8 hours from now)."), "the first entry (sent to " .. where(DDT.lastMove()) .. ")")
		t.check(left >= 8 * 3600 - 10 and left <= 8 * 3600 and bot:getStorageValue(K.Access.LavaPumpWarzoneIV) == 0, "8 hours from now, the funnel's access used (" .. left .. " s)")
		mark()
		useFunnel(t, bot, FUNNEL_IV)
		t.check(heardSince("You can still enter Zone IV.") and DD.points(bot, "gnomes") == 5, "within the 8 hours: nothing to destroy")
		enterIV(t, bot)
		t.check(samePos(DDT.lastMove(), WARZONE_IV) and heardSince("Entering the warzone."), "entered again freely")
		bot:setStorageValue(K.Access.TimerWarzoneIV, os.time() - 1)
		enterIV(t, bot)
		t.check(samePos(DDT.lastMove(), Position(ENTRANCE_IV.x, ENTRANCE_IV.y + 2, ENTRANCE_IV.z)) and walkable(DDT.lastMove()) and heardSince("You cannot enter this warzone. The enemy still pumps lava into this area. Find a way to stop the pumps!"), "after the 8 hours: refused (sent to " .. where(DDT.lastMove()) .. ")")
	end),
	act("the cost after Bigfoot's Burden's warzones", function(t, bot)
		bot:setStorageValue(WARZONE_STATUS, 4)
		bot:setStorageValue(K.Gnomes.Points, 10)
		local _, timers = useFunnel(t, bot, FUNNEL_IV)
		t.check(DD.points(bot, "gnomes") == 0 and bot:getStorageValue(K.Access.LavaPumpWarzoneIV) == 1, "10 points spent, Zone IV open")
		fixNow(timers)
		bot:setStorageValue(WARZONE_STATUS, -1)
	end),
	act("the dwarves' and the scouts' funnels", function(t, bot)
		for _, z in ipairs({ { pos = FUNNEL_V, faction = "dwarves", access = K.Access.LavaPumpWarzoneV, name = "V" }, { pos = FUNNEL_VI, faction = "scouts", access = K.Access.LavaPumpWarzoneVI, name = "VI" } }) do
			bot:setStorageValue(DD.FACTIONS[z.faction].Points, 15)
			mark()
			local _, timers = useFunnel(t, bot, z.pos)
			t.check(DD.points(bot, z.faction) == 0 and bot:getStorageValue(z.access) == 1 and heardSince("With the pump destroyed, the lava stream has been stopped. Zone " .. z.name .. " is accessible now!"), z.faction .. ": Zone " .. z.name .. " open for their 15 points")
			t.check(DD.points(bot, "gnomes") == 0, z.faction .. ": the gnomes' points untouched")
			fixNow(timers)
			t.check(funnelAt(z.pos) and funnelAt(z.pos):getId() == FUNNEL, z.faction .. ": the funnel whole again")
		end
		-- a broken funnel does nothing
		funnelAt(FUNNEL_VI):transform(BROKEN)
		local handler = t.capture(DIR .. "actions_crude_lava_pump.lua")[1]
		bot:setStorageValue(K.Access.LavaPumpWarzoneVI, -1)
		bot:setStorageValue(K.Scouts.Points, 15)
		local result = handler.onUse(bot, funnelAt(FUNNEL_VI), FUNNEL_VI, nil, FUNNEL_VI, false)
		t.check(result == false and DD.points(bot, "scouts") == 15 and bot:getStorageValue(K.Access.LavaPumpWarzoneVI) ~= 1, "a broken funnel does nothing")
		funnelAt(FUNNEL_VI):transform(FUNNEL)
	end),

	act("the lava pumps behind the bosses", function(t, bot)
		local captured = t.capture(DIR .. "actions_crude_lava_pump_achievements.lua")[1]
		local squares = {}
		for _, call in ipairs(captured.calls) do
			if call[1] == "position" then
				squares[#squares + 1] = where(call[2])
			elseif call[1] == "aid" then
				t.check(false, "registered by an action id (" .. tostring(call[2]) .. "): no item on the map has one")
			end
		end
		local want = {}
		for _, entry in ipairs(BOSS_PUMPS) do
			want[#want + 1] = where(entry[1])
			want[#want + 1] = where(Position(entry[1].x, entry[1].y + 1, entry[1].z))
		end
		table.sort(squares)
		table.sort(want)
		t.check(table.concat(squares, " ") == table.concat(want, " "), "registered on the pumps and the funnels south of them: " .. table.concat(squares, " "))
		for i, entry in ipairs(BOSS_PUMPS) do
			local item = Tile(entry[1]) and Tile(entry[1]):getItemById(PUMP)
			if item then
				captured.onUse(bot, item)
			end
			t.check(bot:hasAchievement(entry[2]), entry[2])
			if i < #BOSS_PUMPS then
				t.check(not bot:hasAchievement("Death in the Depths") or saved.had["Death in the Depths"], "Death in the Depths only after all three")
			end
		end
		t.check(bot:hasAchievement("Death in the Depths") and bot:getStorageValue(K.Bosses.LastAchievement) == 1, "Death in the Depths")
	end),
}

return function(t)
	QW.run(t, {
		steps = steps,
		setup = function(t, bot)
			saved = {
				keys = DDT.saveKeys(bot),
				had = DDT.saveAchievements(bot),
				heardAt = 1,
			}
			t.check(DangerousDepths ~= nil and DangerousDepths.accessCost ~= nil, "the quest's library is loaded")
			-- the bot waits beside Gnomus, in the hub; every later move is recorded, not made
			local npc = QW.npcNear("Gnomus", GNOMUS)
			t.check(npc ~= nil and QW.beside(bot, npc), "the bot stands beside Gnomus")
			local tile = Tile(bot:getPosition())
			t.log("the bot's square " .. where(bot:getPosition()) .. (tile and tile:hasFlag(TILESTATE_PROTECTIONZONE) and " (protection zone)" or " (no protection zone)"))
			DDT.clearKeys(bot)
			BBT.stubTimer()
			BBT.listen(bot)
			DDT.stubMoves(bot)
		end,
		finish = function(t, bot)
			DDT.unstubMoves()
			BBT.unstubAll()
			-- the funnels the test broke, whole again
			for _, pos in ipairs({ FUNNEL_IV, FUNNEL_V, FUNNEL_VI }) do
				local broken = Tile(pos) and Tile(pos):getItemById(BROKEN)
				if broken then
					broken:transform(FUNNEL)
					t.log("the funnel at " .. where(pos) .. " made whole")
				end
			end
			DDT.restoreKeys(bot, saved.keys)
			DDT.restoreAchievements(bot, saved.had)
		end,
	})
end
