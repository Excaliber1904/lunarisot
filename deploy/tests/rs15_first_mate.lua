-- The First Mate (P0-G2, quest lane 1, 2026-10-14; truth sheet deploy/quests/truth/roshamuul-quest.md;
-- lib/quests/roshamuul_firstmate.lua, scripts/quests/roshamuul_quest/actions_firstmate.lua, the fishing rod's
-- scripts/actions/other/fishing.lua, the pick's onUsePick in scripts/lib/register_actions.lua, the cave in
-- world/custom/real-roshamuul.otbm, the Quest Log's catalog 061_roshamuul_lower.lua): Bot Tester 1 on a quiet square;
-- the rod, the pick, the skeleton and the pages called with the real map items, as the engine calls them; the dice
-- fixed (RSU.withDice); the bot's moves stubbed (Guzzlemaw Valley has creatures).
-- The runner reads the run line below from the header's first 25 lines:
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 60 rs15_first_mate
-- (a word in quotes must not begin the next line: the runner would read it as a second test)
-- The map: the eleven bottles on their squares, the dig square, the cave (closed, the ladder under the dig spot, Han's
-- skeleton with unique id 41220, the quill's 41223). Fishing: a miss (only the cast), a letter (its word, the Quest Log's
-- Lower Roshamuul entry started), the same bottle again (nothing new), all eleven (the closing message). The pick: before
-- all eleven nothing, after them down into the cave. Han: no room for the pages, the pages and Nevermending Story, empty
-- again, a page read (its text, not writable), a player without the eleven (empty). The Quest Log: the three Lower
-- Roshamuul missions' texts with Sandomo's counts and Never Surrender; a counted deed starts the entry.
-- Puts back: every P0-G2 storage, Sandomo's counters, the pages, the pick, Nevermending Story, the hooks, the bot's
-- place.
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local RSU = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rsu_lib.lua")
local K = RSU.K
local PAGE, PICK = 9171, 3456
local SANDOMO = { "Roshamuul_Mortar_Thrown", "Roshamuul_Killed_Frazzlemaws", "Roshamuul_Killed_Silencers", "Roshamuul_Horns_Blown", "Roshamuul_Shrines_Desecrated", "Roshamuul_Silencers_Lured", "Roshamuul_Killed_Sights" }
local NO_TARGET = { uid = 0, itemid = 0, actionid = 0, type = 0 }

local saved, handlers

local function act(label, fn)
	return { label = label, act = fn }
end

local function is(t, bot, key, want, label)
	local got = bot:getStorageValue(key)
	t.check(got == want, string.format("%s: %s (want %s)", label, tostring(got), tostring(want)))
end

local function itemAt(pos, id)
	local tile = Tile(pos)
	return tile and tile:getItemById(id)
end

local function parse(k)
	local x, y, z = k:match("(%d+),(%d+),(%d+)")
	return Position(tonumber(x), tonumber(y), tonumber(z))
end

-- the bot's messages while fn runs (all of them)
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
	return said
end

-- the bot's moves stubbed (teleportTo records, getPosition answers the record)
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

-- the rod on a bottle with the dice on `face`: the handler's answer, the messages
local function fish(bot, pos, face)
	local bottle = itemAt(pos, 20168)
	local rod = bot:getItemById(3483, true)
	local answer, said
	RSU.withDice(face, function()
		said = heard(bot, function()
			answer = bottle and rod and handlers.rod.onUse(bot, rod, bot:getPosition(), bottle, pos, false)
		end)
	end)
	return answer, said
end

-- the squares walked from `from` in eight directions: the first outside `box`, the count
local function walk(from, box)
	local function key(p)
		return p.x .. "," .. p.y
	end
	local seen, queue, count, outside = { [key(from)] = true }, { from }, 0, nil
	while #queue > 0 and count < 400 do
		local p = table.remove(queue, 1)
		count = count + 1
		if not outside and (p.x < box.from.x or p.x > box.to.x or p.y < box.from.y or p.y > box.to.y) then
			outside = p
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
	return outside, count
end

return function(t)
	QW.run(t, {
		setup = function(t, bot)
			saved = { keys = RSU.saveKeys(bot), counters = {}, pages = bot:getItemCount(PAGE), picks = bot:getItemCount(PICK), rods = bot:getItemCount(3483), had = bot:hasAchievement("Nevermending Story") }
			for _, name in ipairs(SANDOMO) do
				saved.counters[name] = bot:getStorageValue(K[name])
			end
			local F = Roshamuul and Roshamuul.FirstMate
			t.check(F ~= nil and F.fish ~= nil and Roshamuul.lowerLog ~= nil, "The First Mate's library is loaded")
			handlers = { rod = t.capture("data-otservbr-global/scripts/actions/other/fishing.lua")[1] }
			local captured = t.capture("data-otservbr-global/scripts/quests/roshamuul_quest/actions_firstmate.lua")
			handlers.han, handlers.page = captured[1], captured[2]
			t.check(handlers.rod and handlers.han and handlers.page and handlers.han.calls[1][1] == "uid" and handlers.han.calls[1][2] == 41220 and handlers.page.calls[1][2] == 41221 and handlers.page.calls[1][3] == 41222, "the registrations: the rod, Han by unique id 41220, the pages by action ids 41221 and 41222")
			-- the map, as the startup and the cave's map file left it
			local bottles = 0
			for k in pairs(F.BOTTLES) do
				bottles = bottles + (itemAt(parse(k), 20168) and 1 or 0)
			end
			t.check(bottles == 11, "a message in a bottle on each of the eleven squares (" .. bottles .. ")")
			local dig = Tile(F.DIG)
			t.check(dig ~= nil and dig:getGround() ~= nil and not dig:hasFlag(TILESTATE_BLOCKSOLID), "the dig square between the three stones")
			t.check(itemAt(F.CAVE_ARRIVAL, 1948) ~= nil, "the cave's ladder under the dig spot")
			local han = QW.itemByUid(Position(33683, 32509, 8), F.HAN_UID)
			t.check(han ~= nil and han:getId() == 28517, "Han's skeleton with unique id 41220")
			t.check(QW.itemByUid(Position(33682, 32510, 8), 41223) ~= nil, "the quill in its ink with unique id 41223 (cannot be taken)")
			local outside, count = walk(F.CAVE_ARRIVAL, F.CAVE_BOX)
			t.check(outside == nil and count > 30, string.format("the cave: %d squares, none outside it (%s)", count, outside and outside:toString() or "none"))
			RSU.clearKeys(bot)
			for _, name in ipairs(SANDOMO) do
				bot:setStorageValue(K[name], -1)
			end
			if saved.had then
				bot:removeAchievement("Nevermending Story")
			end
			if saved.rods == 0 then
				bot:addItem(3483, 1)
			end
			bot:addItem(PICK, 1)
			local spot = RSU.quietSpot(Position(33194, 32853, 8))
			if spot then
				bot:teleportTo(spot)
			end
		end,
		finish = function(t, bot)
			RSU.restoreKeys(bot, saved.keys)
			for _, name in ipairs(SANDOMO) do
				bot:setStorageValue(K[name], saved.counters[name])
			end
			for id, before in pairs({ [PAGE] = saved.pages, [PICK] = saved.picks, [3483] = saved.rods }) do
				local n = bot:getItemCount(id)
				if n > before then
					bot:removeItem(id, n - before)
				end
			end
			local has = bot:hasAchievement("Nevermending Story")
			if has and not saved.had then
				bot:removeAchievement("Nevermending Story")
			elseif saved.had and not has then
				bot:addAchievement("Nevermending Story", false)
			end
		end,
		steps = {
			act("the bottles", function(t, bot)
				local F = Roshamuul.FirstMate
				local three = parse("33497,32567,7")
				local answer, said = fish(bot, three, 90)
				t.check(answer == true and #said == 1 and said[1] == F.LINES.cast, "a miss: only \"" .. tostring(said[1]) .. "\"")
				is(t, bot, K.FirstMateBottles, -1, "nothing found")
				answer, said = fish(bot, three, 10)
				t.check(answer == true and said[2] == "You find a letter inside the bottle. It says: 'Three'", "a catch: \"" .. tostring(said[2]) .. "\"")
				is(t, bot, K.FirstMateBottles, 1, "'Three' found")
				is(t, bot, K.FirstMate, 1, "a message found")
				is(t, bot, K.LowerQuestline, 1, "the Quest Log's Lower Roshamuul entry")
				local name, text = RSU.mission(bot, "Roshamuul (Lower Roshamuul)", "The First Mate")
				t.check(name == "The First Mate" and tostring(text):find("Found: 1/11.", 1, true) ~= nil, "the Quest Log: " .. tostring(name) .. ": " .. tostring(text))
				answer, said = fish(bot, three, 10)
				t.check(answer == true and said[2] ~= nil and bot:getStorageValue(K.FirstMateBottles) == 1, "the same bottle again: its letter, nothing new")
				local last
				for k, b in pairs(F.BOTTLES) do
					if b.word ~= "Three" then
						_, last = fish(bot, parse(k), 10)
					end
				end
				is(t, bot, K.FirstMateBottles, 2047, "all eleven found")
				is(t, bot, K.FirstMate, 2, "all eleven")
				t.check(last and last[#last] == F.LINES.all, "the last one: \"" .. tostring(last and last[#last]) .. "\"")
				name, text = RSU.mission(bot, "Roshamuul (Lower Roshamuul)", "The First Mate")
				t.check(tostring(text):find("all eleven", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
				-- the rod on plain water still fishes as before (the hook leaves it alone): no bottle message, an answer
				local water = Position(33498, 32469, 7)
				local waterTile = Tile(water)
				local rod = bot:getItemById(3483, true)
				local plain
				said = heard(bot, function()
					RSU.withDice(90, function()
						plain = waterTile and rod and handlers.rod.onUse(bot, rod, bot:getPosition(), waterTile:getGround(), water, false)
					end)
				end)
				t.check(plain == true and #said == 0, "the rod on water beside a bottle: plain fishing (" .. tostring(plain) .. ", " .. #said .. " message)")
			end),
			act("the dig spot and the cave", function(t, bot)
				local F = Roshamuul.FirstMate
				local pick = bot:getItemById(PICK, true)
				local ground = Tile(F.DIG):getGround()
				virtually(bot, function(where)
					local start = Position(where.pos.x, where.pos.y, where.pos.z)
					bot:setStorageValue(K.FirstMate, 1)
					pcall(onUsePick, bot, pick, start, ground, F.DIG, false)
					t.check(where.pos == start, "ten of eleven: the pick opens nothing")
					bot:setStorageValue(K.FirstMate, 2)
					t.check(onUsePick(bot, pick, start, ground, F.DIG, false) == true and where.pos == F.CAVE_ARRIVAL, "all eleven: down into the cave")
					local elsewhere = Position(F.DIG.x + 1, F.DIG.y, F.DIG.z)
					where.pos = start
					pcall(onUsePick, bot, pick, start, Tile(elsewhere):getGround(), elsewhere, false)
					t.check(where.pos == start, "the square beside it: nothing")
				end)
			end),
			act("Han and his pages", function(t, bot)
				local F = Roshamuul.FirstMate
				local han = QW.itemByUid(Position(33683, 32509, 8), F.HAN_UID)
				-- no room for the pages: nothing given
				local realRoom = Roshamuul.room
				local botId = bot:getId()
				Roshamuul.room = function(player, id, count)
					if player:getId() == botId and id == PAGE then
						return false, RETURNVALUE_NOTENOUGHROOM
					end
					return realRoom(player, id, count)
				end
				local ok, said = pcall(heard, bot, function()
					handlers.han.onUse(bot, han, han:getPosition(), NO_TARGET, han:getPosition(), false)
				end)
				Roshamuul.room = realRoom
				t.check(ok and said[#said] == "You have found two pages of scribblings, but you have no room to take it." and bot:getItemCount(PAGE) == saved.pages and not bot:hasAchievement("Nevermending Story"), "no room: nothing (" .. tostring(ok and said[#said]) .. ")")
				said = heard(bot, function()
					handlers.han.onUse(bot, han, han:getPosition(), NO_TARGET, han:getPosition(), false)
				end)
				t.check(said[#said] == "You have found two pages of scribblings." and bot:getItemCount(PAGE) == saved.pages + 2, "the pages: \"" .. tostring(said[#said]) .. "\"")
				t.check(bot:hasAchievement("Nevermending Story"), "Nevermending Story")
				is(t, bot, K.FirstMate, 3, "the first mate found")
				said = heard(bot, function()
					handlers.han.onUse(bot, han, han:getPosition(), NO_TARGET, han:getPosition(), false)
				end)
				t.check(said[#said] == "The skeleton is empty." and bot:getItemCount(PAGE) == saved.pages + 2, "again: \"" .. tostring(said[#said]) .. "\"")
				-- a page read: its text, not writable
				local page
				for _, p in ipairs(bot:getSlotItem(CONST_SLOT_BACKPACK):getItems(true)) do
					if p:getId() == PAGE and p:getActionId() == 41221 then
						page = p
					end
				end
				local shown = {}
				local rawShow = rawget(Player, "showTextDialog")
				rawset(Player, "showTextDialog", function(self, item, text, canWrite)
					shown = { item = item, text = text, canWrite = canWrite }
					return true
				end)
				local okRead, answer = pcall(function()
					return page and handlers.page.onUse(bot, page, page:getPosition(), NO_TARGET, page:getPosition(), false)
				end)
				rawset(Player, "showTextDialog", rawShow)
				t.check(okRead and answer == true and shown.text == F.PAGES[1] and shown.canWrite == false, "page 1 read: its text, not writable")
				t.check(page ~= nil and page:getAttribute(ITEM_ATTRIBUTE_DESCRIPTION) == "<page 1 of some scribblings>", "its look names it")
				local name = RSU.mission(bot, "Roshamuul (Lower Roshamuul)", "The First Mate")
				t.check(name == "The First Mate (completed)", "the Quest Log: " .. tostring(name))
				-- a player who never found the eleven (a gamemaster's visit): empty
				bot:setStorageValue(K.FirstMate, 1)
				said = heard(bot, function()
					handlers.han.onUse(bot, han, han:getPosition(), NO_TARGET, han:getPosition(), false)
				end)
				t.check(said[#said] == "The skeleton is empty." and bot:getItemCount(PAGE) == saved.pages + 2, "without the eleven: empty")
			end),
			act("the Quest Log's Lower Roshamuul", function(t, bot)
				RSU.clearKeys(bot)
				Roshamuul.addCount(bot, "Roshamuul_Horns_Blown")
				is(t, bot, K.LowerQuestline, 1, "a counted deed starts the entry")
				Roshamuul.addCount(bot, "Roshamuul_Mortar_Thrown")
				Roshamuul.addCount(bot, "Roshamuul_Killed_Sights")
				local name, text = RSU.mission(bot, "Roshamuul (Lower Roshamuul)", "The Giant Traverse")
				t.check(name == "The Giant Traverse" and tostring(text):find("1 mortar, 0 frazzlemaws, 0 silencers", 1, true) ~= nil, "The Giant Traverse: " .. tostring(text))
				name, text = RSU.mission(bot, "Roshamuul (Lower Roshamuul)", "The Walls of Roshamuul")
				t.check(name == "The Walls of Roshamuul" and tostring(text):find("1 horns, 0 shrines, 0 silencers, 1 Sights of Surrender", 1, true) ~= nil and tostring(text):find("Never Surrender: ", 1, true) ~= nil, "The Walls of Roshamuul: " .. tostring(text))
			end),
		},
	})
end
