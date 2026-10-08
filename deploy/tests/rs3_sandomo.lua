-- Sandomo's rewards and Maun's trade words (P0-G, quest lane 1, 2026-10-07; truth sheet
-- deploy/quests/truth/roshamuul-quest.md; npc/sandomo.lua, npc/maun.lua, lib/quests/roshamuul.lua). Bot Tester 1 stands
-- beside each NPC (as n3_lib.lua puts it) and talks; its Roshamuul counters are set by the test's own steps:
--   Sandomo: no record yet; the two tallies at any time (the transcript asks "destroying" long after "gratitude"), with
--   counts (repairs: 2 mortar, 5 frazzlemaws, 3 silencers = 208 gold; destroying: 1 horn, 2 shrines, 3 lured silencers,
--   4 Sights = 310) and with nothing at all; "books" and "yes" add all of it (518) to the record and clear the seven
--   counters in one step; "record"; "trade": a word that is no number, more clusters than the record pays, a trade that
--   fits (two clusters, the record down to 318), and a thousand clusters the bot cannot carry (nothing changes); the
--   room check with stub bags first (a quiver's slots are no room for clusters);
--   Maun: "runes", "ammunition" (with his distance weapons) and "supplies" open those parts of his list, "trade" all
--   of it, each with CipSoft's line.
-- Puts back: the eight storages (the record and the seven counters), the clusters given, the shop and say hooks, the
-- bot's place and health.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 90 rs3_sandomo
local GAP = 1200
local K = { mortar = 44401, frazzlemaws = 44402, silencers = 44403, record = 44404, horns = 44407, shrines = 44408, lured = 44409, sights = 44410 }
local CLUSTER = 20062

local function beside(bot, npc)
	local p = npc:getPosition()
	for _, d in ipairs({ { 0, 1 }, { 1, 0 }, { -1, 0 }, { 0, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 }, { 0, 2 }, { 2, 0 }, { -2, 0 }, { 0, -2 } }) do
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

local function setCounters(bot, mortar, frazzlemaws, silencers, record)
	bot:setStorageValue(K.mortar, mortar)
	bot:setStorageValue(K.frazzlemaws, frazzlemaws)
	bot:setStorageValue(K.silencers, silencers)
	bot:setStorageValue(K.record, record)
end

-- the Walls' counters (Sandomo's "destroying")
local function setDestroying(bot, horns, shrines, lured, sights)
	bot:setStorageValue(K.horns, horns)
	bot:setStorageValue(K.shrines, shrines)
	bot:setStorageValue(K.lured, lured)
	bot:setStorageValue(K.sights, sights)
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId, home = bot:getId(), bot:getPosition()
	local saved = {}
	for name, k in pairs(K) do
		saved[name] = bot:getStorageValue(k)
	end
	local clustersBefore = bot:getItemCount(CLUSTER)

	-- Maun's whole list as his file registers it (the parts are checked against it)
	local maunShop = t.npcConfig("data-otservbr-global/npc/maun.lua").shop or {}
	local runes, ammunition, supplies = 0, 0, 0
	for _, offer in ipairs(maunShop) do
		local name = offer.itemName
		if name:find(" rune$") then
			runes = runes + 1
		elseif name:find("arrow") or name:find("bolt") or name:find("quiver") or name:find("spear") or name:find("star") or name == "bow" or name == "crossbow" then
			ammunition = ammunition + 1
		elseif not name:find("potion") then
			supplies = supplies + 1
		end
	end

	-- the room check with stub bags (the real Roshamuul.tradeClusters, item types and numbers; a stub player that only
	-- counts what it is given): a quiver's free slots are no room for clusters (it takes ammunition only, but the
	-- engine's getEmptySlots(true) counts it, and the clusters fell on the floor), a bag's are
	local RS = rawget(_G, "Roshamuul")
	local QUIVER, BAG = 35562, 2854
	local function stubBag(id, empty, inside)
		local bag = {}
		function bag.getId()
			return id
		end
		function bag.isContainer()
			return true
		end
		function bag.getEmptySlots(_, recursive)
			local n = empty
			for _, i in ipairs(recursive and inside or {}) do
				n = n + i:getEmptySlots(true)
			end
			return n
		end
		function bag.getItems(_, recursive)
			local all = {}
			for _, i in ipairs(inside or {}) do
				all[#all + 1] = i
				for _, j in ipairs(recursive and i:getItems(true) or {}) do
					all[#all + 1] = j
				end
			end
			return all
		end
		return bag
	end
	local function stubPlayer(record, backpack)
		local p = { st = { [K.record] = record }, given = 0 }
		function p.getStorageValue(self, k)
			return self.st[k] or -1
		end
		function p.setStorageValue(self, k, v)
			self.st[k] = v
		end
		function p.getFreeCapacity()
			return 10 ^ 9
		end
		function p.getSlotItem()
			return backpack
		end
		function p.addItem(self, id, n)
			self.given = self.given + (id == CLUSTER and n or 0)
			return true
		end
		return p
	end
	if t.check(RS and RS.tradeClusters and ItemType(QUIVER):isQuiver() and not ItemType(BAG):isQuiver(), "Roshamuul.tradeClusters exists; item 35562 is a quiver to the engine, 2854 is not") then
		local inQuiver = stubPlayer(600, stubBag(BAG, 0, { stubBag(QUIVER, 6) }))
		local ok1, why1 = RS.tradeClusters(inQuiver, 6)
		t.check(not ok1 and why1 == "room" and inQuiver.given == 0 and inQuiver.st[K.record] == 600, string.format("a full backpack with an empty quiver: no room for clusters (%s, %s; given %d, record %d)", tostring(ok1), tostring(why1), inQuiver.given, inQuiver.st[K.record]))
		local inBag = stubPlayer(600, stubBag(BAG, 0, { stubBag(QUIVER, 6), stubBag(BAG, 2) }))
		local ok2 = RS.tradeClusters(inBag, 2)
		t.check(ok2 and inBag.given == 2 and inBag.st[K.record] == 400, string.format("the same with a bag of two free slots inside: two clusters for 200 gold (given %d, record %d)", inBag.given, inBag.st[K.record]))
		local oneSlot = stubPlayer(100000, stubBag(BAG, 1))
		local ok3, why3 = RS.tradeClusters(oneSlot, 101)
		t.check(not ok3 and why3 == "room" and oneSlot.given == 0, "101 clusters need two free slots: one is refused")
	end

	-- what the NPCs say to the bot, and the trade windows they open for it
	local heard, windows = {}, {}
	local realSay, realTable, realWindow = NpcHandler.say, Npc.openShopWindowTable, Npc.openShopWindow
	NpcHandler.say = function(self, message, npc, player, ...)
		if player and Player(player) and Player(player):getId() == botId then
			heard[#heard + 1] = type(message) == "table" and table.concat(message, " ") or tostring(message)
		end
		return realSay(self, message, npc, player, ...)
	end
	Npc.openShopWindowTable = function(self, player, items, ...)
		if Player(player) and Player(player):getId() == botId then
			windows[#windows + 1] = { part = true, items = items }
		end
		return realTable(self, player, items, ...)
	end
	Npc.openShopWindow = function(self, player, ...)
		if Player(player) and Player(player):getId() == botId then
			windows[#windows + 1] = { part = false }
		end
		return realWindow(self, player, ...)
	end

	local function names(items)
		local list = {}
		for _, offer in ipairs(items or {}) do
			list[#list + 1] = offer.itemName
		end
		return list
	end
	local function allMatch(items, test)
		for _, offer in ipairs(items or {}) do
			if not test(offer.itemName) then
				return false, offer.itemName
			end
		end
		return true
	end

	-- a step: { npc = name } (stand beside it), { lua = function(b) end } or { say, expected }: expected is a string (one
	-- of the answers), a table (all of these), false (no answer) or function(answers, b) -> ok, detail
	local G = "Oh, so you want a reward, hm? Well... let's see. What did you do for us - helping Mortis with his {repairs} and defended him? Or did you help in further {destroying} the mural amidst hordes of evil?"
	local steps = {
		{ npc = "Sandomo" },
		{ lua = function(b)
			setCounters(b, 2, 5, 3, -1)
			setDestroying(b, 1, 2, 3, 4)
		end },
		{ "hi", "Hm. Greetings." },
		{ "record", "I do not see inquisition gold registered in my book from you." },
		{ "repairs", "Alright, so you mixed and delivered 2 mortar and ... You killed 5 frazzlemaws and ... You also hunted 3 silencers. That would equal 208 of inquisition gold - BUT we are currently short of this valuable metal so... do you want me to add this amount to my {books} for now or {trade} it for something else." },
		{ "gratitude", G },
		{ "destroying", "So, it seems you sounded 1 horns at the great mural and ... You desecrated 2 shrines of the maws that roam these lands. And ... You also lured 3 silencers away from the that cursed wall. Oh yes and ... You actually eradicated 4 of the wretched eyeballs, Sight of Surrender. ... That would equal 310 of inquisition gold - BUT we are currently short of this valuable metal so... do you want me to add this amount to my {books} for now or {trade} it for something else." },
		{ "books", "Of course, let's see. Hm, you have earned 518 of righteous inqusition gold. Do you want me to add this amount to my books? This will reset your current records, too, however - so?" },
		{ "yes", function(answers, b)
			local want = "Good. Registered as... Bot Tester 1... with... about 518 of righteously earned inquisition gold added. There. Thanks for your help! ... Ask me any time in case you want to know your current {record}. If you have time, remember you can also {trade} your earnings into some of these... probably far more valuable, ahem... cluster... things, yes."
			local zero = true
			for _, name in ipairs({ "mortar", "frazzlemaws", "silencers", "horns", "shrines", "lured", "sights" }) do
				zero = zero and b:getStorageValue(K[name]) == 0
			end
			local ok = answers[1] == want and b:getStorageValue(K.record) == 518 and zero
			return ok, string.format("the book: 208 + 310 gold on the record, all seven counters 0 (record %d, counters 0: %s): %s", b:getStorageValue(K.record), tostring(zero), tostring(answers[1]))
		end },
		{ "record", "You have 518 inquisition gold registered in my book." },
		{ "trade", "Ah yes, you currently have 518 of righteously earned inquisition gold in my book. 100 inquisition gold equals one cluster. How many clusters do you want in exchange?" },
		{ "a few", "You should tell me a real number." },
		{ "6", "You do not have enough inquisition gold for that, so far you can ask for up to 5 clusters." },
		{ "2", function(answers, b)
			local ok = answers[1] == "There you are. Now I register 318 inquisition gold of yours in my book." and b:getItemCount(CLUSTER) == clustersBefore + 2 and b:getStorageValue(K.record) == 318
			return ok, string.format("two clusters for 200 gold (clusters +%d, record %d): %s", b:getItemCount(CLUSTER) - clustersBefore, b:getStorageValue(K.record), tostring(answers[1]))
		end },
		{ lua = function(b)
			setCounters(b, -1, -1, -1, 1000000)
			setDestroying(b, -1, -1, -1, -1)
		end },
		{ "trade", "Ah yes, you currently have 1000000 of righteously earned inquisition gold in my book. 100 inquisition gold equals one cluster. How many clusters do you want in exchange?" },
		{ "1000", function(answers, b)
			local ok = answers[1] == "You cannot carry that many clusters. Make some room first." and b:getItemCount(CLUSTER) == clustersBefore + 2 and b:getStorageValue(K.record) == 1000000
			return ok, string.format("a thousand clusters (2,800 oz) refused, nothing changed (clusters +%d, record %d): %s", b:getItemCount(CLUSTER) - clustersBefore, b:getStorageValue(K.record), tostring(answers[1]))
		end },
		{ "gratitude", G },
		{ "repairs", "Alright, so you mixed and delivered 0 mortar and ... You killed 0 frazzlemaws and ... You also hunted 0 silencers. That would equal 0 of inquisition gold - BUT we are currently short of this valuable metal so... do you want me to add this amount to my {books} for now or {trade} it for something else." },
		{ "destroying", "So, it seems you sounded 0 horns at the great mural and ... You desecrated 0 shrines of the maws that roam these lands. And ... You also lured 0 silencers away from the that cursed wall. Oh yes and ... You actually eradicated 0 of the wretched eyeballs, Sight of Surrender. ... That would equal 0 of inquisition gold - BUT we are currently short of this valuable metal so... do you want me to add this amount to my {books} for now or {trade} it for something else." },
		{ "bye", "Praise the gods, I bid you farewell." },
		{ npc = "Maun" },
		{ "hi", "Yes? Here to trade? I may have just the supplies you're looking for." },
		{ "runes", function(answers)
			local w = windows[#windows]
			local only, odd = allMatch(w and w.items, function(n)
				return n:find(" rune$") ~= nil
			end)
			return answers[1] == "Alright, there you go. All the runes I got." and w and w.part and only and #w.items == runes, string.format("his %d runes only (%d shown%s): %s", runes, w and w.items and #w.items or 0, odd and (", " .. odd) or "", tostring(answers[1]))
		end },
		{ "ammunition", function(answers)
			local w = windows[#windows]
			local list = table.concat(names(w and w.items), ",")
			local only, odd = allMatch(w and w.items, function(n)
				return not n:find("rune") and not n:find("potion")
			end)
			local ok = answers[1] == "Alright, there you go. Stock up your ammunition." and w and w.part and only and #w.items == ammunition and list:find("arrow") and list:find("crossbow") and list:find("spear")
			return ok, string.format("his %d arrows, bolts, quivers and distance weapons (%d shown%s): %s", ammunition, w and w.items and #w.items or 0, odd and (", " .. odd) or "", tostring(answers[1]))
		end },
		{ "supplies", function(answers)
			local w = windows[#windows]
			local list = "," .. table.concat(names(w and w.items), ",") .. ","
			local ok = answers[1] == "Alright, there you go. All the tools you will need on this dark island." and w and w.part and #w.items == supplies and list:find(",bucket,") and list:find(",pick,") and not list:find("rune") and not list:find("arrow")
			return ok, string.format("his %d tools and supplies (%d shown): %s", supplies, w and w.items and #w.items or 0, tostring(answers[1]))
		end },
		{ "trade", function(answers)
			local w = windows[#windows]
			return answers[1] == "Alright, there you go. All the tools and supplies you will need on this dark island." and w and w.part == false, "his whole list with CipSoft's line: " .. tostring(answers[1])
		end },
		{ "bye", "Yes, yes. Of course." },
	}

	local pending
	local function checkPending()
		if not pending then
			return
		end
		local p = pending
		pending = nil
		local got = #heard == 0 and "(nothing)" or table.concat(heard, " | ")
		local label = string.format('%s, "%s"', p.npc, p.text)
		if p.expect == false then
			t.check(#heard == 0, label .. ": no answer (got " .. got .. ")")
		elseif type(p.expect) == "function" then
			local ok, detail = p.expect(heard, Player(botId))
			t.check(ok, label .. ": " .. tostring(detail))
		else
			t.check(heard[1] == p.expect, label .. (heard[1] == p.expect and (": " .. got) or (': expected "' .. p.expect .. '", got ' .. got)))
		end
	end

	local currentNpc
	local function finish(t)
		NpcHandler.say, Npc.openShopWindowTable, Npc.openShopWindow = realSay, realTable, realWindow
		local b = Player(botId)
		if b then
			for name, k in pairs(K) do
				b:setStorageValue(k, saved[name])
			end
			local extra = b:getItemCount(CLUSTER) - clustersBefore
			if extra > 0 then
				b:removeItem(CLUSTER, extra)
			end
			b:teleportTo(home)
			b:addHealth(b:getMaxHealth())
		end
		t.check(b ~= nil and b:getItemCount(CLUSTER) == clustersBefore, "Bot Tester 1's storages and clusters put back, home again")
		t.done()
	end
	local function run(i)
		return function(t)
			local b = Player(botId)
			if not b then
				t.check(false, "Bot Tester 1 stayed online")
				return finish(t)
			end
			local ok, err = pcall(function()
				checkPending()
				local s = steps[i]
				if not s then
					return
				end
				b:addHealth(b:getMaxHealth())
				if s.npc then
					currentNpc = s.npc
					local npc = Npc(s.npc)
					t.check(npc ~= nil and beside(b, npc), s.npc .. " is spawned and the bot stands beside it")
				elseif s.lua then
					s.lua(b)
				else
					heard = {}
					pending = { npc = currentNpc, text = s[1], expect = s[2] }
					b:say(s[1], s[1] == "hi" and TALKTYPE_SAY or TALKTYPE_PRIVATE_PN)
				end
			end)
			if not ok then
				t.check(false, "Lua error: " .. tostring(err))
			end
			if i > #steps then
				return finish(t)
			end
			local s = steps[i]
			t.after((s.npc or s.lua) and 300 or GAP, run(i + 1))
		end
	end
	run(1)(t)
end
