-- NPC-025: Inigo (Dawnport) sends a player to Rookgaard only after his two questions, answered right away
-- (deploy/LAUNCH-PLAN.md, "Findings (overnight chat, quest designs, 2026-10-04)" (1)). The old line
-- `getTopic == 2 and MsgContains "yes" or MsgContains "sure" or MsgContains "leave"` sent anyone who said "sure" or
-- "leave" to Rookgaard at any level, with no question asked: town, vocation, teleport, equipment and backpack deleted.
-- Safety: for the whole test the bot's engine calls on that path are wrapped (setTown, changeVocation, the teleport
-- to Rookgaard's temple, Item.remove of its own items, removeMoney, addItem): they are recorded and never run. For the
-- real path the level check (<= 9) and the account's Mainland storage are faked for the bot only. At the end the bot's
-- town, vocation, position, items and money must be what they were. Needs 1 bot ("Bot Tester 1"); about 60 s.
local GAP = 1200
local MAINLAND = Storage.Dawnport.Mainland

local GREETING = "You came through the {portal}!"
local Q1 = "Hmmm. Long time I visited that isle. Not very exciting place. Why do you ask? Do you wish to go there?"
local Q2 = "Careful, careful, it's a one-way ticket only! You can never come back here if you leave now, and you will lose all your Dawnport equipment and products! ... Are you {SURE} you want to {LEAVE} Dawnport for ROOKGAARD?"
local GO = "Then so be it. I'm sorry to see you go, but if this is what you want, step this way... right. Now, cover your eyes... GO!"
-- the five items the trip hands out (club, bag, torch, apple, coat)
local GIFTS = { 3270, 2853, 2920, 3585, 3561 }

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local inigo = Npc("Inigo")
	if not t.check(inigo ~= nil, "Inigo is spawned") then
		return t.done()
	end
	local botId, home = bot:getId(), bot:getPosition()
	local rook = Town(TOWNS_LIST.ROOKGAARD)
	local rookTemple = rook:getTemplePosition()

	local function isBot(creature)
		local ok, id = pcall(function()
			return creature:isPlayer() and creature:getId()
		end)
		return ok and id == botId
	end

	-- what the bot holds: every slot and everything inside, by id and count
	local function items(p)
		local out = {}
		local function walk(item, path)
			out[#out + 1] = string.format("%s:%dx%d", path, item:getId(), item:getCount())
			if item:isContainer() then
				local c = Container(item.uid)
				for i = 0, c:getSize() - 1 do
					local inner = c:getItem(i)
					if inner then
						walk(inner, path .. "." .. i)
					end
				end
			end
		end
		for slot = CONST_SLOT_FIRST, CONST_SLOT_LAST do
			local item = p:getSlotItem(slot)
			if item then
				walk(item, tostring(slot))
			end
		end
		return table.concat(out, ",")
	end
	local function state(p)
		return {
			town = p:getTown():getId(),
			vocation = p:getVocation():getId(),
			items = items(p),
			money = p:getMoney(),
			bank = p:getBankBalance(),
		}
	end

	-- the guard: the bot's engine calls on the Rookgaard path are recorded, never run
	local log, wrapped = {}, {}
	local function wrap(class, name, fn)
		local raw, real = rawget(class, name), class[name]
		wrapped[#wrapped + 1] = { class = class, name = name, raw = raw }
		rawset(class, name, function(self, ...)
			return fn(real, self, ...)
		end)
	end
	local function unwrapAll()
		for i = #wrapped, 1, -1 do
			rawset(wrapped[i].class, wrapped[i].name, wrapped[i].raw)
			wrapped[i] = nil
		end
	end
	wrap(Player, "setTown", function(real, self, town, ...)
		if isBot(self) then
			log[#log + 1] = "setTown " .. tostring(town and town:getId())
			return true
		end
		return real(self, town, ...)
	end)
	wrap(Player, "changeVocation", function(real, self, vocation, ...)
		if isBot(self) then
			log[#log + 1] = "changeVocation " .. tostring(vocation)
			return true
		end
		return real(self, vocation, ...)
	end)
	wrap(Player, "teleportTo", function(real, self, pos, ...)
		if isBot(self) and pos and pos.x == rookTemple.x and pos.y == rookTemple.y and pos.z == rookTemple.z then
			log[#log + 1] = "teleport Rookgaard"
			return false
		end
		return real(self, pos, ...)
	end)
	wrap(Player, "removeMoney", function(real, self, amount, ...)
		if isBot(self) then
			log[#log + 1] = "removeMoney " .. tostring(amount)
			return true
		end
		return real(self, amount, ...)
	end)
	wrap(Player, "addItem", function(real, self, id, ...)
		if isBot(self) then
			log[#log + 1] = "addItem " .. tostring(id)
			return nil
		end
		return real(self, id, ...)
	end)
	-- containers too (in case Container has its own remove), then items
	local function guardRemove(real, self, ...)
		local ok, top = pcall(function()
			return self:getTopParent()
		end)
		if ok and top and isBot(top) then
			log[#log + 1] = "remove " .. tostring(self:getId())
			return true
		end
		return real(self, ...)
	end
	wrap(Container, "remove", guardRemove)
	wrap(Item, "remove", guardRemove)
	-- the real path's checks, for the bot only: level 8 and an account that reached the Mainland
	local faking = false
	wrap(Player, "getLevel", function(real, self, ...)
		if faking and isBot(self) then
			return 8
		end
		return real(self, ...)
	end)
	wrap(Player, "getAccountStorage", function(real, self, key, ...)
		if faking and key == MAINLAND and isBot(self) then
			return 1
		end
		return real(self, key, ...)
	end)
	-- a fallback in case the test stops early: never leave the wrappers in place
	addEvent(function()
		if #wrapped > 0 then
			unwrapAll()
			logger.warn("[npc025] wrappers removed by the fallback")
		end
	end, 120 * 1000)

	-- every NPC answer to the bot
	local heard = {}
	local realSay = NpcHandler.say
	NpcHandler.say = function(self, message, npc, player, ...)
		if player and Player(player) and Player(player):getId() == botId then
			heard[#heard + 1] = type(message) == "table" and table.concat(message, " ") or tostring(message)
		end
		return realSay(self, message, npc, player, ...)
	end

	-- stand beside Inigo
	local placed = false
	local p = inigo:getPosition()
	for _, d in ipairs({ { 0, 1 }, { 1, 0 }, { -1, 0 }, { 0, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
		local pos = Position(p.x + d[1], p.y + d[2], p.z)
		local tile = Tile(pos)
		if not placed and tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:getTopCreature() then
			bot:teleportTo(pos)
			placed = bot:getPosition() == pos
		end
	end
	t.check(placed, "the bot stands beside Inigo")
	local before = state(bot)
	local here = bot:getPosition()

	local function unchanged(label)
		local b = Player(botId)
		local now = state(b)
		local same = now.town == before.town and now.vocation == before.vocation and now.items == before.items and now.money == before.money and now.bank == before.bank
		t.check(same and b:getPosition() == here, label .. ": town, vocation, items, money and place unchanged")
	end
	local function nothingRan(label)
		t.check(#log == 0, label .. ": no Rookgaard call (" .. (#log == 0 and "none" or table.concat(log, ", ")) .. ")")
		unchanged(label)
	end
	local function tripRecorded(label)
		local want = { "setTown " .. rook:getId(), "changeVocation " .. VOCATION.ID.NONE, "teleport Rookgaard" }
		for _, id in ipairs(GIFTS) do
			want[#want + 1] = "addItem " .. id
		end
		local missing = {}
		for _, w in ipairs(want) do
			if not table.contains(log, w) then
				missing[#missing + 1] = w
			end
		end
		t.check(#missing == 0, label .. ": the trip ran (" .. table.concat(log, ", ") .. ")" .. (#missing > 0 and (" missing: " .. table.concat(missing, ", ")) or ""))
		for i = #log, 1, -1 do
			log[i] = nil
		end
		unchanged(label .. ", guarded")
	end

	-- each line: what the bot says, what Inigo must answer (a text, true = any answer, false = nothing) and an
	-- optional check of the side effects; { fake = true/false } turns the level/account fake on or off
	local lines = {
		{ "hi", GREETING, find = true },
		-- no question asked: nothing may happen (this sent the player to Rookgaard before the fix)
		{ "sure", false, after = nothingRan },
		{ "leave", false, after = nothingRan },
		{ "I'm not sure", false, after = nothingRan },
		{ "I'll leave later", false, after = nothingRan },
		-- level 48: "rookgaard" is not for this player: CipSoft's line for a character too old for it (P0-A2; it said nothing)
		{ "rookgaard", "So you heard of it. No use in pining after it, though, child. You're too grown up to be there, anyway. Why don't you choose your vocation downstairs and leave for the mainland, I'm sure you'll have much more fun there!", after = nothingRan },
		{ "sure", false, after = nothingRan },
		{ fake = true },
		-- the question asked, then not answered: dropped
		{ "rookgaard", Q1 },
		{ "yes", Q2 },
		{ "I'm not sure", false, after = nothingRan },
		{ "yes", false, after = nothingRan },
		{ "rookgaard", Q1 },
		{ "yes", Q2 },
		{ "hints", true },
		{ "leave", false, after = nothingRan },
		{ "rookgaard", Q1 },
		{ "yes", Q2 },
		{ "no", false, after = nothingRan },
		{ "sure", false, after = nothingRan },
		{ "rookgaard", Q1 },
		{ "food", "Food is very important", find = true },
		{ "yes", false, after = nothingRan },
		-- the real path, each confirmation word (guarded: recorded, not run)
		{ "rookgaard", Q1 },
		{ "yes", Q2 },
		{ "yes", GO, after = tripRecorded },
		{ "rookgaard", Q1 },
		{ "yes", Q2 },
		{ "sure", GO, after = tripRecorded },
		{ "rookgaard", Q1 },
		{ "yes", Q2 },
		{ "leave", GO, after = tripRecorded },
		{ fake = false },
		{ "bye", "Good hunting!", find = true },
	}

	local pending
	local function checkPending()
		if not pending then
			return
		end
		local line = pending
		pending = nil
		local got = #heard == 0 and "(nothing)" or table.concat(heard, " | ")
		local label = string.format('"%s"', line[1])
		if line[2] == false then
			t.check(#heard == 0, label .. ": no answer (got " .. got .. ")")
		elseif line[2] == true then
			t.check(#heard > 0, label .. ": an answer (" .. got .. ")")
		elseif line.find then
			t.check(#heard > 0 and heard[1]:find(line[2], 1, true) ~= nil, label .. ": " .. got)
		else
			t.check(#heard == 1 and heard[1] == line[2], label .. (heard[1] == line[2] and (": " .. got) or (': expected "' .. line[2] .. '", got ' .. got)))
		end
		if line.after then
			line.after(label)
		end
	end

	local function finish(t)
		checkPending()
		faking = false
		unwrapAll()
		NpcHandler.say = realSay
		local b = Player(botId)
		if b then
			unchanged("at the end")
			b:teleportTo(home)
			t.check(b:getPosition() == home, "the bot is back where it started")
		end
		t.done()
	end
	local function run(i)
		return function(t)
			local b = Player(botId)
			if not b then
				t.check(false, "Bot Tester 1 stayed online")
				return finish(t)
			end
			local line = lines[i]
			if not line then
				return finish(t)
			end
			local ok, err = pcall(function()
				if line.fake ~= nil then
					checkPending()
					faking = line.fake
					return
				end
				checkPending()
				heard = {}
				pending = line
				b:say(line[1], i == 1 and TALKTYPE_SAY or TALKTYPE_PRIVATE_PN)
			end)
			if not ok then
				t.check(false, "Lua error: " .. tostring(err))
				return finish(t)
			end
			t.after(line.fake ~= nil and 10 or GAP, run(i + 1))
		end
	end
	run(1)(t)
end
