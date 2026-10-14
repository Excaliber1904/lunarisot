-- The Walls of Roshamuul (P0-G, quest lane 1, 2026-10-07; truth sheet deploy/quests/truth/roshamuul-quest.md; the tasks:
-- lib/quests/roshamuul.lua, scripts/quests/roshamuul_quest/actions_walls.lua, actions_bone.lua,
-- actions_resonance_chamber.lua, creaturescripts_lower_roshamuul.lua; the box: bigfoot_burden/actions_mouthpiece.lua),
-- after TibiaWiki's spoiler and item pages and TibiaWiki BR's page and screenshots (the runner reads the run line below
-- from the header's first 25 lines):
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 90 rs4_walls
-- The real handlers run on the real map items; the plateau's chambers are used by stub players, so the raid's creatures
-- never meet the bot:
--   0. the map's 89 excretions (which never decayed and came back at every start) are gone after the start-up;
--   1. the camp's box: a mouthpiece, the next one in 24 hours ("It is empty." before);
--   2. a large pile of various bones: with the dice for success a crude horn of bone (TibiaWiki's message: "a large")
--      whose 24 hours run from now (its time left drops), the pile used up for a while; with the dice for failure a
--      guzzlemaw (removed at once); the use answers true (no "You cannot use this object.");
--   3. the mouthpiece with the horn (either way round): a crude horn with mouthpiece; a plain use does nothing;
--   4. the horn blown at the great wall: BR's message, a horn counted, the horn used up; at a strange wall elsewhere
--      nothing happens and the horn stays;
--   5. a silencer excretion (60 minutes) on a shrine's skull: BR's message, a shrine counted, a guzzlemaw (removed at
--      once), the skull "a desecrated skull"; on it again, or on a skull of no shrine: nothing, the excretion stays;
--   6. a silencer with a target leaves an excretion now and then (the dice), never where one lies, and its 60 minutes
--      run from then; real silencers and Sights of Surrender carry their events;
--   7. the chambers: one breaks (no lava hole lights), each one that works lights the next lava hole and counts; off the
--      plateau nothing; the fifth starts the raid (8, 11, 11, 15 silencers and 3-5 Sights, on the plateau), and the
--      plateau takes no chamber until its rest's timer has run, also when the clock already shows the end of the rest
--      (os.time() counts whole seconds, the timer milliseconds: a chamber in between started a second raid); then the
--      lava holes are out and the raid's creatures gone (the waits shortened for the test: a wave each 0.2 s, 15 s of
--      rest); a plateau with lava holes lit already (a real raid) is left alone;
--   8. a Sight of Surrender killed: each player in its damage map counts it (and a step to Never Surrender), a summon's
--      hits for its player, each player once;
--   9. the lib run again during the rest (/reload all or core): the plateau's and the shrines' state is the same.
-- Each part runs on its own: a Lua error in one (on the old code, a script or function that is not there yet) fails
-- that part, and the others still run.
-- Puts back: the dice, the clock and the hooks, the module's waits; of the map only what this run changed (the piles it
-- used, the shrine it soiled with its 10 minutes, the lava holes it lit: never a real player's); the summon, the
-- excretion it made, the bot's items, storages and achievement progress, place and health.
local MOUTHPIECE_KEY = 43903 -- Storage.Quest.U9_60.BigfootsBurden.Mouthpiece
local K = { horns = 44407, shrines = 44408, lured = 44409, sights = 44410, lower = 44414 } -- lower: the Quest Log's Lower Roshamuul entry a counted deed starts (P0-G2)
local HORN, HORN_M, MOUTHPIECE, EXCRETION, BOX_ITEM = 20055, 20056, 20057, 20165, 2469
local BOX = Position(33502, 32545, 7)
local PILES = { Position(33666, 32472, 7), Position(33658, 32462, 7) } -- the dice for success, for failure
local WALL, OTHER_WALL = Position(33606, 32448, 7), Position(33698, 32273, 6) -- strange walls (19447)
local SHRINE, NOT_SHRINE = Position(33536, 32469, 7), Position(33697, 32454, 7) -- skulls 5015
local LAVA = { Position(33638, 32525, 5), Position(33636, 32528, 5), Position(33639, 32531, 5), Position(33638, 32533, 5), Position(33639, 32534, 5) }
local PLATEAU = { x1 = 33636, y1 = 32514, x2 = 33666, y2 = 32539, z = 5 }
-- six of the map's 89 excretions (tools/mapaudit FIND=20165), north to south, floors 6 and 7
local MAP_EXCRETIONS = { Position(33651, 32327, 7), Position(33571, 32363, 7), Position(33635, 32513, 7), Position(33508, 32514, 6), Position(33671, 32497, 7), Position(33566, 32547, 7) }
local ACHIEVEMENTS = { { id = 342, name = "Luring Silence" }, { id = 343, name = "Never Surrender" } }
local TAKE_BACK = { HORN, HORN_M, MOUTHPIECE, EXCRETION }

local function key(p)
	return p.x .. "," .. p.y .. "," .. p.z
end

-- runs fn while math.random(100) and math.random(1, 100) answer `face`; always puts math.random back
local function withDice(face, fn)
	local real = math.random
	math.random = function(a, b)
		if (a == 100 and b == nil) or (a == 1 and b == 100) then
			return face
		end
		return real(a, b)
	end
	local ok, err = pcall(fn)
	math.random = real
	if not ok then
		error(err, 0)
	end
end

-- a stub player for the plateau: its position, what it says, its storages and achievement steps
local function stubLurer(onPlateau)
	local s = { st = {}, said = {}, steps = 0 }
	function s.getPosition()
		return onPlateau and Position(33645, 32527, 5) or Position(33645, 32527, 6)
	end
	function s.say(self, text)
		self.said[#self.said + 1] = text
	end
	function s.getStorageValue(self, k)
		return self.st[k] or -1
	end
	function s.setStorageValue(self, k, v)
		self.st[k] = v
	end
	function s.addAchievementProgress(self)
		self.steps = self.steps + 1
	end
	return s
end

local function stubChamber()
	local c = { removed = 0 }
	function c.remove(self, n)
		self.removed = self.removed + (n or 1)
		return true
	end
	return c
end

local function lit()
	local n = 0
	for _, p in ipairs(LAVA) do
		n = n + ((Tile(p) and Tile(p):getItemById(20237)) and 1 or 0)
	end
	return n
end

-- the player's crude horn of bone with the most time left: a new one (an older horn has run some of its 24 hours; one
-- whose time never ran ties with it, and then the check after the raid's fails, never passes for a wrong reason)
local function newestHorn(player)
	local best, bestLeft = nil, -1
	local function look(item)
		if item:getId() == HORN then
			local left = item:getAttribute(ITEM_ATTRIBUTE_DURATION) or 0
			if left > bestLeft then
				best, bestLeft = item, left
			end
		end
	end
	for slot = CONST_SLOT_FIRST, CONST_SLOT_LAST do
		local item = player:getSlotItem(slot)
		if item then
			look(item)
			if item:isContainer() then
				for _, inner in ipairs(item:getItems(true)) do
					look(inner)
				end
			end
		end
	end
	return best
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local RS = rawget(_G, "Roshamuul") or {}
	t.check(RS.useChamber and RS.blowHorn and RS.desecrateShrine and RS.silencerThink and RS.sightKilled, "the Walls' functions exist in lib/quests/roshamuul.lua")
	local botId, home = bot:getId(), bot:getPosition()
	local saved, owned, progress, had = {}, {}, {}, {}
	for name, k in pairs(K) do
		saved[name] = bot:getStorageValue(k)
	end
	saved.mouthpiece = bot:getStorageValue(MOUTHPIECE_KEY)
	for _, id in ipairs(TAKE_BACK) do
		owned[id] = bot:getItemCount(id)
	end
	local achievementsKv = bot:kv():scoped("achievements")
	for _, a in ipairs(ACHIEVEMENTS) do
		progress[a.name] = achievementsKv:get(a.name .. "-progress")
		had[a.id] = bot:hasAchievement(a.id)
	end
	local waits = { gap = RS.WAVE_GAP_MS, rest = RS.PLATEAU_WAIT_SECONDS }
	local realTime = os.time
	local summonId -- part 8's summon
	local hornFound -- part 2's horn: its 24 hours must run (checked after the raid's check)
	-- what this run changed on the map, so that only that is put back (never a real player's piles, shrine or raid)
	local usedPiles, soiledShrine, litPlateau = false, false, false
	local function excretionsAt(p)
		local n = 0
		for _, item in ipairs(Tile(p) and Tile(p):getItems() or {}) do
			n = n + (item:getId() == EXCRETION and 1 or 0)
		end
		return n
	end
	local excretionsHome = excretionsAt(home) -- part 6 leaves its excretion until the check of its 60 minutes

	local messages = {}
	local realText, realCreate = Player.sendTextMessage, Game.createMonster
	Player.sendTextMessage = function(self, kind, text, ...)
		if self:getId() == botId then
			messages[#messages + 1] = tostring(text)
		end
		return realText(self, kind, text, ...)
	end
	local function said(text)
		for _, m in ipairs(messages) do
			if m == text then
				return true
			end
		end
		return false
	end
	-- Game.createMonster recorded (and its creatures removed by the caller) while `record` is set
	local record
	Game.createMonster = function(name, ...)
		local creature = realCreate(name, ...)
		if record and creature then
			record[#record + 1] = { name = name, creature = creature, id = creature:getId() }
		end
		return creature
	end

	local function putBack()
		Player.sendTextMessage, Game.createMonster, os.time = realText, realCreate, realTime
		RS.WAVE_GAP_MS, RS.PLATEAU_WAIT_SECONDS = waits.gap, waits.rest
		if soiledShrine then
			if RS.soiledUntil then
				RS.soiledUntil[key(SHRINE)] = nil -- the shrine takes an excretion again (its timer finds no token)
			end
			local skull = Tile(SHRINE) and Tile(SHRINE):getItemById(5015)
			if skull then
				skull:removeAttribute(ITEM_ATTRIBUTE_NAME)
			end
		end
		if litPlateau then
			if RS.plateau and RS.plateau.lit < #LAVA then
				RS.plateau.lit = 0 -- (a raid that started resets it at its rest's timer)
			end
			for _, p in ipairs(LAVA) do
				local hole = Tile(p) and Tile(p):getItemById(20237)
				if hole then
					hole:transform(20238)
				end
			end
		end
		local summon = summonId and Creature(summonId)
		if summon then
			summon:remove()
		end
		if excretionsHome == 0 then
			for _, item in ipairs(Tile(home):getItems() or {}) do
				if item:getId() == EXCRETION then
					item:remove()
				end
			end
		end
		for _, p in ipairs(usedPiles and PILES or {}) do
			local pile = Tile(p) and Tile(p):getItemById(10336)
			if pile then
				pile:transform(20179)
			end
		end
		local b = Player(botId)
		if not b then
			return
		end
		for _, id in ipairs(TAKE_BACK) do
			local extra = b:getItemCount(id) - owned[id]
			if extra > 0 then
				b:removeItem(id, extra)
			end
		end
		for name, k in pairs(K) do
			b:setStorageValue(k, saved[name])
		end
		b:setStorageValue(MOUTHPIECE_KEY, saved.mouthpiece)
		local scope = b:kv():scoped("achievements")
		for _, a in ipairs(ACHIEVEMENTS) do
			if progress[a.name] == nil then
				scope:remove(a.name .. "-progress")
			else
				scope:set(a.name .. "-progress", progress[a.name])
			end
			if not had[a.id] and b:hasAchievement(a.id) then
				b:removeAchievement(a.id)
			end
		end
		if b:getPosition() ~= home then
			b:teleportTo(home)
		end
		b:addHealth(b:getMaxHealth())
	end

	local function part(name, fn)
		local ok, err = pcall(fn)
		if not ok then
			t.check(false, name .. ": Lua error: " .. tostring(err))
		end
	end

	local raid, walls = {}, {}
	part("the Walls' actions (actions_walls.lua)", function()
		walls = t.capture("data-otservbr-global/scripts/quests/roshamuul_quest/actions_walls.lua")
	end)
	local parts, blow, desecrate = walls[1], walls[2], walls[3]

	part("0. the map's excretions", function()
		-- (a silencer fighting on one of these six squares since the start could leave a fresh one there: the check then
		-- fails with no fault in the code; on the test server nobody fights there)
		local left = {}
		for _, p in ipairs(MAP_EXCRETIONS) do
			if excretionsAt(p) > 0 then
				left[#left + 1] = key(p)
			end
		end
		local listed = RS.MAP_EXCRETIONS and #RS.MAP_EXCRETIONS or 0
		t.check(#left == 0 and listed == 89, string.format("the map's 89 excretions are gone after the start-up (%d listed; six checked, still there: %s)", listed, #left > 0 and table.concat(left, " ") or "none"))
	end)

	part("1. the camp's box", function()
		local box = t.capture("data-otservbr-global/scripts/quests/bigfoot_burden/actions_mouthpiece.lua")[1]
		local boxItem = Tile(BOX) and Tile(BOX):getItemById(BOX_ITEM)
		if t.check(boxItem ~= nil, "the camp's box (" .. key(BOX) .. ")") then
			bot:setStorageValue(MOUTHPIECE_KEY, -1)
			local before = bot:getItemCount(MOUTHPIECE)
			box.onUse(bot, boxItem, BOX, nil, BOX, false)
			local next = bot:getStorageValue(MOUTHPIECE_KEY) - os.time()
			t.check(bot:getItemCount(MOUTHPIECE) == before + 1 and next >= 86395 and next <= 86400, string.format("the box gives a mouthpiece, the next in 24 hours (in %d s; it was the boss cooldown)", next))
			messages = {}
			box.onUse(bot, boxItem, BOX, nil, BOX, false)
			t.check(bot:getItemCount(MOUTHPIECE) == before + 1 and said("It is empty."), "again at once: \"It is empty.\", no mouthpiece")
		end
	end)

	part("2. the bone piles", function()
		local bones = t.capture("data-otservbr-global/scripts/quests/roshamuul_quest/actions_bone.lua")[1]
		local pileOk = Tile(PILES[1]) and Tile(PILES[1]):getItemById(20179)
		local pileFail = Tile(PILES[2]) and Tile(PILES[2]):getItemById(20179)
		if t.check(pileOk and pileFail, "two large piles of various bones (" .. key(PILES[1]) .. ", " .. key(PILES[2]) .. ")") then
			usedPiles = true
			messages = {}
			local hornsBefore = bot:getItemCount(HORN)
			local found, failed
			withDice(1, function()
				found = bones.onUse(bot, pileOk, PILES[1], nil, PILES[1], false)
			end)
			hornFound = newestHorn(bot)
			local duration = hornFound and hornFound:getAttribute(ITEM_ATTRIBUTE_DURATION) or 0
			t.check(bot:getItemCount(HORN) == hornsBefore + 1 and said("Amidst the pile of various bones you find a large, hollow part, similar to a pipe."), "the dice for success: a crude horn of bone and TibiaWiki's message (\"you find a large\")")
			t.check(duration > 86000000 and duration <= 86400000, string.format("the horn expires in 24 hours (%d ms; that they run: after the raid's check)", duration))
			t.check(Tile(PILES[1]):getItemById(20179) == nil, "the pile is used up for a while")
			messages = {}
			record = {}
			withDice(100, function()
				failed = bones.onUse(bot, pileFail, PILES[2], nil, PILES[2], false)
			end)
			local made = record
			record = nil
			for _, m in ipairs(made) do
				m.creature:remove()
			end
			t.check(#made == 1 and made[1].name == "Guzzlemaw" and said("You ransack the pile but fail to find any useful parts."), string.format("the dice for failure: a guzzlemaw (%d made, removed at once) and TibiaWiki's message", #made))
			t.check(found == true and failed == true, string.format("both uses answer true, so the engine adds no \"You cannot use this object.\" (%s, %s)", tostring(found), tostring(failed)))
		end
	end)

	part("3. the mouthpiece with the horn", function()
		local mouthpiece, horn = bot:addItem(MOUTHPIECE, 1), bot:addItem(HORN, 1)
		local plain = parts.onUse(bot, mouthpiece, home, { x = home.x }, home, false)
		t.check(plain == false and bot:getItemCount(HORN_M) == 0, "the mouthpiece used on nothing: nothing happens")
		parts.onUse(bot, mouthpiece, home, horn, home, false)
		t.check(bot:getItemCount(HORN_M) == 1 and bot:getItemCount(MOUTHPIECE) == owned[MOUTHPIECE] + 1 and bot:getItemCount(HORN) == owned[HORN] + 1, "the mouthpiece with the horn: a crude horn with mouthpiece, both used")
		local mouthpiece2, horn2 = bot:addItem(MOUTHPIECE, 1), bot:addItem(HORN, 1)
		parts.onUse(bot, horn2, home, mouthpiece2, home, false)
		t.check(bot:getItemCount(HORN_M) == 2, "the horn with the mouthpiece (the other way round): another")
	end)

	part("4. the great wall", function()
		local wall = Tile(WALL) and Tile(WALL):getItemById(19447)
		local other = Tile(OTHER_WALL) and Tile(OTHER_WALL):getItemById(19447)
		if t.check(wall and other, "a strange wall of the great wall (" .. key(WALL) .. ") and one elsewhere (" .. key(OTHER_WALL) .. ")") then
			local hornM = bot:getItemById(HORN_M, true)
			t.check(blow.onUse(bot, hornM, home, other, OTHER_WALL, false) == false and bot:getItemCount(HORN_M) == 2, "the horn at a strange wall elsewhere: nothing, the horn stays")
			messages = {}
			bot:setStorageValue(K.horns, 3)
			blow.onUse(bot, bot:getItemById(HORN_M, true), home, wall, WALL, false)
			t.check(said("A short blow, yet the deafening sound lingers and swells. You hold your ears as the noise shatters part of the wall before you.") and bot:getStorageValue(K.horns) == 4 and bot:getItemCount(HORN_M) == 1, "the horn blown at the great wall: BR's message, a horn counted, the horn used up")
		end
	end)

	part("5. the shrines", function()
		local skull = Tile(SHRINE) and Tile(SHRINE):getItemById(5015)
		local noShrine = Tile(NOT_SHRINE) and Tile(NOT_SHRINE):getItemById(5015)
		local excretion = bot:addItem(EXCRETION, 1)
		if t.check(skull and noShrine and excretion, "a shrine's skull (" .. key(SHRINE) .. "), a skull of no shrine (" .. key(NOT_SHRINE) .. ") and an excretion") then
			local duration = excretion:getAttribute(ITEM_ATTRIBUTE_DURATION) or 0
			t.check(duration > 3500000 and duration <= 3600000, string.format("the excretion decays in 60 minutes (%d ms)", duration))
			t.check(desecrate.onUse(bot, excretion, home, noShrine, NOT_SHRINE, false) == false and bot:getItemCount(EXCRETION) == owned[EXCRETION] + 1, "on a skull of no shrine: nothing, the excretion stays")
			messages = {}
			record = {}
			bot:setStorageValue(K.shrines, 0)
			soiledShrine = desecrate.onUse(bot, excretion, home, skull, SHRINE, false) == true
			local made = record
			record = nil
			for _, m in ipairs(made) do
				m.creature:remove()
			end
			t.check(said("Desecrating their altar will most likely demoralise the Frazzlemaws, making them very angry in the process.") and bot:getStorageValue(K.shrines) == 1 and bot:getItemCount(EXCRETION) == owned[EXCRETION], "an excretion on the shrine's skull: BR's message, a shrine counted, the excretion used")
			t.check(#made == 1 and made[1].name == "Guzzlemaw", string.format("a guzzlemaw comes (%d made, removed at once)", #made))
			t.check(Tile(SHRINE):getItemById(5015):getName() == "desecrated skull", "the skull is \"a desecrated skull\" now (" .. Tile(SHRINE):getItemById(5015):getName() .. ")")
			local again = bot:addItem(EXCRETION, 1)
			t.check(desecrate.onUse(bot, again, home, Tile(SHRINE):getItemById(5015), SHRINE, false) == false and bot:getStorageValue(K.shrines) == 1, "on the desecrated skull again: nothing for 10 minutes")
		end
	end)

	local think = {}
	part("the creatures' events (creaturescripts_lower_roshamuul.lua)", function()
		think = t.capture("data-otservbr-global/scripts/quests/roshamuul_quest/creaturescripts_lower_roshamuul.lua")
	end)
	local death, excrete = think[1], think[2]

	part("6. the silencers' excretions", function()
		local fighting = { getTarget = function()
			return true
		end, getPosition = function()
			return Position(home.x, home.y, home.z)
		end }
		withDice(100, function()
			excrete.onThink(fighting, 1000)
		end)
		local noLuck = excretionsAt(home)
		withDice(1, function()
			excrete.onThink(fighting, 1000)
		end)
		local one = excretionsAt(home)
		withDice(1, function()
			excrete.onThink(fighting, 1000)
		end)
		local stillOne = excretionsAt(home)
		-- (it stays until its 60 minutes are checked, after the raid's check; then it is taken away)
		t.check(excretionsHome == 0 and noLuck == 0 and one == 1 and stillOne == 1, string.format("a fighting silencer: no excretion without the dice, one with them, none where one lies (%d, %d, %d)", noLuck, one, stillOne))
	end)

	part("6. the creatures' events", function()
		local probe = Position(home.x, home.y, home.z)
		local silencer = realCreate("Silencer", probe, true, true)
		local sight = realCreate("Sight of Surrender", probe, true, true)
		local sEvents = silencer and silencer:getEvents(CREATURE_EVENT_THINK) or {}
		local gEvents = sight and sight:getEvents(CREATURE_EVENT_DEATH) or {}
		if silencer then
			silencer:remove()
		end
		if sight then
			sight:remove()
		end
		t.check(table.contains(sEvents, "RoshamuulSilencerExcretion") and table.contains(gEvents, "RoshamuulKillsDeath"), "a silencer thinks with RoshamuulSilencerExcretion, a Sight of Surrender dies with RoshamuulKillsDeath (both made and removed at once)")
	end)

	part("8. a Sight of Surrender killed", function()
		bot:setStorageValue(K.sights, 2)
		local function stubSight(damageMap)
			return { getName = function()
				return "Sight of Surrender"
			end, getDamageMap = function()
				return damageMap
			end }
		end
		local steps = progress["Never Surrender"] or 0
		death.onDeath(stubSight({ [botId] = { total = 1000, ticks = 0 }, [0x10000000 + 999999] = { total = 1, ticks = 0 } }), nil, nil, nil)
		t.check(bot:getStorageValue(K.sights) == 3 and achievementsKv:get("Never Surrender-progress") == steps + 1, "a Sight of Surrender killed: the bot, in its damage map, counts it and takes a step to Never Surrender")
		local summon = realCreate("Rat", Position(home.x, home.y, home.z), true, true)
		if t.check(summon ~= nil, "a summon for the bot (a rat, made and removed at once)") then
			summonId = summon:getId()
			summon:setMaster(bot)
			death.onDeath(stubSight({ [summonId] = { total = 600, ticks = 0 } }), nil, nil, nil)
			local alone = bot:getStorageValue(K.sights)
			death.onDeath(stubSight({ [summonId] = { total = 600, ticks = 0 }, [botId] = { total = 400, ticks = 0 } }), nil, nil, nil)
			t.check(alone == 4 and bot:getStorageValue(K.sights) == 5 and achievementsKv:get("Never Surrender-progress") == steps + 3, string.format("its summon's hits count for the bot, the bot and its summon together once (%d, then %d)", alone, bot:getStorageValue(K.sights)))
			summon:remove()
			summonId = nil
		end
	end)

	part("7. the chambers (stub players)", function()
		if not t.check(lit() == 0, "the five lava holes are out (lit ones: a real raid runs, and the plateau is left alone)") then
			return
		end
		litPlateau = true
		RS.WAVE_GAP_MS, RS.PLATEAU_WAIT_SECONDS = 200, 15
		local lurer, chamber = stubLurer(true), stubChamber()
		withDice(1, function()
			RS.useChamber(lurer, chamber)
		end)
		t.check(chamber.removed == 1 and lit() == 0 and lurer.said[1] == "PRRRR...*crackle*" and (lurer.st[K.lured] or -1) == -1, "a chamber that breaks: used up, nothing lights, nothing counted")
		local off = stubChamber()
		t.check(RS.useChamber(stubLurer(false), off) == false and off.removed == 0, "off the plateau: nothing, the chamber stays")
		local fine = true
		for n = 1, 4 do
			withDice(100, function()
				RS.useChamber(lurer, chamber)
			end)
			fine = fine and lit() == n
		end
		t.check(fine and lurer.said[#lurer.said] == "PRRRROOOOOAAAAAHHHH!!!" and lurer.st[K.lured] == 4 and lurer.steps == 4, string.format("each chamber that works lights the next lava hole, the lurer sounds like a silencer, 50 gold counted, a step to Luring Silence (%d lit, %d counted)", lit(), lurer.st[K.lured] or -1))
		record = {}
		withDice(100, function()
			RS.useChamber(lurer, chamber)
		end)
		raid.made = record
		local resting = stubChamber()
		t.check(lit() == 5 and RS.useChamber(lurer, resting) == false and resting.removed == 0, "the fifth lights the last lava hole and starts the raid; the plateau takes no chamber now")
		-- the rest's last second: the clock (whole seconds) shows its end already, its timer (milliseconds) has not run
		local early, accepted = stubChamber(), nil
		os.time = function(at)
			if at then
				return realTime(at)
			end
			return realTime() + RS.PLATEAU_WAIT_SECONDS
		end
		local ok, err = pcall(withDice, 100, function()
			accepted = RS.useChamber(lurer, early)
		end)
		os.time = realTime
		if not ok then
			error(err, 0)
		end
		t.check(accepted == false and early.removed == 0 and lit() == 5, string.format("in the rest's last second (the clock at its end, its timer not yet run) a chamber is refused: no second raid (%s)", tostring(accepted)))
	end)

	part("9. a /reload of the libs during the rest", function()
		-- the lib run again, as /reload all or core does (data/global.lua loads the datapack's libs; Lua timers live on)
		local plateauBefore, soiledBefore = RS.plateau, RS.soiledUntil
		dofile("data-otservbr-global/lib/quests/roshamuul.lua")
		RS.WAVE_GAP_MS, RS.PLATEAU_WAIT_SECONDS = 200, 15 -- (the lib set its own waits again)
		local resting = not litPlateau or (RS.plateau and RS.plateau.lit == #LAVA)
		t.check(plateauBefore ~= nil and RS.plateau == plateauBefore and resting and soiledBefore ~= nil and RS.soiledUntil == soiledBefore, "the plateau's rest and the shrines' 10 minutes survive it (the raid's timers find the same state)")
	end)

	-- the raid's waves (a wave each 0.2 s for the test)
	t.after(2500, function(t)
		local made = raid.made or {}
		record = nil
		local silencers, sights, offPlateau = 0, 0, 0
		for _, m in ipairs(made) do
			local p = m.creature:getPosition()
			if m.name == "Silencer" then
				silencers = silencers + 1
			elseif m.name == "Sight of Surrender" then
				sights = sights + 1
			end
			if p.z ~= PLATEAU.z or p.x < PLATEAU.x1 or p.x > PLATEAU.x2 or p.y < PLATEAU.y1 or p.y > PLATEAU.y2 then
				offPlateau = offPlateau + 1
			end
		end
		t.check(silencers == 45 and sights >= 3 and sights <= 5 and offPlateau == 0, string.format("the raid: 8 + 11 + 11 + 15 silencers and 3-5 Sights of Surrender, all on the plateau (%d silencers, %d Sights, %d elsewhere)", silencers, sights, offPlateau))
		-- the 60 minutes and the 24 hours run from the start: what is left has dropped in these 2.5 s (an item made by
		-- Game.createItem or player:addItem starts no decay of its own; Item:getAttribute(DURATION) shows the full time then)
		local excretion = Tile(home) and Tile(home):getItemById(EXCRETION)
		local excretionLeft = excretion and excretion:getAttribute(ITEM_ATTRIBUTE_DURATION) or -1
		local hornLeft = hornFound and hornFound:getAttribute(ITEM_ATTRIBUTE_DURATION) or -1
		t.check(excretionLeft > 0 and excretionLeft < 3600000 and hornLeft > 0 and hornLeft < 86400000, string.format("their time runs: the silencer's excretion has %d ms left, the bones' horn %d ms", excretionLeft, hornLeft))
		if excretionsHome == 0 and excretion then
			excretion:remove()
		end
	end)

	-- after the plateau's rest (15 s for the test)
	t.after(18000, function(t)
		local left = 0
		for _, m in ipairs(raid.made or {}) do
			left = left + (Creature(m.id) and 1 or 0)
		end
		local again, works = stubChamber(), nil
		local ok, err = pcall(withDice, 1, function()
			works = RS.useChamber(stubLurer(true), again)
		end)
		t.check(ok and lit() == 0 and left == 0 and works and again.removed == 1, string.format("rested: the lava holes out (%d lit), the raid's creatures gone (%d left), a chamber works again%s", lit(), left, ok and "" or (" - Lua error: " .. tostring(err))))
		putBack()
		local b = Player(botId)
		t.check(b ~= nil and b:getPosition() == home, "Bot Tester 1 is home again, its test items, storages and achievement steps put back")
		t.done()
	end)
end
