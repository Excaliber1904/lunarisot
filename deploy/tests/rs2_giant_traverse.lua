-- The Giant Traverse (P0-G, quest lane 1, 2026-10-07; truth sheet deploy/quests/truth/roshamuul-quest.md, "Lower
-- Roshamuul objects"): the mortar for Mortis's bridge as TibiaWiki's spoiler (rev 1104388) and TibiaWiki BR's 2013
-- screenshots tell it. Bot Tester 1, given a pick and buckets for the test (taken back at the end), runs the real
-- handlers on the real map items:
--   1. a pick on a gravel stone (onUsePick, scripts/lib/register_actions.lua): with the dice for success, fine gravel
--      and CipSoft's message; with the dice for failure, a crushed stone, a frazzlemaw at it (removed at once) and
--      "rubble"; a stone brings no fourth frazzlemaw while three of its own live (a cap of ours: they never go away);
--      the stones back a minute later, not after half a minute, and not under a creature standing on the fine gravel;
--   2. fine gravel used while an empty bucket is carried: counted (a storage), the tenth fills the bucket with gravel;
--   3. chalk used: residues for 2 minutes, counted, the tenth fills a bucket with chalk; the Order of the Falcon's chalk
--      (The Secret Library) still gives fine chalk at once, counts nothing and keeps its 30 seconds; chalk elsewhere
--      (the Falcon patch's other squares, the 48 near 34060,31497,11) has no use and counts nothing;
--   4. gravel and chalk mixed, water added, the mortar into a trough by Mortis (two placed at startup, the bridge's
--      middle lane free): CipSoft's message, the mortar counted (100 more inquisition gold at Sandomo);
--   5. the five cave ramps: the map's action id on the ramp stairs (not the ground), each ramp keeps its cave within its
--      2-minute window (the bot steps onto each ramp twice and lands in the same cave, one ramp event a step), and over
--      many windows every cave is drawn.
-- One ramp visit at a time inside one Lua call (beside, step, home: no creature gets a turn), 1.5 s apart (three
-- teleports a visit; the engine allows 30 in 10 s). Puts back: the dice and message hooks, the stones and chalk spots,
-- the bot's items, its three Roshamuul storages, place and health.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 120 rs2_giant_traverse
local GAP = 1500
local PICK, BUCKET = 3456, 2873
local STONE, FINE, CRUSHED = 20135, 20133, 20134
local CHALK, RESIDUE = 20125, 20136
local GRAVEL_BUCKET, CHALK_BUCKET, MIX_BUCKET, MORTAR_BUCKET, FINE_CHALK_BUCKET = 20053, 20054, 20169, 20170, 28468
local TROUGH = 20216
-- the first succeeds, the second fails, the third fails four times (the cap)
local STONES = { Position(33509, 32515, 6), Position(33527, 32525, 6), Position(33550, 32524, 6) }
local CHALK_SPOT = Position(33554, 32535, 8)
local FALCON_CHALK = Position(33199, 31762, 4)
local OTHER_CHALK = { Position(33198, 31760, 4), Position(34057, 31494, 11) } -- no use
local TROUGHS, MIDDLE = { Position(33536, 32499, 5), Position(33538, 32499, 5) }, Position(33537, 32499, 5)
local RAMPS = { Position(33560, 32525, 7), Position(33554, 32545, 7), Position(33573, 32547, 7), Position(33543, 32562, 7), Position(33579, 32567, 7) }
local CAVES = { Position(33560, 32523, 8), Position(33554, 32543, 8), Position(33573, 32545, 8), Position(33543, 32560, 8), Position(33579, 32565, 8), Position(33527, 32597, 8) }
local KEYS = { mortar = 44401, gravel = 44405, chalk = 44406, lower = 44414 } -- lower: the Quest Log's Lower Roshamuul entry a counted mortar starts (P0-G2)
local TAKE_BACK = { PICK, BUCKET, GRAVEL_BUCKET, CHALK_BUCKET, MIX_BUCKET, MORTAR_BUCKET, FINE_CHALK_BUCKET }

local function key(p)
	return p.x .. "," .. p.y .. "," .. p.z
end

local function caveIndex(p)
	for i, cave in ipairs(CAVES) do
		if cave == p then
			return i
		end
	end
	return nil
end

-- ground and no solid item
local function open(tile)
	return tile ~= nil and tile:getGround() ~= nil and not tile:hasProperty(CONST_PROP_BLOCKSOLID) and not tile:hasProperty(CONST_PROP_IMMOVABLEBLOCKSOLID)
end

local DIRS = { { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 }, { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }

-- a square beside `target` the bot can stand on (no floor change, teleport, creature or field)
local function freeBeside(bot, target)
	for _, d in ipairs(DIRS) do
		local p = Position(target.x + d[1], target.y + d[2], target.z)
		local tile = Tile(p)
		if open(tile) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:hasFlag(TILESTATE_TELEPORT) and not tile:getTopCreature() and not tile:hasFlag(TILESTATE_MAGICFIELD) and tile:queryAdd(bot, FLAG_IGNOREFIELDDAMAGE) == RETURNVALUE_NOERROR then
			return p
		end
	end
	return nil
end

-- the bot steps onto `target` from a square beside it as a player's step; returns where the step left it, or nil and why
local function stepOnto(bot, home, target)
	local beside = freeBeside(bot, target)
	if not beside then
		return nil, "no free square beside " .. key(target)
	end
	bot:teleportTo(beside)
	if bot:getPosition() ~= beside then
		bot:teleportTo(home)
		return nil, "could not stand on " .. key(beside)
	end
	bot:move(Tile(target), FLAG_IGNOREFIELDDAMAGE)
	local landed = bot:getPosition()
	bot:teleportTo(home)
	return landed
end

-- runs fn while math.random(100) answers `face` (the gravel stone's dice); always puts math.random back
local function withDice(face, fn)
	local real = math.random
	math.random = function(a, b)
		if a == 100 and b == nil then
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

-- runs fn and returns the creatures Game.createMonster made meanwhile (as { name, creature }); always puts it back
local function recordCreated(fn)
	local real, made = Game.createMonster, {}
	Game.createMonster = function(name, ...)
		local creature = real(name, ...)
		if creature then
			made[#made + 1] = { name = name, creature = creature }
		end
		return creature
	end
	local ok, err = pcall(fn)
	Game.createMonster = real
	if not ok then
		error(err, 0)
	end
	return made
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId = bot:getId()
	local home = bot:getPosition()
	local saved, owned = {}, {}
	for name, k in pairs(KEYS) do
		saved[name] = bot:getStorageValue(k)
	end
	for _, id in ipairs(TAKE_BACK) do
		owned[id] = bot:getItemCount(id)
	end
	local ownEmptyBucket = bot:getItemById(BUCKET, true, 0) ~= nil

	-- the messages the server sends the bot (until stopMessages)
	local messages = {}
	local realText = Player.sendTextMessage
	Player.sendTextMessage = function(self, kind, text, ...)
		if self:getId() == botId then
			messages[#messages + 1] = tostring(text)
		end
		return realText(self, kind, text, ...)
	end
	local function stopMessages()
		Player.sendTextMessage = realText
	end
	local function said(text)
		for _, m in ipairs(messages) do
			if m == text then
				return true
			end
		end
		return false
	end
	local function clear()
		for i = #messages, 1, -1 do
			messages[i] = nil
		end
	end

	local function putBack()
		stopMessages()
		for _, pos in ipairs(STONES) do
			local tile = Tile(pos)
			local item = tile and (tile:getItemById(FINE) or tile:getItemById(CRUSHED))
			if item then
				item:transform(STONE)
			end
		end
		for _, pos in ipairs({ CHALK_SPOT, FALCON_CHALK, OTHER_CHALK[1], OTHER_CHALK[2] }) do
			local tile = Tile(pos)
			local residue = tile and tile:getItemById(RESIDUE)
			if residue then
				residue:transform(CHALK)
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
		for name, k in pairs(KEYS) do
			b:setStorageValue(k, saved[name])
		end
		if b:getPosition() ~= home then
			b:teleportTo(home)
		end
		b:addHealth(b:getMaxHealth())
	end

	local ok, err = pcall(function()
		-- the troughs and the bridge's middle lane
		local troughsThere = Tile(TROUGHS[1]) and Tile(TROUGHS[1]):getItemById(TROUGH) and Tile(TROUGHS[2]) and Tile(TROUGHS[2]):getItemById(TROUGH)
		t.check(troughsThere, "two troughs for mortar on the bridge (" .. key(TROUGHS[1]) .. ", " .. key(TROUGHS[2]) .. ")")
		local middle = Tile(MIDDLE)
		t.check(middle and middle:queryAdd(bot, FLAG_IGNOREFIELDDAMAGE) == RETURNVALUE_NOERROR, "the bridge's middle lane between them stays free (" .. key(MIDDLE) .. ")")

		-- 1. the gravel stones
		local pick = bot:addItem(PICK, 1)
		local emptyBucket = bot:addItem(BUCKET, 0)
		local stoneOk = Tile(STONES[1]) and Tile(STONES[1]):getItemById(STONE)
		local stoneFail = Tile(STONES[2]) and Tile(STONES[2]):getItemById(STONE)
		if not t.check(stoneOk and stoneFail and pick and emptyBucket, "two gravel stones on the map, a pick and an empty bucket for the bot") then
			return
		end
		clear()
		withDice(100, function()
			onUsePick(bot, pick, bot:getPosition(), stoneOk, STONES[1], false)
		end)
		local fine = Tile(STONES[1]):getItemById(FINE)
		t.check(fine ~= nil and said("Crushing the stone produces some fine gravel."), "a pick on a gravel stone, the dice for success: fine gravel and \"Crushing the stone produces some fine gravel.\"")
		clear()
		local made = recordCreated(function()
			withDice(1, function()
				onUsePick(bot, pick, bot:getPosition(), stoneFail, STONES[2], false)
			end)
		end)
		local beside = 0
		for _, m in ipairs(made) do
			local p = m.creature:getPosition()
			if m.name:lower() == "frazzlemaw" and p.z == STONES[2].z and math.max(math.abs(p.x - STONES[2].x), math.abs(p.y - STONES[2].y)) <= 1 then
				beside = beside + 1
			end
			m.creature:remove()
		end
		t.check(Tile(STONES[2]):getItemById(CRUSHED) ~= nil, "the dice for failure: a crushed stone")
		t.check(said("Crushing the stone yields nothing but slightly finer, yet still unusable rubble."), "the failure's message says \"rubble\" (it said \"rubber\")")
		t.check(#made == 1 and beside == 1, string.format("the failure brings one frazzlemaw at the stone (%d made, %d within a square of it; removed at once)", #made, beside))

		-- the cap: the third stone crushed four times, its frazzlemaws kept alive until the end of this Lua call
		local counts, kept = {}, {}
		for n = 1, 4 do
			local tile = Tile(STONES[3])
			local item = tile and (tile:getItemById(STONE) or tile:getItemById(CRUSHED) or tile:getItemById(FINE))
			if item then
				item:transform(STONE)
				local got = recordCreated(function()
					withDice(1, function()
						onUsePick(bot, pick, bot:getPosition(), Tile(STONES[3]):getItemById(STONE), STONES[3], false)
					end)
				end)
				counts[n] = #got
				for _, m in ipairs(got) do
					kept[#kept + 1] = m.creature
				end
			end
		end
		for _, c in ipairs(kept) do
			c:remove()
		end
		t.check(counts[1] == 1 and counts[2] == 1 and counts[3] == 1 and counts[4] == 0, string.format("a stone brings no fourth frazzlemaw while three of its own live (made %s; all removed at once)", table.concat(counts, ", ")))

		-- 2. fine gravel into the bucket
		local useGravel = t.capture("data-otservbr-global/scripts/quests/roshamuul_quest/actions_gravel.lua")[1]
		if t.check(fine ~= nil, "fine gravel to gather") then
			bot:setStorageValue(KEYS.gravel, 0)
			clear()
			useGravel.onUse(bot, fine, STONES[1], nil, STONES[1], false)
			t.check(said("You gather some fine gravel.") and math.max(0, bot:getStorageValue(KEYS.gravel)) == 1, "fine gravel used with an empty bucket carried: \"You gather some fine gravel.\", counted once (storage " .. KEYS.gravel .. ")")
			t.check(Tile(STONES[1]):getItemById(CRUSHED) ~= nil and Tile(STONES[1]):getItemById(FINE) == nil, "the gathered gravel leaves a crushed stone")
			-- the tenth: the stone crushed again for a fresh fine gravel (the dice for success)
			local crushed = Tile(STONES[1]):getItemById(CRUSHED)
			if crushed then
				crushed:transform(STONE)
				withDice(100, function()
					onUsePick(bot, pick, bot:getPosition(), Tile(STONES[1]):getItemById(STONE), STONES[1], false)
				end)
			end
			local fine2 = Tile(STONES[1]):getItemById(FINE)
			bot:setStorageValue(KEYS.gravel, 9)
			local bucketsBefore = bot:getItemCount(GRAVEL_BUCKET)
			if fine2 then
				useGravel.onUse(bot, fine2, STONES[1], nil, STONES[1], false)
			end
			t.check(fine2 ~= nil and bot:getItemCount(GRAVEL_BUCKET) == bucketsBefore + 1 and math.max(0, bot:getStorageValue(KEYS.gravel)) == 0, "the tenth fine gravel fills the bucket with gravel (TibiaWiki: ten; it took eleven) and the count starts again")
		end

		-- the stone does not come back under a creature on its fine gravel (a rat put there, removed in this call)
		local RS = rawget(_G, "Roshamuul")
		local crushed1 = Tile(STONES[1]):getItemById(CRUSHED)
		if crushed1 then
			crushed1:transform(STONE)
			withDice(100, function()
				onUsePick(bot, pick, bot:getPosition(), Tile(STONES[1]):getItemById(STONE), STONES[1], false)
			end)
		end
		local rat = Tile(STONES[1]):getItemById(FINE) and Game.createMonster("Rat", STONES[1], false, true)
		local onIt = rat and rat:getPosition() == STONES[1]
		if RS and RS.stoneBack and onIt then
			RS.stoneBack(STONES[1])
		end
		local waited = Tile(STONES[1]):getItemById(FINE) ~= nil and Tile(STONES[1]):getItemById(STONE) == nil
		if rat then
			rat:remove()
		end
		t.check(onIt and RS and RS.stoneBack and waited, "the stone waits while a creature stands on its fine gravel (a rat put there)")

		-- 3. chalk
		local useChalk = t.capture("data-otservbr-global/scripts/quests/roshamuul_quest/actions_chalk.lua")[1]
		local spot = Tile(CHALK_SPOT) and Tile(CHALK_SPOT):getItemById(CHALK)
		local bucket2 = bot:addItem(BUCKET, 0)
		if t.check(spot ~= nil and bucket2 ~= nil, "a chalk spot in the caves (" .. key(CHALK_SPOT) .. ") and an empty bucket") then
			bot:setStorageValue(KEYS.chalk, 9)
			clear()
			local chalkBefore = bot:getItemCount(CHALK_BUCKET)
			useChalk.onUse(bot, spot, CHALK_SPOT, nil, CHALK_SPOT, false)
			local residue = Tile(CHALK_SPOT):getItemById(RESIDUE)
			local duration = residue and residue:getAttribute(ITEM_ATTRIBUTE_DURATION) or 0
			t.check(said("You fill some of the fine chalk into a bucket.") and bot:getItemCount(CHALK_BUCKET) == chalkBefore + 1 and math.max(0, bot:getStorageValue(KEYS.chalk)) == 0, "the tenth chalk spot fills the bucket with chalk (it took eleven): \"You fill some of the fine chalk into a bucket.\"")
			t.check(residue ~= nil and duration > 100000 and duration <= 120000, string.format("the spot turns into chalk residues for 2 minutes (TibiaWiki; %d ms, it was 30 s)", duration))
		end
		local falcon = Tile(FALCON_CHALK) and Tile(FALCON_CHALK):getItemById(CHALK)
		local bucket3 = bot:addItem(BUCKET, 0)
		if t.check(falcon ~= nil and bucket3 ~= nil, "the Order of the Falcon's chalk (" .. key(FALCON_CHALK) .. ") and an empty bucket") then
			bot:setStorageValue(KEYS.chalk, 3)
			local fineBefore = bot:getItemCount(FINE_CHALK_BUCKET)
			useChalk.onUse(bot, falcon, FALCON_CHALK, nil, FALCON_CHALK, false)
			local residue = Tile(FALCON_CHALK):getItemById(RESIDUE)
			local duration = residue and residue:getAttribute(ITEM_ATTRIBUTE_DURATION) or 0
			t.check(bot:getItemCount(FINE_CHALK_BUCKET) == fineBefore + 1 and bot:getStorageValue(KEYS.chalk) == 3 and duration > 0 and duration <= 30000, string.format("the Falcon's chalk: fine chalk at once, nothing counted for Roshamuul, its residue keeps 30 s (%d ms)", duration))
		end
		local bucket4 = bot:addItem(BUCKET, 0)
		local otherWrong = {}
		for _, pos in ipairs(OTHER_CHALK) do
			local spot2 = Tile(pos) and Tile(pos):getItemById(CHALK)
			if not spot2 or not bucket4 then
				otherWrong[#otherWrong + 1] = key(pos) .. ": no chalk or no bucket"
			else
				bot:setStorageValue(KEYS.chalk, 3)
				local answer = useChalk.onUse(bot, spot2, pos, nil, pos, false)
				if answer ~= false or bot:getStorageValue(KEYS.chalk) ~= 3 or not Tile(pos):getItemById(CHALK) then
					otherWrong[#otherWrong + 1] = string.format("%s: answered %s, count %d", key(pos), tostring(answer), bot:getStorageValue(KEYS.chalk))
				end
			end
		end
		t.check(#otherWrong == 0, "chalk outside Lower Roshamuul's caves (the Falcon patch's other squares, the squares near 34060,31497,11) has no use and counts nothing" .. (#otherWrong > 0 and (": " .. table.concat(otherWrong, "; ")) or ""))

		-- 4. gravel and chalk, water, the trough
		local mix = t.capture("data-otservbr-global/scripts/quests/roshamuul_quest/actions_mixture.lua")[1]
		local mortar = t.capture("data-otservbr-global/scripts/quests/roshamuul_quest/actions_mortar.lua")[1]
		local trough = t.capture("data-otservbr-global/scripts/quests/roshamuul_quest/actions_trough.lua")[1]
		local gravelBucket, chalkBucket = bot:getItemById(GRAVEL_BUCKET, true), bot:getItemById(CHALK_BUCKET, true)
		local water = bot:addItem(BUCKET, 1)
		if t.check(gravelBucket and chalkBucket and water and troughsThere, "a bucket of gravel, one of chalk, one of water and a trough") then
			mix.onUse(bot, gravelBucket, home, chalkBucket, home, false)
			local mixed = bot:getItemById(MIX_BUCKET, true)
			if mixed then
				mortar.onUse(bot, mixed, home, water, home, false)
			end
			local full = bot:getItemById(MORTAR_BUCKET, true)
			t.check(mixed ~= nil and full ~= nil, "gravel and chalk mixed, water added: a bucket full of mortar")
			if full then
				local thrown = math.max(0, bot:getStorageValue(KEYS.mortar))
				local gold = bot.getInquisitionGold and bot:getInquisitionGold() or -1
				clear()
				trough.onUse(bot, full, home, Tile(TROUGHS[1]):getItemById(TROUGH), TROUGHS[1], false)
				t.check(said("You fill the trough with the mortar from your bucket.") and bot:getStorageValue(KEYS.mortar) == thrown + 1, "the mortar into the trough: \"You fill the trough with the mortar from your bucket.\", one more mortar counted")
				t.check(bot.getInquisitionGold and bot:getInquisitionGold() == gold + 100, "Sandomo now counts 100 more inquisition gold for it")
			end
		end
		stopMessages()

		-- 5. the ramps
		local RS = rawget(_G, "Roshamuul")
		local onStairs, onGround = 0, 0
		for _, ramp in ipairs(RAMPS) do
			local tile = Tile(ramp)
			for _, item in ipairs(tile and tile:getItems() or {}) do
				if item:getActionId() == 1500 then
					onStairs = onStairs + 1
				end
			end
			local ground = tile and tile:getGround()
			if ground and ground:getActionId() ~= 0 then
				onGround = onGround + 1
			end
		end
		t.check(onStairs == #RAMPS and onGround == 0, string.format("the five ramps carry the map's action id 1500 on their stairs only (%d stairs, %d grounds with an action id)", onStairs, onGround))
		if t.check(RS and RS.rampDestination, "Roshamuul.rampDestination exists") then
			local realTime, seen, stable = os.time, {}, true
			local okDraw, errDraw = pcall(function()
				local base = math.floor(realTime() / 120)
				for w = 1, 60 do
					os.time = function()
						return (base + 1000 + w) * 120
					end
					for _, ramp in ipairs(RAMPS) do
						local a, b = RS.rampDestination(ramp), RS.rampDestination(ramp)
						if a ~= b or not caveIndex(a) then
							stable = false
						end
						if a then
							seen[caveIndex(a) or 0] = true
						end
					end
				end
			end)
			os.time = realTime
			local drawn = 0
			for i = 1, #CAVES do
				drawn = drawn + (seen[i] and 1 or 0)
			end
			t.check(okDraw and stable and drawn == #CAVES, string.format("over 60 windows each ramp keeps one cave a window and all %d caves are drawn (%d)%s", #CAVES, drawn, okDraw and "" or (": " .. tostring(errDraw))))
		end
	end)
	if not ok then
		t.check(false, "Lua error: " .. tostring(err))
		putBack()
		return t.done()
	end

	-- the walks: each ramp stepped on twice in one window, a visit every GAP ms
	local results, calls = {}, {}
	for i, ramp in ipairs(RAMPS) do
		for n = 1, 2 do
			t.after(GAP * ((i - 1) * 2 + n), function(t)
				local b = Player(botId)
				if not b then
					return
				end
				local RS = rawget(_G, "Roshamuul")
				local realDest = RS and RS.rampDestination
				local count = 0
				if realDest then
					RS.rampDestination = function(...)
						count = count + 1
						return realDest(...)
					end
				end
				local okStep, landed, why = pcall(stepOnto, b, home, ramp)
				if realDest then
					RS.rampDestination = realDest
				end
				results[i] = results[i] or {}
				results[i][n] = { landed = okStep and landed or nil, why = okStep and why or tostring(landed), window = math.floor(os.time() / 120) }
				calls[#calls + 1] = count
			end)
		end
	end

	t.after(GAP * (#RAMPS * 2 + 1), function(t)
		local wrong = {}
		for i = 1, #RAMPS do
			local r = results[i] or {}
			local a, b = r[1] or {}, r[2] or {}
			if not a.landed or not b.landed then
				wrong[#wrong + 1] = string.format("ramp %d: %s", i, a.why or b.why or "no step")
			elseif not caveIndex(a.landed) then
				wrong[#wrong + 1] = string.format("ramp %d: landed on %s, no cave", i, key(a.landed))
			elseif a.window == b.window and a.landed ~= b.landed then
				wrong[#wrong + 1] = string.format("ramp %d: %s, then %s in the same window", i, key(a.landed), key(b.landed))
			end
		end
		t.check(#wrong == 0, "each ramp, stepped on twice within its 2-minute window, leads into the same cave both times (it was a new cave every step)" .. (#wrong > 0 and (": " .. table.concat(wrong, "; ")) or ""))
		local multi = 0
		for _, c in ipairs(calls) do
			if c ~= 1 then
				multi = multi + 1
			end
		end
		t.check(#calls == #RAMPS * 2 and multi == 0, string.format("one ramp event a step (%d steps, %d with another count)", #calls, multi))
	end)

	-- not back after half a minute (the second stone: crushed once, at the start)
	t.after(30000, function(t)
		local tile = Tile(STONES[2])
		t.check(tile and tile:getItemById(CRUSHED) ~= nil and tile:getItemById(STONE) == nil, "half a minute after the pick the crushed stone is still there")
	end)

	-- the stones a minute after the picks
	t.after(62000, function(t)
		local back = 0
		for _, pos in ipairs(STONES) do
			local tile = Tile(pos)
			if tile and tile:getItemById(STONE) then
				back = back + 1
			end
		end
		t.check(back == #STONES, string.format("the crushed gravel stones are back a minute after the pick (%d of %d)", back, #STONES))
		putBack()
		local b = Player(botId)
		t.check(b ~= nil and b:getPosition() == home, "Bot Tester 1 is home again, its test items taken back")
		t.done()
	end)
end
