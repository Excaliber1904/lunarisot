-- Waters of Life (P0-G2, quest lane 1, 2026-10-08; truth sheet deploy/quests/truth/roshamuul-quest.md; npc/morax.lua,
-- lib/quests/roshamuul_waters.lua, scripts/quests/roshamuul_quest/actions_waters.lua): Bot Tester 1 on a quiet square,
-- Morax brought to it (qw_lib bring mode); the levers, the pendulum, the stairway, the chamber, the vortex, the pile of
-- bones and the stairs out called with the real map items, as the engine calls them.
-- The runner reads the run line below from the header's first 25 lines:
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 150 rs10_waters
-- (a word in quotes must not begin the next line: the runner would read it as a second test)
-- The map: the three levers, the stairway, the vortex, the bones and the stairs out with their ids; the chamber and the
-- reward room closed (walked from their arrivals, the spines cut, no square outside them), the guardians' squares and
-- the vortex reached. Morax: the pendulum is not given before the task; the offer, no, yes without room (nothing), yes
-- (the pendulum, the Quest Log's mission); his reminder; a lost pendulum given back once. A lever before the task (it
-- stays), each lever pulled (the message, the count, back after its time), a pulled one again, a square not a lever's.
-- The pendulum: a plain use, a poison spine of each kind cut and grown back. The chamber (the bot's moves stubbed:
-- monsters live in the cistern, so the bot never goes there): the stairway with two levers, with three (the guardians,
-- their message), a second player while the first is inside, the vortex while a guardian stands, the pendulum on each
-- guardian (a shimmying butterfly), on a creature not of the visit; the vortex (the reward room, the stench); the bones
-- without room, then the essence, then empty; the stairs out (the visit over, the butterflies gone); a login there
-- during the visit and after it (the chamber, the reward room), and with the library missing (still let in); the
-- visitor away while another player's visit starts (the first back by a relog: the safe zone); a guardian killed,
-- another player's pendulum and stairs; the reward room's timer; the first visit's old timers doing nothing; the
-- chamber's timer refused once by the engine's teleport guard, then tried again. A spine waits while someone stands on
-- its stump.
-- Morax: "guardian" (done, the essence kept, Sleepwalking), "waters" and "guardian" afterwards, a lost pendulum not
-- given again.
-- Puts back: every P0-G2 storage, Sleepwalking, the pendulum and the essences, the levers and the spines, the visit's
-- creatures, the hooks, Morax's place, the bot's place.
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local RSU = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rsu_lib.lua")
local K = RSU.K
local PENDULUM, WISHFUL = 20141, 20139
local L = RoshamuulLines and RoshamuulLines.morax or {}
local NPCS = { Morax = Position(33628, 32344, 6) }
local LEVERS = { Position(33677, 32276, 8), Position(33677, 32280, 8), Position(33698, 32262, 8) }
local STAIRWAY = Position(33675, 32274, 11)
local VORTEX = Position(33683, 32274, 10)
local BONES = Position(33682, 32271, 11)
local STAIRS_OUT = Position(33682, 32273, 11)
-- a poison spine of each kind (the map's) and the stump it is cut to
local SPINES = {
	{ pos = Position(33682, 32263, 9), id = 20191, stump = 20194 },
	{ pos = Position(33694, 32271, 10), id = 20192, stump = 20195 },
	{ pos = Position(33681, 32263, 9), id = 20193, stump = 20197 },
}
local GUARDIAN_OURS = "The guardians... dreaming of wings now... <mumble> ...the essence... keep it... zzz..."
local DONE_OURS = "The waters... <mumble> ...flowing again... good... chrzzz..."
-- the engine's target for a plain Use (Lua::pushThing(nullptr): lesson L48)
local NO_TARGET = { uid = 0, itemid = 0, actionid = 0, type = 0 }

local saved, handlers

local function act(label, fn)
	return { label = label, act = fn }
end

local function talk(say, expect)
	return { npc = "Morax", say = say, expect = expect }
end

local function line(lines)
	return lines and table.concat(lines, " ") or "(no such line in RoshamuulLines.morax)"
end

local function is(t, bot, key, want, label)
	local got = bot:getStorageValue(key)
	t.check(got == want, string.format("%s: %s (want %s)", label, tostring(got), tostring(want)))
end

local function removeAll(bot, id)
	local n = bot:getItemCount(id)
	if n > 0 then
		bot:removeItem(id, n)
	end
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

local function itemAt(pos, id)
	local tile = Tile(pos)
	return tile and tile:getItemById(id)
end

-- Roshamuul.room answers "no room" for the bot's pendulum until put back (finish puts it back too; only the bot's, so a
-- stub left by a run cut short harms no one else)
local function noRoomForPendulum(bot)
	saved.room = saved.room or Roshamuul.room
	local real, botId = saved.room, bot:getId()
	Roshamuul.room = function(player, itemId, count)
		if itemId == PENDULUM and player:getId() == botId then
			return false, RETURNVALUE_NOTENOUGHROOM
		end
		return real(player, itemId, count)
	end
end

local function roomBack()
	if saved.room then
		Roshamuul.room = saved.room
		saved.room = nil
	end
end

-- the levers and the spines as the map has them (a test that stopped early leaves none pulled or cut)
local function mapBack()
	local W = Roshamuul.Waters
	for _, pos in ipairs(LEVERS) do
		local pulled = itemAt(pos, W.LEVER_PULLED)
		if pulled then
			pulled:transform(W.LEVER)
		end
		local lever = itemAt(pos, W.LEVER)
		if lever then
			lever:setActionId(W.LEVER_AID)
		end
		W.pulled[pos.x .. "," .. pos.y .. "," .. pos.z] = nil
	end
	for _, s in ipairs(SPINES) do
		local stump = itemAt(s.pos, s.stump)
		if stump then
			stump:transform(s.id)
		end
		W.cut[s.pos.x .. "," .. s.pos.y .. "," .. s.pos.z] = nil
	end
end

-- The squares walked from `from` in the eight directions a player steps (ground, nothing blocking but a poison spine,
-- which the pendulum cuts): the set by "x,y", their count, the first square found outside `box`, and the squares that
-- move a player on by the engine (a floor change or a teleport), by "x,y"
local function walk(from, box)
	local function key(p)
		return p.x .. "," .. p.y
	end
	local seen, queue, count, outside, exits = { [key(from)] = true }, { from }, 0, nil, {}
	while #queue > 0 and count < 600 do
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
			if not seen[key(n)] and tile and tile:getGround() then
				local spine = tile:getItemById(20191) or tile:getItemById(20192) or tile:getItemById(20193)
				if spine or not tile:hasFlag(TILESTATE_BLOCKSOLID) then
					seen[key(n)] = true
					queue[#queue + 1] = n
				end
			end
		end
	end
	table.sort(exits)
	return seen, count, outside, exits
end

-- Runs fn with the bot's moves stubbed: teleportTo records the square and answers true, getPosition answers the
-- recorded square (nothing moves: monsters live in the cistern; P0-F: never a bot there, not even for a tick).
-- where.refuse = n makes the next n teleports fail, as the engine's teleport guard does. Returns the stand-in's state
-- ({ pos = the bot's square now }).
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
			where.pos = Position(pos.x, pos.y, pos.z)
			return true
		end
		return realTeleport(self, pos, ...)
	end)
	rawset(Player, "getPosition", function(self, ...)
		if self:getId() == botId then
			return Position(where.pos.x, where.pos.y, where.pos.z)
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

local function creatureNames(ids)
	local out = {}
	for id in pairs(ids or {}) do
		local c = Creature(id)
		out[#out + 1] = c and (c:getName() .. "@" .. c:getPosition():toString()) or "gone"
	end
	table.sort(out)
	return table.concat(out, ", ")
end

-- how many of these creatures are there, and how many still live
local function living(ids)
	local all, alive = 0, 0
	for id in pairs(ids or {}) do
		all = all + 1
		if Creature(id) then
			alive = alive + 1
		end
	end
	return all, alive
end

return function(t)
	QW.run(t, {
		bring = true,
		npcs = NPCS,
		setup = function(t, bot)
			saved = { keys = RSU.saveKeys(bot), items = RSU.saveItems(bot), sleepwalking = bot:hasAchievement("Sleepwalking") }
			local W = Roshamuul and Roshamuul.Waters
			t.check(RoshamuulLines ~= nil and W ~= nil and W.enterChamber ~= nil, "the waters' lines and library are loaded")
			local captured = t.capture("data-otservbr-global/scripts/quests/roshamuul_quest/actions_waters.lua")
			handlers = { levers = captured[1], pendulum = captured[2], bones = captured[3], stairway = captured[4], vortex = captured[5], stairsOut = captured[6], login = captured[7] }
			local function calls(h)
				local out = {}
				for _, c in ipairs(h and h.calls or {}) do
					out[#out + 1] = table.concat(c, " ", 1, #c)
				end
				return table.concat(out, "; ")
			end
			local reg = string.format("levers %s | pendulum %s | bones %s | stairway %s | vortex %s | stairs out %s | login %s %s", calls(handlers.levers), calls(handlers.pendulum), calls(handlers.bones), calls(handlers.stairway), calls(handlers.vortex), calls(handlers.stairsOut), tostring(handlers.login and handlers.login.args[1]), calls(handlers.login))
			t.check(calls(handlers.levers):find("aid 41205", 1, true) and calls(handlers.pendulum):find("id 20141", 1, true) and calls(handlers.bones):find("uid 41208", 1, true) and calls(handlers.stairway):find("type stepin; aid 41206", 1, true) and calls(handlers.vortex):find("type stepin; aid 41207", 1, true) and calls(handlers.stairsOut):find("type stepin; aid 41209", 1, true) and handlers.login.args[1] == "RoshamuulWatersLogin" and calls(handlers.login):find("register", 1, true), "the registrations: " .. reg)
			-- the map, as the startup left it
			for i, pos in ipairs(LEVERS) do
				local lever = itemAt(pos, W.LEVER)
				t.check(lever ~= nil and lever:getActionId() == W.LEVER_AID, string.format("lever %d at %s with action id 41205", i, pos:toString()))
			end
			local stairway = itemAt(STAIRWAY, 20142)
			t.check(stairway ~= nil and stairway:getActionId() == W.STAIRWAY_AID, "the stairway \"$\" with action id 41206")
			local vortex = itemAt(VORTEX, 20122)
			t.check(vortex ~= nil and vortex:getActionId() == W.VORTEX_AID and itemAt(VORTEX, 20143) == nil, "the instable vortex (the ruined stair turned into it) with action id 41207")
			t.check(QW.itemByUid(BONES, W.BONES_UID) ~= nil and itemAt(BONES, W.BONES) ~= nil, "the pile of bones with unique id 41208")
			local out = itemAt(STAIRS_OUT, 20143)
			t.check(out ~= nil and out:getActionId() == W.EXIT_AID, "the stairs out with action id 41209")
			for _, s in ipairs(SPINES) do
				t.check(itemAt(s.pos, s.id) ~= nil, string.format("a poison spine %d at %s", s.id, s.pos:toString()))
			end
			-- the chamber and the reward room: closed (eight directions; no floor change or teleport but the stairs out),
			-- their squares reached on foot
			local seen, count, outside, exits = walk(W.CHAMBER_ARRIVAL, W.CHAMBER)
			local reached = seen[VORTEX.x .. "," .. VORTEX.y] ~= nil
			for _, g in ipairs(W.GUARDIANS) do
				reached = reached and seen[g.x .. "," .. g.y] ~= nil
			end
			t.check(outside == nil and #exits == 0 and reached, string.format("the chamber: %d squares from its arrival, none outside it (%s), no way out by the engine (%s), the guardians' squares and the vortex reached (%s)", count, outside and outside:toString() or "none", #exits == 0 and "none" or table.concat(exits, " "), tostring(reached)))
			seen, count, outside, exits = walk(W.ROOM_ARRIVAL, W.ROOM)
			local stairsKey = STAIRS_OUT.x .. "," .. STAIRS_OUT.y
			t.check(outside == nil and #exits == 1 and exits[1] == stairsKey and seen[BONES.x .. "," .. BONES.y] and seen[stairsKey], string.format("the reward room: %d squares, none outside it (%s), its only way out the stairs (%s), the bones reached", count, outside and outside:toString() or "none", table.concat(exits, " ")))
			for _, p in ipairs({ W.SAFE_ZONE, W.EXIT_TO }) do
				local tile = Tile(p)
				t.check(tile ~= nil and tile:getGround() ~= nil and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:hasFlag(TILESTATE_TELEPORT), "a plain square to stand on at " .. p:toString())
			end
			t.check(W.visit == nil, "no visit in the chamber now")
			RSU.clearKeys(bot)
			for _, id in ipairs({ PENDULUM, WISHFUL }) do
				removeAll(bot, id)
			end
			if saved.sleepwalking then
				bot:removeAchievement("Sleepwalking")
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
			if Roshamuul and Roshamuul.Waters then
				Roshamuul.Waters.endVisit()
				mapBack()
			end
			RSU.restoreKeys(bot, saved.keys)
			local has = bot:hasAchievement("Sleepwalking")
			if has and not saved.sleepwalking then
				bot:removeAchievement("Sleepwalking")
			elseif saved.sleepwalking and not has then
				bot:addAchievement("Sleepwalking", false)
			end
			t.log("items put back: " .. RSU.restoreItems(bot, saved.items))
		end,
		steps = {
			act("before the task: a lever, the stairway", function(t, bot)
				local W = Roshamuul.Waters
				local lever = itemAt(LEVERS[1], W.LEVER)
				t.check(lever and handlers.levers.onUse(bot, lever, LEVERS[1], NO_TARGET, LEVERS[1], false) == false and itemAt(LEVERS[1], W.LEVER) ~= nil, "no task: the lever stays")
				local where = virtually(bot, function()
					handlers.stairway.onStepIn(bot, itemAt(STAIRWAY, 20142), STAIRWAY, STAIRWAY)
				end)
				t.check(W.visit == nil and where.pos == bot:getPosition(), "no task: the stairway does nothing")
			end),
			talk("hi", line(L.greet)),
			talk("pendulum", false),
			talk("waters", line(L.watersOffer)),
			talk("no", false),
			talk("yes", false),
			act("no: nothing given", function(t, bot)
				is(t, bot, K.WatersOfLife, -1, "Waters of Life")
				t.check(bot:getItemCount(PENDULUM) == 0, "no pendulum")
				noRoomForPendulum(bot)
			end),
			talk("water", line(L.watersOffer)),
			talk("yes", false),
			act("no room: nothing given", function(t, bot)
				roomBack()
				is(t, bot, K.WatersOfLife, -1, "no room: Waters of Life")
				t.check(bot:getItemCount(PENDULUM) == 0, "no room: no pendulum")
			end),
			talk("waters", line(L.watersOffer)),
			talk("yes", line(L.watersYes)),
			act("the task and the pendulum", function(t, bot)
				is(t, bot, K.WatersOfLife, 1, "Waters of Life")
				is(t, bot, K.Questline, 1, "the Quest Log's Roshamuul")
				t.check(bot:getItemCount(PENDULUM) == 1, "a pendulum")
				local name, text = RSU.mission(bot, "Roshamuul", "Waters of Life")
				t.check(name == "Waters of Life" and text and text:find("Levers pulled: 0/3.", 1, true) ~= nil, string.format("the Quest Log: %s: %s", tostring(name), tostring(text)))
			end),
			talk("waters", line(L.watersTaken)),
			talk("guardian", line(L.watersTaken)),
			act("the pendulum lost", function(t, bot)
				removeAll(bot, PENDULUM)
			end),
			talk("pendulum", line(L.pendulum)),
			act("given back", function(t, bot)
				t.check(bot:getItemCount(PENDULUM) == 1, "the lost pendulum given back")
			end),
			talk("pendulum", line(L.pendulum)),
			act("the levers", function(t, bot)
				t.check(bot:getItemCount(PENDULUM) == 1, "still one pendulum")
				local W = Roshamuul.Waters
				local backs = {}
				for i, pos in ipairs(LEVERS) do
					local lever = itemAt(pos, W.LEVER)
					local said
					local caught = RSU.catchEvents("roshamuul_waters.lua", function()
						said = heard(bot, function()
							t.check(lever and handlers.levers.onUse(bot, lever, pos, NO_TARGET, pos, false) == true, "lever " .. i .. " pulled")
						end)
					end)
					local pulled = itemAt(pos, W.LEVER_PULLED)
					t.check(pulled ~= nil and pulled:getActionId() == W.LEVER_AID and said == W.LINES.water, string.format("lever %d: pulled, its action id kept, \"%s\"", i, tostring(said)))
					t.check(#caught == 1 and caught[1].delay == W.LEVER_BACK_MS, "lever " .. i .. ": back after 2 minutes")
					backs[i] = caught[1]
					if i == 1 then
						t.check(pulled and handlers.levers.onUse(bot, pulled, pos, NO_TARGET, pos, false) == false, "a pulled lever: nothing")
						local _, text = RSU.mission(bot, "Roshamuul", "Waters of Life")
						t.check(text and text:find("Levers pulled: 1/3.", 1, true) ~= nil, "the Quest Log counts it: " .. tostring(text))
					end
				end
				is(t, bot, K.WatersLevers, 7, "the three levers pulled")
				for i, back in ipairs(backs) do
					if back then
						RSU.runCaught(back)
					end
					local lever = itemAt(LEVERS[i], W.LEVER)
					t.check(lever ~= nil and lever:getActionId() == W.LEVER_AID and itemAt(LEVERS[i], W.LEVER_PULLED) == nil, "lever " .. i .. " back, its action id kept")
				end
				local caught = RSU.catchEvents("roshamuul_waters.lua", function()
					handlers.levers.onUse(bot, itemAt(LEVERS[1], W.LEVER), LEVERS[1], NO_TARGET, LEVERS[1], false)
				end)
				is(t, bot, K.WatersLevers, 7, "a lever pulled again: still three")
				if caught[1] then
					RSU.runCaught(caught[1])
				end
				local elsewhere = { getPosition = function()
					return Position(LEVERS[1].x + 1, LEVERS[1].y, LEVERS[1].z)
				end, getId = function()
					return W.LEVER
				end }
				t.check(W.pullLever(bot, elsewhere) == false, "a lever on another square: not one of the three")
				local _, text = RSU.mission(bot, "Roshamuul", "Waters of Life")
				t.check(text and text:find("Levers pulled: 3/3.", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
			end),
			act("the pendulum on the spines", function(t, bot)
				local W = Roshamuul.Waters
				local pendulum = bot:getItemById(PENDULUM, true)
				t.check(pendulum ~= nil, "the pendulum")
				if not pendulum then
					return
				end
				t.check(handlers.pendulum.onUse(bot, pendulum, bot:getPosition(), NO_TARGET, bot:getPosition(), false) == false, "a plain use: nothing")
				local ground = Tile(bot:getPosition()):getGround()
				t.check(handlers.pendulum.onUse(bot, pendulum, bot:getPosition(), ground, bot:getPosition(), false) == false, "on the floor: nothing")
				for _, s in ipairs(SPINES) do
					local spine = itemAt(s.pos, s.id)
					local caught = RSU.catchEvents("roshamuul_waters.lua", function()
						t.check(spine and handlers.pendulum.onUse(bot, pendulum, bot:getPosition(), spine, s.pos, false) == true, "the pendulum on the poison spine " .. s.id)
					end)
					t.check(itemAt(s.pos, s.stump) ~= nil and itemAt(s.pos, s.id) == nil and #caught == 1 and caught[1].delay == W.SPINE_BACK_MS, string.format("spine %d cut to %d, back after 5 minutes", s.id, s.stump))
					if caught[1] then
						RSU.runCaught(caught[1])
					end
					t.check(itemAt(s.pos, s.id) ~= nil and itemAt(s.pos, s.stump) == nil, "spine " .. s.id .. " grown back")
				end
				-- someone standing on the stump (Tile:getTopCreature stubbed for that square): the spine waits
				local s = SPINES[1]
				local spine = itemAt(s.pos, s.id)
				local cut = RSU.catchEvents("roshamuul_waters.lua", function()
					handlers.pendulum.onUse(bot, pendulum, bot:getPosition(), spine, s.pos, false)
				end)
				local rawTop = rawget(Tile, "getTopCreature")
				rawset(Tile, "getTopCreature", function(self, ...)
					local p = self:getPosition()
					if p.x == s.pos.x and p.y == s.pos.y and p.z == s.pos.z then
						return bot
					end
					return rawTop(self, ...)
				end)
				local waits = {}
				local okWait = pcall(function()
					waits = RSU.catchEvents("roshamuul_waters.lua", function()
						if cut[1] then
							RSU.runCaught(cut[1])
						end
					end)
				end)
				rawset(Tile, "getTopCreature", rawTop)
				t.check(okWait and itemAt(s.pos, s.stump) ~= nil and #waits == 1 and waits[1].delay == W.SPINE_WAIT_MS, "someone on the stump: the spine waits")
				if waits[1] then
					RSU.runCaught(waits[1])
				end
				t.check(itemAt(s.pos, s.id) ~= nil and itemAt(s.pos, s.stump) == nil, "the stump free again: the spine grows back")
			end),
			act("the chamber", function(t, bot)
				local W = Roshamuul.Waters
				local pendulum = bot:getItemById(PENDULUM, true)
				local stairway = itemAt(STAIRWAY, 20142)
				local vortex = itemAt(VORTEX, 20122)
				local bones = itemAt(BONES, W.BONES)
				local out = itemAt(STAIRS_OUT, 20143)
				t.check(pendulum and stairway and vortex and bones and out, "the pendulum and the map's items")
				if not (pendulum and stairway and vortex and bones and out) then
					return
				end
				local oldTimers = {}
				virtually(bot, function(where)
					-- two levers: refused
					bot:setStorageValue(K.WatersLevers, 3)
					local said = heard(bot, function()
						handlers.stairway.onStepIn(bot, stairway, STAIRWAY, STAIRWAY)
					end)
					t.check(W.visit == nil and said == W.LINES.noLevers and where.pos ~= W.CHAMBER_ARRIVAL, "two levers: \"" .. said .. "\"")
					bot:setStorageValue(K.WatersLevers, 7)
					-- three: in, the guardians
					where.pos = STAIRWAY
					local caught = RSU.catchEvents("roshamuul_waters.lua", function()
						said = heard(bot, function()
							handlers.stairway.onStepIn(bot, stairway, STAIRWAY, STAIRWAY)
						end)
					end)
					local v = W.visit
					t.check(v ~= nil and v.playerId == bot:getId() and where.pos == W.CHAMBER_ARRIVAL and said == W.LINES.guardians, "three levers: into the chamber, \"" .. said .. "\"")
					t.check(#caught == 1 and caught[1].delay == W.CHAMBER_MS, "thrown out after 3 minutes (a timer)")
					oldTimers[#oldTimers + 1] = caught[1]
					if not v then
						return
					end
					local guardians = {}
					for id in pairs(v.guardians) do
						guardians[#guardians + 1] = Creature(id)
					end
					local atSquares = #guardians == #W.GUARDIANS
					for _, g in ipairs(guardians) do
						local onOne = false
						for _, p in ipairs(W.GUARDIANS) do
							onOne = onOne or g:getPosition() == p
						end
						atSquares = atSquares and g:getName() == "Shiversleep" and onOne
					end
					t.check(atSquares, "three shiversleeps on the guardians' squares: " .. creatureNames(v.guardians))
					-- a second player while the bot is inside
					local otherSaid, otherMoved = nil, false
					local other = {
						getId = function()
							return 0x1FFFFFFF
						end,
						getStorageValue = function(_, key)
							return key == K.WatersOfLife and 1 or 7
						end,
						sendTextMessage = function(_, _, text)
							otherSaid = text
						end,
						teleportTo = function()
							otherMoved = true
							return true
						end,
					}
					t.check(W.enterChamber(other) == "occupied" and otherSaid == W.LINES.occupied and not otherMoved and W.visit == v, "a second player: \"" .. tostring(otherSaid) .. "\"")
					-- the vortex while a guardian stands
					said = heard(bot, function()
						handlers.vortex.onStepIn(bot, vortex, VORTEX, VORTEX)
					end)
					t.check(where.pos == W.CHAMBER_ARRIVAL and said == W.LINES.guarded, "the vortex with guardians: \"" .. said .. "\"")
					-- the pendulum on each guardian
					for i, g in ipairs(guardians) do
						local gid, gpos = g:getId(), g:getPosition()
						said = heard(bot, function()
							t.check(handlers.pendulum.onUse(bot, pendulum, where.pos, g, gpos, false) == true, "the pendulum on guardian " .. i)
						end)
						local top = Tile(gpos):getTopCreature()
						t.check(Creature(gid) == nil and top ~= nil and top:getName() == "Shimmying Butterfly" and v.butterflies[top:getId()] and said == W.LINES.hypnotised, string.format("guardian %d: a shimmying butterfly, \"%s\"", i, said))
					end
					t.check(W.guardiansLeft(v) == 0, "no guardian left")
					local butterflyId = next(v.butterflies)
					local butterfly = butterflyId and Creature(butterflyId)
					t.check(butterfly ~= nil and handlers.pendulum.onUse(bot, pendulum, where.pos, butterfly, butterfly:getPosition(), false) == false, "the pendulum on a butterfly: nothing")
					-- the vortex: the reward room
					caught = RSU.catchEvents("roshamuul_waters.lua", function()
						said = heard(bot, function()
							handlers.vortex.onStepIn(bot, vortex, VORTEX, VORTEX)
						end)
					end)
					t.check(where.pos == W.ROOM_ARRIVAL and said == W.LINES.stench, "the vortex: the reward room, \"" .. said .. "\"")
					t.check(#caught == 1 and caught[1].delay == W.ROOM_MS, "thrown out of the reward room after a minute (a timer)")
					oldTimers[#oldTimers + 1] = caught[1]
					-- the bones: no room, then the essence, then empty
					local rawSlots = rawget(Container, "getEmptySlots")
					rawset(Container, "getEmptySlots", function(self, recursive)
						return 0
					end)
					local okRoom, noRoomSaid = pcall(heard, bot, function()
						handlers.bones.onUse(bot, bones, BONES, NO_TARGET, BONES, false)
					end)
					rawset(Container, "getEmptySlots", rawSlots)
					t.check(okRoom and noRoomSaid == "You have found an essence of wishful thinking, but you have no room to take it." and bot:getItemCount(WISHFUL) == 0 and W.state(bot) == W.TAKEN, "no room: no essence (" .. tostring(noRoomSaid) .. ")")
					said = heard(bot, function()
						handlers.bones.onUse(bot, bones, BONES, NO_TARGET, BONES, false)
					end)
					t.check(bot:getItemCount(WISHFUL) == 1 and W.state(bot) == W.ESSENCE_FOUND and said == W.LINES.essence, "the essence: \"" .. said .. "\"")
					said = heard(bot, function()
						handlers.bones.onUse(bot, bones, BONES, NO_TARGET, BONES, false)
					end)
					t.check(bot:getItemCount(WISHFUL) == 1 and said == "The pile of bones is empty.", "again: \"" .. said .. "\"")
					-- a login during the visit: the visit's own player stays
					t.check(W.onLogin(bot) == false and where.pos == W.ROOM_ARRIVAL, "a login in the reward room during the visit: stays")
					-- the stairs out
					local butterflies = v.butterflies
					handlers.stairsOut.onStepIn(bot, out, STAIRS_OUT, STAIRS_OUT)
					local all, alive = living(butterflies)
					t.check(where.pos == W.EXIT_TO and W.visit == nil and all == 3 and alive == 0, "the stairs out: out, the visit over, the three butterflies gone (" .. creatureNames(butterflies) .. ")")
					-- a login after the visit: outside, nothing; in the reward room or the chamber, the safe zone
					t.check(W.onLogin(bot) == false and where.pos == W.EXIT_TO, "a login outside: nothing")
					where.pos = Position(W.ROOM_ARRIVAL.x, W.ROOM_ARRIVAL.y, W.ROOM_ARRIVAL.z)
					t.check(W.onLogin(bot) == true and where.pos == W.SAFE_ZONE, "a login in the reward room after the visit: the safe zone (" .. where.pos:toString() .. ")")
					where.pos = Position(W.CHAMBER_ARRIVAL.x, W.CHAMBER_ARRIVAL.y, W.CHAMBER_ARRIVAL.z)
					t.check(handlers.login.onLogin(bot) == true and where.pos == W.SAFE_ZONE, "a login in the chamber after the visit: the safe zone (" .. where.pos:toString() .. ")")
					-- the library missing (a load error): the login event still lets everyone in
					local realWaters = Roshamuul.Waters
					Roshamuul.Waters = nil
					local okMissing, letIn = pcall(handlers.login.onLogin, bot)
					Roshamuul.Waters = realWaters
					t.check(okMissing and letIn == true, "without the library the login still goes through")

					-- the essence taken again for the test: more visits
					bot:setStorageValue(K.WatersOfLife, W.TAKEN)
					local function enter(label)
						where.pos = STAIRWAY
						local timers = RSU.catchEvents("roshamuul_waters.lua", function()
							handlers.stairway.onStepIn(bot, stairway, STAIRWAY, STAIRWAY)
						end)
						local visit = W.visit
						t.check(visit ~= nil and visit.playerId == bot:getId() and where.pos == W.CHAMBER_ARRIVAL and #timers == 1, label)
						return visit, timers[1]
					end
					local other = {
						getId = function()
							return 0x1FFFFFFF
						end,
						getStorageValue = function(_, key)
							return key == K.WatersOfLife and 1 or 7
						end,
						sendTextMessage = function() end,
						teleportTo = function()
							return true
						end,
					}

					-- the visitor away from the chamber (dead, logged out, moved by a GM): another player's visit starts,
					-- the first visit's guardians go, and the first player, back inside by a relog, goes to the safe zone
					local second = enter("a second visit")
					if not second then
						return
					end
					where.pos = Position(W.EXIT_TO.x, W.EXIT_TO.y, W.EXIT_TO.z)
					RSU.catchEvents("roshamuul_waters.lua", function()
						t.check(W.enterChamber(other) == "entered" and W.visit ~= second and W.visit.playerId == other.getId(), "the visitor away: another player's visit starts")
					end)
					all, alive = living(second.guardians)
					t.check(all == 3 and alive == 0, "the first visit's guardians gone (" .. creatureNames(second.guardians) .. ")")
					where.pos = Position(W.CHAMBER_ARRIVAL.x, W.CHAMBER_ARRIVAL.y, W.CHAMBER_ARRIVAL.z)
					t.check(W.onLogin(bot) == true and where.pos == W.SAFE_ZONE, "the first player back inside by a relog, in another's visit: the safe zone")
					W.endVisit()

					-- a third visit: a guardian killed (gone) counts as gone, another player's pendulum and stairs do nothing
					-- to the visit, then the reward room's timer
					local third = enter("a third visit")
					if not third then
						return
					end
					local guardians = {}
					for id in pairs(third.guardians) do
						guardians[#guardians + 1] = Creature(id)
					end
					guardians[1]:remove()
					t.check(W.guardiansLeft(third) == 2, "a guardian killed: two left")
					t.check(W.hypnotise(other, guardians[2]) == false and Creature(guardians[2]:getId()) ~= nil, "another player's pendulum on a guardian: nothing")
					t.check(W.leave(other) == true and W.visit == third, "another player on the stairs out: the visit goes on")
					for i = 2, 3 do
						handlers.pendulum.onUse(bot, pendulum, where.pos, guardians[i], guardians[i]:getPosition(), false)
					end
					local roomTimers = RSU.catchEvents("roshamuul_waters.lua", function()
						handlers.vortex.onStepIn(bot, vortex, VORTEX, VORTEX)
					end)
					t.check(where.pos == W.ROOM_ARRIVAL and #roomTimers == 1, "one guardian killed, two hypnotised: the vortex lets the player through")
					local thirdButterflies = third.butterflies
					if roomTimers[1] then
						said = heard(bot, function()
							RSU.runCaught(roomTimers[1])
						end)
					end
					all, alive = living(thirdButterflies)
					t.check(where.pos == W.SAFE_ZONE and W.visit == nil and said == W.LINES.stenchOut and all == 2 and alive == 0, "too long in the reward room: thrown out, \"" .. tostring(said) .. "\", the butterflies gone (" .. creatureNames(thirdButterflies) .. ")")

					-- a fourth visit: the old timers do nothing to it; the chamber's timer, refused once by the engine's teleport
					-- guard, tries again and throws the player out
					local fourth, chamberTimer = enter("a fourth visit")
					if not fourth then
						return
					end
					for _, old in ipairs(oldTimers) do
						RSU.runCaught(old)
					end
					t.check(W.visit == fourth and where.pos == W.CHAMBER_ARRIVAL, "the first visit's old timers: nothing")
					where.refuse = 1
					local retries = chamberTimer and RSU.catchEvents("roshamuul_waters.lua", function()
						RSU.runCaught(chamberTimer)
					end) or {}
					t.check(W.visit == fourth and where.pos == W.CHAMBER_ARRIVAL and #retries == 1 and retries[1].delay == W.THROW_RETRY_MS, "a throw-out the engine refused: the visit stays, tried again in 2 seconds")
					if retries[1] then
						said = heard(bot, function()
							RSU.runCaught(retries[1])
						end)
					end
					all, alive = living(fourth.guardians)
					t.check(where.pos == W.SAFE_ZONE and W.visit == nil and said == W.LINES.thrown and all == 3 and alive == 0, "too long in the chamber: thrown out, \"" .. tostring(said) .. "\", the three guardians gone (" .. creatureNames(fourth.guardians) .. ")")
					bot:setStorageValue(K.WatersOfLife, W.ESSENCE_FOUND)
				end)
				W.endVisit()
				t.check(bot:getPosition() == saved.spot, "the bot never left its square")
			end),
			act("the other two tasks of Sleepwalking done", function(t, bot)
				t.check(not bot:hasAchievement("Sleepwalking"), "no Sleepwalking yet")
				bot:setStorageValue(K.AncientDreamsNext, os.time() - 60)
				bot:setStorageValue(K.CupOfTea, 2)
			end),
			talk("hi", line(L.greet)),
			talk("waters", line(L.watersTaken)),
			talk("guardian", GUARDIAN_OURS),
			act("done", function(t, bot)
				is(t, bot, K.WatersOfLife, 3, "Waters of Life done")
				t.check(bot:getItemCount(WISHFUL) == 1, "the essence kept")
				t.check(bot:hasAchievement("Sleepwalking"), "Sleepwalking: Ancient Dreams, A Cup of Tea and Waters of Life done")
				local name, text = RSU.mission(bot, "Roshamuul", "Waters of Life")
				t.check(name == "Waters of Life (completed)" and text and text:find("flow again", 1, true) ~= nil, string.format("the Quest Log: %s: %s", tostring(name), tostring(text)))
			end),
			talk("waters", DONE_OURS),
			talk("guardian", false),
			act("the pendulum lost after the task", function(t, bot)
				removeAll(bot, PENDULUM)
			end),
			talk("pendulum", false),
			act("not given again", function(t, bot)
				t.check(bot:getItemCount(PENDULUM) == 0, "no pendulum after the task")
			end),
			talk("bye", line(L.farewell)),
		},
	})
end
