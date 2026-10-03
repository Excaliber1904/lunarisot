-- Lunaris Client: the Wheel of Destiny's build codes (wheel chat, D52). Runs the client's own wheel_codec.lua (our
-- base64url, DEFLATE reader and writer) on the codes with known results from deploy/WHEEL-RESEARCH.md section 4
-- ("Build codes", decoded and tested on tibia.com's live planner), compares the decoded bytes (never the strings), and
-- checks that every code our writer makes reads back the same. The rules (wheel_model.lua with wheel_data.lua) then
-- check what an import must catch: a slice over its capacity, a slice that can't be reached, and our server's
-- stricter neighbour list at slot 3. No bots (run.ps1 p4_wheel_codec).
local DEPLOY = (os.getenv("TIBIAOT_TEST_DIR"):gsub("/[^/]+$", ""))
local MODULE = DEPLOY .. "/ltc/client/modules/game_wheel/"

-- the client files in one environment, as the module's sandbox has them
local function load(env, name)
	local chunk, err = loadfile(MODULE .. name)
	if not chunk then
		error(err)
	end
	setfenv(chunk, env)
	chunk()
end

local function zeros()
	local s = {}
	for i = 1, 36 do
		s[i] = 0
	end
	return s
end

local function same(a, b)
	for i = 1, 36 do
		if (a[i] or 0) ~= (b[i] or 0) then
			return false, i
		end
	end
	return true
end

local function gemsText(vessels)
	local parts = {}
	for domain = 0, 3 do
		local mods = vessels[domain]
		parts[#parts + 1] = mods and ("[" .. table.concat(mods, ",") .. "]") or "-"
	end
	return table.concat(parts, " ")
end

return function(t)
	local env = setmetatable({ bit = bit }, { __index = _G })
	local ok, err = pcall(function()
		load(env, "wheel_codec.lua")
		load(env, "wheel_data.lua")
		load(env, "wheel_model.lua")
	end)
	t.check(ok, "the client's wheel_codec.lua, wheel_data.lua and wheel_model.lua load (" .. tostring(err) .. ")")
	if not ok then
		return t.done()
	end
	local C, M, D = env.WheelCodec, env.WheelModel, env.WheelData
	M.setData(D)

	local function decoded(code, what)
		local w, why = C.decode(code)
		t.check(w ~= nil, what .. ": " .. code .. " decodes (" .. tostring(why) .. ")")
		return w
	end

	-- 1. an empty knight wheel
	local w = decoded("K0Y2AgDP4jAQA", "empty knight")
	if w then
		t.check(w.vocation == 1 and same(w.slots, zeros()) and gemsText(w.vessels) == "- - - -", "empty knight: vocation 1, no points, no gems (" .. gemsText(w.vessels) .. ")")
	end
	for v, letter in ipairs({ "P", "S", "D", "M" }) do
		local e = decoded(letter .. "0Y2AgDP4jAQA", "empty " .. letter)
		if e then
			t.check(e.vocation == v + 1 and same(e.slots, zeros()), "empty " .. letter .. ": vocation " .. (v + 1))
		end
	end

	-- 2. slots 15=10, 16=20, 21=30, 22=40
	w = decoded("K0Y2BABlwiIFJOA0WQ4T8SAAA", "four inner slices")
	if w then
		local want = zeros()
		want[15], want[16], want[21], want[22] = 10, 20, 30, 40
		local good, at = same(w.slots, want)
		t.check(good, "four inner slices: 15=10, 16=20, 21=30, 22=40 (first difference at slot " .. tostring(at) .. ")")
		-- and what they give a knight: HP +120, mana +30, cap +50 as tibia.com's planner shows; mitigation is our server's
		-- own value (tibia.com's live planner shows 1.50%, today's game: our 15.11-era server gives 20 x its per-point value)
		local s = M.newState({ vocation = 1, points = 100, slots = w.slots })
		local ded = M.dedication(s)
		local mitigation = 0
		for id = 1, 36 do
			mitigation = mitigation + w.slots[id] * ((D.slots[id].perPoint[1] or {}).mitigation or 0)
		end
		t.check(ded.health == 120 and ded.mana == 30 and ded.capacity == 50 and math.abs(ded.mitigation - mitigation) < 1e-9 and mitigation > 0,
			string.format("four inner slices on a knight: HP %s, mana %s, cap %s, mitigation %s (want 120, 30, 50, %s)", ded.health, ded.mana, ded.capacity, ded.mitigation, mitigation))
	end

	-- 3. the top left's nine slices full: Gift of Life stage 3, the top left vessel at resonance III
	w = decoded("K0OzEthYGBYVqKN5BM8TZiwAb-IwEA", "top left full")
	if w then
		local want = zeros()
		for _, id in ipairs({ 1, 2, 3, 7, 8, 9, 13, 14, 15 }) do
			want[id] = D.slots[id].max
		end
		local good, at = same(w.slots, want)
		t.check(good, "top left full: slices 1, 2, 3, 7, 8, 9, 13, 14, 15 at their maximum (first difference at slot " .. tostring(at) .. ")")
		local s = M.newState({ vocation = 1, points = 1000, slots = w.slots })
		t.check(M.revelation(s)[0].stage == 3 and M.conviction(s).resonance[0] == 3, "top left full: Gift of Life stage 3, resonance III")
	end

	-- 4./5. slot 15 and a lesser gem (mod 31) in vessel 0; the same gem in vessel 1
	w = decoded("K0Y2BABkYM2ID8fwQAAA", "a gem in vessel 0")
	if w then
		t.check(w.slots[15] == 50 and gemsText(w.vessels) == "[31] - - -", "a gem in vessel 0: slot 15 = 50, gems " .. gemsText(w.vessels))
	end
	w = decoded("K0Y2BABkYM2MD____l_0MBAA", "a gem in vessel 1")
	if w then
		t.check(w.slots[15] == 50 and gemsText(w.vessels) == "- [31] - -", "a gem in vessel 1: gems " .. gemsText(w.vessels))
	end

	-- 6./7. a druid with 700 points, as a v0 code and as a 2023 code
	local druid = zeros()
	druid[16], druid[17], druid[19], druid[22], druid[26], druid[28], druid[29], druid[33], druid[34] = 50, 75, 50, 50, 100, 75, 100, 100, 100
	w = decoded("D0Y2BAAUbeDEYMIMSQwuCdAqKAxH8kAAA", "druid 700")
	if w then
		local good, at = same(w.slots, druid)
		t.check(w.vocation == 4 and good, "druid 700: the nine slices (first difference at slot " .. tostring(at) .. ")")
	end
	w = decoded("EDAAAAAAAAAAAAAAAAAAAAMksAMgAAMgAAAGQAS2QAAABkZAAA", "druid 700, 2023 code")
	if w then
		local good, at = same(w.slots, druid)
		t.check(w.legacy and w.vocation == 4 and good, "druid 700 as a 2023 code: the same slices (first difference at slot " .. tostring(at) .. ")")
	end

	-- 8. a knight with 634 points and gems [31], [39,8,23], none, [31]
	w = decoded("K0Y2BgYJhmDSS8U4AEgxEDkDIyYkAB8v__q3OI____X_7_fwA", "knight 634 with gems")
	local knight = w
	if w then
		local total = 0
		for i = 1, 36 do
			total = total + w.slots[i]
		end
		t.check(total == 634 and gemsText(w.vessels) == "[31] [39,8,23] - [31]", "knight 634 with gems: " .. total .. " points, gems " .. gemsText(w.vessels))
	end

	-- 9. a full wheel
	w = decoded("D0OzEtJWXaiWkp3t4pQMLIyDsFQkJEToBlmRmYmFmYmGUZmFkYAQ", "full wheel")
	if w then
		local full = true
		for id = 1, 36 do
			full = full and w.slots[id] == D.slots[id].max
		end
		t.check(full, "full wheel: every slice at its maximum")
	end

	-- 10./11. what an import must refuse: over capacity, a slice that can't be reached
	w = decoded("K0Y2BABjYM2MB_JAAA", "over capacity")
	if w then
		local problems = M.problems(M.newState({ vocation = 1, points = 4000, slots = w.slots }))
		t.check(w.slots[15] == 60 and problems[1] and problems[1].kind == "over", "over capacity: slot 15 = 60 is found (" .. tostring(problems[1] and problems[1].kind) .. ")")
	end
	w = decoded("K0O8FAGPxHAgA", "not reachable")
	if w then
		local cut = false
		for _, p in ipairs(M.problems(M.newState({ vocation = 1, points = 4000, slots = w.slots }))) do
			cut = cut or p.kind == "cut"
		end
		t.check(cut, "not reachable: the cut-off slice is found")
	end
	-- slot 3 opened through slot 2: the official planner takes it, and our server too since its neighbour list has slot 2
	-- (deploy/canary/fixes/b08-slot-3-neighbour.diff; before, the list named slot 8 twice)
	w = decoded("K0Y5iWwsDAMI0BBFK8jRiwgf9IAAA", "slot 3 through slot 2")
	if w then
		local problems = M.problems(M.newState({ vocation = 1, points = 4000, slots = w.slots }))
		t.check(#problems == 0 and w.slots[3] > 0, "slot 3: a code the official planner takes is taken by our server's neighbour list too (" .. #problems .. " problems)")
	end

	-- errors in plain words
	t.check(C.decode("X0abc") == nil and C.decode("K1abc") == nil and C.decode("K0!!!") == nil, "a wrong letter, a newer format and a broken code are refused")
	t.check(C.decode(C.PLANNER .. "K0Y2AgDP4jAQA") ~= nil, "a tibia.com planner link is read")

	-- our writer: every code reads back the same, and as short as CipSoft's codes
	local codes = {
		{ 1, zeros(), {} },
		{ 4, druid, {} },
		{ 1, knight and knight.slots or zeros(), { [0] = { 31 }, [1] = { 39, 8, 23 }, [3] = { 31 } } },
	}
	local fullWheel = zeros()
	for id = 1, 36 do
		fullWheel[id] = D.slots[id].max
	end
	codes[#codes + 1] = { 5, fullWheel, { [2] = { 1, 2, 3 } } }
	for i, c in ipairs(codes) do
		local code = C.encode(c[1], c[2], c[3])
		local back = C.decode(code)
		local good = back ~= nil and back.vocation == c[1] and same(back.slots, c[2]) and gemsText(back.vessels) == gemsText(c[3])
		t.check(good, "our code " .. i .. " reads back the same: " .. code .. " (" .. #code .. " characters)")
		t.check(#code <= 62, "our code " .. i .. " is no longer than CipSoft's longest (62): " .. #code)
	end
	t.done()
end
