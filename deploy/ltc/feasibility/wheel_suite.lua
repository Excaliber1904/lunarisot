-- Lunaris Client Wheel of Destiny suite, client side (test only, never shipped). Run by
-- deploy/ltc/feasibility/wheel-run.ps1 together with the server helper deploy/tests/p4_wheel_suite.lua (same seconds,
-- counted from entering the world). It logs in as "Wheel Tester" (credentials from a temporary creds.txt) and checks the
-- window's parts against what the server sent and did. Lines "[WHEEL] PASS/FAIL name: detail", then "[WHEEL] DONE".
-- Rounds 2 to 4 test our Canary build's wheel fixes (deploy/canary/fixes): saves and gem actions as the window sends
-- them, and crafted ones as a modified client would (raw messages), with what the Cyclopedia's stats say the wheel gives.
-- Round 5 uses the window as a player does: its buttons, the presets, a layout check of every tab, logging out and in,
-- and the layouts at four screen sizes. Round 6 logs out and in once more (the server checks a wheel over its limit).
LunarisWheelSuite = {}

local cfg, results = {}, {}
local loginAt, started = nil, false
local relogs = 0 -- (the times the character entered the world again: rounds 5 and 6)
local pickCharacter -- (defined at the end; round 5 logs in again with it)
local texts = {} -- the server's texts: { at, text, parsedBefore = wheel messages parsed when it arrived }
local wheels = {} -- each wheel message our parser delivered: { at, w }
local legacy = {} -- g_game.onDestinyWheel calls: { args }
local passive = {} -- g_game.onPassiveData calls (Gift of Life's countdown): { at, current, max, canDecay }
local offence = {} -- Cyclopedia offence stats: { at, data }
local defence = {} -- Cyclopedia defence stats: { at, data }
local originalWarning

local function log(text)
	(originalWarning or g_logger.warning)('[WHEEL] ' .. text)
end

local function W()
	return modules.game_wheel
end

local function now()
	return g_clock.millis()
end

local function since(seconds)
	return loginAt + seconds * 1000
end

local function result(name, ok, detail)
	results[#results + 1] = { name = name, ok = ok and true or false }
	log(string.format('%s %s: %s', ok and 'PASS' or 'FAIL', name, tostring(detail)))
end

local plan = {}
local function at(seconds, fn)
	plan[#plan + 1] = { at = seconds, fn = fn }
end
local function check(seconds, name, fn)
	plan[#plan + 1] = {
		at = seconds,
		fn = function()
			local ok, passed, detail = pcall(fn)
			if not ok then
				result(name, false, 'error ' .. tostring(passed))
			else
				result(name, passed, detail)
			end
		end,
	}
end

-- the wheel messages delivered between two moments
local function wheelsBetween(fromSecond, toSecond)
	local list = {}
	for _, entry in ipairs(wheels) do
		if entry.at >= since(fromSecond) and entry.at < since(toSecond) then
			list[#list + 1] = entry.w
		end
	end
	return list
end

-- ------------------------------------------------------------------------------- round 1: the wheel message
-- the crafted message the server sends at T+6 (p4_wheel_suite.lua, addCraftedWheel)
local function crafted(ownerId)
	local w = {
		ownerId = ownerId, canUse = true, options = 2, vocation = 1, points = 70, extraPoints = 13, slots = {},
		scrolls = { { itemId = 43949, points = 13 } }, monkBonus = 0, socketed = { 1, 0 },
		gems = {
			{ index = 0, locked = false, domain = 0, quality = 2, mods = { 31, 9, 4 } },
			{ index = 1, locked = true, domain = 3, quality = 0, mods = { 48 } },
			{ index = 2, locked = false, domain = 1, quality = 1, mods = { 37, 5 } },
		},
		basicGrades = {}, basicOrder = {}, supremeGrades = {}, supremeOrder = {},
	}
	local slots = { [9] = 75, [14] = 30, [15] = 50, [16] = 20, [36] = 200 }
	for i = 1, 36 do
		w.slots[i] = slots[i] or 0
	end
	for id = 0, 48 do
		if id ~= 32 and id ~= 42 and id ~= 43 then
			w.basicGrades[id] = id % 4
			w.basicOrder[#w.basicOrder + 1] = id
		end
	end
	for id = 0, 22 do
		w.supremeGrades[id] = (id * 3) % 4
		w.supremeOrder[#w.supremeOrder + 1] = id
	end
	return w
end

-- the first difference between two values (nil when equal), as "path: got x, expected y"
local function difference(got, expected, path)
	if type(expected) ~= 'table' then
		if got ~= expected then
			return string.format('%s: got %s, expected %s', path, tostring(got), tostring(expected))
		end
		return nil
	end
	if type(got) ~= 'table' then
		return string.format('%s: got %s, expected a table', path, tostring(got))
	end
	for k, v in pairs(expected) do
		local d = difference(got[k], v, path .. '.' .. tostring(k))
		if d then
			return d
		end
	end
	for k in pairs(got) do
		if expected[k] == nil and k ~= 'at' then
			return string.format('%s.%s: unexpected %s', path, tostring(k), tostring(got[k]))
		end
	end
	return nil
end

local function round1()
	local R = 6
	check(R + 3, 'packet_after_wheel', function()
		-- the text message came after two wheel messages in the same network packet: both were parsed before it
		for _, entry in ipairs(texts) do
			if entry.text == '[wheel-suite] the message after the wheel' then
				local list = wheelsBetween(R - 1, R + 3)
				return #list >= 2, string.format('the text arrived, %d wheel messages delivered around it', #list)
			end
		end
		return false, 'the text after the two wheel messages never arrived (OTClient 4.1 threw the rest of the packet away)'
	end)
	check(R + 3, 'parse_exact', function()
		local list = wheelsBetween(R - 1, R + 3)
		if #list < 1 then
			return false, 'no wheel message delivered'
		end
		local d = difference(list[1], crafted(g_game.getLocalPlayer():getId()), 'wheel')
		return d == nil, d or 'every field as sent: 36 slices, 1 scroll, 2 socketed, 3 gems with 1-3 mods, 46 + 23 grades'
	end)
	check(R + 3, 'parse_may_not_use', function()
		local list = wheelsBetween(R - 1, R + 3)
		local w = list[2]
		if not w then
			return false, 'the second wheel message was not delivered'
		end
		return w.canUse == false and w.ownerId == g_game.getLocalPlayer():getId() and w.options == nil,
			string.format('canUse %s, ownerId %s, nothing else read', tostring(w.canUse), tostring(w.ownerId))
	end)
	check(R + 3, 'legacy_signal', function()
		-- other modules still hear g_game.onDestinyWheel, with the arguments OTClient's own parser passed
		local args = legacy[1]
		if not args then
			return false, 'g_game.onDestinyWheel never fired'
		end
		local ok = #legacy >= 2 and args[2] == 1 and args[4] == 1 and type(args[7]) == 'table' and args[7][15] == 50 and
			type(args[10]) == 'table' and args[10][1].lesserBonus == 31 and args[10][1].supremeBonus == 4 and
			args[11][48] == 0 and args[12][22] == 2 and legacy[2][2] == 0
		return ok, string.format('%d calls; first: canView %s, vocation %s, slice 15 = %s, gem 1 mods %s/%s', #legacy,
			tostring(args[2]), tostring(args[4]), tostring(args[7] and args[7][15]),
			tostring(args[10] and args[10][1] and args[10][1].lesserBonus), tostring(args[10] and args[10][1] and args[10][1].supremeBonus))
	end)
	at(R + 6, function()
		W().WheelNet.requestWheel()
	end)
	check(R + 9, 'real_wheel', function()
		local list = wheelsBetween(R + 6, R + 9)
		local w = list[#list]
		if not w then
			return false, 'no answer to the request'
		end
		local spent = 0
		for i = 1, 36 do
			spent = spent + w.slots[i]
		end
		return w.canUse and w.vocation == 1 and w.points == 70 and w.extraPoints == 0,
			string.format('canUse %s, options %s, vocation %s, points %s + %s, %d spent, %d gems revealed', tostring(w.canUse),
				tostring(w.options), tostring(w.vocation), tostring(w.points), tostring(w.extraPoints), spent, #w.gems)
	end)
	at(R + 12, function()
		W().WheelNet.requestWheel()
	end)
	check(R + 15, 'real_may_not_use', function()
		local list = wheelsBetween(R + 12, R + 15)
		local w = list[#list]
		if not w then
			return false, 'no answer to the request'
		end
		return w.canUse == false, 'an unpromoted knight: canUse ' .. tostring(w.canUse)
	end)
end

-- ------------------------------------------------------------------------------- helpers for rounds 2 to 4
-- the supreme mod c06 upgrades (General_Dodge, a knight's first; the server resets its grade before the login)
local SUPREME_MOD = 0
-- the Cyclopedia's element ids (the resistances arrive with them), by the names wheel_data.lua gives the mods' elements
local ELEMENT = { physical = 0, fire = 1, earth = 2, energy = 3, ice = 4, holy = 5, death = 6, healing = 7, drown = 8, lifedrain = 9, manadrain = 10 }
-- by domain (0 Green .. 3 Purple), the fewest slices that fill one of a knight's vessel slices (RESONANCE1: the vessel
-- at Dormant) or two of them (RESONANCE2: Awakened), each reached from the centre (wheel_data.lua's slices)
local RESONANCE1 = {
	[0] = { [15] = 50 },
	[1] = { [16] = 50, [10] = 75 },
	[2] = { [21] = 50, [27] = 75 },
	[3] = { [22] = 50 },
}
local RESONANCE2 = {
	[0] = { [15] = 50, [9] = 75, [3] = 100 },
	[1] = { [16] = 50, [10] = 75, [17] = 75, [18] = 100 },
	[2] = { [21] = 50, [27] = 75, [20] = 75, [19] = 100 },
	[3] = { [22] = 50, [28] = 75, [34] = 100 },
}

local function latest()
	local entry = wheels[#wheels]
	return entry and entry.w
end

-- the last wheel message delivered after a moment
local function latestSince(second)
	local entry = wheels[#wheels]
	if entry and entry.at >= since(second) then
		return entry.w
	end
	return nil
end

-- a server text containing needle, after a moment
local function textSince(second, needle)
	for _, entry in ipairs(texts) do
		if entry.at >= since(second) and entry.text:find(needle, 1, true) then
			return entry.text
		end
	end
	return nil
end

local function slotsText(slots)
	local parts = {}
	for i = 1, 36 do
		if (slots[i] or 0) > 0 then
			parts[#parts + 1] = i .. "=" .. slots[i]
		end
	end
	return #parts > 0 and table.concat(parts, ", ") or "empty"
end

local function sameSlots(slots, want)
	for i = 1, 36 do
		if (slots[i] or 0) ~= (want[i] or 0) then
			return false
		end
	end
	return true
end

-- the vessels now, by domain (0 Green .. 3 Purple): the gem index the server has in each
local function vesselsNow()
	local w, vessels = latest(), {}
	for _, index in ipairs(w and w.socketed or {}) do
		for _, gem in ipairs(w.gems or {}) do
			if gem.index == index then
				vessels[gem.domain] = index
			end
		end
	end
	return vessels
end

local function sameVessels(a, b)
	for domain = 0, 3 do
		if a[domain] ~= b[domain] then
			return false
		end
	end
	return true
end

local function vesselsText(vessels)
	local parts = {}
	for domain = 0, 3 do
		parts[#parts + 1] = vessels[domain] ~= nil and tostring(vessels[domain]) or '-'
	end
	return table.concat(parts, ' ')
end

-- a save through the window's own queue (vessels by domain; nil: as they are)
local function save(slots, vessels)
	vessels = vessels or vesselsNow()
	W().WheelNet.save(slots, { vessels[0], vessels[1], vessels[2], vessels[3] })
end

-- a crafted save, as a modified client could send it
local function rawSave(slots, vessels)
	vessels = vessels or vesselsNow()
	local msg = OutputMessage.create()
	msg:addU8(0x62)
	for i = 1, 36 do
		msg:addU16(slots[i] or 0)
	end
	for domain = 0, 3 do
		if vessels[domain] ~= nil then
			msg:addU8(1)
			msg:addU16(vessels[domain])
		else
			msg:addU8(0)
		end
	end
	g_game.getProtocolGame():send(msg)
end

-- a crafted gem action: the action byte, then the bytes as given
local function rawGem(action, ...)
	local msg = OutputMessage.create()
	msg:addU8(0xE7)
	msg:addU8(action)
	for _, b in ipairs({ ... }) do
		msg:addU8(b)
	end
	g_game.getProtocolGame():send(msg)
end

local function request()
	W().WheelNet.requestWheel()
end

local function gemByIndex(w, index)
	for _, gem in ipairs(w and w.gems or {}) do
		if gem.index == index then
			return gem
		end
	end
	return nil
end

local function isSocketed(w, index)
	for _, i in ipairs(w and w.socketed or {}) do
		if i == index then
			return true
		end
	end
	return false
end

local function slots(list)
	local s = {}
	for id, points in pairs(list) do
		s[id] = points
	end
	return s
end

-- the Cyclopedia's character stats (the answer lands in offence / defence above): its own handler fails while its
-- window was never opened, so it is let go of for this answer
local function askStats(kind, event)
	local cyclopedia = modules.game_cyclopedia and modules.game_cyclopedia.Cyclopedia
	local handler = cyclopedia and cyclopedia[event]
	if handler then
		disconnect(g_game, { [event] = handler })
	end
	g_game.requestCharacterInfo(0, kind)
	if handler then
		scheduleEvent(function()
			connect(g_game, { [event] = handler })
		end, 1500)
	end
end

local function askOffence()
	askStats(CyclopediaCharacterInfoTypes.Offencestats, 'onCyclopediaCharacterOffenceStats')
end

local function askDefence()
	askStats(CyclopediaCharacterInfoTypes.Defencestats, 'onCyclopediaCharacterDefenceStats')
end

-- the wheel's flat damage and healing in the offence stats that arrived after a moment (nil: none arrived)
local function flatSince(second)
	local entry = offence[#offence]
	return entry and entry.at >= since(second) and entry.data and entry.data.flatDamageWheel or nil
end

-- ------------------------------------------------------------------------------- round 2: saves and points
local mem = {} -- values a step keeps for a later one

local function round2()
	-- a04 at round 1's moment without a usable wheel (the server, T+16 to T+22: an unpromoted knight): a gem action is
	-- refused with its reason and changes nothing (gem 0's lock, from the wheel of T+12)
	at(13, function()
		local gem0 = gemByIndex(latest(), 0)
		mem.r1gem0 = gem0 and gem0.locked
	end)
	at(18.5, function()
		rawGem(3, 0)
	end)
	check(27.5, 'r1_gem_action_refused (a04)', function()
		local text = textSince(18.5, 'needs level 51')
		local gem0 = gemByIndex(latestSince(26), 0)
		return text ~= nil and gem0 ~= nil and gem0.locked == mem.r1gem0,
			string.format('%s; gem 0 locked %s (was %s)', text or 'no refusal text', tostring(gem0 and gem0.locked), tostring(mem.r1gem0))
	end)
	at(26, request) -- (the wheel as it is, promoted again: its vessels go into every save)
	at(30, function()
		save({})
	end)
	at(33, function()
		save(slots({ [15] = 50, [9] = 10 }))
	end)
	check(35, 'r2_save_kept', function()
		local w = latestSince(33)
		mem.kept = slots({ [15] = 50, [9] = 10 })
		mem.keptVessels = vesselsNow()
		return w and sameSlots(w.slots, mem.kept), w and slotsText(w.slots) or 'no wheel after the save'
	end)
	-- a02: a slice cut off from the centre; then the order trick (slice 15 not full any more, slice 9 kept)
	at(36, function()
		rawSave(slots({ [9] = 10 }))
	end)
	check(38, 'r2_cut_refused (a02)', function()
		local text, w = textSince(36, 'not linked to the centre'), latest()
		return text ~= nil and sameSlots(w.slots, mem.kept), (text or 'no refusal text') .. '; wheel ' .. slotsText(w.slots)
	end)
	-- a02: a slice over its maximum (slice 15 holds 50)
	at(37.5, function()
		rawSave(slots({ [15] = 51, [9] = 10 }))
	end)
	check(38.8, 'r2_slice_over_max_refused (a02)', function()
		local text, w = textSince(37.5, 'holds more points than it can'), latest()
		return text ~= nil and sameSlots(w.slots, mem.kept), (text or 'no refusal text') .. '; wheel ' .. slotsText(w.slots)
	end)
	at(39, function()
		rawSave(slots({ [15] = 49, [9] = 10 }))
	end)
	check(41, 'r2_order_refused (a02)', function()
		local text, w = textSince(39, 'not linked to the centre'), latest()
		return text ~= nil and sameSlots(w.slots, mem.kept), (text or 'no refusal text') .. '; wheel ' .. slotsText(w.slots)
	end)
	-- a02: a vessel with a gem number past the list (checked before anything reads that gem)
	at(40.5, function()
		local vessels = vesselsNow()
		vessels[0] = 0xFFFF
		rawSave(mem.kept, vessels)
	end)
	check(41.8, 'r2_vessel_out_of_range_refused (a02)', function()
		local text, w = textSince(40.5, 'does not fit its vessel'), latest()
		return text ~= nil and sameSlots(w.slots, mem.kept) and sameVessels(vesselsNow(), mem.keptVessels),
			string.format('%s; wheel %s, vessels %s (were %s)', text or 'no refusal text', slotsText(w.slots), vesselsText(vesselsNow()), vesselsText(mem.keptVessels))
	end)
	at(42, function()
		-- one point more than the character has: levels, extras and its grade IV mods (each a point; the mods keep their
		-- grades between runs, so the first run has none)
		local s = W().WheelModel.newState(latest())
		mem.over = W().WheelModel.available(s) + 1 - 60
		rawSave(slots({ [15] = 50, [9] = 10, [16] = mem.over }))
	end)
	check(44, 'r2_total_refused (a02)', function()
		local text, w = textSince(42, 'more points than you have'), latest()
		return text ~= nil and sameSlots(w.slots, mem.kept), (text or 'no refusal text') .. '; wheel ' .. slotsText(w.slots)
	end)
	-- a02: a gem of another domain in the Green vessel
	at(43.5, function()
		local vessels = vesselsNow()
		for _, gem in ipairs(latest().gems) do
			if gem.domain ~= 0 then
				vessels[0] = gem.index
				mem.wrongGem = gem.index
				break
			end
		end
		rawSave(mem.kept, vessels)
	end)
	check(44.6, 'r2_vessel_wrong_domain_refused (a02)', function()
		local text, w = textSince(43.5, 'does not fit its vessel'), latest()
		return mem.wrongGem ~= nil and text ~= nil and sameSlots(w.slots, mem.kept) and sameVessels(vesselsNow(), mem.keptVessels),
			string.format('gem %s (not Green) in the Green vessel: %s; vessels %s (were %s)', tostring(mem.wrongGem), text or 'no refusal text', vesselsText(vesselsNow()), vesselsText(mem.keptVessels))
	end)
	-- a03: level 100 now (the server, T+45): 50 points, 60 spent
	at(47, request)
	check(49, 'r2_over_limit_seen (a03)', function()
		local w = latestSince(47)
		if not w then
			return false, 'no wheel'
		end
		local s = W().WheelModel.newState(w)
		return w.points == 50 and sameSlots(w.slots, mem.kept) and W().WheelModel.overLimit(s),
			string.format('points %d, %s, over the limit %s', w.points, slotsText(w.slots), tostring(W().WheelModel.overLimit(s)))
	end)
	at(50, function()
		rawSave(slots({ [15] = 50, [9] = 11 }))
	end)
	check(52, 'r2_over_limit_add_refused (a03)', function()
		local text = textSince(50, 'more points than you have')
		return text ~= nil, text or 'no refusal text'
	end)
	at(53, function()
		save(slots({ [15] = 50 }))
	end)
	check(55, 'r2_take_out_kept (a03)', function()
		local w = latestSince(53)
		return w and sameSlots(w.slots, slots({ [15] = 50 })), w and slotsText(w.slots) or 'no wheel after the save'
	end)
	-- a04/a05: outside a protection zone (the server, T+57)
	at(59, request)
	check(61, 'r2_outside_options (a05)', function()
		local w = latestSince(59)
		return w and w.options == 2, 'options ' .. tostring(w and w.options)
	end)
	at(62, function()
		rawSave(slots({ [15] = 40 }))
	end)
	check(64, 'r2_outside_take_refused (a04)', function()
		local text, w = textSince(62, 'outside a protection zone'), latest()
		return text ~= nil and sameSlots(w.slots, slots({ [15] = 50 })), (text or 'no refusal text') .. '; wheel ' .. slotsText(w.slots)
	end)
	at(65, function()
		rawSave(slots({ [15] = 50, [9] = 20 }))
	end)
	check(67, 'r2_outside_add_kept (a04)', function()
		local w = latestSince(65)
		return w and sameSlots(w.slots, slots({ [15] = 50, [9] = 20 })), w and slotsText(w.slots) or 'no wheel after the save'
	end)
	-- a04: outside, a vessel changed with the points as they are takes something out too
	at(66.4, function()
		local vessels = vesselsNow()
		mem.outsideVessels = vesselsNow()
		local emptied = false
		for domain = 0, 3 do
			if vessels[domain] ~= nil then
				vessels[domain] = nil
				emptied = true
				break
			end
		end
		if not emptied then
			-- (no gem socketed: the first gem into its own vessel)
			local gem = latest().gems[1]
			if gem then
				vessels[gem.domain] = gem.index
			end
		end
		rawSave(slots({ [15] = 50, [9] = 20 }), vessels)
	end)
	-- a02: outside too, the gem number is checked before the place rule reads that gem
	at(67.8, function()
		local vessels = vesselsNow()
		vessels[0] = 0xFFFF
		rawSave(slots({ [15] = 50, [9] = 20 }), vessels)
	end)
	at(68.3, function()
		local gem0 = gemByIndex(latest(), 0)
		mem.gem0Outside = gem0 and gem0.locked
		rawGem(3, 0)
	end)
	check(69.2, 'r2_outside_vessel_refused (a04)', function()
		local text = textSince(66.4, 'only add points')
		return text ~= nil and sameVessels(vesselsNow(), mem.outsideVessels),
			string.format('%s; vessels %s (were %s)', text or 'no refusal text', vesselsText(vesselsNow()), vesselsText(mem.outsideVessels or {}))
	end)
	check(69.2, 'r2_outside_vessel_out_of_range_refused (a02)', function()
		local text, w = textSince(67.8, 'does not fit its vessel'), latest()
		return text ~= nil and sameSlots(w.slots, slots({ [15] = 50, [9] = 20 })), (text or 'no refusal text') .. '; wheel ' .. slotsText(w.slots)
	end)
	-- a05: a protection zone square the old temple test missed (the server, T+71)
	at(73, request)
	check(75, 'r2_any_protection_zone (a05)', function()
		local w = latestSince(73)
		return w and w.options == 1, 'options ' .. tostring(w and w.options)
	end)
	-- (the refused gem action of T+68.3: gem 0's lock as it was, in the wheel of T+73)
	check(75, 'r2_outside_gem_refused (a04)', function()
		local text = textSince(68.3, 'only be changed in a protection zone')
		local gem0 = gemByIndex(latestSince(73), 0)
		return text ~= nil and gem0 ~= nil and gem0.locked == mem.gem0Outside,
			string.format('%s; gem 0 locked %s (was %s)', text or 'no refusal text', tostring(gem0 and gem0.locked), tostring(mem.gem0Outside))
	end)
	-- b08: slice 3 opened through slice 2 (level 700: 650 points)
	at(78, request)
	at(80, function()
		mem.b08 = slots({ [15] = 50, [14] = 75, [13] = 100, [7] = 150, [2] = 150, [3] = 100 })
		save(mem.b08)
	end)
	check(82, 'r2_slot3_through_2 (b08)', function()
		local w = latestSince(80)
		return w and sameSlots(w.slots, mem.b08), w and slotsText(w.slots) or 'no wheel after the save'
	end)
	-- b05: Blue 300 (the server checks Combat Mastery's stage, T+86)
	at(83, function()
		save(slots({ [21] = 50, [20] = 75, [27] = 75, [19] = 100 }))
	end)
	check(85, 'r2_blue_300_kept', function()
		local w = latestSince(83)
		return w and sameSlots(w.slots, slots({ [21] = 50, [20] = 75, [27] = 75, [19] = 100 })), w and slotsText(w.slots) or 'no wheel after the save'
	end)
	-- (a knight's 23; the empty list b16 guards against belongs to no vocation of ours: this counts, it cannot tell b16)
	check(87, 'r2_supreme_list', function()
		local w = latest()
		mem.gems0 = #w.gems
		return #w.supremeOrder == 23, #w.supremeOrder .. ' supreme mods listed, ' .. mem.gems0 .. ' gems revealed'
	end)
end

-- ------------------------------------------------------------------------------- round 3: gems and the workshop
local function round3()
	-- b09: the server cleared the starter gems' flag (T+90): they come with this answer; c11: each one's first mod a plain
	-- elemental resistance
	at(92, request)
	check(94, 'r3_starter_gems_at_once (b09, c11)', function()
		local w = latestSince(92)
		if not w then
			return false, 'no wheel'
		end
		local elemental, kinds = {}, 0
		for id, mod in pairs(W().WheelData.mods.basic) do
			for _, key in ipairs({ 'General_FireResistance', 'General_IceResistance', 'General_EnergyResistance', 'General_EarthResistance' }) do
				if mod.key == key then
					elemental[id] = true
					kinds = kinds + 1
				end
			end
		end
		local other = {}
		for index = mem.gems0, mem.gems0 + 7 do
			local gem = gemByIndex(w, index)
			if not gem or not elemental[gem.mods[1]] then
				other[#other + 1] = index .. ': ' .. tostring(gem and gem.mods[1])
			end
		end
		return #w.gems == mem.gems0 + 8 and kinds == 4 and #other == 0, string.format('%d gems (had %d); the new ones\' first mods %s', #w.gems, mem.gems0,
			#other == 0 and 'all fire, ice, energy or earth resistance' or ('not those: ' .. table.concat(other, ', ')))
	end)
	-- a07: no gold (the server, T+95): refused, nothing taken (the server counts the gems, T+98.5)
	at(96, function()
		rawGem(1, 0)
	end)
	check(98, 'r3_reveal_no_gold (a07)', function()
		local text = textSince(96, 'Revealing this gem costs 125,000 gold')
		return text ~= nil, text or 'no refusal text'
	end)
	-- (this gem stays to the next run, the newest of the gems it finds: see the cleanup)
	at(100, function()
		W().WheelNet.gemAction(W().WheelNet.GEM_ACTIONS.reveal, 0)
	end)
	check(102, 'r3_reveal (a07)', function()
		local w = latestSince(100)
		return w and #w.gems == mem.gems0 + 9, string.format('%s gems (want %d)', w and #w.gems or '?', mem.gems0 + 9)
	end)
	-- a06: a two-byte index past 255; then gem 0 locked with one byte and unlocked with two
	at(103, function()
		local w = latest()
		mem.count = #w.gems
		mem.gem0Locked = gemByIndex(w, 0) and gemByIndex(w, 0).locked
		rawGem(3, 0x00, 0x01) -- (index 256)
	end)
	at(105, request)
	check(107, 'r3_two_byte_index (a06)', function()
		local w = latestSince(105)
		local gem0 = w and gemByIndex(w, 0)
		if mem.count > 256 then
			local gem = gemByIndex(w, 256)
			return gem ~= nil and gem0.locked == mem.gem0Locked, 'gem 256 acted on, gem 0 untouched'
		end
		local text = textSince(103, 'That gem was not found.')
		return text ~= nil and gem0 ~= nil and gem0.locked == mem.gem0Locked,
			string.format('%s; gem 0 locked %s (was %s; the old server read one byte: gem 0)', text or 'no text', tostring(gem0 and gem0.locked), tostring(mem.gem0Locked))
	end)
	at(108, function()
		rawGem(3, 0x00) -- (one byte: gem 0)
	end)
	check(110, 'r3_one_byte_lock (a06)', function()
		local w = latestSince(108)
		local gem0 = w and gemByIndex(w, 0)
		return gem0 ~= nil and gem0.locked == not mem.gem0Locked, 'gem 0 locked ' .. tostring(gem0 and gem0.locked)
	end)
	at(110.5, function()
		rawGem(3, 0x00, 0x00) -- (two bytes: gem 0)
	end)
	check(112.5, 'r3_two_byte_lock (a06)', function()
		local w = latestSince(110.5)
		local gem0 = w and gemByIndex(w, 0)
		mem.grades = { basic = {}, supreme = {} }
		for id, g in pairs(latest().basicGrades) do
			mem.grades.basic[id] = g
		end
		for id, g in pairs(latest().supremeGrades) do
			mem.grades.supreme[id] = g
		end
		return gem0 ~= nil and gem0.locked == mem.gem0Locked, 'gem 0 locked ' .. tostring(gem0 and gem0.locked)
	end)
	-- a01: mod ids that are not the player's (the server checks the gold and fragments, T+117.5)
	at(113, function()
		rawGem(4, 1, 200) -- (a basic mod id past the list)
	end)
	at(114, function()
		rawGem(4, 0, 25) -- (a paladin's supreme mod; the tester is a knight)
	end)
	at(115, function()
		rawGem(4, 7, 0) -- (no such fragment kind)
	end)
	at(116, request)
	check(118, 'r3_foreign_mod_ids (a01)', function()
		local w = latestSince(116)
		if not w then
			return false, 'no wheel'
		end
		for id, g in pairs(w.basicGrades) do
			if mem.grades.basic[id] ~= g then
				return false, 'basic mod ' .. id .. ' changed'
			end
		end
		for id, g in pairs(w.supremeGrades) do
			if mem.grades.supreme[id] ~= g then
				return false, 'supreme mod ' .. id .. ' changed'
			end
		end
		return true, 'every grade as before; the server still answers'
	end)
	-- c06: the supreme mod SUPREME_MOD from grade 0 (the server resets it before the login: each run used up one more
	-- mod) to grade III (the server checks the prices, T+119.5 and T+121.5)
	at(118.5, function()
		mem.supremeBefore = latest().supremeGrades[SUPREME_MOD]
		if mem.supremeBefore == 0 then
			W().WheelNet.gemAction(W().WheelNet.GEM_ACTIONS.upgrade, 0, SUPREME_MOD)
		end
	end)
	at(120.5, function()
		if mem.supremeBefore == 0 then
			W().WheelNet.gemAction(W().WheelNet.GEM_ACTIONS.upgrade, 0, SUPREME_MOD)
		end
	end)
	check(121, 'r3_supreme_at_grade_iii (c06)', function()
		local w = latestSince(120.5)
		local g = w and w.supremeGrades[SUPREME_MOD]
		return mem.supremeBefore == 0 and g == 2, string.format('supreme mod %d at grade %s before (want 0: reset before the login), %s after (want 2 = III)',
			SUPREME_MOD, tostring(mem.supremeBefore), tostring(g))
	end)
	-- b04: a basic mod up to grade IV (up to three upgrades), then the Blue quarter at 249 and 250 points
	local function upgradeBasic()
		local w = latest()
		if not mem.basic then
			local best
			for _, id in ipairs(w.basicOrder) do
				local g = w.basicGrades[id] or 0
				if g == 3 then
					best = id
					break
				end
				if not best or g > (w.basicGrades[best] or 0) then
					best = id
				end
			end
			mem.basic = best
		end
		if (w.basicGrades[mem.basic] or 0) < 3 then
			W().WheelNet.gemAction(W().WheelNet.GEM_ACTIONS.upgrade, 1, mem.basic)
		end
	end
	at(122.5, upgradeBasic)
	at(124.5, upgradeBasic)
	at(126.5, upgradeBasic)
	at(128.5, request)
	check(130.5, 'r3_grade_iv (b04)', function()
		local w = latestSince(128.5)
		local g = w and w.basicGrades[mem.basic]
		return g == 3, string.format('basic mod %s at grade %s (want 3 = IV)', tostring(mem.basic), tostring(g))
	end)
	at(131, function()
		save(slots({ [21] = 50, [20] = 75, [27] = 75, [19] = 49 }))
	end)
	at(134, function()
		save(slots({ [21] = 50, [20] = 75, [27] = 75, [19] = 50 }))
	end)
	-- c04: a lesser Green gem in the Green vessel at Dormant (slice 15 only): +1 flat damage and healing
	at(137, function()
		local w = latest()
		for _, gem in ipairs(w.gems) do
			if gem.domain == 0 and gem.quality == 0 and not gem.locked then
				mem.lesser = gem.index
			end
		end
		local vessels = vesselsNow()
		vessels[0] = mem.lesser
		save(slots({ [15] = 50 }), vessels)
	end)
	at(139, askOffence)
	check(141, 'r3_vessel_bonus (c04)', function()
		local w = latest()
		local flat = flatSince(139)
		return mem.lesser ~= nil and isSocketed(w, mem.lesser) and flat == 1,
			string.format('lesser Green gem %s socketed %s, the wheel\'s flat damage %s (want 1)', tostring(mem.lesser), tostring(isSocketed(w, mem.lesser)), tostring(flat))
	end)
	-- b06: switching the socketed gem's domain empties its vessel, and its +1 goes with it
	at(142, function()
		if mem.lesser then
			rawGem(2, mem.lesser % 256, math.floor(mem.lesser / 256)) -- (the index as two bytes, low first)
		end
	end)
	check(144, 'r3_rotate_empties_vessel (b06)', function()
		local w = latestSince(142)
		local gem = w and gemByIndex(w, mem.lesser)
		return gem ~= nil and gem.domain == 1 and not isSocketed(w, mem.lesser),
			string.format('gem %s now in domain %s, socketed %s', tostring(mem.lesser), tostring(gem and gem.domain), tostring(isSocketed(w, mem.lesser)))
	end)
	at(144.3, askOffence)
	check(146, 'r3_rotate_drops_bonus (b06)', function()
		local flat = flatSince(144.3)
		return flat == 0, 'the wheel\'s flat damage ' .. tostring(flat) .. ' (want 0: the gem left its vessel)'
	end)
	-- #4118: a socketed lesser gem dismantled leaves its vessel, its +1 with it. One of this run's new lesser gems (not the
	-- newest, which stays) in its own vessel at Dormant
	at(146.3, function()
		mem.d = {}
		local w = latest()
		mem.d.count = #w.gems
		for index = #w.gems - 2, mem.gems0, -1 do
			local gem = gemByIndex(w, index)
			if gem and gem.quality == 0 and not gem.locked then
				mem.d.index, mem.d.domain = index, gem.domain
				break
			end
		end
		if mem.d.index then
			local vessels = vesselsNow()
			vessels[mem.d.domain] = mem.d.index
			save(slots(RESONANCE1[mem.d.domain]), vessels)
		end
	end)
	at(148.3, askOffence)
	at(150, function()
		mem.d.flatBefore = flatSince(148.3)
		mem.d.socketed = mem.d.index ~= nil and isSocketed(latest(), mem.d.index)
	end)
	at(150.3, function()
		if mem.d.index then
			W().WheelNet.gemAction(W().WheelNet.GEM_ACTIONS.dismantle, mem.d.index)
		end
	end)
	at(152.3, askOffence)
	check(154, 'r3_dismantle_socketed (4118)', function()
		local w, d = latestSince(150.3), mem.d or {}
		local flat = flatSince(152.3)
		local emptied = w ~= nil and d.domain ~= nil and vesselsNow()[d.domain] == nil
		return d.socketed and d.flatBefore == 1 and w ~= nil and d.count ~= nil and #w.gems == d.count - 1 and emptied and flat == 0,
			string.format('lesser gem %s socketed %s, flat damage %s (want 1); dismantled: %s gems (had %s), its vessel empty %s, flat damage %s (want 0)',
				tostring(d.index), tostring(d.socketed), tostring(d.flatBefore), w and #w.gems or '?', tostring(d.count), tostring(emptied), tostring(flat))
	end)
	-- c05: a regular gem's second mod at a higher grade than its first works at the first one's grade (the Cyclopedia's
	-- resistances show what the wheel gives). One of this run's starter gems, its second mod upgraded once when both are
	-- at one grade (the server put grades II and III back to I before the login), in its vessel at Awakened alone
	at(154.3, function()
		local w = latest()
		local capped, level
		for index = mem.gems0, #w.gems - 1 do
			local gem = gemByIndex(w, index)
			if gem and gem.quality == 1 and gem.mods[2] then
				local g1, g2 = w.basicGrades[gem.mods[1]] or 0, w.basicGrades[gem.mods[2]] or 0
				local entry = { index = index, domain = gem.domain, m1 = gem.mods[1], m2 = gem.mods[2], upgrade = g2 == g1 }
				if g2 > g1 then
					capped = capped or entry
				elseif g2 == g1 and g2 < 3 then
					level = level or entry
				end
			end
		end
		mem.cap = capped or level or {}
		if mem.cap.upgrade then
			W().WheelNet.gemAction(W().WheelNet.GEM_ACTIONS.upgrade, 1, mem.cap.m2)
		end
	end)
	at(155.8, function()
		if mem.cap and mem.cap.index then
			save(slots(RESONANCE2[mem.cap.domain]), { [mem.cap.domain] = mem.cap.index })
		end
	end)
	at(157.8, askDefence)
	check(159.5, 'r3_grade_cap (c05)', function()
		local c, w = mem.cap or {}, latest()
		if not c.index then
			return false, 'no regular gem among the new ones'
		end
		local g1, g2 = w.basicGrades[c.m1] or 0, w.basicGrades[c.m2] or 0
		-- a mod's resistances at a grade (0-3), added by element id, in hundredths of a percent
		local function add(out, id, grade)
			local mod = W().WheelData.mods.basic[id]
			local grades = mod and (mod.grades or (mod.byVocation and mod.byVocation[1]))
			for _, e in ipairs(grades and grades[grade + 1] or {}) do
				if e.kind == 'resist' then
					out[ELEMENT[e.element]] = (out[ELEMENT[e.element]] or 0) + e.value
				end
			end
			return out
		end
		local want = add(add({}, c.m1, g1), c.m2, math.min(g1, g2))
		local uncapped = add(add({}, c.m1, g1), c.m2, g2)
		local entry = defence[#defence]
		local got = {}
		for _, r in ipairs(entry and entry.at >= since(157.8) and entry.data.resistances or {}) do
			got[r.element] = r.value
		end
		local same, differs, parts = entry ~= nil and entry.at >= since(157.8), false, {}
		for element = 0, 10 do
			local value = (want[element] or 0) / 10000
			if math.abs((got[element] or 0) - value) > 0.00005 then
				same = false
			end
			differs = differs or (want[element] or 0) ~= (uncapped[element] or 0)
			if (got[element] or 0) ~= 0 or value ~= 0 then
				parts[#parts + 1] = string.format('element %d %.2f%% (want %.2f%%, uncapped %.2f%%)', element, (got[element] or 0) * 100, value * 100, (uncapped[element] or 0) / 100)
			end
		end
		return g2 > g1 and differs and isSocketed(w, c.index) and same,
			string.format('gem %d: mod %d at grade %d, mod %d at grade %d, socketed %s; %s', c.index, c.m1, g1, c.m2, g2, tostring(isSocketed(w, c.index)),
				#parts > 0 and table.concat(parts, ', ') or 'no resistances arrived')
	end)
	-- a07, the Fragment Workshop's refusals: no fragments (the server put them aside, T+160), then no gold (T+162.5); each
	-- says why and takes nothing (the server counts, T+162.5 and T+165)
	at(161.2, function()
		local w = latest()
		for _, id in ipairs(w.basicOrder) do
			if (w.basicGrades[id] or 0) == 0 and id ~= (mem.cap or {}).m2 then
				mem.z = id
				break
			end
		end
		if mem.z then
			W().WheelNet.gemAction(W().WheelNet.GEM_ACTIONS.upgrade, 1, mem.z)
		end
	end)
	at(163.7, function()
		if mem.z then
			W().WheelNet.gemAction(W().WheelNet.GEM_ACTIONS.upgrade, 1, mem.z)
		end
	end)
	at(164.3, request)
	check(166, 'r3_workshop_refusals (a07)', function()
		local fragments, gold = textSince(161.2, 'needs 5 lesser fragments'), textSince(163.7, 'costs 2,000,000 gold')
		local w = latestSince(164.3)
		local g = w and mem.z and w.basicGrades[mem.z]
		return fragments ~= nil and gold ~= nil and g == 0,
			string.format('basic mod %s: %s; %s; at grade %s (want 0)', tostring(mem.z), fragments or 'no fragments refusal', gold or 'no gold refusal', tostring(g))
	end)
	-- the gems this run revealed, dismantled again (newest first, so the others keep their numbers) but the newest, which
	-- stays to the next run; instead the newest one free of those this run found goes (the server checks, after round 5's
	-- logout, that the database follows both: a08)
	at(166.5, function()
		local w = latest()
		for index = #w.gems - 2, mem.gems0, -1 do
			local gem = gemByIndex(w, index)
			if gem and not gem.locked then
				W().WheelNet.gemAction(W().WheelNet.GEM_ACTIONS.dismantle, index)
			end
		end
		for index = mem.gems0 - 1, 1, -1 do
			local gem = gemByIndex(w, index)
			if gem and not gem.locked and not isSocketed(w, index) then
				W().WheelNet.gemAction(W().WheelNet.GEM_ACTIONS.dismantle, index)
				break
			end
		end
	end)
end

-- ------------------------------------------------------------------------------- round 4: Gift of Life, the monk quest
local function round4()
	check(180, 'r4_gift_of_life_told (b01, b02)', function()
		local paused, running, ready = false, false, false
		for _, p in ipairs(passive) do
			-- (from a second early: the server's clock starts up to a few tenths before this one, so its message at T+172
			-- can arrive just before since(172); nothing before it counts down from 3)
			if p.at >= since(171) and p.at < since(175) and p.current == 3 and not p.canDecay then
				paused = true
			elseif p.at >= since(175) and p.canDecay then
				running = true
			end
			if p.at >= since(175) and p.current == 0 then
				ready = true
			end
		end
		return paused and running and ready, string.format('paused in the temple %s, counting outside %s, ready (0 s) %s; %d messages', tostring(paused), tostring(running), tostring(ready), #passive)
	end)
	at(186, request)
	check(188, 'r4_monk_quest_knight (c09)', function()
		local w = latestSince(186)
		return w and w.extraPoints == 10 and w.monkBonus == 10, string.format('extra points %s, monk bonus %s (want 10, 10)', tostring(w and w.extraPoints), tostring(w and w.monkBonus))
	end)
end

-- ------------------------------------------------------------------------------- helpers for round 5
local function S()
	return W().get()
end

local function wheelWindow()
	return rootWidget:recursiveGetChildById('wheelWindow')
end

local function copyTable(t)
	if type(t) ~= 'table' then
		return t
	end
	local c = {}
	for k, v in pairs(t) do
		c[k] = copyTable(v)
	end
	return c
end

-- a tap as a player makes it on our buttons, which act on release (WheelUI.onTap and onHold): the widget must be shown,
-- on, and laid out (a step after it was made)
local function tap(widget)
	if not widget or widget:isDestroyed() or not widget:isVisible() or not widget:isEnabled() or not widget.onMouseRelease then
		return false
	end
	local r = widget:getRect()
	if r.width <= 0 or r.height <= 0 then
		return false
	end
	local pos = { x = r.x + math.floor(r.width / 2), y = r.y + math.floor(r.height / 2) }
	if widget.onMousePress then
		widget.onMousePress(widget, pos, MouseLeftButton)
	end
	widget.onMouseRelease(widget, pos, MouseLeftButton)
	return true
end

-- a plain button (the small windows' OK and Cancel)
local function click(widget)
	if widget and not widget:isDestroyed() and widget:isEnabled() and widget.onClick then
		widget.onClick(widget)
		return true
	end
	return false
end

-- the newest small window on the screen with these parts (the wheel's small windows have no ids)
local function smallWindow(...)
	local ids = { ... }
	local children = rootWidget:getChildren()
	for i = #children, 1, -1 do
		local c = children[i]
		if c:isVisible() and c:getId() ~= 'wheelWindow' then
			local all = true
			for _, id in ipairs(ids) do
				if not c:recursiveGetChildById(id) then
					all = false
					break
				end
			end
			if all then
				return c
			end
		end
	end
	return nil
end

local function presetsWindow()
	return smallWindow('list', 'buttons', 'notes')
end

local function inputWindow()
	return smallWindow('field', 'question', 'problem')
end

local function confirmWindow()
	return smallWindow('lines', 'ok', 'cancel')
end

-- every text in a part of a window, in order
local function textOf(panel)
	local parts = {}
	local function walk(w)
		for _, c in ipairs(w:getChildren()) do
			if c:getText() ~= '' then
				parts[#parts + 1] = c:getText()
			end
			walk(c)
		end
	end
	if panel then
		walk(panel)
	end
	return table.concat(parts, ' ')
end

local function presetButton(text)
	local pw = presetsWindow()
	local box = pw and pw:recursiveGetChildById('buttons')
	for _, b in ipairs(box and box:getChildren() or {}) do
		if b:getText() == text then
			return b
		end
	end
	return nil
end

-- the preset rows, in order (inside the list's scroll area)
local function presetRows()
	local pw = presetsWindow()
	local list = pw and pw:recursiveGetChildById('list')
	local rows = {}
	local function walk(w)
		for _, c in ipairs(w:getChildren()) do
			if c:getChildById('info') and c:getChildById('name') then
				rows[#rows + 1] = c
			else
				walk(c)
			end
		end
	end
	if list then
		walk(list)
	end
	return rows
end

local function presetNames()
	local names = {}
	for _, e in ipairs(W().WheelPresets.list()) do
		names[#names + 1] = e.name
	end
	return table.concat(names, ', ')
end

-- a text into the input window, then OK: the window's complaint, or nil when it took the text and closed
local function answer(text)
	local iw = inputWindow()
	if not iw then
		return 'no input window'
	end
	iw:recursiveGetChildById('field'):setText(text)
	click(iw:recursiveGetChildById('ok'))
	if iw:isDestroyed() then
		return nil
	end
	return iw:recursiveGetChildById('problem'):getText()
end

-- the window's text, as the Helper suite checks it: wider than its box, past the window's edge or bottom, past its
-- card's bottom, or under another part of its row; by set (live, size_1280, size_1020, phone, phone_small), with a
-- picture (wheel_<picture>.png, collected by the runner)
local layoutSets = {}
local function textSpan(widget)
	local rect, size = widget:getRect(), widget:getTextSize()
	local width = (size and size.width > 0) and size.width or rect.width
	local align, offset = widget:getTextAlign(), widget:getTextOffset()
	local x = rect.x + offset.x
	if math.floor(align / AlignHorizontalCenter) % 2 == 1 then
		x = rect.x + math.floor((rect.width - width) / 2)
	elseif math.floor(align / AlignRight) % 2 == 1 then
		x = rect.x + rect.width - width
	end
	return x, width, rect
end

-- where a widget's text ends at the bottom: its lines' height placed by its vertical alignment (a window's title sits at
-- the top of the window's whole rectangle)
local function textBottom(widget, rect)
	local size = widget:getTextSize()
	local height = (size and size.height > 0) and size.height or rect.height
	local align, offset = widget:getTextAlign(), widget:getTextOffset()
	local y = rect.y + offset.y
	if math.floor(align / AlignVerticalCenter) % 2 == 1 then
		y = rect.y + math.floor((rect.height - height) / 2)
	elseif math.floor(align / AlignBottom) % 2 == 1 then
		y = rect.y + rect.height - height
	end
	return y + height
end

-- the part of rectangle a inside b (no width or height when outside)
local function clipTo(a, b)
	local x, y = math.max(a.x, b.x), math.max(a.y, b.y)
	local right, bottom = math.min(a.x + a.width, b.x + b.width), math.min(a.y + a.height, b.y + b.height)
	return { x = x, y = y, width = math.max(0, right - x), height = math.max(0, bottom - y) }
end

local function overlaps(a, b)
	return a.width > 0 and a.height > 0 and b.width > 0 and b.height > 0 and a.x < b.x + b.width and b.x < a.x + a.width
		and a.y < b.y + b.height and b.y < a.y + a.height
end

-- a part with a background colour: a card for the texts in it (WheelCard is one)
local function hasBackground(w)
	local colour = w:getBackgroundColor()
	return colour ~= nil and (colour.a or 0) > 0
end

-- a part that shows something a text can disappear under: a text, a picture, an item, a colour
local function paints(w)
	if w:getText() ~= '' or w:getImageSource() ~= '' then
		return true
	end
	local class = w:getClassName()
	if class == 'UIItem' or class == 'UICreature' then
		return true
	end
	return hasBackground(w)
end

local function describe(w)
	local id = w:getId()
	if id ~= '' and not id:find('^widget%d+$') then
		return id
	end
	if w:getText() ~= '' then
		return w:getClassName() .. ' "' .. w:getText():sub(1, 20) .. '"'
	end
	local source = w:getImageSource()
	return w:getClassName() .. (source ~= '' and (' ' .. (source:match('[^/]+$') or source)) or '')
end

local function checkLayout(set, picture, root)
	local L = layoutSets[set] or { issues = {}, texts = 0, pictures = 0 }
	layoutSets[set] = L
	local function issue(text)
		L.issues[#L.issues + 1] = picture .. ': ' .. text
	end
	if not root or root:isDestroyed() or not root:isVisible() then
		issue('not shown')
		return
	end
	L.pictures = L.pictures + 1
	L.screen = rootWidget:getSize()
	L.wheel = S() and S().size
	local frame = root:getRect()
	local edge = frame.x + frame.width - 6 -- (inside the window's frame)
	local floor = frame.y + frame.height - 6
	-- every shown part in drawing order (a part before its children, the children in order), with the area its
	-- clipping parents leave on screen, the nearest card around it and whether it sits in a scroll area; a part's
	-- descendants are the next ones up to its `last`
	local all, count = {}, 0
	local function walk(w, clip, onArt, card, inScroll)
		count = count + 1
		local rect = w:getRect()
		local entry = { w = w, order = count, rect = rect, clip = clip, seen = clipTo(rect, clip), onArt = onArt, card = card, inScroll = inScroll }
		all[#all + 1] = entry
		local inner = w:isClipping() and clipTo(rect, clip) or clip
		local childCard = (w ~= root and hasBackground(w)) and rect or card
		local childScroll = inScroll or w:getClassName() == 'UIScrollArea'
		for _, child in ipairs(w:getChildren()) do
			if child:isVisible() then
				walk(child, inner, onArt or w:getId() == 'canvasHolder', childCard, childScroll)
			end
		end
		entry.last = count
	end
	walk(root, frame, false, nil, false)
	for _, e in ipairs(all) do
		local text = e.w:getText()
		if text ~= '' and e.w:getClassName() ~= 'UITextEdit' then
			L.texts = L.texts + 1
			local x, width, rect = textSpan(e.w)
			local label = '"' .. (text:gsub('\n', ' ')):sub(1, 40) .. '"'
			if width > rect.width + 1 then
				issue(string.format('%s is wider than its box (%d > %d px)', label, width, rect.width))
			elseif x + width > edge then
				issue(string.format('%s runs past the window edge by %d px', label, x + width - edge))
			end
			-- the bottom: past its card or the window's frame, or cut off by a part that clips it (a text in a scroll area
			-- may go on below: it scrolls into view)
			if not e.inScroll then
				local bottom = textBottom(e.w, rect)
				if e.card and not e.onArt and bottom > e.card.y + e.card.height + 1 then
					issue(string.format('%s runs past its card\'s bottom by %d px', label, bottom - e.card.y - e.card.height))
				elseif bottom > floor then
					issue(string.format('%s runs past the window\'s bottom by %d px', label, bottom - floor))
				elseif bottom > e.clip.y + e.clip.height + 1 then
					issue(string.format('%s is cut off at the bottom by %d px', label, bottom - e.clip.y - e.clip.height))
				end
			end
			-- under any part drawn after it that shows something (the wheel's own drawing is layers by design: its
			-- centre label sits on the art, so only its width is checked)
			local span = clipTo({ x = x, y = rect.y, width = width, height = rect.height }, e.clip)
			if not e.onArt and span.width > 0 and span.height > 0 then
				for _, o in ipairs(all) do
					if o.order > e.last and overlaps(span, o.seen) and paints(o.w) then
						issue(string.format('%s runs under %s', label, describe(o.w)))
						break
					end
				end
			end
		end
	end
	pcall(g_app.doScreenshot, 'wheel_' .. picture .. '.png')
end

-- every unused point into the wheel with the slice card's +Max, slice after slice, centre first (as a player fills it)
local function fillAll()
	local st, M, V = S(), W().WheelModel, W().WheelView
	local win = wheelWindow()
	local addAll = win and win:recursiveGetChildById('addAllButton')
	local taps = 0
	for _ = 1, 12 do
		local before = taps
		for id = 1, 36 do
			if M.unused(st.draft) <= 0 then
				return taps
			end
			if V.canAdd(id) > 0 then
				st.selected = id
				V.refresh()
				if tap(addAll) then
					taps = taps + 1
				end
			end
		end
		if taps == before then
			break
		end
	end
	return taps
end

-- ------------------------------------------------------------------------------- round 5: the window itself
-- On the server's wheel, through the window's own buttons: every point placed with +Max and saved with Apply (a grade IV
-- mod's point included: the server counts it without sending it), allocations the rules forbid, the presets, a layout
-- check of every tab, the same wheel after logging out and in (the server checks its side), then the layouts at
-- 1280x800, 1020x644, the phone's and the small phone's on the preview (a druid's wheel with gems and presets)
local function round5()
	local presetsKey = 'lunaris-wheel/presets/' .. cfg.character
	at(192, function()
		-- (what earlier rounds left open: the first-time tour, the "not yet" question of round 1)
		W().showTour(99)
		for _ = 1, 5 do
			local cw = confirmWindow()
			if not cw then
				break
			end
			click(cw:recursiveGetChildById('cancel'))
		end
		W().WheelPresets.close()
		request()
	end)
	at(193, function()
		W().show('Wheel of Destiny')
	end)
	-- every point with +Max, then Apply
	at(194, function()
		local st, M = S(), W().WheelModel
		mem.g = { mode = st and st.mode }
		if not st or st.mode ~= 'live' then
			return
		end
		mem.g.gradeIV = st.draft.gradeIV
		mem.g.plain = M.minimumTotal(st.draft)
		mem.g.available = M.available(st.draft)
		mem.g.taps = fillAll()
		mem.g.unused = M.unused(st.draft)
		mem.g.spent = M.spent(st.draft)
		mem.g.sent = copyTable(st.draft.slots)
		local apply = wheelWindow():recursiveGetChildById('applyButton')
		mem.g.applyOn = apply ~= nil and apply:isEnabled()
		tap(apply)
	end)
	check(197, 'r5_apply_every_point (b04: a grade IV mod gives a point)', function()
		local w, st, g = latestSince(194), S(), mem.g or {}
		local refused = textSince(194, 'Your wheel was not saved')
		local kept = w and g.sent and sameSlots(w.slots, g.sent)
		local ok = kept and (g.gradeIV or 0) >= 1 and g.unused == 0 and g.spent == g.available and g.spent > g.plain and not refused
			and st and #W().WheelModel.changes(st.base, st.draft) == 0
		return ok, string.format('%s; %d taps on +Max; %d points spent = %d from levels and extras + %d from grade IV mods; Apply on %s; the server kept %s%s',
			tostring(g.mode), g.taps or 0, g.spent or 0, g.plain or 0, g.gradeIV or 0, tostring(g.applyOn),
			kept and 'every slice' or (w and slotsText(w.slots) or 'nothing (no wheel)'), refused and ('; ' .. refused) or '')
	end)
	-- what the rules forbid: no point anywhere at 0 unused, none out of a slice an outer one needs, none into a closed one
	at(198, function()
		local st, M, V = S(), W().WheelModel, W().WheelView
		local win = wheelWindow()
		local r = {}
		mem.rules = r
		local before = copyTable(st.draft.slots)
		r.addable = 0
		for id = 1, 36 do
			r.addable = r.addable + V.canAdd(id)
			if not r.open and M.isOpen(st.draft, id) and not M.isFull(st.draft, id) then
				r.open = id
			end
		end
		if r.open then
			st.selected = r.open
			V.refresh()
			r.openTapped = tap(win:recursiveGetChildById('addButton')) or tap(win:recursiveGetChildById('addAllButton'))
		end
		r.noAdd = sameSlots(st.draft.slots, before)
		for id = 1, 36 do
			local ok, why = M.canRemove(st.draft, id, 1)
			if st.draft.slots[id] > 0 and not ok and why == 'needed' then
				r.needed = id
				break
			end
		end
		if r.needed then
			st.selected = r.needed
			V.refresh()
			tap(win:recursiveGetChildById('removeAllButton'))
		end
		r.noCut = sameSlots(st.draft.slots, before)
		for id = 36, 1, -1 do
			if st.draft.slots[id] > 0 and M.canRemove(st.draft, id, st.draft.slots[id]) then
				r.outer = id
				break
			end
		end
		if r.outer then
			st.selected = r.outer
			V.refresh()
			tap(win:recursiveGetChildById('removeAllButton'))
		end
		r.freed = M.unused(st.draft)
		local mid = copyTable(st.draft.slots)
		for id = 1, 36 do
			if not M.isOpen(st.draft, id) then
				r.closed = id
				break
			end
		end
		if r.closed then
			st.selected = r.closed
			V.refresh()
			local addAll = win:recursiveGetChildById('addAllButton')
			r.closedOff = not (addAll:isVisible() and addAll:isEnabled())
			tap(addAll)
		end
		r.noClosed = sameSlots(st.draft.slots, mid)
		tap(win:recursiveGetChildById('resetButton'))
		r.reset = sameSlots(st.draft.slots, st.base.slots)
	end)
	check(198.5, 'r5_wrong_allocations_impossible', function()
		local r = mem.rules or {}
		local ok = r.addable == 0 and r.noAdd and r.openTapped ~= true and r.needed ~= nil and r.noCut and r.outer ~= nil and (r.freed or 0) > 0
			and r.closed ~= nil and r.closedOff and r.noClosed and r.reset
		return ok, string.format('at 0 unused: %d addable, + on open slice %s %s; -Max on slice %s (needed further out) took %s; %d points freed from slice %s, then slice %s (closed: +Max hidden or off %s) took %s; Reset back to the saved wheel %s',
			r.addable or -1, tostring(r.open), r.noAdd and 'did nothing' or 'ADDED', tostring(r.needed), r.noCut and 'nothing' or 'POINTS',
			r.freed or 0, tostring(r.outer), tostring(r.closed), tostring(r.closedOff), r.noClosed and 'nothing' or 'POINTS', tostring(r.reset))
	end)
	-- the presets: from the current wheel, names, an import (refused codes, a planner link with a vessel), the export
	at(199, function()
		g_settings.remove(presetsKey)
		g_settings.save()
		W().fillPresets()
		mem.p = {}
		tap(wheelWindow():recursiveGetChildById('presetsButton'))
	end)
	at(199.5, function()
		mem.p.openedEmpty = presetsWindow() ~= nil and #W().WheelPresets.list() == 0
		tap(presetButton('New From Current'))
		mem.p.newProblem = answer('Suite Preset')
	end)
	-- the new preset is on disk at once, by the window's own save (the presets were taken out of the file at T+199): a
	-- phone app that Android kills keeps only what is on disk
	check(199.7, 'r5_preset_saved_to_disk', function()
		local ok, text = pcall(function()
			return g_resources.fileExists('/config.otml') and g_resources.readFileContents('/config.otml') or ''
		end)
		local found = ok and type(text) == 'string' and text:find('Suite Preset', 1, true) ~= nil
		return found, found and 'the settings file (config.otml) names "Suite Preset"' or ('not in the settings file' .. (ok and '' or (': ' .. tostring(text))))
	end)
	check(200, 'r5_preset_from_current', function()
		local list, st = W().WheelPresets.list(), S()
		local e = list[1] or {}
		local same = e.code == W().WheelPresets.codeOf(st.draft) and e.points == W().WheelModel.spent(st.draft)
		return mem.p.openedEmpty and mem.p.newProblem == nil and #list == 1 and e.name == 'Suite Preset' and same,
			string.format('opened empty %s, presets: %s (%s points), the wheel\'s own code %s', tostring(mem.p.openedEmpty), presetNames(), tostring(e.points), tostring(same))
	end)
	at(200.2, function()
		tap(presetButton('New Empty'))
		mem.p.dupProblem = answer('suite PRESET')
		mem.p.longProblem = answer(string.rep('x', 25))
		mem.p.emptyProblem = answer('Empty One')
	end)
	check(200.6, 'r5_preset_names', function()
		local list = W().WheelPresets.list()
		local e = list[2] or {}
		local w = e.code and W().WheelCodec.decode(e.code)
		local zero = w ~= nil
		for i = 1, 36 do
			if w and w.slots[i] ~= 0 then
				zero = false
			end
		end
		local ok = tostring(mem.p.dupProblem):find('exists already', 1, true) and tostring(mem.p.longProblem):find('24 letters', 1, true)
			and mem.p.emptyProblem == nil and #list == 2 and e.name == 'Empty One' and zero
		return ok and true, string.format('"suite PRESET": %s; 25 letters: %s; then %s (empty wheel %s)', tostring(mem.p.dupProblem), tostring(mem.p.longProblem), presetNames(), tostring(zero))
	end)
	at(200.8, function()
		local C, st = W().WheelCodec, S()
		local empty = {}
		for i = 1, 36 do
			empty[i] = 0
		end
		tap(presetButton('Import Code'))
		mem.p.vocProblem = answer(C.encode(4, empty, {}))
		local over = copyTable(empty)
		over[15] = 60
		mem.p.capProblem = answer(C.encode(st.draft.vocation, over, {}))
		-- a wheel with a revelation stage and a spell's grade (the server checks both survive the relog, T+216): Green 300
		-- for Gift of Life's first stage, slice 13 full for Intense Wound Cleansing; one vessel: the mods of our first
		-- gem (the import finds the gem itself)
		local planned = copyTable(empty)
		planned[15], planned[14], planned[9], planned[13] = 50, 75, 75, 100
		local gem = (st.server.gems or {})[1]
		local vessels = {}
		if gem then
			vessels[gem.domain] = gem.mods
		end
		mem.p.importGem = gem and gem.index
		mem.p.importSlots = planned
		mem.p.importCode = C.encode(st.draft.vocation, planned, vessels)
		mem.p.linkProblem = answer('  ' .. C.link(mem.p.importCode) .. ' ')
		local cw = confirmWindow() -- ("Code Imported" with its notes, if any)
		mem.p.importNotes = cw and textOf(cw:recursiveGetChildById('lines')) or 'none'
		if cw then
			click(cw:recursiveGetChildById('cancel'))
		end
	end)
	check(201.2, 'r5_preset_import', function()
		local e = W().WheelPresets.list()[3] or {}
		local ok = tostring(mem.p.vocProblem):find('for a Druid', 1, true) and tostring(mem.p.capProblem):find('holds 50', 1, true)
			and mem.p.linkProblem == nil and e.name == 'Imported 3' and e.code == mem.p.importCode
		return ok and true, string.format('a druid\'s code: %s; 60 points in a 50 slice: %s; a planner link with gem %s: %s, notes %s',
			tostring(mem.p.vocProblem), tostring(mem.p.capProblem), tostring(mem.p.importGem), tostring(e.name), mem.p.importNotes)
	end)
	at(201.4, function()
		tap(presetRows()[3])
	end)
	-- (the clipboard is read a moment after each copy: Windows' clipboard history opens it right after a change; the
	-- player's own clipboard text is put back after)
	at(201.9, function()
		mem.p.clipSaved = g_window.getClipboardText() or ''
		tap(presetButton('Copy Code'))
	end)
	at(202.2, function()
		mem.p.clipCode = g_window.getClipboardText()
		tap(presetButton('Copy Planner Link'))
	end)
	at(202.5, function()
		mem.p.clipLink = g_window.getClipboardText()
		g_window.setClipboardText(mem.p.clipSaved)
	end)
	check(202.6, 'r5_preset_export', function()
		local r = W().WheelPresets.check(tostring(mem.p.clipLink))
		local vessel = r and (mem.p.importGem == nil or next(r.vessels) ~= nil)
		local ok = mem.p.clipCode == mem.p.importCode and mem.p.clipLink == W().WheelCodec.link(mem.p.importCode) and r and sameSlots(r.slots, mem.p.importSlots) and vessel
		return ok and true, string.format('code copied %s, link copied %s, the link reads back as the wheel %s with its gem %s',
			tostring(mem.p.clipCode == mem.p.importCode), tostring(mem.p.clipLink == W().WheelCodec.link(mem.p.importCode)),
			tostring(r and sameSlots(r.slots, mem.p.importSlots)), tostring(vessel))
	end)
	-- Load (the imported preset, still picked), then Apply: the server keeps it, the gem in its vessel
	at(202.8, function()
		if g_window.getClipboardText() ~= mem.p.clipSaved then
			g_window.setClipboardText(mem.p.clipSaved)
		end
		tap(presetButton('Load'))
		mem.p.loaded = copyTable(S().draft.slots)
		mem.p.closedAfterLoad = presetsWindow() == nil
	end)
	at(203.3, function()
		tap(wheelWindow():recursiveGetChildById('applyButton'))
	end)
	check(205.3, 'r5_preset_load_apply', function()
		local w = latestSince(203.3)
		local socketed = mem.p.importGem == nil or isSocketed(w, mem.p.importGem)
		local ok = w and sameSlots(mem.p.loaded, mem.p.importSlots) and sameSlots(w.slots, mem.p.importSlots) and socketed and mem.p.closedAfterLoad
		return ok and true, string.format('loaded %s, window closed %s; the server kept %s, gem %s socketed %s', slotsText(mem.p.loaded),
			tostring(mem.p.closedAfterLoad), w and slotsText(w.slots) or 'nothing (no wheel)', tostring(mem.p.importGem), tostring(socketed))
	end)
	-- the header's list: every preset with its points; with changes waiting it asks first
	at(205.5, function()
		local st, M, V = S(), W().WheelModel, W().WheelView
		local combo = wheelWindow():recursiveGetChildById('presetCombo')
		mem.p.comboCount = combo and #combo.options or 0
		for id = 36, 1, -1 do
			if st.draft.slots[id] > 0 and M.canRemove(st.draft, id, 1) then
				mem.p.changedSlot = id
				break
			end
		end
		st.selected = mem.p.changedSlot
		V.refresh()
	end)
	at(205.9, function()
		local st = S()
		local before = st.draft.slots[mem.p.changedSlot]
		tap(wheelWindow():recursiveGetChildById('removeButton'))
		mem.p.changed = st.draft.slots[mem.p.changedSlot] == before - 1
		mem.p.changedDraft = copyTable(st.draft.slots)
		wheelWindow():recursiveGetChildById('presetCombo'):setCurrentOptionByData(1)
		local cw = confirmWindow()
		mem.p.askedFirst = cw ~= nil and textOf(cw:recursiveGetChildById('lines')):find('not saved yet', 1, true) ~= nil
		if cw then
			checkLayout('live', 'live_confirm', cw)
			click(cw:recursiveGetChildById('cancel'))
		end
		mem.p.keptEditing = sameSlots(S().draft.slots, mem.p.changedDraft)
	end)
	at(206.3, function()
		wheelWindow():recursiveGetChildById('presetCombo'):setCurrentOptionByData(1)
		local cw = confirmWindow()
		if cw then
			click(cw:recursiveGetChildById('ok'))
		end
		local r = W().WheelPresets.check((W().WheelPresets.list()[1] or {}).code)
		mem.p.loadedFromList = r ~= nil and sameSlots(S().draft.slots, r.slots)
	end)
	at(206.7, function()
		wheelWindow():recursiveGetChildById('presetCombo'):setCurrentOptionByData(0)
		local cw = confirmWindow()
		if cw then
			click(cw:recursiveGetChildById('ok'))
		end
		local st = S()
		mem.p.backToCurrent = sameSlots(st.draft.slots, st.base.slots)
	end)
	check(206.9, 'r5_preset_header_list', function()
		local ok = mem.p.comboCount == 4 and mem.p.changed and mem.p.askedFirst and mem.p.keptEditing and mem.p.loadedFromList and mem.p.backToCurrent
		return ok and true, string.format('%d entries (Current Wheel and 3 presets); a point out of slice %s %s; choosing a preset asked first %s, Keep Editing kept it %s; Load loaded it %s; Current Wheel went back %s',
			mem.p.comboCount or 0, tostring(mem.p.changedSlot), tostring(mem.p.changed), tostring(mem.p.askedFirst), tostring(mem.p.keptEditing),
			tostring(mem.p.loadedFromList), tostring(mem.p.backToCurrent))
	end)
	-- Save Current Here, Rename, Delete (never the last)
	at(207.1, function()
		tap(wheelWindow():recursiveGetChildById('presetsButton'))
	end)
	at(207.6, function()
		tap(presetRows()[1])
	end)
	at(208.1, function()
		tap(presetButton('Save Current Here'))
		local cw = confirmWindow()
		if cw then
			click(cw:recursiveGetChildById('ok'))
		end
		local e, st = W().WheelPresets.list()[1] or {}, S()
		mem.p.savedHere = e.code == W().WheelPresets.codeOf(st.draft) and e.points == W().WheelModel.spent(st.draft)
	end)
	at(208.6, function()
		tap(presetRows()[2])
	end)
	at(209.1, function()
		tap(presetButton('Rename'))
		mem.p.renameProblem = answer('Renamed Preset')
		mem.p.renamed = (W().WheelPresets.list()[2] or {}).name == 'Renamed Preset'
	end)
	at(209.6, function()
		tap(presetButton('Delete'))
		local cw = confirmWindow()
		if cw then
			click(cw:recursiveGetChildById('ok'))
		end
		mem.p.afterDelete = presetNames()
	end)
	at(210.1, function()
		tap(presetButton('Delete'))
		local cw = confirmWindow()
		if cw then
			click(cw:recursiveGetChildById('ok'))
		end
		mem.p.afterDelete2 = presetNames()
	end)
	at(210.6, function()
		local b = presetButton('Delete')
		mem.p.lastKept = b ~= nil and not b:isEnabled() and #W().WheelPresets.list() == 1
	end)
	check(210.7, 'r5_preset_edit', function()
		local ok = mem.p.savedHere and mem.p.renameProblem == nil and mem.p.renamed and mem.p.afterDelete == 'Suite Preset, Imported 3'
			and mem.p.afterDelete2 == 'Suite Preset' and mem.p.lastKept
		return ok and true, string.format('saved into the first %s; renamed the second %s; after deleting it: %s; again: %s; the last one kept (Delete off) %s',
			tostring(mem.p.savedHere), tostring(mem.p.renamed), tostring(mem.p.afterDelete), tostring(mem.p.afterDelete2), tostring(mem.p.lastKept))
	end)
	-- ten presets (written into the settings directly, with plain names: the window reads those too), the window opened
	-- again: no more can be added
	at(210.9, function()
		W().WheelPresets.close()
		local first = W().WheelPresets.list()[1] or {}
		local node = {}
		for i = 1, 10 do
			node[tostring(i)] = { name = i == 1 and first.name or ('Preset ' .. i), code = first.code, points = first.points, order = i }
		end
		g_settings.setNode(presetsKey, node)
		g_settings.save()
		W().fillPresets()
		tap(wheelWindow():recursiveGetChildById('presetsButton'))
	end)
	at(211.4, function()
		local function off(text)
			local b = presetButton(text)
			return b ~= nil and not b:isEnabled()
		end
		local pw = presetsWindow()
		local rows = presetRows()
		local list = pw and pw:recursiveGetChildById('list')
		local last = rows[#rows]
		mem.p.full = off('New From Current') and off('New Empty') and off('Import Code')
		mem.p.fullNote = pw and textOf(pw:recursiveGetChildById('notes')) or ''
		mem.p.fullRows = #rows
		-- every row in view, or the list scrolls to it
		local inside = list ~= nil and last ~= nil and last:getRect().y + last:getRect().height <= list:getRect().y + list:getRect().height
		local scrolls = false
		for _, c in ipairs(list and list:getChildren() or {}) do
			if c:getClassName() == 'UIScrollBar' and c:isVisible() and c:getMaximum() > 0 then
				scrolls = true
			end
		end
		mem.p.rowsReach = inside and 'all in view' or (scrolls and 'the list scrolls' or nil)
		local combo = wheelWindow():recursiveGetChildById('presetCombo')
		mem.p.fullCombo = combo and #combo.options or 0
		checkLayout('live', 'live_presets', pw)
		W().WheelPresets.close()
	end)
	check(211.6, 'r5_preset_limit', function()
		local ok = mem.p.full and mem.p.fullNote:find('10 of 10', 1, true) and mem.p.fullRows == 10 and mem.p.rowsReach and mem.p.fullCombo == 11
		return ok and true, string.format('New and Import off %s; "%s"; %d rows, %s; %d entries in the header list',
			tostring(mem.p.full), mem.p.fullNote:sub(1, 30), mem.p.fullRows or 0, mem.p.rowsReach or 'the last one out of view', mem.p.fullCombo or 0)
	end)
	-- a layout check of every tab and window part (the slice card, the Atelier, the Workshop, the help's pages)
	at(212, function()
		W().show('Wheel of Destiny')
	end)
	at(212.6, function()
		checkLayout('live', 'live_wheel', wheelWindow())
		W().show('Gem Atelier')
	end)
	at(213.2, function()
		checkLayout('live', 'live_atelier', wheelWindow())
		W().show('Fragment Workshop')
	end)
	at(213.8, function()
		checkLayout('live', 'live_workshop', wheelWindow())
		W().show('Wheel of Destiny')
		W().showHelp(1)
	end)
	local pages = #W().WheelTexts.HELP
	for page = 1, pages do
		at(214.3 + (page - 1) * 0.5, function()
			local cw = confirmWindow()
			checkLayout('live', 'live_help' .. page, cw)
			if page < pages then
				W().showHelp(page + 1)
			elseif cw then
				click(cw:recursiveGetChildById('closeButton'))
			end
		end)
	end
	-- logging out and in: the same wheel, gems, grades and presets (the server checks what the wheel gives, and what the
	-- database holds while the character is out)
	at(217, request)
	at(219.5, function()
		mem.relog = { before = copyTable(latest()), presets = presetNames() }
		W().hide()
		g_game.safeLogout()
	end)
	check(221.5, 'r5_logged_out', function()
		return not g_game.isOnline(), 'online ' .. tostring(g_game.isOnline())
	end)
	at(222, function()
		pickCharacter(0)
	end)
	at(231, request)
	check(233.5, 'r5_reconnect_same', function()
		local w = latestSince(231)
		if not w or not mem.relog or not mem.relog.before then
			return false, 'no wheel after logging in again'
		end
		local expected = copyTable(mem.relog.before)
		expected.ownerId, expected.at = w.ownerId, w.at -- (the player's id and the message's arrival may differ)
		local d = difference(w, expected, 'wheel')
		local names = presetNames()
		local shown = wheelWindow() ~= nil
		return d == nil and names == mem.relog.presets and shown,
			string.format('%s; %d gems, %d socketed; presets %s; the window opened again %s', d or 'every field the same', #w.gems, #w.socketed,
				names == mem.relog.presets and 'the same' or names, tostring(shown))
	end)
	-- the Summary's vessel lines (the Quests finding (55); client chat 2, 2026-10-07): a vessel with a gem in the normal
	-- colour, an empty one quiet. wheel_view.lua's "gem and nil or QUIET" made both quiet (L16)
	check(233.8, 'r5_vessel_line_colours (55)', function()
		if not (W().WheelView and W().WheelView.drawSummary and W().WheelTexts) then
			return false, 'no WheelView.drawSummary'
		end
		pcall(W().WheelView.drawSummary)
		-- the labels under the Summary's "Vessels" title, up to the next title; a line wraps over several labels
		-- (WheelUI.wrap), so they are grouped by the label each line starts with: a domain's name and ": "
		local title
		local function find(widget)
			if title then
				return
			end
			if widget.getText and widget:getText() == 'Vessels' then
				title = widget
				return
			end
			for _, child in ipairs(widget:getChildren()) do
				find(child)
			end
		end
		find(wheelWindow() or rootWidget)
		if not title then
			return false, 'no "Vessels" title in the Summary'
		end
		local function isTitle(widget)
			local c = widget:getColor()
			return type(c) == 'table' and c.r == 0xf2 and c.g == 0xe2 and c.b == 0xb4
		end
		local function quiet(widget)
			local c = widget:getColor()
			return type(c) == 'table' and c.r == 0x9a and c.g == 0xa3 and c.b == 0xc0
		end
		local lines, after = {}, false
		for _, widget in ipairs(title:getParent():getChildren()) do
			if widget == title then
				after = true
			elseif after then
				if isTitle(widget) then
					break
				end
				local text = widget:getText()
				local starts = false
				for domain = 0, 3 do
					if text:sub(1, #W().WheelTexts.DOMAINS[domain].name + 2) == W().WheelTexts.DOMAINS[domain].name .. ': ' then
						starts = true
					end
				end
				if starts or #lines == 0 then
					lines[#lines + 1] = { text = text, labels = { widget } }
				else
					lines[#lines].text = lines[#lines].text .. ' ' .. text
					table.insert(lines[#lines].labels, widget)
				end
			end
		end
		local withGem, empty, gemOk, emptyOk = 0, 0, true, true
		for _, line in ipairs(lines) do
			local hasGem = line.text:find(' mods work', 1, true) ~= nil
			if hasGem then
				withGem = withGem + 1
			elseif line.text:find(', no gem', 1, true) then
				empty = empty + 1
			end
			for _, label in ipairs(line.labels) do
				if hasGem then
					gemOk = gemOk and not quiet(label)
				else
					emptyOk = emptyOk and quiet(label)
				end
			end
		end
		gemOk, emptyOk = gemOk and withGem > 0, emptyOk and empty > 0
		return #lines == 4 and gemOk and emptyOk, string.format('%d vessel lines (4 expected); %d with a gem, in the normal colour: %s; %d without one, quiet: %s',
			#lines, withGem, tostring(gemOk), empty, tostring(emptyOk))
	end)
	-- the layouts at 1280x800 and 1020x644 (the wheel's two sizes) and the phones': the preview, with gems and presets
	local function previewSet(set, from, mobile)
		local steps = {
			function()
				W().preview('Wheel of Destiny', nil, false, nil, mobile)
			end,
		}
		local names = mobile and { 'slice', 'summary', 'points', 'search' } or { 'wheel' }
		for i, name in ipairs(names) do
			steps[#steps + 1] = function()
				checkLayout(set, set .. '_' .. name, wheelWindow())
				if mobile and names[i + 1] then
					W().WheelView.showSide(names[i + 1] .. 'Panel')
				else
					W().show('Gem Atelier')
				end
			end
		end
		steps[#steps + 1] = function()
			checkLayout(set, set .. '_atelier', wheelWindow())
			W().show('Fragment Workshop')
		end
		steps[#steps + 1] = function()
			checkLayout(set, set .. '_workshop', wheelWindow())
			W().WheelPresets.open()
		end
		steps[#steps + 1] = function()
			checkLayout(set, set .. '_presets', presetsWindow())
			W().WheelPresets.close()
		end
		for i, fn in ipairs(steps) do
			at(from + (i - 1) * 0.6, fn)
		end
		return from + #steps * 0.6
	end
	at(234, function()
		mem.window = { maximized = g_window.isMaximized(), size = g_window.getSize() }
		g_window.resize({ width = 1280, height = 800 })
	end)
	local t = previewSet('size_1280', 234.8, false)
	at(t, function()
		g_window.resize({ width = 1020, height = 644 })
	end)
	t = previewSet('size_1020', t + 0.8, false)
	t = previewSet('phone', t, true)
	-- the preview a character opens before its wheel does (no demo): it plans at its own level, at least 100, and the
	-- bar's - and + change the level (a level 8 character had 0 points to plan with)
	at(t, function()
		W().preview(nil, nil, false, nil, false) -- (back to the PC layout)
		W().openPreview(g_game.getLocalPlayer():getVocation())
	end)
	at(t + 0.7, function()
		local st = S()
		mem.plan = { level = st and st.previewLevel, points = st and st.draft.points }
		local value = wheelWindow() and wheelWindow():recursiveGetChildById('previewLevel')
		mem.plan.shown = value and value:isVisible() and value:getText() or 'not shown'
		checkLayout('size_1020', 'size_1020_plan', wheelWindow())
		tap(wheelWindow():recursiveGetChildById('previewLevelPlus'))
	end)
	check(t + 1.3, 'r5_preview_level', function()
		local st, p = S(), mem.plan or {}
		local level = g_game.getLocalPlayer():getLevel()
		local ok = p.level == math.max(100, level) and p.points == p.level - 50 and p.shown == 'Lv ' .. W().WheelTexts.number(p.level)
			and st and st.previewLevel == p.level + 25 and st.draft.points == p.points + 25
		return ok and true, string.format('opened at level %s (%s shown, %s points); + made it level %s with %s points',
			tostring(p.level), tostring(p.shown), tostring(p.points), tostring(st and st.previewLevel), tostring(st and st.draft.points))
	end)
	t = t + 1.5
	-- the small phone (a 720x1600 phone at 1.5x is about 1066x480 UI pixels): the 361 px wheel and the shortest cards. (The
	-- PC client keeps its window at 1020x644 or more: lowered for this set, put back after)
	at(t, function()
		g_window.setMinimumSize({ width = 640, height = 360 })
		g_window.resize({ width = 1066, height = 480 })
	end)
	t = previewSet('phone_small', t + 0.8, true)
	at(t, function()
		-- back to the window's own size, then the live wheel again
		W().hide()
		g_window.setMinimumSize({ width = 1020, height = 644 })
		if mem.window and mem.window.maximized then
			g_window.maximize()
		elseif mem.window then
			g_window.resize(mem.window.size)
		end
	end)
	at(t + 0.8, request)
	check(t + 2.5, 'r5_live_again', function()
		local st = S()
		return st ~= nil and st.mode == 'live' and wheelWindow() ~= nil, 'the window ' .. (st and st.mode or 'not shown')
	end)
	for _, set in ipairs({ 'live', 'size_1280', 'size_1020', 'phone', 'phone_small' }) do
		check(t + 2.6, 'r5_layout_' .. set, function()
			local L = layoutSets[set]
			if not L then
				return false, 'never checked'
			end
			for _, text in ipairs(L.issues) do
				log('layout ' .. set .. ': ' .. text)
			end
			local head = string.format('%d texts in %d pictures (screen %dx%d, wheel %s)', L.texts, L.pictures, L.screen and L.screen.width or 0, L.screen and L.screen.height or 0, tostring(L.wheel))
			-- (the small phone's set means the 361 px wheel)
			if set == 'phone_small' and L.wheel ~= 361 then
				return false, head .. ': not the 361 px wheel'
			end
			if #L.issues == 0 then
				return true, head .. ': every text fits'
			end
			return false, head .. ': ' .. #L.issues .. ' issues, the first: ' .. L.issues[1]
		end)
	end
	return t + 3
end

-- ------------------------------------------------------------------------------- round 6: logged in over the limit
-- The server took levels away (T+257): the wheel is over its points. Out and in again: the server checks the login keeps
-- it giving nothing, then gives the levels back (T+270)
local function round6()
	at(258.5, function()
		W().hide()
		g_game.safeLogout()
	end)
	at(261, function()
		pickCharacter(0)
	end)
	-- (round 5's relog and this one: a logout that only dropped the connection left the character in the game)
	check(268, 'r6_logged_in_again', function()
		return relogs == 2 and g_game.isOnline(), 'entered the world again ' .. relogs .. ' times (want 2), online ' .. tostring(g_game.isOnline())
	end)
	return 271
end

-- ------------------------------------------------------------------------------------------------- the end
local function finish(seconds)
	at(seconds, function()
		local pass, fail = 0, 0
		for _, r in ipairs(results) do
			if r.ok then
				pass = pass + 1
			else
				fail = fail + 1
			end
		end
		log(string.format('DONE %d passed, %d failed', pass, fail))
	end)
end

local function runPlan()
	round1()
	round2()
	round3()
	round4()
	round5()
	finish(round6())
	table.sort(plan, function(a, b)
		return a.at < b.at
	end)
	for _, entry in ipairs(plan) do
		scheduleEvent(function()
			local ok, err = pcall(entry.fn)
			if not ok then
				log(string.format('step at %s: error %s', tostring(entry.at), tostring(err)))
			end
		end, math.floor(entry.at * 1000))
	end
end

local function onGameStart()
	if started then
		relogs = relogs + 1
		log('entered the world again')
		return
	end
	started = true
	loginAt = now()
	log('entered the world')
	runPlan()
end

function pickCharacter(tries)
	-- LunarisOT's character list (client_lunaris_screen): the character chosen as a click on its row would, then Enter
	local screen = _G.LunarisScreen
	if screen and screen.showing and screen.showing('chars') then
		if not screen.choose(cfg.character) then
			log('FAIL character list: ' .. cfg.character .. ' not in it')
			return
		end
		scheduleEvent(function()
			screen.find('chars', 'enterButton').onClick()
		end, 2000)
		return
	end
	local list = rootWidget:recursiveGetChildById('characters')
	if list and list:getChildCount() > 0 and list:isVisible() then
		for _, child in ipairs(list:getChildren()) do
			if child.characterName == cfg.character then
				list:focusChild(child)
				scheduleEvent(function()
					_G.CharacterList.doLogin()
				end, 2000)
				return
			end
		end
		log('FAIL character list: ' .. cfg.character .. ' not in it')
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

-- LunarisOT's login screen (client_lunaris_screen): once it shows, the e-mail and the password typed into its Sign In
-- card, then its Sign In button (a client without it: the old login window's fields)
local function signIn(tries)
	local screen = _G.LunarisScreen
	if screen and screen.showing then
		if not screen.showing('login') then
			if tries > 60 then
				log('FAIL login screen: never shown')
				return
			end
			scheduleEvent(function()
				signIn(tries + 1)
			end, 500)
			return
		end
		-- (the runner stops the client by force, which leaves a session mark: the next start asked "did not close
		-- normally: send a report?" over the sign-in and the windows this suite clicks. wheel-run.ps1 clears the marks
		-- since client chat 3, 2026-10-07)
		local question = _G.LunarisReports and LunarisReports.question and LunarisReports.question()
		local asked = question ~= nil and not question:isDestroyed()
		result('start_no_report_question', not asked, asked and 'the report question shows at the start' or 'no report question at the start')
		screen.find('login', 'emailField'):setText(cfg.email)
		screen.find('login', 'passwordField'):setText(cfg.password)
		screen.find('login', 'loginButton').onClick()
	else
		rootWidget:recursiveGetChildById('accountNameTextEdit'):setText(cfg.email)
		rootWidget:recursiveGetChildById('accountPasswordTextEdit'):setText(cfg.password)
		_G.EnterGame.doLogin()
	end
	pickCharacter(0)
end

local function onWheel(w)
	wheels[#wheels + 1] = { at = now(), w = w }
end

local function onLegacy(...)
	legacy[#legacy + 1] = { ... }
end

local function onPassive(current, max, canDecay)
	passive[#passive + 1] = { at = now(), current = current, max = max, canDecay = canDecay }
end

local function onOffence(data)
	offence[#offence + 1] = { at = now(), data = data }
end

local function onDefence(data)
	defence[#defence + 1] = { at = now(), data = data }
end

function LunarisWheelSuite.init()
	local text = g_resources.fileExists('/lunaris_wheel_suite/creds.txt') and g_resources.readFileContents('/lunaris_wheel_suite/creds.txt')
	if not text or text == '' then
		return -- not a suite run
	end
	local lines = {}
	for line in text:gmatch('[^\r\n]+') do
		lines[#lines + 1] = line
	end
	cfg = { email = lines[1], password = lines[2], character = lines[3] }
	log('start')
	g_settings.set('autoReconnect', false)
	g_settings.save()
	originalWarning = g_logger.warning
	connect(g_game, {
		onGameStart = onGameStart,
		onDestinyWheel = onLegacy,
		onPassiveData = onPassive,
		onCyclopediaCharacterOffenceStats = onOffence,
		onCyclopediaCharacterDefenceStats = onDefence,
		onTextMessage = function(mode, message)
			if type(message) == 'string' then
				texts[#texts + 1] = { at = now(), text = message }
			end
		end,
	})
	scheduleEvent(function()
		-- (game_wheel loads after the game interface: listen once every module is in)
		table.insert(W().WheelNet.listeners, onWheel)
		signIn(0)
	end, 9000)
end

function LunarisWheelSuite.terminate()
	disconnect(g_game, { onGameStart = onGameStart, onDestinyWheel = onLegacy, onPassiveData = onPassive, onCyclopediaCharacterOffenceStats = onOffence, onCyclopediaCharacterDefenceStats = onDefence })
end
