-- run.ps1 -Bots 1 -Seconds 40 p0e2_tombs
-- P0-E2 (2026-10-05), Part A: The Ancient Tombs as the sources describe them (lib/quests/the_ancient_tombs.lua, the truth
-- sheet deploy/quests/truth/the-ancient-tombs.md). Bot Tester 1 is never moved: every teleport a handler makes is
-- recorded, not done.
-- 1. The startup map fixes: Omruc's treasure room exit to his own tomb (33025,32868,8), Dipthrah's eight right doors
--    open like the others (no locked 1653), every riddle sign has a word (the poem's beside the right doors, ours beside
--    the wrong ones), Rahemos' door is a quest door keyed to RahemosHatsDoor, the poem book has its action id.
-- 2. Dipthrah's riddle walked: right doors in order count, a wrong door or a skipped wall starts over, going back through
--    passed doors changes nothing; Poet Laureate at the first door with the poem read and Kissing a Pig's mission 3 done
--    (stubbed: that quest is P2-B3), not without the poem; reading the poem marks the reader and still opens the book.
-- 3. Dipthrah's eleven levers: ten keep the teleport shut; one fall-back 20 minutes (here 2 s) after the LAST pull.
-- 4. The mark of the cobra: another poison is no mark; the tile's poison is, until it expires or the poison is cured.
-- 5. Rahemos' door: the carrot gives its finder the key, the quest door opens for them and the closing door lets them
--    through; a player without the carrot is sent back.
-- 6. The invisible mazes: a wall refuses the step without an effect and refuses items.
-- 7. The Helmet of the Ancients: a small ruby on it or it on a small ruby enchants it and gives Hidden Powers; a
--    sapphire with a ruby in the backpack does not; a ruby laid on the helmet table does not.
-- 8. The Quest Log texts changed (Dipthrah's name and steps 2-3, Morguthis' step 1); the Deathslicer's attacks.
-- Puts back: storages, KV, achievements, conditions, items, levers, doors, the lib's settings.
local S = Storage.Quest.U7_4.TheAncientTombs
local T = TheAncientTombs
local TABLE_POS = Position(33198, 32876, 11) -- the helmet table (aid 40040)
local HAT_DOOR = T.RAHEMOS_DOOR.pos

local function withoutTeleports(bot, fn)
	local real = rawget(Player, "teleportTo")
	local went = {}
	rawset(Player, "teleportTo", function(self, pos, ...)
		if self:getId() == bot:getId() then
			went[#went + 1] = Position(pos.x, pos.y, pos.z)
			return true
		end
		return (real or Creature.teleportTo)(self, pos, ...)
	end)
	local ok, err = pcall(fn)
	rawset(Player, "teleportTo", real)
	if not ok then
		error(err, 2)
	end
	return went
end

local function cancelsOf(bot, fn)
	local got = {}
	local real = rawget(Player, "sendCancelMessage")
	rawset(Player, "sendCancelMessage", function(self, msg, ...)
		if self:getId() == bot:getId() then
			got[#got + 1] = msg
		end
		return (real or Creature.sendCancelMessage)(self, msg, ...)
	end)
	local ok, err = pcall(fn)
	rawset(Player, "sendCancelMessage", real)
	if not ok then
		error(err, 2)
	end
	return got
end

local function textsOf(bot, fn)
	local got = {}
	local real = rawget(Player, "sendTextMessage")
	rawset(Player, "sendTextMessage", function(self, kind, text, ...)
		if self:getId() == bot:getId() then
			got[#got + 1] = tostring(text)
		end
		return (real or Creature.sendTextMessage)(self, kind, text, ...)
	end)
	local ok, err = pcall(fn)
	rawset(Player, "sendTextMessage", real)
	if not ok then
		error(err, 2)
	end
	return got
end

local function setLevers(room, id)
	for _, pos in ipairs(room.levers) do
		local lever = Tile(pos):getItemById(id == 2772 and 2773 or 2772)
		if lever then
			lever:transform(id)
		end
	end
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local kv = bot:kv():scoped("the-ancient-tombs")
	local keys = { S.Diprath_sign1, S.Diprath_sign2, S.Diprath_sign3, S.Diprath_sign4, S.Diprath_sign5, S.Diprath_sign6, S.Diprath_sign7, S.Diprath_sign8, S.RahemosHatsDoor, Storage.Quest.U10_70.LionsRock.Questline }
	local saved = { storages = {}, items = {}, kv = { poem = kv:get("poem-read"), mark = kv:get("cobra-mark") }, ach = {} }
	for _, key in ipairs(keys) do
		saved.storages[key] = bot:getStorageValue(key)
	end
	for _, name in ipairs({ "Poet Laureate", "Hidden Powers" }) do
		saved.ach[name] = bot:hasAchievement(name)
	end
	for _, id in ipairs({ 3029, 3030, 3229, 3230 }) do
		saved.items[id] = bot:getItemCount(id)
	end
	local kissing = T.kissingAPigPoemDone
	local fallBack = T.DIPTHRAH.fallBack
	local created = {}
	local function onTable(id)
		local item = Game.createItem(id, 1, TABLE_POS)
		created[#created + 1] = item
		return item
	end

	local function finish()
		T.kissingAPigPoemDone = kissing
		T.DIPTHRAH.fallBack = fallBack
		setLevers(T.DIPTHRAH, 2772)
		for key, value in pairs(saved.storages) do
			bot:setStorageValue(key, value)
		end
		if saved.kv.poem == nil then
			kv:remove("poem-read")
		end
		if saved.kv.mark == nil then
			kv:remove("cobra-mark")
		else
			kv:set("cobra-mark", saved.kv.mark)
		end
		for name, had in pairs(saved.ach) do
			if not had and bot:hasAchievement(name) then
				bot:removeAchievement(name)
			elseif had and not bot:hasAchievement(name) then
				bot:addAchievement(name)
			end
		end
		for _, id in ipairs({ 3229, 3230, 3030, 3029 }) do
			local item = Tile(TABLE_POS):getItemById(id)
			while item do
				item:remove()
				item = Tile(TABLE_POS):getItemById(id)
			end
		end
		for id, count in pairs(saved.items) do
			local now = bot:getItemCount(id)
			if now > count then
				bot:removeItem(id, now - count)
			end
		end
		local open = Tile(HAT_DOOR):getItemById(1663)
		if open then
			open:transform(1662)
		end
		bot:removeCondition(CONDITION_POISON)
		bot:addHealth(bot:getMaxHealth())
		local wrong = {}
		for id, count in pairs(saved.items) do
			if bot:getItemCount(id) ~= count then
				wrong[#wrong + 1] = id .. ":" .. bot:getItemCount(id)
			end
		end
		t.check(#wrong == 0, "the bot's items are as before" .. (#wrong > 0 and (": " .. table.concat(wrong, " ")) or ""))
		t.done()
	end

	local ok, err = pcall(function()
		-- 1. the startup map fixes
		local exitTile = Tile(Position(33187, 33015, 14))
		local exit = exitTile and exitTile:getItemById(1949)
		local dest = exit and Teleport(exit:getUniqueId()):getDestination()
		t.check(dest == Position(33025, 32868, 8), "Omruc's treasure room exit leads to his own tomb's entrance: " .. tostring(dest and dest:toString()))
		local D = T.DOORS
		local poemWords = { "endless", "pale-faced", "deceased", "unholy", "doomed", "righteous", "sharpened", "mortal" }
		local doorsOk, signsOk, notes = 0, 0, {}
		for i, wall in ipairs(D.walls) do
			local decoy = 0
			for _, x in ipairs(D.xs) do
				local doorTile = Tile(Position(x, wall.y, D.z))
				if doorTile and not doorTile:getItemById(D.lockedDoor) and (doorTile:getItemById(D.door) or doorTile:getItemById(D.door + 1)) then
					doorsOk = doorsOk + 1
				else
					notes[#notes + 1] = "door " .. x .. "," .. wall.y
				end
				local want
				if x == wall.x then
					want = poemWords[i]
				else
					decoy = decoy + 1
					want = wall.decoys[decoy]
				end
				local sign = Tile(Position(x + 1, wall.y, D.z)):getItemById(D.sign)
				local text = sign and sign:getAttribute(ITEM_ATTRIBUTE_TEXT) or ""
				if text == want then
					signsOk = signsOk + 1
				else
					notes[#notes + 1] = "sign " .. (x + 1) .. "," .. wall.y .. " '" .. text .. "' (want '" .. want .. "')"
				end
			end
		end
		t.check(doorsOk == 24 and signsOk == 24, string.format("Dipthrah's riddle: %d/24 doors open like the others, %d/24 signs with their word%s", doorsOk, signsOk, #notes > 0 and (": " .. table.concat(notes, "; ")) or ""))
		local door = Tile(HAT_DOOR):getItemById(1662)
		t.check(door ~= nil and door:getActionId() == S.RahemosHatsDoor, "Rahemos' door is a quest door keyed to RahemosHatsDoor (" .. tostring(door and door:getActionId()) .. ")")
		local book
		local case = Tile(T.POEM_BOOK.pos):getItemById(T.POEM_BOOK.bookcase)
		for _, item in ipairs(case and Container(case.uid):getItems() or {}) do
			if item:getId() == T.POEM_BOOK.book and item:getActionId() == T.POEM_AID then
				book = item
			end
		end
		t.check(book ~= nil, "the poem book in the Great Pyramid has its action id " .. T.POEM_AID)

		-- 2. the door riddle
		T.resetDoors(bot)
		local handler = t.capture("data-otservbr-global/scripts/quests/the_ancient_tombs/movements_dipthrah_riddle_doors.lua")[1]
		local function walk(wall, right)
			local w = D.walls[wall]
			local x = w.x
			if not right then
				x = w.x == D.xs[1] and D.xs[2] or D.xs[1]
			end
			handler.onStepIn(bot, nil, Position(x, w.y, D.z), Position(x, w.y + 1, D.z))
		end
		walk(1, false)
		t.check(T.doorsPassed(bot) == 0, "a wrong first door counts nothing")
		walk(2, true)
		t.check(T.doorsPassed(bot) == 0, "the second wall's right door first counts nothing")
		walk(1, true)
		walk(2, true)
		walk(3, true)
		t.check(T.doorsPassed(bot) == 3, "three right doors in order: 3 (" .. T.doorsPassed(bot) .. ")")
		walk(2, true)
		t.check(T.doorsPassed(bot) == 3, "back through a passed door: still 3")
		walk(4, false)
		t.check(T.doorsPassed(bot) == 0, "a wrong door starts the riddle over")
		walk(1, true)
		walk(3, true)
		t.check(T.doorsPassed(bot) == 0, "a skipped wall starts it over")
		for i = 1, 8 do
			walk(i, true)
		end
		t.check(bot:getStorageValue(S.Diprath_sign8) == 1, "all eight right doors in order: Diprath_sign8 1 (the room's teleport)")
		walk(5, true)
		t.check(T.doorsPassed(bot) == 8, "walking back through a right door keeps the riddle solved")
		T.resetDoors(bot)

		-- Poet Laureate and the poem
		if saved.ach["Poet Laureate"] then
			bot:removeAchievement("Poet Laureate")
		end
		kv:remove("poem-read")
		T.kissingAPigPoemDone = function()
			return true
		end
		walk(1, true)
		t.check(not bot:hasAchievement("Poet Laureate"), "the first door without having read the poem: no Poet Laureate")
		T.resetDoors(bot)
		local poem = t.capture("data-otservbr-global/scripts/quests/the_ancient_tombs/actions_poem_book.lua")[1]
		local result = poem.onUse(bot, book, T.POEM_BOOK.pos, nil, T.POEM_BOOK.pos, false)
		t.check(result == false and T.poemRead(bot), "reading the poem marks the reader (the action returns false: the book opens as always)")
		T.kissingAPigPoemDone = kissing
		walk(1, true)
		t.check(not bot:hasAchievement("Poet Laureate"), "the poem read but Kissing a Pig's mission 3 not done (P2-B3): no Poet Laureate")
		T.resetDoors(bot)
		T.kissingAPigPoemDone = function()
			return true
		end
		walk(1, true)
		t.check(bot:hasAchievement("Poet Laureate"), "the poem read, Kissing a Pig's mission 3 done (stubbed), the first door: Poet Laureate")
		T.kissingAPigPoemDone = kissing
		T.resetDoors(bot)

		-- 4. the mark of the cobra
		kv:remove("cobra-mark")
		local spider = Condition(CONDITION_POISON)
		spider:setParameter(CONDITION_PARAM_DELAYED, true)
		spider:addDamage(3, 2000, -1)
		bot:addCondition(spider)
		t.check(bot:getCondition(CONDITION_POISON) ~= nil and not T.cobraMarked(bot), "another poison is not the mark of the cobra")
		bot:removeCondition(CONDITION_POISON)
		local tileItem = Tile(T.COBRA_TILE):getItemById(419)
		local tile = t.capture("data-otservbr-global/scripts/quests/the_ancient_tombs/movements_enter_thalas_poison_tile.lua")[1]
		if t.check(tileItem ~= nil and tileItem:getUniqueId() == 50136, "Thalas' stone tile (uid 50136) at " .. T.COBRA_TILE:toString()) then
			tile.onStepIn(bot, tileItem, T.COBRA_TILE, Position(T.COBRA_TILE.x, T.COBRA_TILE.y + 1, T.COBRA_TILE.z))
			t.check(bot:getCondition(CONDITION_POISON) ~= nil and T.cobraMarked(bot), "the stone tile's poison is the mark")
			local pressed = Tile(T.COBRA_TILE):getItemById(420)
			if pressed then
				pressed:transform(419)
			end
			kv:set("cobra-mark", os.time() - 1)
			t.check(not T.cobraMarked(bot), "an expired mark is no mark")
			T.markCobra(bot)
			bot:removeCondition(CONDITION_POISON)
			t.check(not T.cobraMarked(bot), "a cured player bears no mark")
			kv:remove("cobra-mark")
		end

		-- 5. Rahemos' door
		bot:setStorageValue(S.RahemosHatsDoor, -1)
		local hats = t.capture("data-otservbr-global/scripts/quests/the_ancient_tombs/actions_oasis_lever_door.lua")[1]
		local leverPos = Position(33118, 32762, 14)
		local lever = Tile(leverPos):getItemById(2772)
		local realRandom = math.random
		math.random = function()
			return 1
		end
		local said = textsOf(bot, function()
			hats.onUse(bot, lever, leverPos, nil, leverPos, false)
		end)
		math.random = realRandom
		t.check(said[1] == "You found the carrot! The door is open!" and bot:getStorageValue(S.RahemosHatsDoor) == 1 and Tile(HAT_DOOR):getItemById(1662) ~= nil, "the carrot gives its finder the key; the door stays shut for the others")
		local questDoor = t.capture("data/scripts/actions/doors/quest_door.lua")[1]
		local went = withoutTeleports(bot, function()
			questDoor.onUse(bot, Tile(HAT_DOOR):getItemById(1662), HAT_DOOR, nil, HAT_DOOR, false)
		end)
		local open = Tile(HAT_DOOR):getItemById(1663)
		t.check(open ~= nil and #went == 1 and went[1] == HAT_DOOR and open:getActionId() == S.RahemosHatsDoor, "the door opens for the carrot's finder and takes them in")
		local closing = t.capture("data/scripts/movements/closing_door.lua")
		if open then
			local from = Position(HAT_DOOR.x - 1, HAT_DOOR.y, HAT_DOOR.z)
			went = withoutTeleports(bot, function()
				t.check(closing[1].onStepIn(bot, open, HAT_DOOR, from) == true, "the closing door lets the carrot's finder stand in it")
			end)
			t.check(#went == 0, "nobody is sent back")
			bot:setStorageValue(S.RahemosHatsDoor, -1)
			said = textsOf(bot, function()
				went = withoutTeleports(bot, function()
					closing[1].onStepIn(bot, open, HAT_DOOR, from)
				end)
			end)
			t.check(#went == 1 and went[1] == from and said[1] == "The door seems to be sealed against unwanted intruders.", "a player without the carrot is sent back: " .. tostring(said[1]))
			open:transform(1662)
		end
		local hatLever = Tile(leverPos):getItemById(2773)
		if hatLever then
			hatLever:transform(2772)
		end
		local carrot = Tile(Position(leverPos.x - 1, leverPos.y, leverPos.z)):getItemById(3595)
		if carrot then
			carrot:remove()
		end

		-- 6. the invisible mazes
		local maze = t.capture("data-otservbr-global/scripts/quests/the_ancient_tombs/movements_peninsula_tomb_maze.lua")
		local wall = Position(33147, 32873, 11)
		local cancels
		went = withoutTeleports(bot, function()
			cancels = cancelsOf(bot, function()
				maze[1].onStepIn(bot, Tile(wall):getGround(), wall, Position(33148, 32873, 11))
			end)
		end)
		t.check(#went == 1 and went[1] == Position(33148, 32873, 11) and cancels[1] == RETURNVALUE_NOTPOSSIBLE, "a maze wall refuses the step (\"Sorry, not possible.\")")
		local coin = bot:addItem(3031, 1)
		t.check(maze[2].playerOnMoveItem(bot, coin, 1, bot:getPosition(), wall, nil, nil) == false, "nothing can be thrown onto a maze wall")
		t.check(maze[2].playerOnMoveItem(bot, coin, 1, bot:getPosition(), Position(33148, 32873, 11), nil, nil) == true, "the way itself takes items")
		t.check(maze[2].playerOnMoveItem(bot, coin, 1, bot:getPosition(), Position(CONTAINER_POSITION, 64, 0), nil, nil) == true, "moves inside containers are not touched")
		bot:removeItem(3031, 1)

		-- 7. the Helmet of the Ancients
		local gems = t.capture("data-otservbr-global/scripts/actions/other/gems.lua")[1]
		local helmet = onTable(3229)
		local sapphire = onTable(3029)
		bot:addItem(3030, 1)
		gems.onUse(bot, sapphire, TABLE_POS, helmet, TABLE_POS, false)
		t.check(Tile(TABLE_POS):getItemById(3229) ~= nil and Tile(TABLE_POS):getItemById(3029) ~= nil, "a sapphire on the helmet (a ruby in the backpack) does nothing")
		bot:removeItem(3030, 1)
		onTable(3030)
		t.check(Tile(TABLE_POS):getItemById(3229) ~= nil and Tile(TABLE_POS):getItemById(3030) ~= nil, "a ruby laid on the helmet table does not enchant the helmet there")
		if saved.ach["Hidden Powers"] then
			bot:removeAchievement("Hidden Powers")
		end
		local ruby = Tile(TABLE_POS):getItemById(3030)
		gems.onUse(bot, ruby, TABLE_POS, helmet, TABLE_POS, false)
		t.check(Tile(TABLE_POS):getItemById(3230) ~= nil and Tile(TABLE_POS):getItemById(3030) == nil and bot:hasAchievement("Hidden Powers"), "a small ruby used on the helmet enchants it (Hidden Powers)")
		local enchanted = Tile(TABLE_POS):getItemById(3230)
		if enchanted then
			enchanted:remove()
		end
		bot:removeAchievement("Hidden Powers")
		helmet = onTable(3229)
		ruby = onTable(3030)
		local helmetAction = t.capture("data-otservbr-global/scripts/quests/the_ancient_tombs/actions_helmet_enchant.lua")[1]
		helmetAction.onUse(bot, helmet, TABLE_POS, ruby, TABLE_POS, false)
		t.check(Tile(TABLE_POS):getItemById(3230) ~= nil and Tile(TABLE_POS):getItemById(3030) == nil and bot:hasAchievement("Hidden Powers"), "the helmet used on a small ruby enchants it (Hidden Powers)")
		helmet = onTable(3229)
		t.check(helmetAction.onUse(bot, helmet, TABLE_POS, Tile(TABLE_POS):getItemById(3029), TABLE_POS, false) == false and helmet:getId() == 3229, "the helmet used on a sapphire does nothing")

		-- the Deathslicer's attacks (TibiaWiki): melee 0-500, energy berserk 200-400, red shimmering beam 100-200
		local found = {}
		for _, attack in ipairs(MonsterType("Deathslicer"):getAttackList()) do
			local a, b = attack.minCombatValue or 0, attack.maxCombatValue or 0
			found[#found + 1] = math.min(a, b) .. ".." .. math.max(a, b)
		end
		table.sort(found)
		t.check(table.concat(found, " ") == "-200..-100 -400..-200 -500..0", "the Deathslicer: melee 0-500, berserk 200-400, beam 100-200 (" .. table.concat(found, " ") .. ")")

		-- 8. the Quest Log
		local quest = Game.getQuest(Game.getQuestIdByName("The Ancient Tombs"))
		local m3, m6 = quest.missions[3], quest.missions[6]
		t.check(m3.name == "Dipthrah's Treasure" and m3.states[2] == "Now you need to walk through the right doors before accessing Dipthrah's room." and m3.states[3] == "You defeated Dipthrah and received a Damaged Helmet." and m6.states[1] == "Now you need to step into each of the seven blue flames in the maze.", "the Quest Log texts: " .. tostring(m3.name))
	end)
	if not ok then
		t.check(false, "no Lua error: " .. tostring(err))
		return finish()
	end

	-- 3. Dipthrah's eleven levers and their one fall-back (2 s here)
	local levers = t.capture("data-otservbr-global/scripts/quests/the_ancient_tombs/actions_active_teleport_switches.lua")[1]
	local function pull(i)
		local pos = T.DIPTHRAH.levers[i]
		local lever = Tile(pos):getItemById(2772) or Tile(pos):getItemById(2773)
		levers.onUse(bot, lever, pos, nil, pos, false)
	end
	ok, err = pcall(function()
		setLevers(T.DIPTHRAH, 2772)
		for i = 1, 10 do
			pull(i)
		end
		t.check(T.leversOn(T.DIPTHRAH) == 10 and not T.dipthrahOpen(), "ten of eleven levers right: Dipthrah's teleport stays shut")
		pull(11)
		t.check(T.dipthrahOpen(), "all eleven right: open")
		pull(11)
		t.check(T.leversOn(T.DIPTHRAH) == 10 and not T.dipthrahOpen(), "a lever pulled again turns back left")
		setLevers(T.DIPTHRAH, 2772)
		T.DIPTHRAH.fallBack = 2
		pull(1)
	end)
	if not ok then
		t.check(false, "no Lua error (levers): " .. tostring(err))
		return finish()
	end
	t.after(1500, function(t)
		pcall(pull, 2)
	end)
	t.after(3000, function(t)
		t.check(T.leversOn(T.DIPTHRAH) == 2, "1.5 s after the last pull (3 s after the first): both levers still right (" .. T.leversOn(T.DIPTHRAH) .. ")")
	end)
	t.after(4500, function(t)
		pcall(function()
			t.check(T.leversOn(T.DIPTHRAH) == 0, "2 s after the last pull: all of them fell back (" .. T.leversOn(T.DIPTHRAH) .. ")")
		end)
		finish()
	end)
end
