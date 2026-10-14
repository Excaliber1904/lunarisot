-- Soothing Bad Dreams (P0-G2, quest lane 1, 2026-10-08; truth sheet deploy/quests/truth/roshamuul-quest.md;
-- npc/dream_butterfly.lua, lib/quests/roshamuul_soothe.lua, scripts/quests/roshamuul_quest/actions_soothe.lua): Bot
-- Tester 1 on a quiet square, the Dream Butterfly brought to it (qw_lib bring mode); the pan, the blossoms, the dream
-- sand, the stairs and the reward containers called with the real map items, as the engine calls them; the dice fixed
-- (RSU.withDice); the bad dreams soothed are made for the test in the junkyard.
-- The runner reads the run line below from the header's first 25 lines:
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 150 rs13_soothe
-- (a word in quotes must not begin the next line: the runner would read it as a second test)
-- The map: the five tar-yard stairs with their action ids, the bookcase and the pile of bones with their unique ids,
-- the three humming blossoms, the river, the junkyard's bad dreams; both rooms closed (walked in eight directions, their
-- only way out their stairs), their way-out squares plain and leading back to the stairs in. Talk: no room for the pan
-- (not taken), a no, the pan and the mission without the task, the task (the pan, the Quest Log), its help, the pan's
-- lines. The pan: not the river, dream sand, pebbles (they melt), a broken dream, nothing, no room for an outcome
-- (nothing sieved), the pan lost; a new one too soon, with no room, after the wait. The blossoms: each hints at the
-- next, no room for the book, the song (strange good night songs), known. Soothing: not a bad dream, a plain use, the
-- book only in the backpack, no task, the song not learned, five (each bad dream gone), a sixth (the throat sore). The
-- report (not without the song; lost refused once five are soothed, the book put away), lost refused while the room
-- waits; a pan without the task sieves nothing; a container used from outside its room is empty. The rooms (the bot's moves stubbed: never a bot in the
-- tar yard): the other song's stairs, in, the other room's container, no room for the essences, the essences (the Quest
-- Log completed), empty, the stairs out refused once by the engine, the pocket's stairs, a second visit (the first
-- visit's timer, a login, its own timer refused once, then out), a login there after its time, the library missing at
-- a login, the stairs with the reward taken. The rest line, the pan and the mission after it; again after the wait:
-- lost refused with a book, then the song again (the eerie song book), five more, the eerie room by the aqueduct (the
-- pile of bones), out, its timer after it.
-- Puts back: every P0-G2 storage, the items, the creatures it made, the bot's shield hand, the Dream Butterfly's place,
-- the bot's place.
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local RSU = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rsu_lib.lua")
local K = RSU.K
local PAN, SAND, DREAM, CRUDE, STRANGE, EERIE, DREAD = 20048, 20030, 20029, 20129, 20050, 20140, 20138
local L = RoshamuulLines and RoshamuulLines.butterfly or {}
local NPCS = { ["Dream Butterfly"] = Position(33716, 32376, 6) }
local RIVER = Position(33731, 32288, 6)
local BLOSSOMS = {
	coast = Position(33712, 32274, 7),
	aqueduct = Position(33682, 32375, 6),
	waterfall = Position(33633, 32386, 7),
}
local STAIRS = {
	strangeIn = { pos = Position(33686, 32417, 7), aid = 41215 },
	eerieIn = { pos = Position(33687, 32404, 7), aid = 41216 },
	strangeOut = { pos = Position(33688, 32414, 7), aid = 41217 },
	pocket = { pos = Position(33684, 32414, 7), aid = 41217 },
	eerieOut = { pos = Position(33687, 32397, 6), aid = 41217 },
}
local BOOKCASE = { pos = Position(33686, 32414, 7), id = 2435, uid = 41218 }
local BONES = { pos = Position(33685, 32396, 6), id = 4285, uid = 41219 }
local JUNKYARD = Position(33687, 32428, 7)
-- ours (npc/dream_butterfly.lua's OURS)
local SOOTHE_STRANGE = "They sleep, they sleep, so sweet, so deep! Go down the stairs among the tar, the tar, and take what we keep, we keep!"
local SOOTHE_EERIE = "They sleep, they sleep, so sweet, so deep! Go up the stairs in the aqueduct, up, up, and take what we keep, we keep!"
local SOOTHE_REST = "The bad dreams sleep, sleep. Come back later, later, when they stir again!"
local LOST = "Lost, lost, the song is lost? Listen to the humming blossoms again, again!"
-- the engine's target for a plain Use (Lua::pushThing(nullptr): lesson L48)
local NO_TARGET = { uid = 0, itemid = 0, actionid = 0, type = 0 }

local saved, handlers

local function act(label, fn)
	return { label = label, act = fn }
end

local function talk(say, expect)
	return { npc = "Dream Butterfly", say = say, expect = expect }
end

local function line(lines)
	return lines and table.concat(lines, " ") or "(no such line in RoshamuulLines.butterfly)"
end

local function is(t, bot, key, want, label)
	local got = bot:getStorageValue(key)
	t.check(got == want, string.format("%s: %s (want %s)", label, tostring(got), tostring(want)))
end

local function itemAt(pos, id)
	local tile = Tile(pos)
	return tile and tile:getItemById(id)
end

local function copy(p)
	return Position(p.x, p.y, p.z)
end

-- the bot's messages while fn runs (the last one)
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

-- Runs fn with the bot's moves stubbed (teleportTo records, getPosition answers the record): the tar yard has creatures,
-- so the bot never goes there (P0-F). where.refuse = n makes the next n teleports fail, as the engine's teleport guard
-- does. Returns the stand-in's state.
local function virtually(bot, fn)
	local botId = bot:getId()
	local where = { pos = bot:getPosition(), refuse = 0 }
	local rawTeleport, realTeleport = rawget(Player, "teleportTo"), Player.teleportTo
	local rawPosition, realPosition = rawget(Player, "getPosition"), Player.getPosition
	rawset(Player, "teleportTo", function(self, pos, ...)
		if self:getId() == botId then
			if where.refuse > 0 then
				where.refuse = where.refuse - 1
				return false
			end
			where.pos = copy(pos)
			return true
		end
		return realTeleport(self, pos, ...)
	end)
	rawset(Player, "getPosition", function(self, ...)
		if self:getId() == botId then
			return copy(where.pos)
		end
		return realPosition(self, ...)
	end)
	local ok, err = pcall(fn, where)
	rawset(Player, "teleportTo", rawTeleport)
	rawset(Player, "getPosition", rawPosition)
	if not ok then
		error(err, 0)
	end
	return where
end

-- the squares walked from `from` in eight directions (ground, nothing solid): the first outside `box`, the count, and
-- the squares that move a player on by the engine
local function walk(from, box)
	local function key(p)
		return p.x .. "," .. p.y
	end
	local seen, queue, count, outside, exits = { [key(from)] = true }, { from }, 0, nil, {}
	while #queue > 0 and count < 400 do
		local p = table.remove(queue, 1)
		count = count + 1
		if not outside and (p.x < box.from.x or p.x > box.to.x or p.y < box.from.y or p.y > box.to.y) then
			outside = p
		end
		local here = Tile(p)
		if here and (here:hasFlag(TILESTATE_FLOORCHANGE) or here:hasFlag(TILESTATE_TELEPORT)) then
			exits[#exits + 1] = key(p)
		end
		for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
			local n = Position(p.x + d[1], p.y + d[2], p.z)
			local tile = Tile(n)
			if not seen[key(n)] and tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) then
				seen[key(n)] = true
				queue[#queue + 1] = n
			end
		end
	end
	return outside, count, exits
end

-- Roshamuul.room answers "no room" for the bot only until put back (finish puts it back too)
local function noRoom(bot, itemId)
	saved.room = saved.room or Roshamuul.room
	local real, botId = saved.room, bot:getId()
	Roshamuul.room = function(player, id, count)
		if id == itemId and player:getId() == botId then
			return false, RETURNVALUE_NOTENOUGHROOM
		end
		return real(player, id, count)
	end
end

local function roomBack()
	if saved.room then
		Roshamuul.room = saved.room
		saved.room = nil
	end
end

-- the pan used on `pos` with the dice on `face` (of 100): the handler's answer, the message
local function usePan(bot, face, pos)
	local pan = bot:getItemById(PAN, true)
	local tile = Tile(pos)
	local target = tile and tile:getGround()
	local answer, said
	RSU.withDice(face, function()
		said = heard(bot, function()
			answer = pan and handlers.pan.onUse(bot, pan, bot:getPosition(), target, pos, false)
		end)
	end)
	return answer, said
end

-- a humming blossom used (`dice`: the book's roll, 1 the strange good night songs, 2 the eerie song book)
local function useBlossom(bot, where, dice)
	local pos = BLOSSOMS[where]
	local blossom = itemAt(pos, 20132)
	local answer, said
	local function use()
		said = heard(bot, function()
			answer = blossom and handlers.blossom.onUse(bot, blossom, pos, NO_TARGET, pos, false)
		end)
	end
	if dice then
		RSU.withDice(dice, use, { 2 })
	else
		use()
	end
	return answer, said
end

-- dream sand used on `target` (a creature, or the bot itself) as the engine passes a creature: the answer, the message
local function useSand(bot, target)
	local sand = bot:getItemById(SAND, true)
	local answer, said
	said = heard(bot, function()
		answer = sand and handlers.sand.onUse(bot, sand, bot:getPosition(), target, target:getPosition(), false)
	end)
	return answer, said
end

-- a bad dream made for the test in the junkyard (its id kept: finish removes what is left)
local function badDream()
	local m = Game.createMonster("Bad Dream", JUNKYARD, true, true)
	if m then
		saved.created[#saved.created + 1] = m:getId()
	end
	return m
end

-- the bot's own shield-hand item back in that hand (a step that stopped early leaves it in the backpack)
local function handBack(t, bot)
	local held = bot:getSlotItem(CONST_SLOT_RIGHT)
	if held and (held:getId() == STRANGE or held:getId() == EERIE) then
		held:remove()
	end
	local hand = saved.hand
	if not hand then
		return true
	end
	held = bot:getSlotItem(CONST_SLOT_RIGHT)
	if not held then
		hand.item:moveTo(bot)
		held = bot:getSlotItem(CONST_SLOT_RIGHT)
	end
	local back = held ~= nil and held:getId() == hand.id
	if back then
		saved.hand = nil
	end
	return t.check(back, "the bot's own shield-hand item back in its hand (" .. hand.id .. ")")
end

-- runs fn with a song book in the bot's shield hand (memory quest-bot-testing: the bot's own item there moved into its
-- backpack and back in the same step); the book is made for the step and removed after it
local function withBook(t, bot, bookId, fn)
	local own = bot:getSlotItem(CONST_SLOT_RIGHT)
	if own then
		local bag = bot:getSlotItem(CONST_SLOT_BACKPACK)
		saved.hand = { item = own, id = own:getId() }
		if not t.check(bag ~= nil and own:moveTo(bag) == true, "the bot's own shield-hand item into its backpack for the step") then
			saved.hand = nil
			return
		end
	end
	local book = bot:addItem(bookId, 1, false, 1, CONST_SLOT_RIGHT)
	local held = bot:getSlotItem(CONST_SLOT_RIGHT)
	local ok, err = true, nil
	if t.check(book ~= nil and held ~= nil and held:getId() == bookId, "the song book in the shield hand") then
		ok, err = pcall(fn)
	end
	handBack(t, bot)
	if not ok then
		error(err, 0)
	end
end

local function logText(bot)
	local name, text = RSU.mission(bot, "Roshamuul", "Soothing Bad Dreams")
	return tostring(name) .. ": " .. tostring(text)
end

-- five bad dreams soothed with the book (`bookId`) in hand; each gone, the sand used, the count up
local function sootheFive(t, bot, bookId)
	local S = Roshamuul.Soothe
	local dreams = {}
	for i = 1, 5 do
		dreams[i] = badDream()
	end
	t.check(#dreams == 5, "five bad dreams made in the junkyard")
	local before = bot:getItemCount(SAND)
	withBook(t, bot, bookId, function()
		for i, dream in ipairs(dreams) do
			local id = dream:getId()
			local answer, said = useSand(bot, dream)
			t.check(answer == true and said == S.LINES.soothed and Creature(id) == nil and bot:getItemCount(SAND) == before - i, string.format("bad dream %d: \"%s\", gone (%d dream sand left)", i, said, bot:getItemCount(SAND)))
		end
	end)
	is(t, bot, K.BadDreamsSoothed, 5, "five soothed")
end

return function(t)
	QW.run(t, {
		bring = true,
		npcs = NPCS,
		setup = function(t, bot)
			saved = { keys = RSU.saveKeys(bot), items = RSU.saveItems(bot), created = {} }
			local S = Roshamuul and Roshamuul.Soothe
			t.check(RoshamuulLines ~= nil and S ~= nil and S.usePan ~= nil, "the soothing's lines and library are loaded")
			local captured = t.capture("data-otservbr-global/scripts/quests/roshamuul_quest/actions_soothe.lua")
			handlers = { pan = captured[1], blossom = captured[2], sand = captured[3], strangeIn = captured[4], eerieIn = captured[5], out = captured[6], reward = captured[7], login = captured[8] }
			local function calls(h)
				local out = {}
				for _, c in ipairs(h and h.calls or {}) do
					out[#out + 1] = table.concat(c, " ", 1, #c)
				end
				return table.concat(out, "; ")
			end
			local reg = string.format("pan %s | blossom %s | sand %s | strange %s | eerie %s | out %s | reward %s | login %s", calls(handlers.pan), calls(handlers.blossom), calls(handlers.sand), calls(handlers.strangeIn), calls(handlers.eerieIn), calls(handlers.out), calls(handlers.reward), tostring(handlers.login and handlers.login.args[1]))
			t.check(calls(handlers.pan):find("id 20048", 1, true) and calls(handlers.blossom):find("id 20132", 1, true) and calls(handlers.sand):find("id 20030", 1, true) and calls(handlers.strangeIn):find("type stepin; aid 41215", 1, true) and calls(handlers.eerieIn):find("type stepin; aid 41216", 1, true) and calls(handlers.out):find("type stepin; aid 41217", 1, true) and calls(handlers.reward):find("uid 41218 41219", 1, true) and handlers.login.args[1] == "RoshamuulSootheLogin", "the registrations: " .. reg)
			-- the map, as the startup left it
			for name, s in pairs(STAIRS) do
				local stairs = itemAt(s.pos, 20142)
				t.check(stairs ~= nil and stairs:getActionId() == s.aid, string.format("the stairs %s at %s with action id %d", name, s.pos:toString(), s.aid))
			end
			local bookcase = QW.itemByUid(BOOKCASE.pos, BOOKCASE.uid)
			t.check(bookcase ~= nil and bookcase:getId() == BOOKCASE.id, "the bookcase with unique id 41218")
			local bones = QW.itemByUid(BONES.pos, BONES.uid)
			t.check(bones ~= nil and bones:getId() == BONES.id, "the eerie room's pile of bones with unique id 41219")
			for name, pos in pairs(BLOSSOMS) do
				t.check(itemAt(pos, 20132) ~= nil and S.BLOSSOMS[pos.x .. "," .. pos.y .. "," .. pos.z] ~= nil, "a humming blossom by the " .. name .. " (" .. pos:toString() .. ")")
			end
			local river = Tile(RIVER)
			t.check(river ~= nil and river:getGround() ~= nil and river:getGround():getId() == S.RIVER, "the Dream Sand River at " .. RIVER:toString())
			local dreams = 0
			for _, c in ipairs(Game.getSpectators(JUNKYARD, false, false, 30, 30, 30, 30)) do
				if c:isMonster() and c:getName() == "Bad Dream" then
					dreams = dreams + 1
				end
			end
			t.check(dreams >= 1, "bad dreams in the junkyard (" .. dreams .. " of its six spawns' now)")
			-- both rooms closed, each left only by its stairs out; the way-out squares plain, leading back to the stairs in
			for name, room in pairs(S.ROOMS) do
				local stairsOut = name == "strange" and STAIRS.strangeOut.pos or STAIRS.eerieOut.pos
				local stairsIn = name == "strange" and STAIRS.strangeIn.pos or STAIRS.eerieIn.pos
				local outside, count, exits = walk(room.arrival, room.box)
				t.check(outside == nil and #exits == 1 and exits[1] == stairsOut.x .. "," .. stairsOut.y, string.format("the %s room: %d squares, none outside it (%s), its only way out the stairs (%s)", name, count, outside and outside:toString() or "none", table.concat(exits, " ")))
				local out = Tile(room.out)
				t.check(out ~= nil and out:getGround() ~= nil and not out:hasFlag(TILESTATE_BLOCKSOLID) and not out:hasFlag(TILESTATE_FLOORCHANGE) and not out:hasFlag(TILESTATE_TELEPORT), "the " .. name .. " room's way out: a plain square")
				local _, _, around = walk(room.out, { from = room.out, to = room.out })
				local back = false
				for _, e in ipairs(around) do
					back = back or e == stairsIn.x .. "," .. stairsIn.y
				end
				t.check(back, "the " .. name .. " room's way out leads back to its stairs in")
			end
			RSU.clearKeys(bot)
			for _, id in ipairs({ PAN, SAND, DREAM, CRUDE, STRANGE, EERIE, DREAD }) do
				local n = bot:getItemCount(id)
				if n > 0 then
					bot:removeItem(id, n)
				end
			end
			local spot = RSU.quietSpot(Position(33194, 32853, 8))
			t.check(spot ~= nil, "a quiet square in the Ankrahmun temple area")
			if spot then
				bot:teleportTo(spot)
				saved.spot = spot
			end
		end,
		finish = function(t, bot)
			roomBack()
			if Roshamuul and Roshamuul.Soothe then
				Roshamuul.Soothe.roomVisits[bot:getId()] = nil
			end
			for _, id in ipairs(saved.created or {}) do
				local c = Creature(id)
				if c then
					c:remove()
				end
			end
			handBack(t, bot)
			RSU.restoreKeys(bot, saved.keys)
			t.log("items put back: " .. RSU.restoreItems(bot, saved.items))
		end,
		steps = {
			talk("hi", line(L.greet)),
			act("no room for the pan", function(t, bot)
				noRoom(bot, PAN)
			end),
			talk("soothe", line(L.sootheStart)),
			talk("yes", false),
			act("not taken without room for the pan", function(t, bot)
				roomBack()
				is(t, bot, K.SoothingBadDreams, -1, "no room: Soothing Bad Dreams")
				t.check(bot:getItemCount(PAN) == 0, "no pan")
			end),
			talk("soothe", line(L.sootheStart)),
			talk("no", false),
			act("not taken", function(t, bot)
				is(t, bot, K.SoothingBadDreams, -1, "no: Soothing Bad Dreams")
			end),
			talk("pan", false),
			talk("mission", line(L.mission)),
			talk("no", false),
			talk("soothe", line(L.sootheStart)),
			talk("yes", line(L.sootheYes)),
			act("taken", function(t, bot)
				is(t, bot, K.SoothingBadDreams, 1, "Soothing Bad Dreams")
				is(t, bot, K.BadDreamsSoothed, 0, "none soothed")
				is(t, bot, K.Questline, 1, "the Quest Log's Roshamuul")
				t.check(bot:getItemCount(PAN) == 1, "a delicate pan")
				local wait = bot:getStorageValue(K.PanNext) - os.time()
				t.check(wait > 30 * 60 - 60 and wait <= 30 * 60, "another pan not before 30 minutes (" .. wait .. " s)")
				local text = logText(bot)
				t.check(text:find("Soothing Bad Dreams: ", 1, true) == 1 and text:find("Soothed: 0/5.", 1, true) ~= nil, "the Quest Log: " .. text)
			end),
			talk("soothe", line(L.sootheHelp)),
			talk("pan", line(L.panHave)),
			talk("mission", line(L.panHave)),
			act("the pan", function(t, bot)
				local S = Roshamuul.Soothe
				local answer, said = usePan(bot, 10, bot:getPosition())
				t.check(answer == false and said == "(nothing)" and bot:getItemCount(SAND) == 0, "the pan on the bot's own square (not the river): nothing")
				-- a pan kept from an earlier task (the task done): the river gives nothing
				bot:setStorageValue(K.SoothingBadDreams, 3)
				answer, said = usePan(bot, 10, RIVER)
				bot:setStorageValue(K.SoothingBadDreams, 1)
				t.check(answer == false and said == "(nothing)" and bot:getItemCount(SAND) == 0 and bot:getItemCount(PAN) == 1, "the pan without the task running: nothing sieved")
				answer, said = usePan(bot, 10, RIVER)
				t.check(answer == true and said == S.LINES.sand and bot:getItemCount(SAND) == 1, "dream sand: \"" .. said .. "\"")
				answer, said = usePan(bot, 40, RIVER)
				local remains = bot:getItemById(CRUDE, true)
				t.check(answer == true and said == S.LINES.crude and remains ~= nil and remains:getAttribute(ITEM_ATTRIBUTE_DECAYSTATE) ~= 0, "pebbles and crystals: \"" .. said .. "\", the remains melting (their decay runs)")
				answer, said = usePan(bot, 53, RIVER)
				t.check(answer == true and said == S.LINES.dream and bot:getItemCount(DREAM) == 1, "a broken dream: \"" .. said .. "\"")
				answer, said = usePan(bot, 80, RIVER)
				t.check(answer == true and said == S.LINES.noLuck and bot:getItemCount(SAND) == 1, "nothing: \"" .. said .. "\"")
				-- no room for one of its outcomes (a broken dream): nothing sieved, even with the dice on dream sand
				noRoom(bot, DREAM)
				local ok, roomAnswer, roomSaid = pcall(usePan, bot, 10, RIVER)
				roomBack()
				t.check(ok and roomAnswer == true and roomSaid == "There is not enough room." and bot:getItemCount(SAND) == 1 and bot:getItemCount(PAN) == 1, "no room for a broken dream: nothing sieved (" .. tostring(roomSaid) .. ")")
				answer, said = usePan(bot, 58, RIVER)
				t.check(answer == true and said == S.LINES.lost and bot:getItemCount(PAN) == 0, "the pan lost: \"" .. said .. "\"")
			end),
			talk("pan", line(L.panWait)),
			act("the wait for a pan over; no room", function(t, bot)
				bot:setStorageValue(K.PanNext, os.time() - 1)
				noRoom(bot, PAN)
			end),
			talk("pan", false),
			act("no pan without room", function(t, bot)
				roomBack()
				t.check(bot:getItemCount(PAN) == 0 and bot:getStorageValue(K.PanNext) <= os.time(), "no room: no pan, the wait not started again")
			end),
			talk("pan", line(L.panNew)),
			act("a new pan", function(t, bot)
				t.check(bot:getItemCount(PAN) == 1, "a new pan")
				local wait = bot:getStorageValue(K.PanNext) - os.time()
				t.check(wait > 30 * 60 - 60 and wait <= 30 * 60, "the next not before 30 minutes again (" .. wait .. " s)")
			end),
			talk("pan", line(L.panHave)),
			act("the blossoms", function(t, bot)
				local S = Roshamuul.Soothe
				local answer, said = useBlossom(bot, "coast")
				t.check(answer == true and said == S.BLOSSOMS["33712,32274,7"].hint and said:find("aqueduct", 1, true) ~= nil, "the coast's blossom: \"" .. said .. "\"")
				is(t, bot, K.SongBlossoms, 1, "one blossom heard")
				answer, said = useBlossom(bot, "coast")
				t.check(answer == true and said:find("aqueduct", 1, true) ~= nil, "the coast's again: its hint")
				is(t, bot, K.SongBlossoms, 1, "still one")
				answer, said = useBlossom(bot, "aqueduct")
				t.check(answer == true and said:find("waterfall", 1, true) ~= nil, "the aqueduct's: \"" .. said .. "\"")
				answer, said = useBlossom(bot, "waterfall")
				t.check(answer == true and said:find("coast", 1, true) ~= nil, "the waterfall's: \"" .. said .. "\"")
				is(t, bot, K.SongBlossoms, 7, "all three heard")
				t.check(bot:getItemCount(STRANGE) == 0 and bot:getItemCount(EERIE) == 0, "no book yet")
				-- no room for the book: nothing learned
				noRoom(bot, STRANGE)
				local ok, roomAnswer = pcall(useBlossom, bot, "coast", 1)
				roomBack()
				t.check(ok and roomAnswer == true and bot:getItemCount(STRANGE) == 0, "no room for the book: not learned")
				is(t, bot, K.SongBlossoms, 7, "still all three heard")
				answer, said = useBlossom(bot, "coast", 1)
				t.check(answer == true and said == S.LEARNED and bot:getItemCount(STRANGE) == 1 and bot:getItemCount(EERIE) == 0, "the song: \"" .. said .. "\", strange good night songs")
				is(t, bot, K.SongBlossoms, 15, "the song learned (strange good night songs)")
				answer, said = useBlossom(bot, "aqueduct", 2)
				t.check(answer == true and said:find("waterfall", 1, true) ~= nil and bot:getItemCount(STRANGE) == 1 and bot:getItemCount(EERIE) == 0, "known: its hint, no second book")
				t.check(S.useBlossom(bot, { getPosition = function()
					return Position(33700, 32300, 7)
				end }) == false, "a blossom elsewhere: nothing")
			end),
			act("soothing", function(t, bot)
				local S = Roshamuul.Soothe
				bot:addItem(SAND, 6)
				local before = bot:getItemCount(SAND)
				local sixth = badDream()
				t.check(sixth ~= nil and sixth:getName() == "Bad Dream", "a bad dream made in the junkyard")
				if not sixth then
					return
				end
				local sixthId = sixth:getId()
				t.check(useSand(bot, bot) == false and bot:getItemCount(SAND) == before, "dream sand on a player: nothing")
				t.check(handlers.sand.onUse(bot, bot:getItemById(SAND, true), bot:getPosition(), NO_TARGET, bot:getPosition(), false) == false, "a plain use: nothing")
				t.check(useSand(bot, sixth) == false and Creature(sixthId) ~= nil and bot:getItemCount(SAND) == before, "the book only in the backpack: nothing")
				withBook(t, bot, STRANGE, function()
					bot:setStorageValue(K.SoothingBadDreams, 3)
					t.check(useSand(bot, sixth) == false, "the task not running: nothing")
					bot:setStorageValue(K.SoothingBadDreams, 1)
					bot:setStorageValue(K.SongBlossoms, 7)
					t.check(useSand(bot, sixth) == false and bot:getItemCount(SAND) == before, "the song not learned (a book from someone else): nothing")
					bot:setStorageValue(K.SongBlossoms, 15)
				end)
				sootheFive(t, bot, STRANGE)
				local text = logText(bot)
				t.check(text:find("Soothed: 5/5.", 1, true) ~= nil, "the Quest Log: " .. text)
				-- a sixth: the throat sore, the sand kept, the bad dream stays
				withBook(t, bot, STRANGE, function()
					local answer, said = useSand(bot, sixth)
					t.check(answer == true and said == S.LINES.sore and Creature(sixthId) ~= nil and bot:getItemCount(SAND) == before - 5, "a sixth: \"" .. said .. "\"")
				end)
				is(t, bot, K.BadDreamsSoothed, 5, "still five")
				t.check(bot:getItemCount(STRANGE) == 1, "the song book back in the backpack only")
				-- five soothed without a song (only a broken save could leave it so): no report, its help instead
				bot:setStorageValue(K.SongBlossoms, 7)
				local state, reported = S.talkState(bot), S.report(bot)
				bot:setStorageValue(K.SongBlossoms, 15)
				t.check(state == "help" and reported == false and bot:getStorageValue(K.SoothingBadDreams) == 1, "five soothed without the song: no report (" .. tostring(state) .. ")")
				-- the book put away (a depot, a friend): "lost" must not take the song that picks the room
				bot:removeItem(STRANGE, bot:getItemCount(STRANGE))
			end),
			talk("lost", false),
			act("lost refused once five are soothed", function(t, bot)
				is(t, bot, K.SongBlossoms, 15, "lost after five: the song kept")
			end),
			talk("soothe", SOOTHE_STRANGE),
			act("reported", function(t, bot)
				is(t, bot, K.SoothingBadDreams, 2, "reported: the bookcase room open")
				local text = logText(bot)
				t.check(text:find("go down the stairs among the tar", 1, true) ~= nil, "the Quest Log: " .. text)
			end),
			talk("soothe", SOOTHE_STRANGE),
			talk("lost", false),
			act("the bookcase room", function(t, bot)
				local S = Roshamuul.Soothe
				is(t, bot, K.SongBlossoms, 15, "lost while the room waits: the song kept")
				local strangeIn = itemAt(STAIRS.strangeIn.pos, 20142)
				local eerieIn = itemAt(STAIRS.eerieIn.pos, 20142)
				local stairsOut = itemAt(STAIRS.strangeOut.pos, 20142)
				local pocket = itemAt(STAIRS.pocket.pos, 20142)
				local bookcase = QW.itemByUid(BOOKCASE.pos, BOOKCASE.uid)
				local bones = QW.itemByUid(BONES.pos, BONES.uid)
				local strange = S.ROOMS.strange
				local botId = bot:getId()
				virtually(bot, function(where)
					local start = copy(where.pos)
					handlers.eerieIn.onStepIn(bot, eerieIn, STAIRS.eerieIn.pos, STAIRS.eerieIn.pos)
					t.check(where.pos == start, "the aqueduct's stairs: not this song's room")
					-- the bookcase used from outside its room (beside it, west of the wall): empty
					where.pos = Position(33685, 32414, 7)
					local outside = heard(bot, function()
						handlers.reward.onUse(bot, bookcase, BOOKCASE.pos, NO_TARGET, BOOKCASE.pos, false)
					end)
					where.pos = start
					t.check(outside == "The bookcase is empty." and bot:getItemCount(DREAD) == 0 and bot:getStorageValue(K.SoothingBadDreams) == 2, "the bookcase from outside its room: \"" .. outside .. "\"")
					local caught = RSU.catchEvents("roshamuul_soothe.lua", function()
						handlers.strangeIn.onStepIn(bot, strangeIn, STAIRS.strangeIn.pos, STAIRS.strangeIn.pos)
					end)
					t.check(where.pos == strange.arrival and #caught == 1 and caught[1].delay == S.ROOM_MS, "the stairs among the tar: into the bookcase room, 30 seconds there (a timer)")
					local firstTimer = caught[1]
					local said = heard(bot, function()
						handlers.reward.onUse(bot, bones, BONES.pos, NO_TARGET, BONES.pos, false)
					end)
					t.check(said == "The pile of bones is empty." and bot:getItemCount(DREAD) == 0, "the other song's pile of bones: \"" .. said .. "\"")
					noRoom(bot, DREAD)
					local okRoom, noRoomSaid = pcall(heard, bot, function()
						handlers.reward.onUse(bot, bookcase, BOOKCASE.pos, NO_TARGET, BOOKCASE.pos, false)
					end)
					roomBack()
					t.check(okRoom and noRoomSaid == "You have found 3 essences of dread, but you have no room to take it." and bot:getItemCount(DREAD) == 0, "no room: no essences (" .. tostring(noRoomSaid) .. ")")
					is(t, bot, K.SoothingBadDreams, 2, "the reward still waits")
					said = heard(bot, function()
						handlers.reward.onUse(bot, bookcase, BOOKCASE.pos, NO_TARGET, BOOKCASE.pos, false)
					end)
					t.check(said == S.LINES.essence and bot:getItemCount(DREAD) == 3, "the bookcase: \"" .. said .. "\" (" .. bot:getItemCount(DREAD) .. " essences of dread)")
					is(t, bot, K.SoothingBadDreams, 3, "the essences taken")
					local wait = bot:getStorageValue(K.SoothingNext) - os.time()
					t.check(wait > 3 * 3600 - 60 and wait <= 3 * 3600, "again in 3 hours (" .. wait .. " s)")
					local name, text = RSU.mission(bot, "Roshamuul", "Soothing Bad Dreams")
					t.check(name == "Soothing Bad Dreams (completed)", "the Quest Log: " .. tostring(name) .. ": " .. tostring(text))
					said = heard(bot, function()
						handlers.reward.onUse(bot, bookcase, BOOKCASE.pos, NO_TARGET, BOOKCASE.pos, false)
					end)
					t.check(said == "The bookcase is empty." and bot:getItemCount(DREAD) == 3, "again: \"" .. said .. "\"")
					-- the stairs out, refused once by the engine's teleport guard: still there, the visit kept; then out
					where.pos = copy(STAIRS.strangeOut.pos)
					where.refuse = 1
					handlers.out.onStepIn(bot, stairsOut, STAIRS.strangeOut.pos, strange.arrival)
					t.check(where.refuse == 0 and where.pos == STAIRS.strangeOut.pos and S.roomVisits[botId] ~= nil, "the stairs out refused by the engine: still there, the visit kept")
					handlers.out.onStepIn(bot, stairsOut, STAIRS.strangeOut.pos, strange.arrival)
					t.check(where.pos == strange.out and S.roomVisits[botId] == nil, "the stairs out: the corridor south of the stairs among the tar, the visit over")
					where.pos = copy(STAIRS.pocket.pos)
					handlers.out.onStepIn(bot, pocket, STAIRS.pocket.pos, STAIRS.pocket.pos)
					t.check(where.pos == STAIRS.pocket.pos, "the pocket's stairs, outside both rooms: nothing")
					-- a second visit (the reward made to wait again for the test): the first visit's timer does nothing
					-- to it; a login during it: stays; its own timer, refused once by the engine, tries again, then out
					bot:setStorageValue(K.SoothingBadDreams, 2)
					caught = RSU.catchEvents("roshamuul_soothe.lua", function()
						handlers.strangeIn.onStepIn(bot, strangeIn, STAIRS.strangeIn.pos, STAIRS.strangeIn.pos)
					end)
					t.check(where.pos == strange.arrival and #caught == 1, "a second visit")
					if firstTimer then
						RSU.runCaught(firstTimer)
					end
					t.check(where.pos == strange.arrival and S.roomVisits[botId] ~= nil, "the first visit's timer during the second: nothing")
					t.check(handlers.login.onLogin(bot) == true and where.pos == strange.arrival, "a login during the visit: stays")
					where.refuse = 1
					local retries = caught[1] and RSU.catchEvents("roshamuul_soothe.lua", function()
						RSU.runCaught(caught[1])
					end) or {}
					t.check(where.pos == strange.arrival and #retries == 1 and retries[1].delay == S.OUT_RETRY_MS and S.roomVisits[botId] ~= nil, "too long, the move refused by the engine: tried again in 2 seconds")
					said = "(no retry)"
					if retries[1] then
						said = heard(bot, function()
							RSU.runCaught(retries[1])
						end)
					end
					t.check(where.pos == strange.out and said == S.LINES.tooLong and S.roomVisits[botId] == nil, "too long there: \"" .. tostring(said) .. "\"")
					where.pos = copy(strange.arrival)
					t.check(handlers.login.onLogin(bot) == true and where.pos == strange.out, "a login in the room after its time: out")
					local real = Roshamuul.Soothe
					Roshamuul.Soothe = nil
					local okLogin, loginAnswer = pcall(handlers.login.onLogin, bot)
					Roshamuul.Soothe = real
					t.check(okLogin and loginAnswer == true, "the library missing: the login still goes through")
					bot:setStorageValue(K.SoothingBadDreams, 3)
					local before = copy(where.pos)
					handlers.strangeIn.onStepIn(bot, strangeIn, STAIRS.strangeIn.pos, STAIRS.strangeIn.pos)
					t.check(where.pos == before and S.roomVisits[botId] == nil, "the stairs among the tar with the reward taken: nothing")
				end)
				t.check(bot:getPosition() == saved.spot, "the bot never left its square")
			end),
			talk("soothe", SOOTHE_REST),
			talk("pan", false),
			talk("mission", line(L.mission)),
			talk("no", false),
			act("the wait over", function(t, bot)
				bot:setStorageValue(K.SoothingNext, os.time() - 1)
			end),
			talk("soothe", line(L.sootheAgain)),
			talk("yes", line(L.sootheYes)),
			act("taken again", function(t, bot)
				is(t, bot, K.SoothingBadDreams, 1, "taken again")
				is(t, bot, K.BadDreamsSoothed, 0, "none soothed in this task")
				t.check(bot:getItemCount(PAN) == 1, "the pan kept, no second one")
				local name, text = RSU.mission(bot, "Roshamuul", "Soothing Bad Dreams")
				t.check(name == "Soothing Bad Dreams" and tostring(text):find("Soothed: 0/5.", 1, true) ~= nil, "the Quest Log active again: " .. tostring(name) .. ": " .. tostring(text))
				-- a song book in the backpack: "lost" refused
				bot:addItem(STRANGE, 1)
			end),
			talk("lost", false),
			act("lost refused with a book; the book away", function(t, bot)
				is(t, bot, K.SongBlossoms, 15, "lost with a book: the song kept")
				bot:removeItem(STRANGE, bot:getItemCount(STRANGE))
			end),
			talk("lost", LOST),
			act("the song again: the eerie song book; five more", function(t, bot)
				local S = Roshamuul.Soothe
				is(t, bot, K.SongBlossoms, 0, "lost: the song to learn again")
				for _, where in ipairs({ "waterfall", "coast", "aqueduct" }) do
					useBlossom(bot, where)
				end
				is(t, bot, K.SongBlossoms, 7, "all three heard again")
				local answer, said = useBlossom(bot, "waterfall", 2)
				t.check(answer == true and said == S.LEARNED and bot:getItemCount(EERIE) == 1 and bot:getItemCount(STRANGE) == 0, "the song again: \"" .. said .. "\", the eerie song book")
				is(t, bot, K.SongBlossoms, 31, "the song learned (the eerie song book)")
				bot:addItem(SAND, 5)
				sootheFive(t, bot, EERIE)
			end),
			talk("soothe", SOOTHE_EERIE),
			act("the eerie room", function(t, bot)
				local S = Roshamuul.Soothe
				is(t, bot, K.SoothingBadDreams, 2, "reported again")
				local text = logText(bot)
				t.check(text:find("go up the stairs in the aqueduct", 1, true) ~= nil, "the Quest Log: " .. text)
				local strangeIn = itemAt(STAIRS.strangeIn.pos, 20142)
				local eerieIn = itemAt(STAIRS.eerieIn.pos, 20142)
				local eerieOut = itemAt(STAIRS.eerieOut.pos, 20142)
				local bookcase = QW.itemByUid(BOOKCASE.pos, BOOKCASE.uid)
				local bones = QW.itemByUid(BONES.pos, BONES.uid)
				local eerie = S.ROOMS.eerie
				local botId = bot:getId()
				virtually(bot, function(where)
					local start = copy(where.pos)
					handlers.strangeIn.onStepIn(bot, strangeIn, STAIRS.strangeIn.pos, STAIRS.strangeIn.pos)
					t.check(where.pos == start, "the stairs among the tar: not this song's room")
					local caught = RSU.catchEvents("roshamuul_soothe.lua", function()
						handlers.eerieIn.onStepIn(bot, eerieIn, STAIRS.eerieIn.pos, STAIRS.eerieIn.pos)
					end)
					t.check(where.pos == eerie.arrival and #caught == 1 and caught[1].delay == S.ROOM_MS, "the aqueduct's stairs: up into the eerie room, 30 seconds there (a timer)")
					local said = heard(bot, function()
						handlers.reward.onUse(bot, bookcase, BOOKCASE.pos, NO_TARGET, BOOKCASE.pos, false)
					end)
					t.check(said == "The bookcase is empty." and bot:getItemCount(DREAD) == 3, "the other song's bookcase: \"" .. said .. "\"")
					said = heard(bot, function()
						handlers.reward.onUse(bot, bones, BONES.pos, NO_TARGET, BONES.pos, false)
					end)
					t.check(said == S.LINES.essence and bot:getItemCount(DREAD) == 6, "the pile of bones: \"" .. said .. "\" (" .. bot:getItemCount(DREAD) .. " essences of dread)")
					is(t, bot, K.SoothingBadDreams, 3, "the essences taken")
					where.pos = copy(STAIRS.eerieOut.pos)
					handlers.out.onStepIn(bot, eerieOut, STAIRS.eerieOut.pos, eerie.arrival)
					t.check(where.pos == eerie.out and S.roomVisits[botId] == nil, "the stairs out: beside the aqueduct's stairs, the visit over")
					if caught[1] then
						RSU.runCaught(caught[1])
					end
					t.check(where.pos == eerie.out, "the visit's timer after the player left: nothing")
				end)
				t.check(bot:getPosition() == saved.spot, "the bot never left its square")
			end),
			talk("bye", nil),
		},
	})
end
