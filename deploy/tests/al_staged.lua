-- C3 (2026-10-05): The Almanac's staged pictures for the website (owner D80, deploy/marketing/PRESENTING-NEW-AREAS.md:
-- life in the frame, the game's own light, no GM or test traces, never a solved puzzle, never how the boss is beaten).
-- Run by deploy/maps/hall-of-phases/tour/run-tour.ps1 -Test al_staged -Bots 3: the client logs in Bot Tester 8 and
-- takes the pictures; with Bot Testers 1-3 it is a party of four in proper outfits with a light spell's light (the
-- client hides the names, so the test names never show; the health bars stay). The scenes:
--   1. Suhayla in her study, the telescope on her gallery, a player talking to her;
--   2. the party fighting a moonbound pack in the gallery of the four moons (creatures with their health bars);
--   3. a player turning a mirror in wing 2 with the moon's road crossing an unsolved chamber, and a burst of frames
--      for a GIF while the mirror turns (the road changes, still unsolved);
--   4. a player at the lectern as Antirra's echo appears and speaks;
--   5. the team in the binding circle with Antirra Grayhound, her bound pack and her mirrors' beams.
-- The party cannot die: for the run each member's health is raised (and put back), the creatures' damage shows as it
-- would. Nobody kills anything (no experience, loot, Bestiary or proficiency); every creature made is removed; skills,
-- outfits, health, conditions, places and the quest objects are put back. Each view is logged as "VIEW <n> <name>
-- <x,y,z> <light>"; the client shoots 1.6 s after the camera moves, and when the camera faces east it takes a burst.
local A = Almanac
local PARTY = { "Bot Tester 1", "Bot Tester 2", "Bot Tester 3" }
local CAMERA = "Bot Tester 8"
-- outfits for the pictures (classic looks with both addons), the camera first
local LOOKS = {
	{ lookType = 131, lookHead = 95, lookBody = 113, lookLegs = 113, lookFeet = 115, lookAddons = 3 }, -- knight
	{ lookType = 129, lookHead = 78, lookBody = 86, lookLegs = 79, lookFeet = 95, lookAddons = 3 }, -- hunter
	{ lookType = 130, lookHead = 19, lookBody = 107, lookLegs = 107, lookFeet = 114, lookAddons = 3 }, -- mage
	{ lookType = 133, lookHead = 58, lookBody = 68, lookLegs = 101, lookFeet = 95, lookAddons = 3 }, -- summoner
}
local BOOST = 100000 -- health for the run (put back after)
local STEP = 3200 -- ms per still view (the client shoots 1.6 s after the move)
local BURST = 7500 -- ms for a burst view (the client takes frames for about 4.5 s from 1.8 s on)

-- the nearest free walkable square to `want` (within 3), not in `taken`
local function free(want, taken)
	for r = 0, 3 do
		for dx = -r, r do
			for dy = -r, r do
				if math.max(math.abs(dx), math.abs(dy)) == r then
					local p = Position(want.x + dx, want.y + dy, want.z)
					local key = p.x * 100000 + p.y
					local tile = Tile(p)
					if not taken[key] and tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:getTopCreature() then
						taken[key] = true
						return p
					end
				end
			end
		end
	end
	return nil
end

return function(t)
	local tries = 0
	local function start(t)
		local camera = Player(CAMERA)
		if not camera then
			tries = tries + 1
			if tries > 90 then
				t.check(false, CAMERA .. " logged in through the client within 90 s")
				return t.done()
			end
			return t.after(1000, start)
		end
		local members = { camera }
		for _, name in ipairs(PARTY) do
			local p = Player(name)
			if p then
				members[#members + 1] = p
			end
		end
		if not t.check(#members == 4, "the party of four is online (" .. #members .. ")") then
			return t.done()
		end
		-- everything to put back
		local saved = {}
		for i, p in ipairs(members) do
			saved[i] = {
				id = p:getId(), pos = p:getPosition(), outfit = p:getOutfit(), maxHealth = p:getMaxHealth(), health = p:getHealth(),
				shield = { p:getSkillLevel(SKILL_SHIELD), p:getSkillTries(SKILL_SHIELD) },
				stage = p:getStorageValue(A.STORAGE.Questline),
			}
			p:setOutfit(LOOKS[i])
			p:setMaxHealth(BOOST)
			p:addHealth(BOOST)
			local light = Condition(CONDITION_LIGHT)
			light:setParameter(CONDITION_PARAM_LIGHT_LEVEL, 8)
			light:setParameter(CONDITION_PARAM_LIGHT_COLOR, 215)
			light:setTicks(15 * 60 * 1000)
			p:addCondition(light)
		end
		local made = {} -- creatures this run made
		local fighting = false
		local boss
		local function heal()
			for _, s in ipairs(saved) do
				local p = Player(s.id)
				if p then
					p:addHealth(BOOST)
					p:removeCondition(CONDITION_POISON)
					p:removeCondition(CONDITION_PARALYZE)
					p:removeCondition(CONDITION_FIRE)
					p:removeCondition(CONDITION_ENERGY)
					p:removeCondition(CONDITION_CURSED)
				end
			end
			for _, id in ipairs(made) do
				local m = Monster(id)
				if m and m ~= boss then
					m:addHealth(m:getMaxHealth())
				end
			end
		end
		-- the party's attacks while a scene fights: hits with each vocation's look (small damage, nothing dies)
		local function attacks(target)
			if not fighting or not target or not Monster(target:getId()) then
				return
			end
			local tpos = target:getPosition()
			for i, s in ipairs(saved) do
				local p = Player(s.id)
				if p then
					local ppos = p:getPosition()
					if i == 1 then
						doTargetCombatHealth(p:getId(), target, COMBAT_PHYSICALDAMAGE, -80, -160, CONST_ME_DRAWBLOOD)
					elseif i == 2 then
						ppos:sendDistanceEffect(tpos, CONST_ANI_ARROW)
						doTargetCombatHealth(p:getId(), target, COMBAT_PHYSICALDAMAGE, -60, -140, CONST_ME_DRAWBLOOD)
					elseif i == 3 then
						ppos:sendDistanceEffect(tpos, CONST_ANI_FIRE)
						doTargetCombatHealth(p:getId(), target, COMBAT_FIREDAMAGE, -90, -170, CONST_ME_FIREAREA)
					else
						ppos:sendDistanceEffect(tpos, CONST_ANI_SMALLHOLY)
						doTargetCombatHealth(p:getId(), target, COMBAT_HOLYDAMAGE, -70, -150, CONST_ME_HOLYDAMAGE)
					end
				end
			end
			heal()
		end
		local function place(list, wants, faceTo)
			local taken = {}
			for i, p in ipairs(list) do
				local pos = free(wants[i], taken)
				if pos then
					p:teleportTo(pos)
					if faceTo then
						local d = p:getPosition()
						if math.abs(faceTo.x - d.x) >= math.abs(faceTo.y - d.y) then
							p:setDirection(faceTo.x > d.x and DIRECTION_EAST or DIRECTION_WEST)
						else
							p:setDirection(faceTo.y > d.y and DIRECTION_SOUTH or DIRECTION_NORTH)
						end
					end
				end
			end
		end
		local function create(name, want, taken)
			local pos = free(want, taken)
			local m = pos and Game.createMonster(name, pos, false, true)
			if m then
				made[#made + 1] = m:getId()
			end
			return m
		end
		local function clearMade()
			fighting = false
			for _, id in ipairs(made) do
				local m = Monster(id)
				if m then
					m:remove()
				end
			end
			made = {}
		end
		local n = 0
		local function view(name, cam, light)
			n = n + 1
			t.log(string.format("VIEW %d %s %d,%d,%d %d", n, name, cam.x, cam.y, cam.z, light))
		end

		local W2 = A.POS.wings[2]
		local function wing(sq)
			return Position(W2.x + sq[1], W2.y + sq[2], W2.z)
		end
		local scenes = {
			-- 1. Suhayla in her study with the telescope on her gallery (C2's list: her picture waited for her NPC);
			-- first, so no line said in another scene shows on it
			function(t)
				local cam = Position(33222, 32398, 5)
				local suhayla = Npc("Suhayla")
				local at = suhayla and suhayla:getPosition() or A.POS.suhayla or Position(33221, 32400, 5)
				place({ Player(saved[1].id) }, { cam })
				Player(saved[1].id):setDirection(DIRECTION_SOUTH) -- a still (facing east would take a burst)
				place({ Player(saved[2].id) }, { Position(at.x - 1, at.y, at.z) }, at)
				view("staged_suhayla", Player(saved[1].id):getPosition(), 8)
				return STEP
			end,
			-- 2. the hunt: the gallery of the four moons
			function(t)
				local cam = Position(33097, 33083, 11)
				local front = Position(33097, 33080, 11)
				place(members, { cam, Position(33095, 33083, 11), Position(33099, 33084, 11), Position(33096, 33085, 11) }, front)
				local taken = {}
				local pack = {
					create("moonbound werehyaena", Position(33096, 33080, 11), taken),
					create("moonbound werehyaena", Position(33099, 33081, 11), taken),
					create("moonbound shaman", Position(33097, 33079, 11), taken),
					create("phase keeper", Position(33100, 33079, 11), taken),
				}
				fighting = true
				local function round()
					if not fighting then
						return
					end
					for _, m in ipairs(pack) do
						if m and Monster(m:getId()) then
							attacks(m)
						end
					end
					addEvent(round, 900)
				end
				round()
				view("staged_hunt", Player(saved[1].id):getPosition(), 8)
				return STEP + 1500
			end,
			function(t)
				clearMade()
				heal()
				return 300
			end,
			-- 3. the moon's road in wing 2, unsolved; a player turns mirror e (the burst for the GIF)
			function(t)
				local state = A.wings[2]
				for letter, sq in pairs(A.WING.mirrors) do
					local m = A.itemsOn(wing(sq), { A.ITEM.MIRROR_BACKSLASH, A.ITEM.MIRROR_SLASH })[1]
					local want = (letter == "b" or letter == "d") and "\\" or A.WING.start[letter]
					if m and A.MIRROR_SETTING[m:getId()] ~= want then
						m:transform(A.MIRROR_ID[want])
						m:setActionId(A.AID.MIRROR)
					end
				end
				local cam = wing({ 12, 6 })
				place(members, { cam, wing({ 12, 8 }), wing({ 9, 6 }), wing({ 10, 4 }) }, wing({ 13, 8 }))
				local turner = Player(saved[2].id)
				if turner then
					turner:setDirection(DIRECTION_EAST)
				end
				state.team = {}
				for _, s in ipairs(saved) do
					local p = Player(s.id)
					if p then
						state.team[p:getGuid()] = true
					end
				end
				-- (the reliefs count as announced: the game's centre message would cover the party)
				state.announced = {}
				for _, phase in ipairs(A.PHASES) do
					state.announced[phase] = true
				end
				A.wingRetrace(2, false)
				A.roadStart()
				t.check(state.trace and state.trace.result ~= "seal", "the road in wing 2 is not solved (it ends at a " .. tostring(state.trace and state.trace.result) .. ")")
				view("staged_road", Player(saved[1].id):getPosition(), 8)
				return STEP
			end,
			function(t)
				-- the burst: the camera faces east (the client starts its frames 1.8 s later and takes them for 4.5 s); the mirror turns in the middle of them
				local cam = Player(saved[1].id)
				cam:teleportTo(wing({ 12, 5 }))
				cam:setDirection(DIRECTION_EAST)
				view("staged_road_turn", cam:getPosition(), 8)
				addEvent(function()
					local turner = Player(saved[2].id)
					local m = A.itemsOn(wing(A.WING.mirrors.e), { A.ITEM.MIRROR_BACKSLASH, A.ITEM.MIRROR_SLASH })[1]
					if turner and m then
						A.onMirror(turner, m)
						t.check(A.wings[2].trace.result ~= "seal", "after the turn the road is still unsolved (" .. tostring(A.wings[2].trace.result) .. ")")
					end
				end, 3500)
				return BURST
			end,
			function(t)
				A.wings[2].team = nil
				A.wingReset(2)
				return 300
			end,
			-- 4. the lectern and Antirra's echo
			function(t)
				-- (the camera two squares from the lectern: the echo behind it stays well inside the picture)
				local cam = Position(33081, 33102, 12)
				place(members, { cam, Position(33080, 33101, 12), Position(33082, 33101, 12), Position(33083, 33102, 12) }, A.POS.lectern)
				addEvent(function()
					A.showEcho()
				end, 400)
				view("staged_lectern", Player(saved[1].id):getPosition(), 8)
				return STEP + 2500
			end,
			-- 5. the binding circle: Antirra, her pack and her beams
			function(t)
				local real = A.isFullMoon
				A.isFullMoon = function()
					return false
				end
				A.bossStart()
				A.isFullMoon = real
				boss = A.fight and Monster(A.fight.bossId)
				if boss then
					made[#made + 1] = boss:getId()
				end
				-- the team right beside her (she has no reason to leave her mosaic) first; the camera comes in later (her opening lines are said before it arrives, and
				-- its one move is the shot)
				place({ Player(saved[2].id), Player(saved[3].id), Player(saved[4].id) }, { Position(33053, 33106, 12), Position(33055, 33106, 12), Position(33054, 33107, 12) }, A.POS.boss)
				if boss then
					A.callPack(boss)
					for id in pairs(A.fight.adds) do
						made[#made + 1] = id
					end
					A.setCircleMirror(2, false)
				end
				fighting = true
				local function round()
					if not fighting or not boss or not Monster(boss:getId()) then
						return
					end
					attacks(boss)
					addEvent(round, 900)
				end
				round()
				return 5500
			end,
			function(t)
				local cam = Player(saved[1].id)
				place({ cam }, { Position(33054, 33103, 12) }, A.POS.boss)
				cam:setDirection(DIRECTION_SOUTH) -- a still (facing east would take a burst)
				view("staged_boss", cam:getPosition(), 8)
				return STEP + 2500
			end,
		}

		local cleaned = false
		local function cleanUp(t)
			if cleaned then
				return
			end
			cleaned = true
			fighting = false
			if boss and Monster(boss:getId()) then
				boss:remove()
			end
			A.bossClear()
			clearMade()
			if A.wings[2].team then
				A.wings[2].team = nil
				A.wingReset(2)
			end
			if A.echoId and Monster(A.echoId) then
				Monster(A.echoId):remove()
			end
			for i, s in ipairs(saved) do
				local p = Player(s.id)
				if p then
					p:removeCondition(CONDITION_LIGHT)
					p:removeCondition(CONDITION_INFIGHT)
					p:setOutfit(s.outfit)
					p:setMaxHealth(s.maxHealth)
					p:addHealth(s.maxHealth)
					if p:getSkillLevel(SKILL_SHIELD) ~= s.shield[1] or p:getSkillTries(SKILL_SHIELD) ~= s.shield[2] then
						p:setSkillLevel(SKILL_SHIELD, s.shield[1], s.shield[2])
					end
					p:teleportTo(s.pos)
				end
			end
			local back = 0
			for _, s in ipairs(saved) do
				local p = Player(s.id)
				back = back + ((p and p:getPosition() == s.pos and p:getMaxHealth() == s.maxHealth) and 1 or 0)
			end
			t.check(back == #saved, "the party back home with its own outfits and health (" .. back .. "/" .. #saved .. ")")
			t.log("TOUR DONE")
			local cam = Player(saved[1].id)
			if cam then
				cam:remove() -- logged out and saved (the runner closes the client)
			end
			t.done()
		end
		addEvent(function()
			if not cleaned then
				cleanUp(t)
			end
		end, 120000)
		local i = 0
		local function step(t)
			i = i + 1
			if cleaned then
				return
			end
			if i > #scenes or not Player(saved[1].id) then
				return cleanUp(t)
			end
			local ok, wait = pcall(scenes[i], t)
			if not ok then
				t.check(false, "scene " .. i .. ": " .. tostring(wait))
				wait = 500
			end
			t.after(wait or STEP, step)
		end
		-- the client needs a moment in the world before the first view
		t.after(3000, step)
	end
	start(t)
end
