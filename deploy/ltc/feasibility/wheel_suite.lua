-- Lunaris Client Wheel of Destiny suite, client side (test only, never shipped). Run by
-- deploy/ltc/feasibility/wheel-run.ps1 together with the server helper deploy/tests/p4_wheel_suite.lua (same seconds,
-- counted from entering the world). It logs in as "Wheel Tester" (credentials from a temporary creds.txt) and checks the
-- window's parts against what the server sent and did. Lines "[WHEEL] PASS/FAIL name: detail", then "[WHEEL] DONE".
-- Rounds 2 to 4 test our Canary build's wheel fixes (deploy/canary/fixes): saves and gem actions as the window sends
-- them, and crafted ones as a modified client would (raw messages). Round 5 uses the window as a player does: its
-- buttons, the presets, a layout check of every tab, logging out and in, and the layouts at three screen sizes.
LunarisWheelSuite = {}

local cfg, results = {}, {}
local loginAt, started = nil, false
local pickCharacter -- (defined at the end; round 5 logs in again with it)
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

-- the window's text, as the Helper suite checks it: wider than its box, past the window's edge, or under another part
-- of its row; by set (live, size_1280, size_1020, phone), with a picture (wheel_<picture>.png, collected by the runner)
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

-- a part that shows something a text can disappear under: a text, a picture, an item, a colour
local function paints(w)
	if w:getText() ~= '' or w:getImageSource() ~= '' then
		return true
	end
	local class = w:getClassName()
	if class == 'UIItem' or class == 'UICreature' then
		return true
	end
	local colour = w:getBackgroundColor()
	return colour ~= nil and (colour.a or 0) > 0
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
	local frame = root:getRect()
	local edge = frame.x + frame.width - 6 -- (inside the window's frame)
	-- every shown part in drawing order (a part before its children, the children in order), with the area its
	-- clipping parents leave on screen; a part's descendants are the next ones up to its `last`
	local all, count = {}, 0
	local function walk(w, clip, onArt)
		count = count + 1
		local rect = w:getRect()
		local entry = { w = w, order = count, rect = rect, clip = clip, seen = clipTo(rect, clip), onArt = onArt }
		all[#all + 1] = entry
		local inner = w:isClipping() and clipTo(rect, clip) or clip
		for _, child in ipairs(w:getChildren()) do
			if child:isVisible() then
				walk(child, inner, onArt or w:getId() == 'canvasHolder')
			end
		end
		entry.last = count
	end
	walk(root, frame, false)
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
-- 1280x800, 1020x644 and the phone's on the preview (a druid's wheel with gems and presets)
local function round5()
	local presetsKey = 'lunaris-wheel/presets/' .. cfg.character
	at(172, function()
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
	at(173, function()
		W().show('Wheel of Destiny')
	end)
	-- every point with +Max, then Apply
	at(174, function()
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
	check(177, 'r5_apply_every_point (b04: a grade IV mod gives a point)', function()
		local w, st, g = latestSince(174), S(), mem.g or {}
		local refused = textSince(174, 'Your wheel was not saved')
		local kept = w and g.sent and sameSlots(w.slots, g.sent)
		local ok = kept and (g.gradeIV or 0) >= 1 and g.unused == 0 and g.spent == g.available and g.spent > g.plain and not refused
			and st and #W().WheelModel.changes(st.base, st.draft) == 0
		return ok, string.format('%s; %d taps on +Max; %d points spent = %d from levels and extras + %d from grade IV mods; Apply on %s; the server kept %s%s',
			tostring(g.mode), g.taps or 0, g.spent or 0, g.plain or 0, g.gradeIV or 0, tostring(g.applyOn),
			kept and 'every slice' or (w and slotsText(w.slots) or 'nothing (no wheel)'), refused and ('; ' .. refused) or '')
	end)
	-- what the rules forbid: no point anywhere at 0 unused, none out of a slice an outer one needs, none into a closed one
	at(178, function()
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
	check(178.5, 'r5_wrong_allocations_impossible', function()
		local r = mem.rules or {}
		local ok = r.addable == 0 and r.noAdd and r.openTapped ~= true and r.needed ~= nil and r.noCut and r.outer ~= nil and (r.freed or 0) > 0
			and r.closed ~= nil and r.closedOff and r.noClosed and r.reset
		return ok, string.format('at 0 unused: %d addable, + on open slice %s %s; -Max on slice %s (needed further out) took %s; %d points freed from slice %s, then slice %s (closed: +Max hidden or off %s) took %s; Reset back to the saved wheel %s',
			r.addable or -1, tostring(r.open), r.noAdd and 'did nothing' or 'ADDED', tostring(r.needed), r.noCut and 'nothing' or 'POINTS',
			r.freed or 0, tostring(r.outer), tostring(r.closed), tostring(r.closedOff), r.noClosed and 'nothing' or 'POINTS', tostring(r.reset))
	end)
	-- the presets: from the current wheel, names, an import (refused codes, a planner link with a vessel), the export
	at(179, function()
		g_settings.remove(presetsKey)
		g_settings.save()
		W().fillPresets()
		mem.p = {}
		tap(wheelWindow():recursiveGetChildById('presetsButton'))
	end)
	at(179.5, function()
		mem.p.openedEmpty = presetsWindow() ~= nil and #W().WheelPresets.list() == 0
		tap(presetButton('New From Current'))
		mem.p.newProblem = answer('Suite Preset')
	end)
	check(180, 'r5_preset_from_current', function()
		local list, st = W().WheelPresets.list(), S()
		local e = list[1] or {}
		local same = e.code == W().WheelPresets.codeOf(st.draft) and e.points == W().WheelModel.spent(st.draft)
		return mem.p.openedEmpty and mem.p.newProblem == nil and #list == 1 and e.name == 'Suite Preset' and same,
			string.format('opened empty %s, presets: %s (%s points), the wheel\'s own code %s', tostring(mem.p.openedEmpty), presetNames(), tostring(e.points), tostring(same))
	end)
	at(180.2, function()
		tap(presetButton('New Empty'))
		mem.p.dupProblem = answer('suite PRESET')
		mem.p.longProblem = answer(string.rep('x', 25))
		mem.p.emptyProblem = answer('Empty One')
	end)
	check(180.6, 'r5_preset_names', function()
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
	at(180.8, function()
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
		-- a small wheel with one vessel: the mods of our first gem (the import finds the gem itself)
		local small = copyTable(empty)
		small[15], small[14], small[9] = 50, 75, 10
		local gem = (st.server.gems or {})[1]
		local vessels = {}
		if gem then
			vessels[gem.domain] = gem.mods
		end
		mem.p.importGem = gem and gem.index
		mem.p.importSlots = small
		mem.p.importCode = C.encode(st.draft.vocation, small, vessels)
		mem.p.linkProblem = answer('  ' .. C.link(mem.p.importCode) .. ' ')
		local cw = confirmWindow() -- ("Code Imported" with its notes, if any)
		mem.p.importNotes = cw and textOf(cw:recursiveGetChildById('lines')) or 'none'
		if cw then
			click(cw:recursiveGetChildById('cancel'))
		end
	end)
	check(181.2, 'r5_preset_import', function()
		local e = W().WheelPresets.list()[3] or {}
		local ok = tostring(mem.p.vocProblem):find('for a Druid', 1, true) and tostring(mem.p.capProblem):find('holds 50', 1, true)
			and mem.p.linkProblem == nil and e.name == 'Imported 3' and e.code == mem.p.importCode
		return ok and true, string.format('a druid\'s code: %s; 60 points in a 50 slice: %s; a planner link with gem %s: %s, notes %s',
			tostring(mem.p.vocProblem), tostring(mem.p.capProblem), tostring(mem.p.importGem), tostring(e.name), mem.p.importNotes)
	end)
	at(181.4, function()
		tap(presetRows()[3])
	end)
	-- (the clipboard is read a moment after each copy: Windows' clipboard history opens it right after a change; the
	-- player's own clipboard text is put back after)
	at(181.9, function()
		mem.p.clipSaved = g_window.getClipboardText() or ''
		tap(presetButton('Copy Code'))
	end)
	at(182.2, function()
		mem.p.clipCode = g_window.getClipboardText()
		tap(presetButton('Copy Planner Link'))
	end)
	at(182.5, function()
		mem.p.clipLink = g_window.getClipboardText()
		g_window.setClipboardText(mem.p.clipSaved)
	end)
	check(182.6, 'r5_preset_export', function()
		local r = W().WheelPresets.check(tostring(mem.p.clipLink))
		local vessel = r and (mem.p.importGem == nil or next(r.vessels) ~= nil)
		local ok = mem.p.clipCode == mem.p.importCode and mem.p.clipLink == W().WheelCodec.link(mem.p.importCode) and r and sameSlots(r.slots, mem.p.importSlots) and vessel
		return ok and true, string.format('code copied %s, link copied %s, the link reads back as the wheel %s with its gem %s',
			tostring(mem.p.clipCode == mem.p.importCode), tostring(mem.p.clipLink == W().WheelCodec.link(mem.p.importCode)),
			tostring(r and sameSlots(r.slots, mem.p.importSlots)), tostring(vessel))
	end)
	-- Load (the imported preset, still picked), then Apply: the server keeps it, the gem in its vessel
	at(182.8, function()
		if g_window.getClipboardText() ~= mem.p.clipSaved then
			g_window.setClipboardText(mem.p.clipSaved)
		end
		tap(presetButton('Load'))
		mem.p.loaded = copyTable(S().draft.slots)
		mem.p.closedAfterLoad = presetsWindow() == nil
	end)
	at(183.3, function()
		tap(wheelWindow():recursiveGetChildById('applyButton'))
	end)
	check(185.3, 'r5_preset_load_apply', function()
		local w = latestSince(183.3)
		local socketed = mem.p.importGem == nil or isSocketed(w, mem.p.importGem)
		local ok = w and sameSlots(mem.p.loaded, mem.p.importSlots) and sameSlots(w.slots, mem.p.importSlots) and socketed and mem.p.closedAfterLoad
		return ok and true, string.format('loaded %s, window closed %s; the server kept %s, gem %s socketed %s', slotsText(mem.p.loaded),
			tostring(mem.p.closedAfterLoad), w and slotsText(w.slots) or 'nothing (no wheel)', tostring(mem.p.importGem), tostring(socketed))
	end)
	-- the header's list: every preset with its points; with changes waiting it asks first
	at(185.5, function()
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
	at(185.9, function()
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
	at(186.3, function()
		wheelWindow():recursiveGetChildById('presetCombo'):setCurrentOptionByData(1)
		local cw = confirmWindow()
		if cw then
			click(cw:recursiveGetChildById('ok'))
		end
		local r = W().WheelPresets.check((W().WheelPresets.list()[1] or {}).code)
		mem.p.loadedFromList = r ~= nil and sameSlots(S().draft.slots, r.slots)
	end)
	at(186.7, function()
		wheelWindow():recursiveGetChildById('presetCombo'):setCurrentOptionByData(0)
		local cw = confirmWindow()
		if cw then
			click(cw:recursiveGetChildById('ok'))
		end
		local st = S()
		mem.p.backToCurrent = sameSlots(st.draft.slots, st.base.slots)
	end)
	check(186.9, 'r5_preset_header_list', function()
		local ok = mem.p.comboCount == 4 and mem.p.changed and mem.p.askedFirst and mem.p.keptEditing and mem.p.loadedFromList and mem.p.backToCurrent
		return ok and true, string.format('%d entries (Current Wheel and 3 presets); a point out of slice %s %s; choosing a preset asked first %s, Keep Editing kept it %s; Load loaded it %s; Current Wheel went back %s',
			mem.p.comboCount or 0, tostring(mem.p.changedSlot), tostring(mem.p.changed), tostring(mem.p.askedFirst), tostring(mem.p.keptEditing),
			tostring(mem.p.loadedFromList), tostring(mem.p.backToCurrent))
	end)
	-- Save Current Here, Rename, Delete (never the last)
	at(187.1, function()
		tap(wheelWindow():recursiveGetChildById('presetsButton'))
	end)
	at(187.6, function()
		tap(presetRows()[1])
	end)
	at(188.1, function()
		tap(presetButton('Save Current Here'))
		local cw = confirmWindow()
		if cw then
			click(cw:recursiveGetChildById('ok'))
		end
		local e, st = W().WheelPresets.list()[1] or {}, S()
		mem.p.savedHere = e.code == W().WheelPresets.codeOf(st.draft) and e.points == W().WheelModel.spent(st.draft)
	end)
	at(188.6, function()
		tap(presetRows()[2])
	end)
	at(189.1, function()
		tap(presetButton('Rename'))
		mem.p.renameProblem = answer('Renamed Preset')
		mem.p.renamed = (W().WheelPresets.list()[2] or {}).name == 'Renamed Preset'
	end)
	at(189.6, function()
		tap(presetButton('Delete'))
		local cw = confirmWindow()
		if cw then
			click(cw:recursiveGetChildById('ok'))
		end
		mem.p.afterDelete = presetNames()
	end)
	at(190.1, function()
		tap(presetButton('Delete'))
		local cw = confirmWindow()
		if cw then
			click(cw:recursiveGetChildById('ok'))
		end
		mem.p.afterDelete2 = presetNames()
	end)
	at(190.6, function()
		local b = presetButton('Delete')
		mem.p.lastKept = b ~= nil and not b:isEnabled() and #W().WheelPresets.list() == 1
	end)
	check(190.7, 'r5_preset_edit', function()
		local ok = mem.p.savedHere and mem.p.renameProblem == nil and mem.p.renamed and mem.p.afterDelete == 'Suite Preset, Imported 3'
			and mem.p.afterDelete2 == 'Suite Preset' and mem.p.lastKept
		return ok and true, string.format('saved into the first %s; renamed the second %s; after deleting it: %s; again: %s; the last one kept (Delete off) %s',
			tostring(mem.p.savedHere), tostring(mem.p.renamed), tostring(mem.p.afterDelete), tostring(mem.p.afterDelete2), tostring(mem.p.lastKept))
	end)
	-- ten presets (written as the window stores them), the window opened again: no more can be added
	at(190.9, function()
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
	at(191.4, function()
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
	check(191.6, 'r5_preset_limit', function()
		local ok = mem.p.full and mem.p.fullNote:find('10 of 10', 1, true) and mem.p.fullRows == 10 and mem.p.rowsReach and mem.p.fullCombo == 11
		return ok and true, string.format('New and Import off %s; "%s"; %d rows, %s; %d entries in the header list',
			tostring(mem.p.full), mem.p.fullNote:sub(1, 30), mem.p.fullRows or 0, mem.p.rowsReach or 'the last one out of view', mem.p.fullCombo or 0)
	end)
	-- a layout check of every tab and window part (the slice card, the Atelier, the Workshop, the help's pages)
	at(192, function()
		W().show('Wheel of Destiny')
	end)
	at(192.6, function()
		checkLayout('live', 'live_wheel', wheelWindow())
		W().show('Gem Atelier')
	end)
	at(193.2, function()
		checkLayout('live', 'live_atelier', wheelWindow())
		W().show('Fragment Workshop')
	end)
	at(193.8, function()
		checkLayout('live', 'live_workshop', wheelWindow())
		W().show('Wheel of Destiny')
		W().showHelp(1)
	end)
	local pages = #W().WheelTexts.HELP
	for page = 1, pages do
		at(194.3 + (page - 1) * 0.5, function()
			local cw = confirmWindow()
			checkLayout('live', 'live_help' .. page, cw)
			if page < pages then
				W().showHelp(page + 1)
			elseif cw then
				click(cw:recursiveGetChildById('closeButton'))
			end
		end)
	end
	-- logging out and in: the same wheel, gems, grades and presets (the server checks what the wheel gives)
	at(197, request)
	at(199.5, function()
		mem.relog = { before = copyTable(latest()), presets = presetNames() }
		W().hide()
		g_game.safeLogout()
	end)
	check(201.5, 'r5_logged_out', function()
		return not g_game.isOnline(), 'online ' .. tostring(g_game.isOnline())
	end)
	at(202, function()
		pickCharacter(0)
	end)
	at(211, request)
	check(213.5, 'r5_reconnect_same', function()
		local w = latestSince(211)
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
	-- the layouts at 1280x800 and 1020x644 (the wheel's two sizes) and the phone's: the preview, with gems and presets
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
	at(214, function()
		mem.window = { maximized = g_window.isMaximized(), size = g_window.getSize() }
		g_window.resize({ width = 1280, height = 800 })
	end)
	local t = previewSet('size_1280', 214.8, false)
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
	at(t, function()
		-- back to the window's own size, then the live wheel again
		W().hide()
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
	for _, set in ipairs({ 'live', 'size_1280', 'size_1020', 'phone' }) do
		check(t + 2.6, 'r5_layout_' .. set, function()
			local L = layoutSets[set]
			if not L then
				return false, 'never checked'
			end
			for _, text in ipairs(L.issues) do
				log('layout ' .. set .. ': ' .. text)
			end
			local head = string.format('%d texts in %d pictures (screen %dx%d)', L.texts, L.pictures, L.screen and L.screen.width or 0, L.screen and L.screen.height or 0)
			if #L.issues == 0 then
				return true, head .. ': every text fits'
			end
			return false, head .. ': ' .. #L.issues .. ' issues, the first: ' .. L.issues[1]
		end)
	end
	return t + 3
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
	finish(round5())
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

function pickCharacter(tries)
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
