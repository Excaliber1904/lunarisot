-- The release client probe (the release build chat, 2026-10-07; the owner's D101; deploy/RELEASE-BUILD-CHAT-PROMPT.md
-- part D). Test only, never shipped: deploy\tests\release-client-run.ps1 copies it into a release Lunaris Client built
-- for the release server (deploy\tests\release-server-run.ps1), runs the client, and removes it after. It signs in the
-- test character named in a temporary creds.txt beside this file (written and deleted by the runner), checks that the
-- client's own data holds nothing of ours that is held, then:
--   mode "market": the depot's Market (a real item is found; a search per Phase Regalia set: no row; "regalia": no row of
--     our item ids) and the Cyclopedia's item list (none of our item ids; "magic sword" is found, "zenith" is not), then
--     logs out;
--   mode "hall": in the Hall of Phases, opens the protection-zone room's door, walks in, fights the nearest creature (its
--     health must drop; no held creature in sight), then walks back through the door to its square and logs out.
-- Every line it writes starts with "[relprobe]"; the last is "DONE <passed> passed, <failed> failed".
RelProbe = RelProbe or {}
local cfg
local handlers = {}
local started = false
local marketOpened = false
local tally = { pass = 0, fail = 0 }
local HELD_CREATURES = { ['moonbound werehyaena'] = true, ['moonbound shaman'] = true, ['phase keeper'] = true, ['moonwailer'] = true,
	['bound werehyaena'] = true, ["antirra's echo"] = true, ['antirra grayhound'] = true }
local LOCKER = { x = 32352, y = 32225, z = 7 } -- the Thais depot booth's locker (deep_game.lua, s2probe use the same)

local function log(s)
	g_logger.info('[relprobe] ' .. tostring(s))
end
local function check(ok, what)
	if ok then
		tally.pass = tally.pass + 1
	else
		tally.fail = tally.fail + 1
	end
	log((ok and 'PASS ' or 'FAIL ') .. what)
	return ok
end
local function shot(name)
	local ok, err = pcall(g_app.doScreenshot, 'rel_' .. name .. '.png')
	log('picture rel_' .. name .. '.png ' .. (ok and 'taken' or tostring(err)))
end
local function after(ms, fn)
	scheduleEvent(function()
		local ok, err = pcall(fn)
		if not ok then
			check(false, 'a step raised: ' .. tostring(err))
			RelProbe.finish()
		end
	end, ms)
end

function RelProbe.finish()
	if RelProbe.finished then
		return
	end
	RelProbe.finished = true
	log(string.format('DONE %d passed, %d failed', tally.pass, tally.fail))
	after(1000, function()
		if modules.game_market and modules.game_market.hide then
			pcall(modules.game_market.hide)
		end
		g_game.safeLogout()
	end)
end

-- the client's own data: no object, outfit or effect of ours (the release's client files are CipSoft's). It walks each
-- category's whole list: g_things.getThingType on an id past the list's end logs an [error] for each id.
local function checkThings()
	local ours = {}
	for _, r in ipairs({ { ThingCategoryItem, 64000, 64998, 'object' }, { ThingCategoryCreature, 4000, 4998, 'outfit' }, { ThingCategoryEffect, 1000, 1098, 'effect' } }) do
		local n = 0
		for _, tt in ipairs(g_things.getThingTypes(r[1]) or {}) do
			local id = tt and tt:getId() or 0 -- (an unused slot is the null type, id 0)
			if id ~= 0 then
				n = n + 1
			end
			if id >= r[2] and id <= r[3] then
				ours[#ours + 1] = r[4] .. ' ' .. id
			end
		end
		log(string.format('%s list: %d known', r[4], n))
	end
	check(#ours == 0, 'the client\'s data holds no object, outfit or effect of ours (' .. table.concat(ours, ', ') .. ')')
	local market = 0
	for _, tt in pairs(g_things.findThingTypeByAttr(ThingAttrMarket, ThingCategoryItem) or {}) do
		if tt:getId() >= 64000 and tt:getId() <= 64998 then
			market = market + 1
		end
	end
	check(market == 0, 'the client\'s Market list has no item of ours (' .. market .. ')')
end

-- ---- mode market ----
-- each entry: a name to search and what is expected: 'found' (a real item: the search works), 'none' (no row at all) or
-- 'notours' ("regalia" is also in CipSoft's item names: there only none of ours)
local function searchMarket(list)
	local entry = table.remove(list, 1)
	if not entry then
		return RelProbe.openCyclopedia()
	end
	local name, expect = entry[1], entry[2]
	local w = modules.game_market.marketWindow
	local field = w:recursiveGetChildById('searchText')
	field:setText(name)
	pcall(modules.game_market.onSearchItem, field)
	after(1500, function()
		local itemList = w:recursiveGetChildById('itemList')
		local rows, ours = 0, 0
		for _, row in ipairs(itemList and itemList:getChildren() or {}) do
			local item = row:recursiveGetChildById('item')
			local id = item and item.getItemId and item:getItemId() or 0
			if id ~= 0 then
				rows = rows + 1
			end
			if id >= 64000 and id <= 64998 then
				ours = ours + 1
			end
		end
		if expect == 'found' then
			check(rows > 0 and ours == 0, string.format('the Market finds "%s" (%d rows, %d of ours)', name, rows, ours))
		elseif expect == 'none' then
			check(rows == 0 and ours == 0, string.format('the Market finds nothing for "%s" (%d rows, %d of ours)', name, rows, ours))
		else
			check(ours == 0, string.format('the Market finds none of ours for "%s" (%d rows, %d of ours)', name, rows, ours))
		end
		after(500, function()
			searchMarket(list)
		end)
	end)
end

function RelProbe.openMarket()
	local tile = g_map.getTile(LOCKER)
	local locker = tile and tile:getTopUseThing()
	if not check(locker ~= nil, 'the depot locker is in sight') then
		return RelProbe.finish()
	end
	g_game.use(locker)
	after(2500, function()
		local market
		for _, container in pairs(g_game.getContainers()) do
			for _, item in ipairs(container:getItems()) do
				if item:getId() == 12903 then
					market = item
				end
			end
		end
		if not check(market ~= nil, 'the locker shows its Market') then
			return RelProbe.finish()
		end
		g_game.use(market)
		after(6000, function()
			if not marketOpened then
				check(false, 'the Market opened (no onMarketEnter in 6 s)')
				return RelProbe.finish()
			end
		end)
	end)
end

handlers.onMarketEnter = function()
	if marketOpened or not cfg or cfg.mode ~= 'market' then
		return
	end
	marketOpened = true
	check(true, 'the Market opened')
	after(2500, function()
		shot('market')
		searchMarket({ { 'magic sword', 'found' }, { 'zenith', 'none' }, { 'ascendant', 'none' }, { 'moonless', 'none' }, { 'waning', 'none' },
			{ 'meridian', 'none' }, { 'regalia', 'notours' } })
	end)
end

function RelProbe.openCyclopedia()
	if modules.game_market and modules.game_market.hide then
		pcall(modules.game_market.hide)
	end
	-- game_cyclopedia is sandboxed: its Cyclopedia table lives in the module's environment, its item list widget is
	-- reached through the window (the tab keeps its UI table local)
	local mod = modules.game_cyclopedia
	local Cyclopedia = mod and mod.Cyclopedia
	local opened = Cyclopedia and Cyclopedia.openTab and Cyclopedia.openTab('items')
	if not check(opened == true, 'the Cyclopedia opens on its items') then
		return RelProbe.finish()
	end
	after(2500, function()
		local all = Cyclopedia.AllItemList or {}
		local n, ours = 0, 0
		for _, data in pairs(all) do
			n = n + 1
			local id = data.getId and data:getId() or 0
			if id >= 64000 and id <= 64998 then
				ours = ours + 1
			end
		end
		check(n > 0 and ours == 0, string.format('the Cyclopedia\'s item list holds %d items, none of ours (%d)', n, ours))
		local function rows()
			local window = mod.controllerCyclopedia and mod.controllerCyclopedia.ui
			local base = window and window:recursiveGetChildById('ItemListBase')
			local list = base and base:getChildById('List')
			return list and list:getChildCount() or -1
		end
		-- a real item first, so a search that shows nothing at all can't pass the second check
		Cyclopedia.ItemSearch('magic sword', false)
		after(1000, function()
			local real = rows()
			check(real > 0, 'the Cyclopedia finds "magic sword" (' .. real .. ' rows)')
			Cyclopedia.ItemSearch('zenith', false)
			after(1000, function()
				local none = rows()
				check(none == 0, 'the Cyclopedia finds nothing for "zenith" (' .. none .. ' rows)')
				shot('cyclopedia')
				pcall(mod.hide)
				RelProbe.finish()
			end)
		end)
	end)
end

-- ---- mode hall ----
local function monstersInSight()
	local out = {}
	local player = g_game.getLocalPlayer()
	for _, c in ipairs(g_map.getSpectators(player:getPosition(), false)) do
		if c:isMonster() then
			out[#out + 1] = c
		end
	end
	return out
end

-- a player's own healing in the Hall (its creatures come in packs): a supreme health potion from the backpack the runner
-- packs whenever health is below 70% (a potion's cooldown is 1 s), from the door out until back on the home square
local POTION = 23375
local healer = { on = false, used = 0 }
local function heal()
	if not healer.on or RelProbe.finished then
		return
	end
	local player = g_game.getLocalPlayer()
	if player and player:getHealth() > 0 and player:getHealth() < player:getMaxHealth() * 0.7 then
		g_game.useInventoryItemWith(POTION, player)
		healer.used = healer.used + 1
	end
	scheduleEvent(heal, 1050)
end

local function adjacentMonster()
	local p = g_game.getLocalPlayer():getPosition()
	for _, c in ipairs(monstersInSight()) do
		local q = c:getPosition()
		if q.z == p.z and math.max(math.abs(q.x - p.x), math.abs(q.y - p.y)) <= 1 then
			return c
		end
	end
end

-- walks to a square (autoWalk again until there, or 40 tries), then calls done(arrived); a square next to it is enough
-- unless exact; stopAtMonster: stops (done(true)) as soon as a creature stands next to the player
local function walkTo(goal, done, exact, stopAtMonster)
	local player = g_game.getLocalPlayer()
	local function step(tries)
		local p = player:getPosition()
		local d = math.max(math.abs(p.x - goal.x), math.abs(p.y - goal.y))
		if p.z == goal.z and (d == 0 or (d <= 1 and not exact)) then
			return done(true)
		end
		if stopAtMonster and adjacentMonster() then
			g_game.stop()
			return done(true)
		end
		if tries > 40 or g_game.isDead() then
			return done(false)
		end
		if not player:isAutoWalking() and not player:isWalking() then
			player:autoWalk(goal)
		end
		after(1000, function()
			step(tries + 1)
		end)
	end
	step(0)
end

-- the square beside a door on the side towards a position (the door's own row or column)
local function doorSide(door, toward)
	if toward.x ~= door.x then
		return { x = door.x + (toward.x < door.x and -1 or 1), y = door.y, z = door.z }
	end
	return { x = door.x, y = door.y + (toward.y < door.y and -1 or 1), z = door.z }
end

-- opens a closed door from the square beside it (autoWalk never opens a door; a player clicks it), then calls
-- done(open); a door that is open already is left as it is
local function openDoor(door, done)
	local tile = g_map.getTile(door)
	if tile and tile:isWalkable(true) then
		return done(true)
	end
	local thing = tile and tile:getTopUseThing()
	if not thing then
		return done(false)
	end
	g_game.use(thing)
	after(1500, function()
		local now = g_map.getTile(door)
		done(now ~= nil and now:isWalkable(true))
	end)
end

-- through a door: to the square beside it on this side, open it, then on to the far side's square
local function throughDoor(door, from, to, done)
	local near, far = doorSide(door, from), doorSide(door, to)
	local where = string.format('%d,%d,%d', door.x, door.y, door.z)
	walkTo(near, function(arrived)
		if not check(arrived, 'walked to the door at ' .. where) then
			return done(false)
		end
		openDoor(door, function(open)
			if not check(open, 'the door at ' .. where .. ' opens') then
				return done(false)
			end
			walkTo(far, function(passed)
				done(check(passed, 'went through the door at ' .. where))
			end, true)
		end)
	end, true)
end

function RelProbe.hall()
	local player = g_game.getLocalPlayer()
	local home = player:getPosition()
	log(string.format('in the Hall of Phases at %d,%d,%d (a protection-zone square), %d potions', home.x, home.y, home.z, player:getInventoryCount(POTION)))
	healer.on = true
	heal()
	-- towards the goal until there or until a creature comes up to the player (they come in packs)
	local function intoHall()
		if not cfg.goal then
			return RelProbe.fight(home)
		end
		walkTo(cfg.goal, function(arrived)
			local p = player:getPosition()
			local d = math.max(math.abs(p.x - home.x), math.abs(p.y - home.y))
			check(arrived and d >= 10, string.format('walked into the Hall towards %d,%d,%d (at %d,%d,%d, %d squares from home)', cfg.goal.x, cfg.goal.y, cfg.goal.z, p.x, p.y, p.z, d))
			RelProbe.fight(home)
		end, false, true)
	end
	-- the protection-zone room's door (hall mode's sixth line), when the goal lies past it
	if cfg.door and cfg.goal then
		return throughDoor(cfg.door, home, cfg.goal, function(ok)
			if not ok then
				return RelProbe.finish()
			end
			intoHall()
		end)
	end
	intoHall()
end

-- back to the protection-zone square (through the door again when there is one; it may have been closed meanwhile)
local function backHome(home)
	local player = g_game.getLocalPlayer()
	local function last()
		walkTo(home, function(arrived)
			local p = player:getPosition()
			check(arrived, string.format('walked back to its protection-zone square (at %d,%d,%d)', p.x, p.y, p.z))
			healer.on = false
			check(not g_game.isDead(), string.format('alive after the hunt (%d potions used, %d left)', healer.used, player:getInventoryCount(POTION)))
			RelProbe.finish()
		end, true)
	end
	if cfg.door then
		return throughDoor(cfg.door, cfg.goal or player:getPosition(), home, function(ok)
			if not ok then
				return RelProbe.finish()
			end
			last()
		end)
	end
	last()
end

function RelProbe.fight(home)
	local player = g_game.getLocalPlayer()
	local here = player:getPosition()
	local seen, held = {}, {}
	local target, best
	for _, c in ipairs(monstersInSight()) do
		local n = c:getName():lower()
		seen[#seen + 1] = c:getName()
		if HELD_CREATURES[n] then
			held[#held + 1] = n
		end
		local p = c:getPosition()
		local d = math.max(math.abs(p.x - here.x), math.abs(p.y - here.y))
		if p.z == here.z and (not best or d < best) then
			target, best = c, d
		end
	end
	check(#seen > 0, 'creatures of the Hall are in sight (' .. table.concat(seen, ', ') .. ')')
	check(#held == 0, 'no held creature in sight (' .. table.concat(held, ', ') .. ')')
	if not check(target ~= nil, 'a creature on this floor to fight') then
		return RelProbe.finish()
	end
	local startHealth = target:getHealthPercent()
	local targetId = target:getId()
	log(string.format('fighting %s (%d%%) %d squares away', target:getName(), startHealth, best))
	g_game.setChaseMode(ChaseOpponent)
	g_game.attack(target)
	-- until its health drops (or it dies), at most 15 s
	local function watch(tries)
		local now = g_map.getCreatureById(targetId)
		local hurt = (not now) or now:isDead() or now:getHealthPercent() < startHealth
		if not hurt and tries < 30 and not g_game.isDead() then
			return after(500, function()
				watch(tries + 1)
			end)
		end
		check(hurt and not g_game.isDead(), string.format('fought it: its health went down (%d%% -> %s, after %.1f s)', startHealth,
			now and (now:getHealthPercent() .. '%') or 'gone', tries * 0.5))
		shot('hall')
		g_game.cancelAttackAndFollow()
		g_game.setChaseMode(DontChase)
		if g_game.isDead() then
			return RelProbe.finish()
		end
		after(500, function()
			backHome(home)
		end)
	end
	watch(0)
end

handlers.onGameStart = function()
	if started or not cfg then
		return
	end
	started = true
	log('entered the world (mode ' .. cfg.mode .. ')')
	after(4000, function()
		checkThings()
		if cfg.mode == 'market' then
			RelProbe.openMarket()
		else
			RelProbe.hall()
		end
	end)
end

handlers.onGameEnd = function()
	if cfg and started then
		log('logged out')
	end
end

local function pickCharacter(tries)
	local screen = _G.LunarisScreen
	if screen and screen.showing and screen.showing('chars') then
		if not screen.choose(cfg.character) then
			log('FAIL character list: ' .. cfg.character .. ' not in it')
			return
		end
		after(2500, function()
			screen.find('chars', 'enterButton').onClick()
		end)
		return
	end
	if tries > 60 then
		log('FAIL character list: never shown')
		return
	end
	scheduleEvent(function()
		pickCharacter(tries + 1)
	end, 500)
end

local function atLogin(tries)
	local screen = _G.LunarisScreen
	if not (screen and screen.showing and screen.showing('login')) then
		if tries > 80 then
			log('FAIL the login screen never showed')
			return
		end
		scheduleEvent(function()
			atLogin(tries + 1)
		end, 500)
		return
	end
	screen.find('login', 'emailField'):setText(cfg.email)
	screen.find('login', 'passwordField'):setText(cfg.password)
	log('pressing Sign In')
	screen.find('login', 'loginButton').onClick()
	pickCharacter(0)
end

function RelProbe.init()
	local text = g_resources.fileExists('/relprobe/creds.txt') and g_resources.readFileContents('/relprobe/creds.txt')
	if not text then
		return
	end
	local lines = {}
	for line in text:gmatch('[^\r\n]+') do
		lines[#lines + 1] = line
	end
	cfg = { email = lines[1], password = lines[2], character = lines[3], mode = lines[4] or 'market' }
	-- hall mode: the square to walk to before the fight ("x,y,z"), near the Hall's creatures, and the closed door on the
	-- way there ("x,y,z", or nothing)
	local function position(line)
		local x, y, z = (line or ''):match('^(%d+),(%d+),(%d+)$')
		return x and { x = tonumber(x), y = tonumber(y), z = tonumber(z) } or nil
	end
	cfg.goal = position(lines[5])
	cfg.door = position(lines[6])
	connect(g_game, handlers)
	log('start')
	scheduleEvent(function()
		atLogin(0)
	end, 5000)
end

function RelProbe.terminate()
	disconnect(g_game, handlers)
end
