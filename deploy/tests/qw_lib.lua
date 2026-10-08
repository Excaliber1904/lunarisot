-- Quest walkthrough helper (P0-E, 2026-10-05): a quest walked end to end by Bot Tester 1, one step every GAP ms.
--   local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
--   return function(t) QW.run(t, { npcs = { Palimuth = Position(...) }, setup = fn, steps = { ... }, finish = fn }) end
-- Steps:
--   { npc = "Palimuth", say = "mission", expect = <see below> }  the bot stands beside the NPC (found near its place in
--       opts.npcs: several NPCs can share a name, some have copies off the map) and says the line: "hi"/"hello"/"hail"
--       in Default chat like a player's greeting, everything else in the NPC channel. expect: a string = some answer
--       starts with it; a table of strings = each starts some answer; false = no answer; a function(answers, bot)
--       returning ok, detail; nil = not checked. Answers are what NpcHandler:say got for the bot (a table answer joined
--       with spaces), checked at the start of the next step.
--   { act = function(t, bot) ... end, label = "..." }  anything else (handlers, items, storages); its own t.check calls.
--       A step that moves the bot or the NPC ends the talk: say "hi" again in the next talk step. A greeting to an NPC
--       that is still talking to the bot says "bye" first.
-- setup(t, bot) runs first, finish(t, bot) last (also from a fallback timer if the test stops early): put everything back.
-- opts.bring = true (P0-C1): the NPC comes to the bot instead (for NPCs among monsters, e.g. the djinn fortresses): it is
-- moved beside the bot for its talk steps and back home before another NPC comes, and every NPC is home at the end.
-- (A test server only: a player talking to the NPC at its place loses the talk, and a reload in the middle of a test
-- leaves the NPC away until a restart.)
local QW = {}
QW.GAP = 1300

function QW.npcNear(name, pos, range)
	range = range or 10
	for _, c in ipairs(Game.getSpectators(pos, false, false, range, range, range, range)) do
		if c:isNpc() and c:getName() == name then
			return c
		end
	end
	return nil
end

function QW.beside(bot, npc)
	local p = npc:getPosition()
	if bot:getPosition():getDistance(p) <= 1 and bot:getPosition().z == p.z then
		return true
	end
	for _, d in ipairs({ { 0, 1 }, { 1, 0 }, { -1, 0 }, { 0, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
		local pos = Position(p.x + d[1], p.y + d[2], p.z)
		local tile = Tile(pos)
		if tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:getTopCreature() then
			bot:teleportTo(pos)
			if bot:getPosition() == pos then
				return true
			end
		end
	end
	return false
end

-- opts.bring: moves `npc` beside the bot (the bot stays); `moved` remembers each moved NPC's home ([id] = position) and
-- every other NPC moved before goes home first
function QW.bring(bot, npc, moved)
	for id, home in pairs(moved) do
		if id ~= npc:getId() then
			local other = Npc(id)
			if other then
				other:teleportTo(home)
			end
			moved[id] = nil
		end
	end
	local b = bot:getPosition()
	if npc:getPosition():getDistance(b) <= 1 and npc:getPosition().z == b.z then
		return true
	end
	for _, d in ipairs({ { 0, 1 }, { 1, 0 }, { -1, 0 }, { 0, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
		local pos = Position(b.x + d[1], b.y + d[2], b.z)
		local tile = Tile(pos)
		if tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:getTopCreature() then
			moved[npc:getId()] = moved[npc:getId()] or npc:getPosition()
			npc:teleportTo(pos)
			if npc:getPosition() == pos then
				return true
			end
		end
	end
	return false
end

function QW.sendHome(moved)
	for id, home in pairs(moved) do
		local npc = Npc(id)
		if npc then
			npc:teleportTo(home)
		end
		moved[id] = nil
	end
end

-- the first item with this unique id on a tile (a startup table's or the map's)
function QW.itemByUid(pos, uid)
	local tile = Tile(pos)
	for _, item in ipairs(tile and tile:getItems() or {}) do
		if item:getUniqueId() == uid then
			return item
		end
	end
	local ground = tile and tile:getGround()
	return ground and ground:getUniqueId() == uid and ground or nil
end

local GREETINGS = { hi = true, hello = true, hail = true, ["hail king"] = true, ashari = true, ["djanni'hah"] = true }

-- the walkthrough's fallback (ms): every step's own gap (s.gap or GAP) and a margin. It counted GAP for every step, so a
-- walkthrough with longer gaps could be ended by its fallback before its last steps (quest lane 2, L62).
function QW.fallbackDelay(steps)
	local total = 0
	for _, s in ipairs(steps) do
		total = total + (s.gap or QW.GAP)
	end
	return total + 4 * QW.GAP + 15000
end

function QW.run(t, opts)
	local bot = Player(opts.bot or "Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId, home = bot:getId(), bot:getPosition()
	local heard, pending, finished = {}, nil, false
	local moved = {} -- opts.bring: [npc id] = its home
	local realSay = NpcHandler.say
	NpcHandler.say = function(self, message, npc, player, ...)
		if player and Player(player) and Player(player):getId() == botId then
			heard[#heard + 1] = { npc = npc and npc:getName() or "?", text = type(message) == "table" and table.concat(message, " ") or tostring(message) }
		end
		return realSay(self, message, npc, player, ...)
	end

	local function finish(reason)
		if finished then
			return
		end
		finished = true
		NpcHandler.say = realSay
		QW.sendHome(moved)
		local b = Player(botId)
		if b and opts.finish then
			local ok, err = pcall(opts.finish, t, b)
			t.check(ok, "everything put back" .. (ok and "" or (": " .. tostring(err))))
		end
		b = Player(botId)
		if b and b:getPosition() ~= home then
			b:teleportTo(home)
		end
		if reason then
			t.log(reason)
		end
		t.done()
	end
	addEvent(function()
		finish("fallback: the walkthrough did not finish in time")
	end, QW.fallbackDelay(opts.steps))

	local function checkPending()
		if not pending then
			return
		end
		local p = pending
		pending = nil
		local answers = {}
		for _, h in ipairs(heard) do
			if h.npc == p.npc then
				answers[#answers + 1] = h.text
			end
		end
		if p.expect == nil then
			return
		end
		local got = #answers == 0 and "(nothing)" or table.concat(answers, " | ")
		local label = string.format('%s, "%s"', p.npc, p.say)
		if p.expect == false then
			t.check(#answers == 0, label .. ": no answer (got " .. got .. ")")
		elseif type(p.expect) == "function" then
			local ok, detail = p.expect(answers, Player(botId))
			t.check(ok, label .. ": " .. tostring(detail or got))
		else
			local want = type(p.expect) == "table" and p.expect or { p.expect }
			local missing = {}
			for _, w in ipairs(want) do
				local found = false
				for _, a in ipairs(answers) do
					found = found or a:sub(1, #w) == w
				end
				if not found then
					missing[#missing + 1] = w
				end
			end
			t.check(#missing == 0, label .. (#missing == 0 and (": " .. got:sub(1, 120)) or (': expected "' .. table.concat(missing, '" and "') .. '", got ' .. got:sub(1, 300))))
		end
	end

	local function step(i)
		return function(t)
			if finished then
				return
			end
			local b = Player(botId)
			if not b then
				t.check(false, "Bot Tester 1 stayed online")
				return finish()
			end
			checkPending()
			if i > #opts.steps then
				return finish()
			end
			local s = opts.steps[i]
			b:addHealth(b:getMaxHealth())
			local ok, err = pcall(function()
				if s.act then
					s.act(t, b)
				else
					local at = opts.npcs and opts.npcs[s.npc]
					local npc = at and QW.npcNear(s.npc, at)
					if not npc and opts.bring then
						npc = QW.npcNear(s.npc, b:getPosition(), 2) -- a brought NPC is beside the bot, not at its place
					end
					npc = npc or Npc(s.npc)
					local ready = false
					if npc and opts.bring then
						ready = QW.bring(b, npc, moved)
					elseif npc then
						ready = QW.beside(b, npc)
					end
					if not ready then
						t.check(false, string.format('%s, "%s": the NPC is there and the bot stands beside it', s.npc, s.say))
						return
					end
					local greeting = GREETINGS[s.say:lower()]
					if greeting and npc:isInteractingWithPlayer(b) then
						-- still talking (the steps in between left the bot beside the NPC): a greeting in Default chat
						-- would go unanswered, so end the talk first, as a player would
						b:say("bye", TALKTYPE_PRIVATE_PN)
					end
					heard = {}
					pending = { npc = s.npc, say = s.say, expect = s.expect }
					b:say(s.say, (s.channel == "say" or greeting) and TALKTYPE_SAY or TALKTYPE_PRIVATE_PN)
				end
			end)
			if not ok then
				t.check(false, "step " .. i .. (s.label and (" (" .. s.label .. ")") or "") .. ": Lua error: " .. tostring(err))
			end
			t.after(s.gap or QW.GAP, step(i + 1))
		end
	end

	if opts.setup then
		local ok, err = pcall(opts.setup, t, bot)
		if not t.check(ok, "the walkthrough is set up" .. (ok and "" or (": " .. tostring(err)))) then
			return finish()
		end
	end
	step(1)(t)
end

return QW
