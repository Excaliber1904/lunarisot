-- Mend What's Broken (P0-G2, quest lane 1, 2026-10-08; truth sheet deploy/quests/truth/roshamuul-quest.md;
-- npc/dream_butterfly.lua, lib/quests/roshamuul_mend.lua, scripts/quests/roshamuul_quest/actions_mend.lua): Bot Tester 1
-- on a quiet square, the Dream Butterfly brought to it (qw_lib bring mode); the plants, the faces, the pond, the chest
-- and the stairs called with the real map items, as the engine calls them; the dice fixed (RSU.withDice).
-- The runner reads the run line below from the header's first 25 lines:
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 150 rs12_mend
-- (a word in quotes must not begin the next line: the runner would read it as a second test)
-- The map: the pond's four pieces, the chest and the stairs with their ids, the five faces' mouths, the room closed
-- (walked in eight directions, its only way out the stairs). Talk: a greeting curses no one; "mend", "no" (nothing),
-- "mend", "free" (the task, the Quest Log); "mend" too early. The plants: a broken dream, rubbish, nothing (each plain,
-- back after 5 minutes; an old timer leaves a plant used again as it is), no room for one of its outcomes (nothing
-- rolled, the plant left as it is). The faces: a plain use, the sixth face (nothing), a butterfly (freed, the face
-- tranquil, the butterfly flits away), a nightmare (the face tranquil after it), three nightmares of a face alive (the
-- dream crumbles), a crumbled dream, three freed and no fourth. "mend" reports it; again (the chest waits). The pond and
-- the room (the bot's moves stubbed: monsters live by the pond): in, the chest without room, the essences (the Quest
-- Log completed), empty, the stairs out; a second visit: the first visit's timer does nothing to it, its own throws
-- out; a login there; the pond with the reward taken. "mend" during the wait; after it "free" is no answer, "yes" takes
-- it; Dream Wright with the 100th butterfly; a butterfly killed: the curse at the next greeting (the bot's conditions
-- recorded, not applied, for the whole test); the first offer taken by "yes".
-- Puts back: every P0-G2 storage, Dream Wright, the items, the plants, the faces' rest and creatures, the hooks, the
-- Dream Butterfly's place, the bot's place.
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local RSU = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rsu_lib.lua")
local K = RSU.K
local DREAM, WISHFUL = 20029, 20139
local RUBBISH = { 3110, 3106, 3129, 16279, 3109 }
local L = RoshamuulLines and RoshamuulLines.butterfly or {}
local NPCS = { ["Dream Butterfly"] = Position(33716, 32376, 6) }
local PLANTS = {
	ether = { pos = Position(33703, 32284, 7), id = 20103, used = 20111 },
	cypress = { pos = Position(33629, 32310, 7), id = 20101, used = 20116 },
	maws = { pos = Position(33609, 32300, 7), id = 20105, used = 20109 },
}
local FACES = {
	{ pos = Position(33585, 32348, 7), id = 20032 },
	{ pos = Position(33593, 32374, 7), id = 20044 },
	{ pos = Position(33659, 32387, 7), id = 20041 },
	{ pos = Position(33653, 32400, 7), id = 20032 },
	{ pos = Position(33651, 32439, 7), id = 20036 },
}
local SIXTH_FACE = { pos = Position(33680, 32363, 7), id = 20032 }
local POND = { Position(33719, 32397, 7), Position(33720, 32397, 7), Position(33720, 32398, 7), Position(33719, 32398, 7) }
local POND_IDS = { 20316, 20317, 20318, 20319 }
local CHEST = Position(33718, 32400, 8)
local STAIRS = Position(33720, 32399, 8)
local MEND_REST = "My brethren dance free, free, thanks to you. Rest now, come back later, later!"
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

-- Runs fn with the bot's moves stubbed (teleportTo records, getPosition answers the record): monsters live by the pond,
-- so the bot never goes there (P0-F). Returns the stand-in's state.
local function virtually(bot, fn)
	local botId = bot:getId()
	local where = { pos = bot:getPosition() }
	local rawTeleport, realTeleport = rawget(Player, "teleportTo"), Player.teleportTo
	local rawPosition, realPosition = rawget(Player, "getPosition"), Player.getPosition
	rawset(Player, "teleportTo", function(self, pos, ...)
		if self:getId() == botId then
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

-- a plant used with the dice on `face`: the outcome, the message, the caught return to the glimmer
local function usePlant(bot, plant, face)
	local item = itemAt(plant.pos, plant.id)
	local outcome, said, caught
	caught = RSU.catchEvents("roshamuul_mend.lua", function()
		RSU.withDice(face, function()
			said = heard(bot, function()
				outcome = item and handlers.plants.onUse(bot, item, plant.pos, NO_TARGET, plant.pos, false)
			end)
		end)
	end)
	return outcome, said, caught
end

local function faceKey(face)
	return face.pos.x .. "," .. face.pos.y .. "," .. face.pos.z
end

-- a broken dream used on a face's mouth with the dice on `roll`: the handler's answer, the message, the caught timers;
-- every creature the use made (a butterfly, a nightmare) goes into saved.created for mapBack, first thing
local function useFace(bot, face, roll)
	local D = Roshamuul.Mend
	local k = faceKey(face)
	local before = {}
	for _, id in ipairs(D.faceNightmares[k] or {}) do
		before[id] = true
	end
	local dream = bot:getItemById(DREAM, true)
	local mouth = itemAt(face.pos, face.id)
	local answer, said, caught
	caught = RSU.catchEvents("roshamuul_mend.lua", function()
		RSU.withDice(roll, function()
			said = heard(bot, function()
				answer = dream and mouth and handlers.dream.onUse(bot, dream, bot:getPosition(), mouth, face.pos, false)
			end)
		end)
	end)
	for _, c in ipairs(caught) do
		if c.delay == D.FLIT_MS then
			saved.created[#saved.created + 1] = c.args[1]
		end
	end
	for _, id in ipairs(D.faceNightmares[k] or {}) do
		if not before[id] then
			saved.created[#saved.created + 1] = id
		end
	end
	return answer, said, caught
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

-- the plants as the map has them, the creatures the test made gone, the faces' rest and nightmares as before the test
local function mapBack()
	local D = Roshamuul and Roshamuul.Mend
	if not D then
		return
	end
	for _, plant in pairs(PLANTS) do
		local used = itemAt(plant.pos, plant.used)
		if used then
			used:transform(plant.id)
		end
		D.usedObjects[plant.pos.x .. "," .. plant.pos.y .. "," .. plant.pos.z] = nil
	end
	for _, id in ipairs(saved.created or {}) do
		local c = Creature(id)
		if c then
			c:remove()
		end
	end
	for k, before in pairs(saved.faces or {}) do
		D.faceRest[k] = before.rest
		D.faceNightmares[k] = before.nightmares
	end
end

local function logText(bot)
	local name, text = RSU.mission(bot, "Roshamuul", "Mend What's Broken")
	return tostring(name) .. ": " .. tostring(text)
end

return function(t)
	QW.run(t, {
		bring = true,
		npcs = NPCS,
		setup = function(t, bot)
			saved = { keys = RSU.saveKeys(bot), items = RSU.saveItems(bot), rubbish = RSU.saveItems(bot, RUBBISH), wright = bot:hasAchievement("Dream Wright"), created = {}, conditions = {} }
			local D = Roshamuul and Roshamuul.Mend
			t.check(RoshamuulLines ~= nil and D ~= nil and D.useFace ~= nil, "the mending's lines and library are loaded")
			-- the faces' rest and nightmares as they are (a player's), clear for the test, put back in finish
			saved.faces = {}
			for _, face in ipairs(FACES) do
				local k = faceKey(face)
				saved.faces[k] = { rest = D and D.faceRest[k], nightmares = D and D.faceNightmares[k] }
				if D then
					D.faceRest[k], D.faceNightmares[k] = nil, nil
				end
			end
			-- the bot's conditions recorded, not applied, for the whole test (the bot's only: a stub left behind harms no
			-- one else): a greeting without a kill must curse no one
			local botId = bot:getId()
			saved.rawCondition = rawget(Player, "addCondition")
			saved.conditionStub = true
			local realCondition = Player.addCondition
			rawset(Player, "addCondition", function(self, condition, ...)
				if self:getId() == botId then
					saved.conditions[#saved.conditions + 1] = condition:getType()
					return true
				end
				return realCondition(self, condition, ...)
			end)
			local captured = t.capture("data-otservbr-global/scripts/quests/roshamuul_quest/actions_mend.lua")
			handlers = { plants = captured[1], dream = captured[2], pond = captured[3], chest = captured[4], stairs = captured[5], login = captured[6], death = captured[7] }
			local function calls(h)
				local out = {}
				for _, c in ipairs(h and h.calls or {}) do
					out[#out + 1] = table.concat(c, " ", 1, #c)
				end
				return table.concat(out, "; ")
			end
			local reg = string.format("plants %s | dream %s | pond %s | chest %s | stairs %s | login %s | death %s", calls(handlers.plants), calls(handlers.dream), calls(handlers.pond), calls(handlers.chest), calls(handlers.stairs), tostring(handlers.login and handlers.login.args[1]), tostring(handlers.death and handlers.death.args[1]))
			t.check(calls(handlers.plants):find("id 20099 20100 20101 20102 20103 20104 20105 20106 20107 20108", 1, true) and calls(handlers.dream):find("id 20029", 1, true) and calls(handlers.pond):find("aid 41212", 1, true) and calls(handlers.chest):find("uid 41213", 1, true) and calls(handlers.stairs):find("type stepin; aid 41214", 1, true) and handlers.login.args[1] == "RoshamuulMendLogin" and handlers.death.args[1] == "RoshamuulButterflyDeath", "the registrations: " .. reg)
			-- the map, as the startup left it
			for i, p in ipairs(POND) do
				local piece = itemAt(p, POND_IDS[i])
				t.check(piece ~= nil and piece:getActionId() == D.POND_AID, "the pond's piece " .. POND_IDS[i] .. " with action id 41212")
			end
			t.check(QW.itemByUid(CHEST, D.CHEST_UID) ~= nil, "the pond room's chest with unique id 41213")
			local stairs = itemAt(STAIRS, 20143)
			t.check(stairs ~= nil and stairs:getActionId() == D.ROOM_STAIRS_AID, "the pond room's stairs with action id 41214")
			for _, face in ipairs(FACES) do
				t.check(itemAt(face.pos, face.id) ~= nil and D.FACES[faceKey(face)], "a mouth " .. face.id .. " at " .. face.pos:toString())
			end
			for _, plant in pairs(PLANTS) do
				t.check(itemAt(plant.pos, plant.id) ~= nil, "a glimmering " .. plant.id .. " at " .. plant.pos:toString())
			end
			local outside, count, exits = walk(D.ROOM_ARRIVAL, D.ROOM)
			t.check(outside == nil and #exits == 1 and exits[1] == STAIRS.x .. "," .. STAIRS.y, string.format("the pond room: %d squares, none outside it (%s), its only way out the stairs (%s)", count, outside and outside:toString() or "none", table.concat(exits, " ")))
			local out = Tile(D.POND_OUT)
			t.check(out ~= nil and out:getGround() ~= nil and not out:hasFlag(TILESTATE_BLOCKSOLID) and not out:hasFlag(TILESTATE_FLOORCHANGE) and not out:hasFlag(TILESTATE_TELEPORT), "a plain square beside the pond")
			local mType = MonsterType("Shimmying Butterfly")
			local has = false
			for _, e in ipairs(mType and mType:getCreatureEvents() or {}) do
				has = has or e == "RoshamuulButterflyDeath"
			end
			t.check(has, "the shimmying butterfly carries RoshamuulButterflyDeath")
			RSU.clearKeys(bot)
			for _, id in ipairs({ DREAM, WISHFUL }) do
				local n = bot:getItemCount(id)
				if n > 0 then
					bot:removeItem(id, n)
				end
			end
			if saved.wright then
				bot:removeAchievement("Dream Wright")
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
			if saved.conditionStub then
				rawset(Player, "addCondition", saved.rawCondition)
				saved.conditionStub = nil
			end
			mapBack()
			if Roshamuul and Roshamuul.Mend then
				Roshamuul.Mend.roomVisits[bot:getId()] = nil
			end
			RSU.restoreKeys(bot, saved.keys)
			local has = bot:hasAchievement("Dream Wright")
			if has and not saved.wright then
				bot:removeAchievement("Dream Wright")
			elseif saved.wright and not has then
				bot:addAchievement("Dream Wright", false)
			end
			t.log("items put back: " .. RSU.restoreItems(bot, saved.items) .. "; rubbish: " .. RSU.restoreItems(bot, saved.rubbish))
		end,
		steps = {
			talk("hi", line(L.greet)),
			act("no curse without a kill", function(t, bot)
				t.check(#saved.conditions == 0, "the greeting cursed no one (" .. #saved.conditions .. " condition)")
			end),
			talk("mend", line(L.mendStart)),
			talk("no", false),
			act("not taken", function(t, bot)
				is(t, bot, K.MendWhatsBroken, -1, "no: Mend What's Broken")
			end),
			talk("mend", line(L.mendStart)),
			talk("free", line(L.mendFree)),
			act("taken", function(t, bot)
				is(t, bot, K.MendWhatsBroken, 1, "Mend What's Broken")
				is(t, bot, K.MendFreed, 0, "none freed")
				is(t, bot, K.Questline, 1, "the Quest Log's Roshamuul")
				local text = logText(bot)
				t.check(text:find("Mend What's Broken: ", 1, true) == 1 and text:find("Set free: 0/3.", 1, true) ~= nil, "the Quest Log: " .. text)
			end),
			talk("mend", line(L.mendNotYet)),
			act("the plants", function(t, bot)
				local D = Roshamuul.Mend
				-- a broken dream (the dice on 5 of 100)
				local outcome, said, caught = usePlant(bot, PLANTS.ether, 5)
				t.check(outcome == true and said == D.LINES.found and bot:getItemCount(DREAM) == 1, "an ether captor: \"" .. said .. "\" (" .. bot:getItemCount(DREAM) .. " broken dream)")
				t.check(itemAt(PLANTS.ether.pos, PLANTS.ether.used) ~= nil and itemAt(PLANTS.ether.pos, PLANTS.ether.id) == nil and #caught == 1 and caught[1].delay == D.OBJECT_BACK_MS, "plain after the use, back in 5 minutes")
				t.check(handlers.plants.onUse(bot, itemAt(PLANTS.ether.pos, PLANTS.ether.used), PLANTS.ether.pos, NO_TARGET, PLANTS.ether.pos, false) == false, "the plain plant: not one to use")
				local first = caught[1]
				if first then
					RSU.runCaught(first)
				end
				t.check(itemAt(PLANTS.ether.pos, PLANTS.ether.id) ~= nil, "glimmering again")
				-- used again: the first use's timer, run again, does nothing to it (a token per square)
				local _, _, again = usePlant(bot, PLANTS.ether, 80)
				if first then
					RSU.runCaught(first)
				end
				t.check(itemAt(PLANTS.ether.pos, PLANTS.ether.used) ~= nil, "an old timer leaves the plant used again as it is")
				if again[1] then
					RSU.runCaught(again[1])
				end
				t.check(itemAt(PLANTS.ether.pos, PLANTS.ether.id) ~= nil, "its own timer brings it back")
				-- rubbish from a cypress (the dice on 25): a twig or leaves
				local twigs, leaves = bot:getItemCount(3106), bot:getItemCount(3129)
				outcome, said, caught = usePlant(bot, PLANTS.cypress, 25)
				local gotTwig = bot:getItemCount(3106) == twigs + 1 and said == "A twig dropped out of the cypress. It's rubbish."
				local gotLeaves = bot:getItemCount(3129) == leaves + 1 and said == "You shook some leaves off the cypress. They're rubbish."
				t.check(outcome == true and (gotTwig or gotLeaves), "a cypress: \"" .. said .. "\"")
				if caught[1] then
					RSU.runCaught(caught[1])
				end
				-- nothing (the dice on 80)
				outcome, said, caught = usePlant(bot, PLANTS.maws, 80)
				t.check(outcome == true and said == D.LINES.nothing and itemAt(PLANTS.maws.pos, PLANTS.maws.used) ~= nil, "pester maws: \"" .. said .. "\", plain after it")
				if caught[1] then
					RSU.runCaught(caught[1])
				end
				-- no room for one of the plant's outcomes (the ether captor's crystal rubbish): nothing rolled, the plant left
				-- glimmering, even with the dice on a broken dream
				noRoom(bot, 16279)
				local okRoom, roomOutcome = pcall(function()
					return (usePlant(bot, PLANTS.ether, 5))
				end)
				roomBack()
				t.check(okRoom and roomOutcome == true and bot:getItemCount(DREAM) == 1 and itemAt(PLANTS.ether.pos, PLANTS.ether.id) ~= nil, "no room for its rubbish: nothing rolled, no broken dream, the plant still glimmering")
			end),
			act("the faces", function(t, bot)
				local D = Roshamuul.Mend
				bot:addItem(DREAM, 9)
				local dreams = bot:getItemCount(DREAM)
				local dream = bot:getItemById(DREAM, true)
				t.check(handlers.dream.onUse(bot, dream, bot:getPosition(), NO_TARGET, bot:getPosition(), false) == false, "a plain use: nothing")
				local answer = useFace(bot, SIXTH_FACE, 10)
				t.check(answer == false and bot:getItemCount(DREAM) == dreams, "the sixth face: not one that mends, the dream kept")
				-- a butterfly (the dice on 10 of 100) at the first face
				local said, caught
				answer, said, caught = useFace(bot, FACES[1], 10)
				t.check(answer == true and said == D.LINES.butterfly and bot:getItemCount(DREAM) == dreams - 1, "the first face: \"" .. said .. "\"")
				is(t, bot, K.MendFreed, 1, "one freed")
				is(t, bot, K.MendFreedTotal, 1, "one freed in all")
				local flits = false
				for _, c in ipairs(caught) do
					if c.delay == D.FLIT_MS then
						flits = true
						local id = c.args[1]
						local butterfly = Creature(id)
						t.check(butterfly ~= nil and butterfly:getName() == "Shimmying Butterfly", "a shimmying butterfly emerged")
						RSU.runCaught(c)
						t.check(Creature(id) == nil, "it flits away")
					end
				end
				t.check(flits, "it flits away after 30 seconds (a timer)")
				-- the same face at once: tranquil, the dream kept
				answer, said = useFace(bot, FACES[1], 10)
				t.check(answer == true and said == D.LINES.tranquil and bot:getItemCount(DREAM) == dreams - 1, "the first face again: \"" .. said .. "\"")
				-- a nightmare (the dice on 40) at the second face; then that face tranquil too
				answer, said = useFace(bot, FACES[2], 40)
				local k2 = faceKey(FACES[2])
				local nightmares = D.faceNightmares[k2] or {}
				local nightmare = nightmares[1] and Creature(nightmares[1])
				t.check(answer == true and said == D.LINES.nightmare and nightmare ~= nil and nightmare:getName() == "Nightmare" and bot:getItemCount(DREAM) == dreams - 2, "the second face: \"" .. said .. "\"")
				if nightmare then
					nightmare:remove()
				end
				answer, said = useFace(bot, FACES[2], 40)
				t.check(answer == true and said == D.LINES.tranquil and bot:getItemCount(DREAM) == dreams - 2, "the second face after its nightmare: \"" .. said .. "\"")
				-- three nightmares of a face alive: the next nightmare's roll crumbles the dream instead
				D.faceRest[k2] = nil
				local three = {}
				for _ = 1, 3 do
					local m = Game.createMonster("Nightmare", FACES[2].pos, true, false)
					if m then
						three[#three + 1] = m:getId()
						saved.created[#saved.created + 1] = m:getId()
					end
				end
				D.faceNightmares[k2] = three
				answer, said = useFace(bot, FACES[2], 40)
				t.check(#three == 3 and answer == true and said == D.LINES.crumbles and #(D.faceNightmares[k2] or {}) == 3, "three nightmares of the face alive: the dream crumbles (" .. tostring(said) .. ")")
				for _, id in ipairs(three) do
					local m = Creature(id)
					if m then
						m:remove()
					end
				end
				D.faceNightmares[k2] = nil
				-- the dream crumbles (the dice on 90) at the fifth face: no rest
				local before = bot:getItemCount(DREAM)
				answer, said = useFace(bot, FACES[5], 90)
				t.check(answer == true and said == D.LINES.crumbles and bot:getItemCount(DREAM) == before - 1 and (D.faceRest[faceKey(FACES[5])] or 0) <= os.time(), "the fifth face: \"" .. said .. "\", not tranquil")
				-- two more butterflies, at the third and fourth faces
				for i = 3, 4 do
					local _, _, timers = useFace(bot, FACES[i], 10)
					for _, c in ipairs(timers) do
						if c.delay == D.FLIT_MS then
							RSU.runCaught(c)
						end
					end
				end
				is(t, bot, K.MendFreed, 3, "three freed")
				-- a fourth: not counted, the dream kept
				before = bot:getItemCount(DREAM)
				answer = useFace(bot, FACES[5], 10)
				t.check(answer == false and bot:getItemCount(DREAM) == before, "three freed: the faces take no more dreams")
				is(t, bot, K.MendFreedTotal, 3, "three freed in all")
				local text = logText(bot)
				t.check(text:find("Set free: 3/3.", 1, true) ~= nil, "the Quest Log: " .. text)
			end),
			talk("mend", line(L.mendDone)),
			act("reported", function(t, bot)
				is(t, bot, K.MendWhatsBroken, 2, "reported: the pond open")
				is(t, bot, K.MendTimes, 1, "one task done")
				local text = logText(bot)
				t.check(text:find("pond", 1, true) ~= nil, "the Quest Log: " .. text)
			end),
			talk("mend", L.mendDone and L.mendDone[2] or "(no line)"),
			act("the pond and the room", function(t, bot)
				local D = Roshamuul.Mend
				local pond = itemAt(POND[1], POND_IDS[1])
				local chestItem = itemAt(CHEST, 2472)
				local stairs = itemAt(STAIRS, 20143)
				virtually(bot, function(where)
					local caught = RSU.catchEvents("roshamuul_mend.lua", function()
						t.check(handlers.pond.onUse(bot, pond, POND[1], NO_TARGET, POND[1], false) == true, "the pond used")
					end)
					t.check(where.pos == D.ROOM_ARRIVAL and #caught == 1 and caught[1].delay == D.ROOM_MS, "into the room, a minute there (a timer)")
					local firstTimer = caught[1]
					-- the chest without room, then the essences, then empty
					local rawSlots = rawget(Container, "getEmptySlots")
					rawset(Container, "getEmptySlots", function()
						return 0
					end)
					local okRoom, noRoomSaid = pcall(heard, bot, function()
						handlers.chest.onUse(bot, chestItem, CHEST, NO_TARGET, CHEST, false)
					end)
					rawset(Container, "getEmptySlots", rawSlots)
					t.check(okRoom and noRoomSaid == "You have found 2 essences of wishful thinking, but you have no room to take it." and bot:getItemCount(WISHFUL) == 0, "no room: no essences (" .. tostring(noRoomSaid) .. ")")
					local said = heard(bot, function()
						handlers.chest.onUse(bot, chestItem, CHEST, NO_TARGET, CHEST, false)
					end)
					t.check(said == "You have found 2 essences of wishful thinking." and bot:getItemCount(WISHFUL) == 2, "the chest: \"" .. said .. "\"")
					is(t, bot, K.MendWhatsBroken, 3, "the essences taken")
					local wait = bot:getStorageValue(K.MendNext) - os.time()
					t.check(wait > 2 * 3600 - 60 and wait <= 2 * 3600, "again in 2 hours (" .. wait .. " s)")
					local name, text = RSU.mission(bot, "Roshamuul", "Mend What's Broken")
					t.check(name == "Mend What's Broken (completed)", "the Quest Log: " .. tostring(name) .. ": " .. tostring(text))
					said = heard(bot, function()
						handlers.chest.onUse(bot, chestItem, CHEST, NO_TARGET, CHEST, false)
					end)
					t.check(said == "The chest is empty." and bot:getItemCount(WISHFUL) == 2, "again: \"" .. said .. "\"")
					-- the stairs out: beside the pond
					handlers.stairs.onStepIn(bot, stairs, STAIRS, STAIRS)
					t.check(where.pos == D.POND_OUT, "the stairs: beside the pond")
					-- a second visit (the reward made to wait again for the test): the first visit's timer, run now, does
					-- nothing to it (a token per visit); its own throws out
					bot:setStorageValue(K.MendWhatsBroken, 2)
					caught = RSU.catchEvents("roshamuul_mend.lua", function()
						handlers.pond.onUse(bot, pond, POND[1], NO_TARGET, POND[1], false)
					end)
					t.check(where.pos == D.ROOM_ARRIVAL and #caught == 1, "a second visit")
					if firstTimer then
						RSU.runCaught(firstTimer)
					end
					t.check(where.pos == D.ROOM_ARRIVAL, "the first visit's timer during the second: nothing")
					t.check(handlers.login.onLogin(bot) == true and where.pos == D.ROOM_ARRIVAL, "a login during the visit: stays")
					if caught[1] then
						said = heard(bot, function()
							RSU.runCaught(caught[1])
						end)
					end
					t.check(where.pos == D.POND_OUT and said == D.LINES.tooLong, "too long there: \"" .. tostring(said) .. "\"")
					-- a login in the room after its minute: beside the pond
					where.pos = Position(D.ROOM_ARRIVAL.x, D.ROOM_ARRIVAL.y, D.ROOM_ARRIVAL.z)
					t.check(handlers.login.onLogin(bot) == true and where.pos == D.POND_OUT, "a login in the room after its minute: beside the pond")
					bot:setStorageValue(K.MendWhatsBroken, 3)
					t.check(handlers.pond.onUse(bot, pond, POND[1], NO_TARGET, POND[1], false) == false and where.pos == D.POND_OUT, "the pond with the reward taken: nothing")
				end)
				t.check(bot:getPosition() == saved.spot, "the bot never left its square")
			end),
			talk("mend", MEND_REST),
			act("the wait over", function(t, bot)
				bot:setStorageValue(K.MendNext, os.time() - 1)
			end),
			talk("mend", line(L.mendAgain)),
			talk("free", false),
			act("free is not the answer to the offer again", function(t, bot)
				is(t, bot, K.MendWhatsBroken, 3, "free: not taken again")
			end),
			talk("yes", line(L.mendAgainYes)),
			act("taken again; the 100th butterfly", function(t, bot)
				local D = Roshamuul.Mend
				is(t, bot, K.MendWhatsBroken, 1, "taken again")
				is(t, bot, K.MendFreed, 0, "none freed in this task")
				local text = logText(bot)
				t.check(text:find("Mend What's Broken: ", 1, true) == 1, "the Quest Log active again: " .. text)
				bot:setStorageValue(K.MendFreed, 2)
				bot:setStorageValue(K.MendFreedTotal, 99)
				local _, _, timers = useFace(bot, FACES[5], 10)
				for _, c in ipairs(timers) do
					if c.delay == D.FLIT_MS then
						RSU.runCaught(c)
					end
				end
				is(t, bot, K.MendFreedTotal, 100, "the 100th butterfly")
				t.check(not bot:hasAchievement("Dream Wright"), "no Dream Wright before the report")
			end),
			talk("mend", line(L.mendDone)),
			act("Dream Wright; a butterfly killed", function(t, bot)
				t.check(bot:hasAchievement("Dream Wright"), "Dream Wright")
				is(t, bot, K.MendTimes, 2, "two tasks done")
				local botId = bot:getId()
				handlers.death.onDeath({ getName = function()
					return "Shimmying Butterfly"
				end, getDamageMap = function()
					return { [botId] = { total = 20, ticks = 0 } }
				end }, nil, bot, bot)
				is(t, bot, K.ButterflyKilled, 1, "a butterfly killed")
				saved.conditions = {}
			end),
			talk("hi", line(L.greet)),
			act("cursed; the first offer again", function(t, bot)
				t.check(#saved.conditions == 1 and saved.conditions[1] == CONDITION_CURSED, "the greeting curses (" .. #saved.conditions .. " condition)")
				is(t, bot, K.ButterflyKilled, -1, "the curse given once")
				-- the task never taken: "yes" takes it as "free" does (ours)
				bot:setStorageValue(K.MendWhatsBroken, -1)
			end),
			talk("mend", line(L.mendStart)),
			talk("yes", line(L.mendFree)),
			act("yes takes it", function(t, bot)
				is(t, bot, K.MendWhatsBroken, 1, "yes: taken")
			end),
			talk("bye", nil),
		},
	})
end
