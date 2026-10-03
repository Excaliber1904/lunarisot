-- Lunaris Client Wheel of Destiny suite, client side (test only, never shipped). Run by
-- deploy/ltc/feasibility/wheel-run.ps1 -Seconds 200 together with the server helper deploy/tests/p4_wheel_suite.lua (same
-- seconds, counted from entering the world). It logs in as "Wheel Tester" (credentials from a temporary creds.txt) and
-- checks the window's parts against what the server sent and did. Lines "[WHEEL] PASS/FAIL name: detail", then
-- "[WHEEL] DONE". Rounds 2 to 4 test our Canary build's wheel fixes (deploy/canary/fixes): saves and gem actions as the
-- window sends them, and crafted ones as a modified client would (raw messages).
LunarisWheelSuite = {}

local cfg, results = {}, {}
local loginAt, started = nil, false
local texts = {} -- the server's texts: { at, text, parsedBefore = wheel messages parsed when it arrived }
local wheels = {} -- each wheel message our parser delivered: { at, w }
local legacy = {} -- g_game.onDestinyWheel calls: { args }
local passive = {} -- g_game.onPassiveData calls (Gift of Life's countdown): { at, current, max, canDecay }
local offence = {} -- Cyclopedia offence stats: { at, data }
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

-- ------------------------------------------------------------------------------- round 2: saves and points
local mem = {} -- values a step keeps for a later one

local function round2()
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
	at(39, function()
		rawSave(slots({ [15] = 49, [9] = 10 }))
	end)
	check(41, 'r2_order_refused (a02)', function()
		local text, w = textSince(39, 'not linked to the centre'), latest()
		return text ~= nil and sameSlots(w.slots, mem.kept), (text or 'no refusal text') .. '; wheel ' .. slotsText(w.slots)
	end)
	at(42, function()
		rawSave(slots({ [15] = 50, [9] = 10, [16] = 11 }))
	end)
	check(44, 'r2_total_refused (a02)', function()
		local text, w = textSince(42, 'more points than you have'), latest()
		return text ~= nil and sameSlots(w.slots, mem.kept), (text or 'no refusal text') .. '; wheel ' .. slotsText(w.slots)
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
	at(68, function()
		rawGem(3, 0)
	end)
	check(70, 'r2_outside_gem_refused (a04)', function()
		local text = textSince(68, 'only be changed in a protection zone')
		return text ~= nil, text or 'no refusal text'
	end)
	-- a05: a protection zone square the old temple test missed (the server, T+71)
	at(73, request)
	check(75, 'r2_any_protection_zone (a05)', function()
		local w = latestSince(73)
		return w and w.options == 1, 'options ' .. tostring(w and w.options)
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
	check(87, 'r2_supreme_list (b16)', function()
		local w = latest()
		mem.gems0 = #w.gems
		return #w.supremeOrder == 23, #w.supremeOrder .. ' supreme mods listed, ' .. mem.gems0 .. ' gems revealed'
	end)
end

-- ------------------------------------------------------------------------------- round 3: gems and the workshop
local function round3()
	-- b09: the server cleared the starter gems' flag (T+90): they come with this answer
	at(92, request)
	check(94, 'r3_starter_gems_at_once (b09)', function()
		local w = latestSince(92)
		return w and #w.gems == mem.gems0 + 8, string.format('%s gems (had %d)', w and #w.gems or '?', mem.gems0)
	end)
	-- a07: no gold (the server, T+95): refused, nothing taken (the server counts the gems, T+98.5)
	at(96, function()
		rawGem(1, 0)
	end)
	check(98, 'r3_reveal_no_gold (a07)', function()
		local text = textSince(96, 'Revealing this gem costs 125,000 gold')
		return text ~= nil, text or 'no refusal text'
	end)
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
	-- c06: a supreme mod at grade 0 (or I) up to grade III (the server checks the price, T+119.5 and T+121.5)
	at(118.5, function()
		local w = latest()
		for _, id in ipairs(w.supremeOrder) do
			if (w.supremeGrades[id] or 0) <= 1 then
				mem.supreme = id
				break
			end
		end
		if mem.supreme and (w.supremeGrades[mem.supreme] or 0) == 0 then
			W().WheelNet.gemAction(W().WheelNet.GEM_ACTIONS.upgrade, 0, mem.supreme)
		end
	end)
	at(120.5, function()
		if mem.supreme then
			W().WheelNet.gemAction(W().WheelNet.GEM_ACTIONS.upgrade, 0, mem.supreme)
		end
	end)
	check(121, 'r3_supreme_at_grade_iii (c06)', function()
		local w = latestSince(120.5)
		local g = w and mem.supreme and w.supremeGrades[mem.supreme]
		return g == 2, string.format('supreme mod %s at grade %s (want 2 = III)', tostring(mem.supreme), tostring(g))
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
	at(139, function()
		-- (the Cyclopedia's own handler fails while its window was never opened: it is let go of for this answer)
		local cyclopedia = modules.game_cyclopedia and modules.game_cyclopedia.Cyclopedia
		local handler = cyclopedia and cyclopedia.onCyclopediaCharacterOffenceStats
		if handler then
			disconnect(g_game, { onCyclopediaCharacterOffenceStats = handler })
		end
		g_game.requestCharacterInfo(0, CyclopediaCharacterInfoTypes.Offencestats)
		if handler then
			scheduleEvent(function()
				connect(g_game, { onCyclopediaCharacterOffenceStats = handler })
			end, 1500)
		end
	end)
	check(141, 'r3_vessel_bonus (c04)', function()
		local w = latest()
		local data = offence[#offence] and offence[#offence].at >= since(139) and offence[#offence].data
		local flat = data and data.flatDamageWheel
		return mem.lesser ~= nil and isSocketed(w, mem.lesser) and flat == 1,
			string.format('lesser Green gem %s socketed %s, the wheel\'s flat damage %s (want 1)', tostring(mem.lesser), tostring(isSocketed(w, mem.lesser)), tostring(flat))
	end)
	-- b06: switching the socketed gem's domain empties its vessel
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
	-- the gems this run revealed, dismantled again (newest first, so the others keep their numbers)
	at(145, function()
		local w = latest()
		for index = #w.gems - 1, mem.gems0, -1 do
			local gem = gemByIndex(w, index)
			if gem and not gem.locked and not isSocketed(w, index) then
				W().WheelNet.gemAction(W().WheelNet.GEM_ACTIONS.dismantle, index)
			end
		end
	end)
end

-- ------------------------------------------------------------------------------- round 4: Gift of Life, the monk quest
local function round4()
	check(160, 'r4_gift_of_life_told (b01, b02)', function()
		local paused, running, ready = false, false, false
		for _, p in ipairs(passive) do
			if p.at >= since(152) and p.at < since(155) and p.current == 3 and not p.canDecay then
				paused = true
			elseif p.at >= since(155) and p.canDecay then
				running = true
			end
			if p.at >= since(155) and p.current == 0 then
				ready = true
			end
		end
		return paused and running and ready, string.format('paused in the temple %s, counting outside %s, ready (0 s) %s; %d messages', tostring(paused), tostring(running), tostring(ready), #passive)
	end)
	at(166, request)
	check(168, 'r4_monk_quest_knight (c09)', function()
		local w = latestSince(166)
		return w and w.extraPoints == 10 and w.monkBonus == 10, string.format('extra points %s, monk bonus %s (want 10, 10)', tostring(w and w.extraPoints), tostring(w and w.monkBonus))
	end)
end

-- ------------------------------------------------------------------------------------------------- the end
local function finish()
	at(172, function()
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
	finish()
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
		log('entered the world again')
		return
	end
	started = true
	loginAt = now()
	log('entered the world')
	runPlan()
end

local function pickCharacter(tries)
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
		onTextMessage = function(mode, message)
			if type(message) == 'string' then
				texts[#texts + 1] = { at = now(), text = message }
			end
		end,
	})
	scheduleEvent(function()
		-- (game_wheel loads after the game interface: listen once every module is in)
		table.insert(W().WheelNet.listeners, onWheel)
		rootWidget:recursiveGetChildById('accountNameTextEdit'):setText(cfg.email)
		rootWidget:recursiveGetChildById('accountPasswordTextEdit'):setText(cfg.password)
		_G.EnterGame.doLogin()
		pickCharacter(0)
	end, 9000)
end

function LunarisWheelSuite.terminate()
	disconnect(g_game, { onGameStart = onGameStart, onDestinyWheel = onLegacy, onPassiveData = onPassive, onCyclopediaCharacterOffenceStats = onOffence })
end
