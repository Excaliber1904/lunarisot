-- Helpers of engine chat M's gold tests (2026-10-14; deploy/ENGINE-NEXT-CHAT-PROMPT.md part A1): em01_add_stack (finding
-- (101)) and em02_change (finding (110)), run by deploy/tests/em_gold.ps1, which makes the throwaway level-25 knight
-- "Gold Tester" (em_tester.php) and logs it in as a real game client (pr_client.php, C4b's). Every case gives the tester
-- what it needs (a backpack with stacks and fillers, a free capacity, a bank balance), acts through the engine, and counts
-- the gold the tester has before and after: carried (in its bags), on its square and in its bank. Nothing is left behind:
-- each case clears the tester and its square first, and EM.finish clears them at the end; the runner removes the tester.
local EM = {}

EM.NAME = "Gold Tester"
EM.SLUG = "gold-tester"
EM.GOLD, EM.PLATINUM, EM.CRYSTAL = 3031, 3035, 3043
EM.WORTH = { [3031] = 1, [3035] = 100, [3043] = 10000 }
EM.BACKPACK = 2854 -- 20 slots
EM.FILLER = 3507 -- a label: light and not stackable, one per backpack slot
EM.TAG = "em-test"
EM.CENTER = Position(32369, 32241, 7) -- beside Thais' temple: the search for a quiet square starts here
EM.BANK_TEXT = "%d gold coins transferred to your bank." -- the words Canary and our quest helpers already use (L45)

--- The bank message for `amount` coins of change (m02 says "1 gold coin" for one).
function EM.bankText(amount)
	return amount == 1 and "1 gold coin transferred to your bank." or string.format(EM.BANK_TEXT, amount)
end

-- ------------------------------------------------------------------------ the scripted clients (as eq_moves.lua's)
EM.CLIENT_DIR = os.getenv("TIBIAOT_TEST_DIR") .. "/../../logs/pr-client-" .. (configManager.getNumber(configKeys.GAME_PORT) == 7272 and "2" or "1")

-- a character's request and answer files are named by its slug ("Gold Tester": gold-tester.req, as pr_client.php does)
local function slugOf(name)
	return (name:lower():gsub("[^a-z0-9]+", "-"))
end

--- The last answer of the client playing `name`: its request number and the server's texts of that second.
function EM.readAckOf(name)
	local file = io.open(EM.CLIENT_DIR .. "/" .. slugOf(name) .. ".ack", "r")
	if not file then
		return nil, {}
	end
	local text = file:read("*a") or ""
	file:close()
	local texts = {}
	local list = (text:match('"texts":%[(.*)%]') or ""):gsub('\\"', "\1")
	for s in list:gmatch('"(.-)"') do
		texts[#texts + 1] = (s:gsub("\1", '"'):gsub("\\/", "/"))
	end
	return tonumber(text:match('"n":(%d+)')), texts
end

function EM.readAck()
	return EM.readAckOf(EM.NAME)
end

-- requests are numbered on from each client's last answer, so several tests can share one client session
local sent = {}

--- Sends `op` with `fields` (numbers) to the client playing `name`; returns the request's number.
function EM.sendAs(name, op, fields)
	sent[name] = (sent[name] or EM.readAckOf(name) or 0) + 1
	local parts = { string.format('"n":%d', sent[name]), string.format('"op":"%s"', op) }
	for key, value in pairs(fields or {}) do
		parts[#parts + 1] = string.format('"%s":%.0f', key, value)
	end
	local path = EM.CLIENT_DIR .. "/" .. slugOf(name) .. ".req"
	local file = assert(io.open(path .. ".tmp", "w"))
	file:write("{" .. table.concat(parts, ",") .. "}")
	file:close()
	for _ = 1, 20 do
		os.remove(path)
		if os.rename(path .. ".tmp", path) then
			return sent[name]
		end
	end
	error("the request could not be written")
end

function EM.send(op, fields)
	return EM.sendAs(EM.NAME, op, fields)
end

--- The texts the client playing `name` got for request n (nil when it has not answered yet).
function EM.textsOfAs(name, n)
	local acked, texts = EM.readAckOf(name)
	if acked ~= n then
		return nil
	end
	return texts
end

function EM.textsOf(n)
	return EM.textsOfAs(EM.NAME, n)
end

function EM.hasText(texts, wanted)
	for _, text in ipairs(texts or {}) do
		if text == wanted then
			return true
		end
	end
	return false
end

-- ----------------------------------------------------------------------------------------------- the tester and gold
function EM.tester()
	return Player(EM.NAME)
end

function EM.floorMoney(pos)
	local sum, tile = 0, Tile(pos)
	for _, item in ipairs(tile and tile:getItems() or {}) do
		local worth = EM.WORTH[item:getId()]
		if worth then
			sum = sum + worth * item:getCount()
		end
	end
	return sum
end

--- carried (Player::getMoney: every coin in the inventory and its bags), on the square, in the bank, and their sum
function EM.money(p, pos)
	local carried, floor, bank = p:getMoney(), EM.floorMoney(pos), p:getBankBalance()
	return { carried = carried, floor = floor, bank = bank, total = carried + floor + bank }
end

function EM.describe(m)
	return string.format("carried %d, on the square %d, bank %d, in all %d", m.carried, m.floor, m.bank, m.total)
end

--- how many coins of an id the tester carries (in its bags)
function EM.count(p, id)
	return p:getItemCount(id)
end

-- --------------------------------------------------------------------------------------------- a quiet square
--- A free protection-zone square near the temple: not a house (lesson L69), no NPC within 8 squares, no item on it but its
--- ground, nothing that moves things on (a teleport, a floor change).
function EM.quietSpot(center)
	for radius = 0, 12 do
		for dx = -radius, radius do
			for dy = -radius, radius do
				if math.max(math.abs(dx), math.abs(dy)) == radius then
					local pos = Position(center.x + dx, center.y + dy, center.z)
					local tile = Tile(pos)
					if tile and tile:getGround() and tile:hasFlag(TILESTATE_PROTECTIONZONE) and not tile:getHouse() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:hasFlag(TILESTATE_TELEPORT) and not tile:getTopCreature() and #(tile:getItems() or {}) == 0 then
						local npcNear = false
						for _, c in ipairs(Game.getSpectators(pos, false, false, 9, 9, 9, 9)) do
							if c:isNpc() and c:getPosition():getDistance(pos) <= 8 then
								npcNear = true
							end
						end
						if not npcNear then
							return pos
						end
					end
				end
			end
		end
	end
	return nil
end

--- A free square beside a position (for the NPC case): walkable, not a house, nothing on it but its ground.
function EM.freeBeside(center)
	for dx = -1, 1 do
		for dy = -1, 1 do
			if dx ~= 0 or dy ~= 0 then
				local pos = Position(center.x + dx, center.y + dy, center.z)
				local tile = Tile(pos)
				if tile and tile:getGround() and not tile:getHouse() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:hasFlag(TILESTATE_TELEPORT) and not tile:getTopCreature() and #(tile:getItems() or {}) == 0 then
					return pos
				end
			end
		end
	end
	return nil
end

-- ------------------------------------------------------------------------------------------------- capacity
-- Player:setCapacity sets the base (Player:getCapacity adds the bonuses): the base is found by setting 0 for a moment.
local function bonusOf(p)
	local total = p:getCapacity()
	p:setCapacity(0)
	local bonus = p:getCapacity()
	p:setCapacity(total - bonus)
	return bonus, total - bonus
end

function EM.baseCapacity(p)
	local _, base = bonusOf(p)
	return base
end

--- Sets the tester's free capacity (1/100 oz) to exactly `free`; returns the free capacity it has then.
function EM.setFree(p, free)
	local bonus, base = bonusOf(p)
	p:setCapacity(base + 10000000) -- first plenty, so the weight carried reads right (free capacity stops at 0)
	local weight = p:getCapacity() - p:getFreeCapacity()
	p:setCapacity(free + weight - bonus)
	return p:getFreeCapacity()
end

-- --------------------------------------------------------------------------------------------- items
local function tag(item)
	if item then
		item:setCustomAttribute(EM.TAG, 1)
	end
	return item
end

--- Takes everything the tester carries away, and every coin and test item off its square; the bank to 0. The store
--- inbox stays (CONST_SLOT_LAST is the store inbox: every logged-in player has one, and the engine counts it; its
--- adversarial review found the first version taking it away, so the tests ran a path no player takes).
function EM.clear(p, pos)
	for slot = CONST_SLOT_FIRST, CONST_SLOT_AMMO do
		local item = p:getSlotItem(slot)
		if item then
			item:remove()
		end
	end
	local tile = Tile(pos)
	if tile then
		local gone = {}
		for _, item in ipairs(tile:getItems() or {}) do
			if EM.WORTH[item:getId()] or item:getCustomAttribute(EM.TAG) then
				gone[#gone + 1] = item
			end
		end
		for _, item in ipairs(gone) do
			item:remove()
		end
	end
	p:setBankBalance(0)
end

--- A fresh backpack in the backpack slot holding `stacks` ({ {id, count}, ... }, in that order) and fillers up to
--- `fill` items in all (20 = a full backpack). Returns the backpack, or nil and a reason.
function EM.pack(p, stacks, fill)
	local bp = tag(Game.createItem(EM.BACKPACK, 1))
	if not bp then
		return nil, "no backpack made"
	end
	local ret = p:addItemEx(bp, false, CONST_SLOT_BACKPACK)
	if ret ~= RETURNVALUE_NOERROR then
		bp:remove()
		return nil, "the backpack did not go on (" .. tostring(ret) .. ")"
	end
	local container = p:getSlotItem(CONST_SLOT_BACKPACK)
	for i, stack in ipairs(stacks) do
		-- (each stack its own: without FLAG_IGNOREAUTOSTACK a second stack of a coin merges into the first)
		local item = container:addItem(stack[1], stack[2], INDEX_WHEREEVER, FLAG_IGNOREAUTOSTACK)
		if not item then
			return nil, "stack " .. i .. " did not go in"
		end
		if not EM.WORTH[stack[1]] then
			tag(item)
		end
	end
	for _ = #stacks + 1, fill or 0 do
		if not tag(container:addItem(EM.FILLER, 1)) then
			return nil, "a filler did not go in"
		end
	end
	if fill and container:getSize() ~= fill then
		return nil, "the backpack holds " .. container:getSize() .. ", not " .. fill
	end
	return container
end

-- ----------------------------------------------------------------------------------------------- the run
--- Runs `steps` (functions of t) one after another, `gap` ms apart (a step may return its own wait in ms). Each step is
--- its own pcall, so one case's error is a failure of that case and the rest still runs; the last step is the finish.
function EM.run(t, steps, gap)
	local i = 0
	local function nextStep(t)
		i = i + 1
		local step = steps[i]
		if not step then
			return
		end
		local ok, wait = pcall(step, t)
		if not ok then
			t.check(false, "step " .. i .. " stopped with a Lua error: " .. tostring(wait))
			wait = nil
		end
		t.after(type(wait) == "number" and wait or gap, nextStep)
	end
	nextStep(t)
end

return EM
