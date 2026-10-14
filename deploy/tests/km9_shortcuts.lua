-- The Kilmaresh Quest's Nykri River shortcuts (P0-F, quest lane 2, 2026-10-14; truth sheet
-- deploy/quests/truth/kilmaresh-quest.md; lib/quests/kilmaresh_shortcuts.lua). Bot Tester 1:
--   * the map at startup (read, not changed): south of Issavi the rope bridge from the bank to the boat (its north lip,
--     the bridge on a square that was water's edge, its south lip under the boat's bow), the Ruins of Nuur's boat square
--     water again (our map's bridge ran on under the boat) with the bridge's north lip, the Salt Caves' boat (bow, a
--     middle part with the sail, the bridge's west lip under a middle part, stern) and its bridge east to the bank; the
--     two new bridges walkable; every part and sail of the four boats with the action id; the lips under the boats'
--     parts as the client stacks them; the stack places km9b_boats_setup's real client uses; a second setup changes
--     nothing;
--   * the rule: all seven missions (A Shark in Need too, as the English spoiler and TibiaQA; TibiaWiki BR leaves it out),
--     each one short of done in turn closes the shortcuts, none done too;
--   * the boats through their Action: closed before the missions (false: the engine's "You cannot use this object."), a
--     player who attacked another refused with the engine's words (real Tibia's boats are protection zones), each of the
--     four boats to its partner's bridge, a sail too, a teleport the engine refuses answered "Sorry, not possible."
--     (nothing logged: the test's log check sees no [error]); a small boat elsewhere is none of them.
-- The bot stands on a quiet square while the boats are used and never goes further (the boats' far ends are hunting
-- grounds): its teleports there are recorded, not made; then it goes back to where it was.
-- The real client's use (the engine finds the Action by the action id beside the boats) is km9b_boats_setup's.
-- Everything is put back (storages, the stubs, the bot's square). Needs 1 bot.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 -Bots 1 -Seconds 60 km9_shortcuts
local KM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/km_lib.lua")

-- (the test's own copies of the keys, ids and squares: the old code's run must fail in its checks, not when the test
-- loads; lesson L31)
local K = Storage.Quest.U12_20.KilmareshQuest
local MISSIONS = { -- each mission's key, its value when done and one short of done
	{ name = "Fafnar's Wrath", key = K.First.Title, done = 2, short = 1 },
	{ name = "Midnight Rituals", key = K.Rituals.Mission, done = 3, short = 2 },
	{ name = "The Boards that Mean the World", key = K.Boards.Mission, done = 3, short = 2 },
	{ name = "The Revenge of the Ogres", key = K.Ogres.Mission, done = 3, short = 2 },
	{ name = "A Shark in Need", key = K.Shark.Mission, done = 2, short = 1 },
	{ name = "Aspiring Oracle", key = K.Oracle and K.Oracle.Mission or 46949, done = 7, short = 6 },
	{ name = "Wanted", key = K.Wanted and K.Wanted.Mission or 46951, done = 5, short = 4 },
}
local FAVOR = K.Sixth.Favor -- (OTServBR's old end of Fafnar's Wrath counts as done too: -1 while the test runs)
local KEYS = { FAVOR, K.Questline }
for _, m in ipairs(MISSIONS) do
	KEYS[#KEYS + 1] = m.key
end
local AID = 57524
local BOATS = {
	delta = { part = { 1760, Position(33809, 31506, 7) }, bridge = Position(33809, 31505, 7), partner = "nuur" },
	nuur = { part = { 1761, Position(33783, 31682, 7) }, bridge = Position(33783, 31683, 7), partner = "delta" },
	issavi = { part = { 1761, Position(33892, 31568, 7) }, bridge = Position(33891, 31567, 7), partner = "salt" },
	salt = { part = { 1758, Position(33916, 31655, 7) }, bridge = Position(33917, 31655, 7), partner = "issavi" },
}
local ORDER = { "delta", "nuur", "issavi", "salt" }
-- the sixteen boat squares, and the parts and sails each must hold
local BOAT_SQUARES = {
	{ 33809, 31506, { 1760 } }, { 33810, 31506, { 1763 } }, { 33811, 31506, { 1762, 1766 } }, { 33812, 31506, { 1764 } },
	{ 33782, 31682, { 1760 } }, { 33783, 31682, { 1761 } }, { 33784, 31682, { 1762, 1766 } }, { 33785, 31682, { 1764 } },
	{ 33891, 31568, { 1760 } }, { 33892, 31568, { 1761 } }, { 33893, 31568, { 1762, 1766 } }, { 33894, 31568, { 1764 } },
	{ 33916, 31653, { 1755 } }, { 33916, 31654, { 1757, 1765 } }, { 33916, 31655, { 1758 } }, { 33916, 31656, { 1759 } },
}
-- the stack places km9b_boats_setup's "@use" lines name (ground 0, then the lips, the parts, the sails)
local STACK = {
	{ Position(33809, 31506, 7), 1760, 2 },
	{ Position(33916, 31654, 7), 1765, 2 },
}
local ELSEWHERE = Position(32252, 31168, 7) -- a small boat (1755) of another place

local function has(pos, id)
	local tile = Tile(pos)
	return tile ~= nil and tile:getItemById(id) ~= nil
end
local function groundOf(pos)
	local tile = Tile(pos)
	local ground = tile and tile:getGround()
	return ground and ground:getId() or 0
end
local function walkable(pos)
	local tile = Tile(pos)
	return tile ~= nil and tile:getGround() ~= nil and not tile:hasFlag(TILESTATE_BLOCKSOLID)
end
-- the index of an item in its square's stack (the engine's, which the client's stack places follow), or -1
local function indexOf(pos, id)
	local tile = Tile(pos)
	local item = tile and tile:getItemById(id)
	return item and tile:getThingIndex(item) or -1
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId = bot:getId()
	local spot = KM.quietSpot(Position(32369, 32241, 7))
	if not t.check(spot ~= nil, "a quiet square for the bot") then
		return t.done()
	end

	-- the bot's teleports recorded instead of made, its cancel messages heard, its protection zone lock answered: for the
	-- bot only, put back on every path (teleportTo is Creature's: its raw entry on Player is nil, and nil again after)
	local STUBBED = { "teleportTo", "sendCancelMessage", "isPzLocked" }
	local real, stubbed = {}, false
	for _, name in ipairs(STUBBED) do
		real[name] = rawget(Player, name)
	end
	local moved, cancels, pzLocked, refuse = {}, {}, false, false
	local function isBot(player)
		local ok, yes = pcall(function()
			return player:getId() == botId
		end)
		return ok and yes
	end
	local function stub()
		stubbed = true
		local teleportTo, sendCancelMessage, isPzLocked = Player.teleportTo, Player.sendCancelMessage, Player.isPzLocked
		rawset(Player, "teleportTo", function(self, pos, ...)
			if isBot(self) then
				if refuse then -- (the engine's answer when it refuses a teleport: false)
					return false
				end
				moved[#moved + 1] = Position(pos.x, pos.y, pos.z)
				return true
			end
			return teleportTo(self, pos, ...)
		end)
		rawset(Player, "sendCancelMessage", function(self, message, ...)
			if isBot(self) then
				cancels[#cancels + 1] = message
			end
			return sendCancelMessage(self, message, ...)
		end)
		rawset(Player, "isPzLocked", function(self, ...)
			if isBot(self) then
				return pzLocked
			end
			return isPzLocked(self, ...)
		end)
	end
	local function unstub()
		if stubbed then
			for _, name in ipairs(STUBBED) do
				rawset(Player, name, real[name])
			end
			stubbed = false
		end
	end
	local function unstubbed()
		for _, name in ipairs(STUBBED) do
			if rawget(Player, name) ~= real[name] then
				return false
			end
		end
		return true
	end

	local saved = KM.saveStorages(bot, KEYS)
	local start = bot:getPosition() -- (the bot goes back there: its snapshot keeps its square)
	local function setAll(value)
		bot:setStorageValue(FAVOR, -1)
		for _, m in ipairs(MISSIONS) do
			bot:setStorageValue(m.key, value == "done" and m.done or -1)
		end
	end

	local ok, err = pcall(function()
		local onSpot = bot:teleportTo(spot)
		t.check(onSpot and bot:getPosition() == spot, string.format("the bot on a quiet square %s (teleport %s, at %s)", spot:toString(), tostring(onSpot), bot:getPosition():toString()))
		local SC = Kilmaresh and Kilmaresh.Shortcuts
		t.check(SC ~= nil, "the shortcuts' library is there (Kilmaresh.Shortcuts)")

		-- ------------------------------------------------ the map at startup
		t.check(has(Position(33891, 31566, 7), 6210), "south of Issavi: the bridge's north lip (6210) on the bank")
		t.check(groundOf(Position(33891, 31567, 7)) == 6209 and not has(Position(33891, 31567, 7), 4635) and walkable(Position(33891, 31567, 7)), "south of Issavi: the rope bridge (6209) where our map had water's edge (4635), walkable: ground " .. groundOf(Position(33891, 31567, 7)))
		local lip, bow = indexOf(Position(33891, 31568, 7), 6211), indexOf(Position(33891, 31568, 7), 1760)
		t.check(lip > 0 and bow > lip, string.format("south of Issavi: the bridge's south lip (6211) under the boat's bow (1760): places %d, %d", lip, bow))
		local nuurLip, nuurPart = indexOf(Position(33783, 31682, 7), 6210), indexOf(Position(33783, 31682, 7), 1761)
		t.check(groundOf(Position(33783, 31682, 7)) == 4597 and nuurLip > 0 and nuurPart > nuurLip and not walkable(Position(33783, 31682, 7)), string.format("the Ruins of Nuur: water under the boat (4597, our map's bridge ran on there), the bridge's north lip (6210) under its part (1761), nobody walks into the boat: ground %d, places %d, %d", groundOf(Position(33783, 31682, 7)), nuurLip, nuurPart))
		t.check(has(Position(33916, 31653, 7), 1755) and not has(Position(33916, 31653, 7), 30976), "the Salt Caves: the boat's bow (1755), the reed there taken away")
		t.check(has(Position(33916, 31654, 7), 1757) and has(Position(33916, 31654, 7), 1765), "the Salt Caves: a middle part (1757) with the sail (1765)")
		local west, middle = indexOf(Position(33916, 31655, 7), 6213), indexOf(Position(33916, 31655, 7), 1758)
		t.check(west > 0 and middle > west, string.format("the Salt Caves: the bridge's west lip (6213) under a middle part (1758): places %d, %d", west, middle))
		t.check(has(Position(33916, 31656, 7), 1759), "the Salt Caves: the boat's stern (1759)")
		t.check(groundOf(Position(33917, 31655, 7)) == 6212 and not has(Position(33917, 31655, 7), 6642) and walkable(Position(33917, 31655, 7)), "the Salt Caves: the rope bridge (6212) where our map had water's edge (6642), walkable: ground " .. groundOf(Position(33917, 31655, 7)))
		t.check(has(Position(33918, 31655, 7), 6214), "the Salt Caves: the bridge's east lip (6214) on the bank")
		local tagged, untagged = 0, {}
		for _, sq in ipairs(BOAT_SQUARES) do
			local pos = Position(sq[1], sq[2], 7)
			local tile = Tile(pos)
			for _, id in ipairs(sq[3]) do
				local item = tile and tile:getItemById(id)
				if item and item:getActionId() == AID then
					tagged = tagged + 1
				else
					untagged[#untagged + 1] = id .. "@" .. sq[1] .. "," .. sq[2]
				end
			end
		end
		t.check(#untagged == 0 and tagged == 20, string.format("every part and sail of the four boats has action id %d: %d of 20%s", AID, tagged, #untagged > 0 and (" (not: " .. table.concat(untagged, " ") .. ")") or ""))
		for _, s in ipairs(STACK) do
			local at = indexOf(s[1], s[2])
			t.check(at == s[3], string.format("item %d at %s is at stack place %d (km9b_boats_setup's \"@use\"): %d", s[2], s[1]:toString(), s[3], at))
		end
		if SC then
			local again, problems = SC.setup()
			t.check(again == 0 and #problems == 0, string.format("a second setup changes nothing: %d change(s), %d problem(s)", again, #problems))
		end

		-- ------------------------------------------------ the rule: all seven missions
		if SC then
			setAll("none")
			t.check(SC.open(bot) == false, "no mission done: the boats closed")
			setAll("done")
			t.check(SC.open(bot) == true, "all seven missions done: the boats open")
			for _, m in ipairs(MISSIONS) do
				bot:setStorageValue(m.key, m.short)
				t.check(SC.open(bot) == false, m.name .. " short of done: the boats closed")
				bot:setStorageValue(m.key, m.done)
			end
		end

		-- ------------------------------------------------ the boats through their Action
		local captured = {}
		local okCapture, objects = pcall(t.capture, "data-otservbr-global/scripts/quests/kilmaresh_quest/actions_shortcuts.lua")
		if okCapture then
			captured = objects
		else
			t.log("cannot load actions_shortcuts.lua: " .. tostring(objects))
		end
		local action = KM.captured(captured, "Action", "aid", AID)
		t.check(action ~= nil, "the boats' Action, by action id " .. AID)
		stub()
		local function use(name)
			local part = BOATS[name].part
			local tile = Tile(part[2])
			local item = tile and tile:getItemById(part[1])
			if not item then
				return "no item " .. part[1]
			end
			moved, cancels = {}, {}
			return KM.onUse(t, action, bot, item)
		end
		setAll("none")
		local closed = use("delta")
		t.check(closed == false and #moved == 0, "before the missions the Nykri Delta's boat does nothing (false: \"You cannot use this object.\")")
		setAll("done")
		for _, name in ipairs(ORDER) do
			local to = BOATS[BOATS[name].partner].bridge
			local result = use(name)
			t.check(result == true and #moved == 1 and moved[1] == to, string.format("%s's boat: to %s's bridge %s (%s, moved to %s)", name, BOATS[name].partner, to:toString(), tostring(result), moved[1] and moved[1]:toString() or "nowhere"))
		end
		local sailTile = Tile(Position(33916, 31654, 7))
		local sail = sailTile and sailTile:getItemById(1765)
		moved = {}
		t.check(sail ~= nil and KM.onUse(t, action, bot, sail) == true and moved[1] == BOATS.issavi.bridge, "the Salt Caves' sail: to the bridge south of Issavi")
		pzLocked = true
		local locked = use("issavi")
		t.check(locked == true and #moved == 0 and cancels[1] == RETURNVALUE_PLAYERISPZLOCKED, "a player who attacked another: refused with the engine's words, not moved (" .. tostring(cancels[1]) .. ")")
		pzLocked = false
		refuse = true
		local refused = use("delta")
		refuse = false
		t.check(refused == true and #moved == 0 and cancels[1] == RETURNVALUE_NOTPOSSIBLE, "a teleport the engine refuses (its guard against too many teleports): \"Sorry, not possible.\", not moved, no log line (" .. tostring(cancels[1]) .. ")")
		local otherTile = Tile(ELSEWHERE)
		local other = otherTile and otherTile:getItemById(1755)
		moved = {}
		t.check(other ~= nil and other:getActionId() ~= AID and SC ~= nil and SC.onUse(bot, other) == false and #moved == 0, "a small boat elsewhere (" .. ELSEWHERE:toString() .. ") is none of the four")
		t.check(bot:getPosition() == spot, "the bot never left its quiet square (at " .. bot:getPosition():toString() .. ")")
	end)
	if not ok then
		t.check(false, "the test ran without a Lua error: " .. tostring(err))
	end
	unstub()
	KM.restoreStorages(bot, saved)
	local back = true
	for _, kv in ipairs(saved) do
		if bot:getStorageValue(kv[1]) ~= kv[2] then
			back = false
		end
	end
	bot:teleportTo(start)
	t.check(back and unstubbed() and bot:getPosition() == start, "the bot's keys, its square and the stubs put back")
	t.done()
end
