-- Lunaris Client Wheel of Destiny (D52): the wheel's data the client's window works with, made from this server's own
-- C++ source so nothing is typed by hand (the wheel's values sit in C++, not in the datapack). The source is our
-- build's stage, deploy/out/canary-build/canary (Canary v3.6.1 with deploy/canary/fixes applied: make it with
-- deploy/canary/build-canary.ps1 -StageOnly, or any build); the test first checks that the stage carries exactly the
-- fixes in deploy/canary/fixes. The wheel's functions are translated into Lua and run with stand-ins (wheel_lib.lua);
-- tables (enums, lists, maps) are read as they are. Every value must be found, or a check fails. Section 7 then holds
-- real Tibia's 15.11 values typed in from the research (never from this source), section 8 two Cyclopedia units.
--   run.ps1 p4_wheel_data        checks deploy/ltc/client/modules/game_wheel/wheel_data.lua. Only the last check FAILs
--                                (the snapshot): the server's wheel changed, run the write test and rebuild the client.
--                                A "15.11 ..." check or any other FAILs: a fix is missing; writing the file is wrong
--   run.ps1 p4_wheel_data_write  writes that file (not while any check fails)
-- No bots. Vocations are the wheel's ids (1 Knight, 2 Paladin, 3 Sorcerer, 4 Druid, 5 Monk); domains 0 Green (top
-- left), 1 Red (top right), 2 Blue (bottom left), 3 Purple (bottom right); gem qualities 0 lesser, 1 regular, 2 greater.
local DEPLOY = (os.getenv("TIBIAOT_TEST_DIR"):gsub("/[^/]+$", ""))
local OUT = DEPLOY .. "/ltc/client/modules/game_wheel/wheel_data.lua"
local STAGE = DEPLOY .. "/out/canary-build/canary"
local SRC = STAGE .. "/src"
local W = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/wheel_lib.lua")
local INPUTS = {} -- the source files the data is made from (src below): the fixes that change one are named in it

local VOCATIONS = { -- the wheel's ids: their CIP enum, their base vocation (Vocation_t) and the vocations.xml ids
	{ cip = "VOCATION_KNIGHT_CIP", base = "VOCATION_KNIGHT", name = "Knight", promoted = 8 },
	{ cip = "VOCATION_PALADIN_CIP", base = "VOCATION_PALADIN", name = "Paladin", promoted = 7 },
	{ cip = "VOCATION_SORCERER_CIP", base = "VOCATION_SORCERER", name = "Sorcerer", promoted = 5 },
	{ cip = "VOCATION_DRUID_CIP", base = "VOCATION_DRUID", name = "Druid", promoted = 6 },
	{ cip = "VOCATION_MONK_CIP", base = "VOCATION_MONK", name = "Monk", promoted = 10 },
}
local DOMAIN_OF = { Green = 0, Red = 1, Blue = 2, Purple = 3 }

local function src(path)
	INPUTS[path] = true
	return W.stripComments(assert(W.readFile(SRC .. "/" .. path), "cannot read " .. SRC .. "/" .. path))
end

return function(t, write)
	-- 0. the stage carries exactly our fixes
	local fixes = W.listFiles(DEPLOY .. "/canary/fixes", "*.diff")
	local applied = W.listFiles(STAGE .. "/applied-fixes", "*.diff")
	local same = #fixes == #applied and W.readFile(SRC .. "/creatures/players/components/wheel/player_wheel.cpp") ~= nil
	for i, name in ipairs(fixes) do
		same = same and applied[i] == name and W.readFile(DEPLOY .. "/canary/fixes/" .. name) == W.readFile(STAGE .. "/applied-fixes/" .. name)
	end
	if not t.check(same, string.format("the stage carries exactly the %d fixes of deploy/canary/fixes (%s)", #fixes, #fixes > 0 and table.concat(fixes, ", ") or "none")) then
		t.log("make it with: powershell -File deploy\\canary\\build-canary.ps1 -StageOnly")
		return t.done()
	end

	local PW = src("creatures/players/components/wheel/player_wheel.cpp")
	local PWH = src("creatures/players/components/wheel/player_wheel.hpp")
	local WD = src("creatures/players/components/wheel/wheel_definitions.hpp")
	local WG = src("creatures/players/components/wheel/wheel_gems.cpp")
	local IOW = src("io/io_wheel.cpp")
	local IOWH = src("io/io_wheel.hpp")
	local EN = src("enums/player_wheel.hpp")
	local UD = src("utils/utils_definitions.hpp")

	local slotIds, slotOrder = W.enum(WD, "WheelSlots_t")
	local stagePoints = W.enum(WD, "WheelStagePointsEnum_t")
	local stageEnum = W.enum(WD, "WheelStageEnum_t")
	local basicIds = W.enum(EN, "WheelGemBasicModifier_t")
	local supremeIds = W.enum(EN, "WheelGemSupremeModifier_t")
	local numeric = { WheelStagePointsEnum_t = stagePoints, WheelStageEnum_t = stageEnum }
	t.check(#slotOrder == 36 and slotIds.SLOT_GREEN_200 == 1 and slotIds.SLOT_PURPLE_200 == 36, "the 36 slices (WheelSlots_t 1-36)")
	local slotName = {}
	for name, id in pairs(slotIds) do
		slotName[id] = name
	end
	local defines = {}
	for name, value in IOW:gmatch("#define%s+([%w_]+)%s+([%d%.]+)") do
		defines[name] = tonumber(value)
	end
	t.check(defines.MITIGATION_INCREASE and defines.MANA_LEECH_INCREASE and defines.HEALTH_LEECH_INCREASE, string.format("the per-point and leech constants (mitigation %s, mana leech %s, life leech %s)", tostring(defines.MITIGATION_INCREASE), tostring(defines.MANA_LEECH_INCREASE), tostring(defines.HEALTH_LEECH_INCREASE)))
	local focus = {}
	for name in W.braced(IOW, "std::vector<std::string> m_focusSpells"):gmatch('"([^"]+)"') do
		focus[#focus + 1] = name
	end

	local data = {
		minLevel = tonumber(PW:match("getLevel%(%) <= (%d+)")) + 1,
		levelBase = tonumber(PWH:match("m_minLevelToStartCountPoints = (%d+)")),
		thresholds = { stagePoints.ONE, stagePoints.TWO, stagePoints.THREE },
		stageBonus = {},
		focusSpells = focus,
		slots = {},
		spells = {},
		revelation = {},
	}
	for damage, healing in W.braced(IOWH, "struct Revelation"):gmatch("Stats%s*{%s*(%d+),%s*(%d+)%s*}") do
		data.stageBonus[#data.stageBonus + 1] = { damage = tonumber(damage), healing = tonumber(healing) }
	end
	t.check(data.minLevel == 51 and data.levelBase == 50 and #data.stageBonus == 3, string.format("levels: the wheel from %d, points over %d; three revelation stages at %d/%d/%d with +%d/+%d/+%d damage and healing", data.minLevel, data.levelBase or -1, data.thresholds[1], data.thresholds[2], data.thresholds[3], data.stageBonus[1] and data.stageBonus[1].damage or -1, data.stageBonus[2] and data.stageBonus[2].damage or -1, data.stageBonus[3] and data.stageBonus[3].damage or -1))

	-- 1. each slice: its capacity, ring, the slices that open it and the points it needs
	local maxLua = W.translate(W.body(PW, "uint8_t PlayerWheel::getMaxPointsPerSlot("), numeric)
	local ringLua = W.translate(W.body(IOW, "int8_t IOWheel::getSlotPrioritaryOrder("), numeric)
	local openLua = W.translate(W.body(PW, "bool PlayerWheel::canPlayerSelectPointOnSlot("), numeric)
	local function openedBy(slot, points)
		local asked = {}
		local result = W.run(openLua, {
			slot = slot, recursive = false,
			getWheelPoints = function() return points end,
			canSelectSlotFullOrPartial = function(s) asked[#asked + 1] = s return false end,
			getPointsBySlotType = function() return 0 end,
			getMaxPointsPerSlot = function() return 1 end,
		}, "canPlayerSelectPointOnSlot")
		return asked, result
	end
	local slotProblems = {}
	for id = 1, 36 do
		local name = slotName[id]
		local s = { name = name:gsub("^SLOT_", ""), domain = DOMAIN_OF[name:match("^SLOT_(%u+)_"):sub(1, 1) .. name:match("^SLOT_(%u+)_"):sub(2):lower()] }
		s.max = W.run(maxLua, { slot = name }, "getMaxPointsPerSlot")
		s.ring = W.run(ringLua, { slot = name }, "getSlotPrioritaryOrder")
		local asked, result = openedBy(name, 100000)
		if #asked == 0 and result == true then
			s.alwaysOpen = true
			s.minTotal = 0
		else
			-- the smallest total that gets past the minimum check (the function asks its neighbours only then)
			local lo, hi = 0, 100000
			while lo < hi do
				local mid = math.floor((lo + hi) / 2)
				if #openedBy(name, mid) > 0 then
					hi = mid
				else
					lo = mid + 1
				end
			end
			s.minTotal = lo
			local seen, list, twice = {}, {}, {}
			for _, n in ipairs(asked) do
				if seen[n] then
					twice[#twice + 1] = slotIds[n]
				else
					seen[n] = true
					list[#list + 1] = assert(slotIds[n], "unknown slice " .. n)
				end
			end
			s.openedBy = list
			if #twice > 0 then
				s.askedTwice = twice -- (Canary's list names a slice twice: slice 3 asks for slice 8 twice, bug 10)
			end
		end
		if not s.domain or not ({ [50] = 1, [75] = 1, [100] = 1, [150] = 1, [200] = 1 })[s.max] or s.ring < 0 or s.ring > 4 or (not s.alwaysOpen and #s.openedBy == 0) then
			slotProblems[#slotProblems + 1] = name
		end
		data.slots[id] = s
	end
	t.check(#slotProblems == 0, "every slice: domain, capacity (50-200), ring and the slices that open it" .. (#slotProblems > 0 and (": " .. table.concat(slotProblems, ", ")) or ""))
	local perDomain = { 0, 0, 0, 0 }
	for _, s in ipairs(data.slots) do
		perDomain[s.domain + 1] = perDomain[s.domain + 1] + s.max
	end
	t.check(perDomain[1] == 1000 and perDomain[2] == 1000 and perDomain[3] == 1000 and perDomain[4] == 1000, string.format("each domain holds 1,000 points (%d/%d/%d/%d)", perDomain[1], perDomain[2], perDomain[3], perDomain[4]))

	-- 2. what each slice gives each vocation: per point, and when full (IOWheel::slot<Name>)
	local function camel(name)
		return name:gsub("^SLOT_", ""):lower():gsub("_(%w)", function(c) return c:upper() end):gsub("^(%w)", function(c) return c:lower() end)
	end
	local function newBonusData()
		return {
			stats = { health = 0, mana = 0, capacity = 0, damage = 0, healing = 0 },
			mitigation = 0,
			leech = { manaLeech = 0, lifeLeech = 0 },
			skills = { melee = 0, distance = 0, magic = 0, fist = 0 },
			instant = {},
		}
	end
	local dedicationProblems, convictionProblems = {}, {}
	for id = 1, 36 do
		local name = slotName[id]
		local fn = "slot" .. camel(name):gsub("^(%w)", function(c) return c:upper() end)
		local lua = W.translate(W.body(IOW, "void IOWheel::" .. fn .. "("), numeric)
		local s = data.slots[id]
		s.perPoint, s.full = {}, {}
		for voc, v in ipairs(VOCATIONS) do
			local function runFor(points, full)
				local bonus, spells, vessels = newBonusData(), {}, {}
				W.run(lua, {
					player = false, points = points, vocationCipId = v.cip, bonusData = bonus,
					isKnight = function(x) return x == "VOCATION_KNIGHT_CIP" end,
					isPaladin = function(x) return x == "VOCATION_PALADIN_CIP" end,
					isSorcerer = function(x) return x == "VOCATION_SORCERER_CIP" end,
					isDruid = function(x) return x == "VOCATION_DRUID_CIP" end,
					isMonk = function(x) return x == "VOCATION_MONK_CIP" end,
					isMaxPointAddedToSlot = function() return full end,
					addSpell = function(_, _, _, _, spellName) if full then spells[#spells + 1] = spellName end end,
					addVesselResonance = function(_, _, _, affinity) if full then vessels[#vessels + 1] = affinity end end,
					getFocusSpells = function() return focus end,
					MITIGATION_INCREASE = defines.MITIGATION_INCREASE, MANA_LEECH_INCREASE = defines.MANA_LEECH_INCREASE, HEALTH_LEECH_INCREASE = defines.HEALTH_LEECH_INCREASE,
				}, fn)
				return bonus, spells, vessels
			end
			local one = runFor(1, false)
			local per = {}
			for _, stat in ipairs({ "health", "mana", "capacity" }) do
				if one.stats[stat] ~= 0 then
					per[stat] = one.stats[stat]
				end
			end
			if one.mitigation ~= 0 then
				per.mitigation = one.mitigation
			end
			s.perPoint[voc] = per
			if not next(per) then
				dedicationProblems[#dedicationProblems + 1] = name .. "/" .. v.name
			end
			local full, spells, vessels = runFor(s.max, true)
			local perk = {}
			if full.leech.manaLeech ~= 0 then perk.manaLeech = full.leech.manaLeech end
			if full.leech.lifeLeech ~= 0 then perk.lifeLeech = full.leech.lifeLeech end
			for skill, value in pairs(full.skills) do
				if value ~= 0 then perk.skill = skill perk.skillValue = value end
			end
			for key, on in pairs(full.instant) do
				if on then perk.instant = key end
			end
			if #spells > 0 then perk.spells = spells end
			if #vessels > 0 then perk.vessel = DOMAIN_OF[vessels[1]] end
			s.full[voc] = perk
			local kinds = 0
			for _ in pairs(perk) do kinds = kinds + 1 end
			if kinds == 0 then
				convictionProblems[#convictionProblems + 1] = name .. "/" .. v.name
			end
		end
	end
	t.check(#dedicationProblems == 0, "every slice gives every vocation something per point" .. (#dedicationProblems > 0 and (": " .. table.concat(dedicationProblems, ", ")) or ""))
	t.check(#convictionProblems == 0, "every slice gives every vocation a perk when full" .. (#convictionProblems > 0 and (": " .. table.concat(convictionProblems, ", ")) or ""))
	local vesselCount = { 0, 0, 0, 0 }
	for _, s in ipairs(data.slots) do
		if s.full[1].vessel then
			vesselCount[s.full[1].vessel + 1] = vesselCount[s.full[1].vessel + 1] + 1
		end
	end
	t.check(vesselCount[1] == 3 and vesselCount[2] == 3 and vesselCount[3] == 3 and vesselCount[4] == 3, string.format("three vessel slices per domain (%d/%d/%d/%d)", vesselCount[1], vesselCount[2], vesselCount[3], vesselCount[4]))

	-- 3. the spell augments: each vocation's five spells, their two grades and their two slices
	local spellsLua = {}
	for _, v in ipairs(VOCATIONS) do
		spellsLua[v.name] = W.translate(W.body(IOW, "void IOWheel::initialize" .. v.name .. "Spells("), numeric)
	end
	local spellProblems = {}
	for voc, v in ipairs(VOCATIONS) do
		local key = v.name:lower()
		local store = { spells = { [key] = {} } }
		local function auto(tbl)
			return setmetatable(tbl, { __index = function(self, k)
				local child = auto({})
				rawset(self, k, child)
				return child
			end })
		end
		local m = auto({})
		W.run(spellsLua[v.name], { m_wheelBonusData = m, itrunc = W.itrunc, cround = W.cround }, "initialize" .. v.name .. "Spells")
		local list = {}
		for index = 0, 4 do
			local entry = rawget(rawget(rawget(m, "spells"), key), index)
			local spell = { name = rawget(entry, "name"), grades = {} }
			for grade = 1, 2 do
				local g = rawget(rawget(entry, "grade") or {}, grade) or {}
				-- (increase: damage, heal, area...; decrease: cooldown and secondaryGroupCooldown in seconds, manaCost;
				-- leech: manaLeech, lifeLeech in percent)
				local flat = {}
				for _, part in ipairs({ "increase", "decrease", "leech" }) do
					for k, value in pairs(rawget(g, part) or {}) do
						if value ~= 0 and value ~= false then
							flat[part == "leech" and (k .. "Leech") or k] = value
						end
					end
				end
				spell.grades[grade] = flat
			end
			-- its slices: the slices whose full perk names it (the sorcerer's focus spells: any of them)
			local names = spell.name == "Any_Focus_Mage_Spell" and focus or { spell.name }
			spell.slots = {}
			for id = 1, 36 do
				local perk = data.slots[id].full[voc]
				if perk.spells and perk.spells[1] == names[1] then
					spell.slots[#spell.slots + 1] = id
				end
			end
			if spell.name == "Any_Focus_Mage_Spell" then
				spell.name = "Focus Spells"
				spell.focus = true
			end
			-- a grade with no value here has its effect in the spell's own script (Magic Shield I: magic_shield.lua)
			for grade = 1, 2 do
				if not next(spell.grades[grade]) then
					spell.inScript = spell.inScript or {}
					spell.inScript[#spell.inScript + 1] = grade
				end
			end
			if not spell.name or #spell.slots ~= 2 or (spell.inScript and #spell.inScript == 2) then
				spellProblems[#spellProblems + 1] = v.name .. " " .. tostring(spell.name) .. " (" .. #spell.slots .. " slices)"
			end
			list[#list + 1] = spell
		end
		data.spells[voc] = list
	end
	t.check(#spellProblems == 0, "every vocation: five spells, each on two slices with its grades (a grade with no value here is in its spell script)" .. (#spellProblems > 0 and (": " .. table.concat(spellProblems, ", ")) or ""))

	-- 4. revelation: each domain's perk per vocation (Green is Gift of Life for everyone) and its spell
	data.revelation[0] = {}
	local greenKey = W.body(PW, "void PlayerWheel::applyStageBonusForColor("):match('color == "green"%s*%)%s*{%s*m_playerBonusData%.stages%.([%w_]+)%s*=%s*stageValue')
	local revelationProblems = {}
	for _, part in ipairs({ { 1, "Red" }, { 3, "Purple" }, { 2, "Blue" } }) do
		local lua = W.translate(W.body(PW, "void PlayerWheel::apply" .. part[2] .. "StageBonus("), numeric)
		data.revelation[part[1]] = {}
		for voc, v in ipairs(VOCATIONS) do
			local perk = { spellsByStage = {} }
			for stage = 1, 3 do
				local written, added = {}, {}
				local pbd = setmetatable({}, { __index = function(self, k)
					local section = setmetatable({}, { __newindex = function(_, key, value) written[#written + 1] = { k, key, value } end })
					rawset(self, k, section)
					return section
				end })
				W.run(lua, { stageValue = stage, vocationEnum = v.cip, m_playerBonusData = pbd, addSpellToVector = function(n) added[#added + 1] = n end }, "apply" .. part[2] .. "StageBonus")
				if written[1] then
					perk.key = written[1][2]
					perk.group = written[1][1]
				end
				perk.spellsByStage[stage] = #added
				if added[1] then
					perk.spell = added[1]
				end
			end
			if not perk.key then
				revelationProblems[#revelationProblems + 1] = part[2] .. "/" .. v.name
			end
			data.revelation[part[1]][voc] = perk
		end
	end
	for voc in ipairs(VOCATIONS) do
		data.revelation[0][voc] = { key = greenKey, group = "stages", spellsByStage = { 0, 0, 0 } }
	end
	t.check(greenKey == "giftOfLife" and #revelationProblems == 0, "every domain's revelation perk for every vocation (Green: " .. tostring(greenKey) .. ")" .. (#revelationProblems > 0 and (": " .. table.concat(revelationProblems, ", ")) or ""))

	-- 5. gems and mods
	local basicOrder = W.enumList(PW, "modsBasicPosition", "WheelGemBasicModifier_t")
	local pool1 = W.enumList(PW, "wheelGemBasicSlot1Allowed", "WheelGemBasicModifier_t")
	local pool2 = W.enumList(PW, "wheelGemBasicSlot2Allowed", "WheelGemBasicModifier_t")
	local supremeLists = {}
	for _, v in ipairs(VOCATIONS) do
		supremeLists[v.name] = W.enumList(PW, "modsSupreme" .. v.name .. "Position", "WheelGemSupremeModifier_t")
	end
	local mods = { basic = {}, supreme = {}, basicOrder = {}, supremeOrder = {}, pool1 = {}, pool2 = {}, gradeMultipliers = {}, upgrade = {} }
	for _, n in ipairs(basicOrder) do mods.basicOrder[#mods.basicOrder + 1] = basicIds[n] end
	for _, n in ipairs(pool1) do mods.pool1[#mods.pool1 + 1] = basicIds[n] end
	for _, n in ipairs(pool2) do mods.pool2[#mods.pool2 + 1] = basicIds[n] end
	for voc, v in ipairs(VOCATIONS) do
		local list = {}
		for _, n in ipairs(supremeLists[v.name]) do list[#list + 1] = supremeIds[n] end
		mods.supremeOrder[voc] = list
	end
	local sizes = {}
	for voc in ipairs(VOCATIONS) do sizes[#sizes + 1] = #mods.supremeOrder[voc] end
	t.check(#mods.basicOrder == 46 and sizes[1] == 23 and sizes[2] == 23 and sizes[3] == 23 and sizes[4] == 23 and sizes[5] == 23, string.format("mods: 46 basic, 23 supreme per vocation (%s); first-mod pool %d, second-mod pool %d", table.concat(sizes, "/"), #mods.pool1, #mods.pool2))

	-- the per-vocation values the basic mods use
	local utilTables = {}
	for _, fn in ipairs({ "getHealthValue", "getManaValue", "getCapacityValue" }) do
		local body = W.body(WG, "int32_t WheelGemUtils::" .. fn .. "(")
		local tbl = {}
		for mod, inner in body:gmatch("WheelGemBasicModifier_t::([%w_]+),%s*(%b{})") do
			tbl[mod] = {}
			for voc, value in inner:gmatch("Vocation_t::([%w_]+),%s*(%-?%d+)") do
				tbl[mod][voc] = tonumber(value)
			end
		end
		utilTables[fn] = tbl
	end
	local function utilFn(fn)
		return function(voc, mod)
			local row = utilTables[fn][mod]
			return row and row[voc] or 0
		end
	end
	local basicLua = W.translate(W.body(WG, "void WheelModifierContext::addStrategies(WheelGemBasicModifier_t modifier, uint8_t grade)"), numeric)
	local supremeLua = W.translate(W.body(WG, "void WheelModifierContext::addStrategies(WheelGemSupremeModifier_t modifier, uint8_t grade)"), numeric)
	local function strategies(lua, modName, grade, vocBase)
		local effects, momentum = {}, { momentum = 0 }
		local function record(e) effects[#effects + 1] = e end
		W.run(lua, {
			modifier = modName, grade = grade, m_vocation = vocBase, m_wheel = false,
			f32 = W.f32, f32mul = W.f32mul, itrunc = W.itrunc, cround = W.cround, newBonus = W.newBonus,
			getHealthValue = utilFn("getHealthValue"), getManaValue = utilFn("getManaValue"), getCapacityValue = utilFn("getCapacityValue"),
			getBonusData = function() return momentum end,
			emplace = function(e) record(e) end,
			make_unique = function(kind, _, a, b)
				if kind == "GemModifierResistanceStrategy" then
					return { kind = "resist", element = a:gsub("^COMBAT_", ""):gsub("DAMAGE$", ""):lower(), value = W.itrunc(b) }
				elseif kind == "GemModifierStatStrategy" then
					return { kind = "stat", stat = a:lower(), value = W.itrunc(b) }
				elseif kind == "GemModifierRevelationStrategy" then
					return { kind = "revelation", domain = DOMAIN_OF[a], value = W.itrunc(b) }
				elseif kind == "GemModifierSpellBonusStrategy" then
					local flat = {}
					for _, part in ipairs({ "increase", "decrease", "leech" }) do
						for k, value in pairs(b.raw[part]) do
							if value ~= 0 and value ~= false then
								flat[part == "leech" and (k .. "Leech") or k] = value
							end
						end
					end
					-- (a mod's cooldowns are milliseconds in this code, the augments' seconds: both seconds here)
					for _, k in ipairs({ "cooldown", "secondaryGroupCooldown" }) do
						if flat[k] then
							flat[k] = flat[k] / 1000
						end
					end
					return { kind = "spell", spell = a, bonus = flat }
				end
				error("unknown strategy " .. tostring(kind))
			end,
			addRevelationBonus = function(affinity, value) record({ kind = "revelation", domain = DOMAIN_OF[affinity], value = W.itrunc(value), direct = true }) end,
		}, "addStrategies")
		if momentum.momentum ~= 0 then
			record({ kind = "momentum", value = momentum.momentum })
		end
		return effects
	end
	local function sameEffects(a, b)
		return W.serialize(a) == W.serialize(b)
	end
	local modProblems = {}
	for _, n in ipairs(basicOrder) do
		local id = basicIds[n]
		local byVoc, allSame = {}, true
		for voc, v in ipairs(VOCATIONS) do
			local grades = {}
			for grade = 0, 3 do
				grades[grade + 1] = strategies(basicLua, n, grade, v.base)
			end
			byVoc[voc] = grades
			if voc > 1 and not sameEffects(grades, byVoc[1]) then
				allSame = false
			end
			if #grades[1] == 0 then
				modProblems[#modProblems + 1] = n .. "/" .. v.name
			end
		end
		mods.basic[id] = { key = n, grades = allSame and byVoc[1] or nil, byVocation = (not allSame) and byVoc or nil }
	end
	for voc, v in ipairs(VOCATIONS) do
		for _, n in ipairs(supremeLists[v.name]) do
			local id = supremeIds[n]
			local grades = {}
			for grade = 0, 3 do
				grades[grade + 1] = strategies(supremeLua, n, grade, v.base)
			end
			if #grades[1] == 0 then
				modProblems[#modProblems + 1] = n .. "/" .. v.name
			end
			local entry = mods.supreme[id] or { key = n, vocations = {} }
			entry.vocations[#entry.vocations + 1] = voc
			if entry.grades and not sameEffects(entry.grades, grades) then
				entry.byVocation = entry.byVocation or {}
				entry.byVocation[voc] = grades
			else
				entry.grades = entry.grades or grades
			end
			mods.supreme[id] = entry
		end
	end
	t.check(#modProblems == 0, "every mod has its effects at every grade for every vocation that can roll it" .. (#modProblems > 0 and (": " .. table.concat(modProblems, ", ")) or ""))
	for grade = 0, 3 do
		local gm = 1.0
		local body = W.body(WG, "void WheelModifierContext::addStrategies(WheelGemBasicModifier_t modifier, uint8_t grade)")
		local value = body:match("grade == " .. grade .. "%s*%)%s*{%s*gradeMultiplier%s*=%s*([%d%.]+)")
		mods.gradeMultipliers[grade + 1] = value and tonumber(value) or gm
	end
	t.check(mods.gradeMultipliers[2] == 1.1 and mods.gradeMultipliers[4] == 1.5, string.format("grade multipliers %s", table.concat(mods.gradeMultipliers, " / ")))
	-- the Fragment Workshop's costs
	for _, part in ipairs({ { "basic", "Lesser" }, { "supreme", "Greater" } }) do
		local lua = W.translate(W.body(PW, "std::tuple<int, int> PlayerWheel::get" .. part[2] .. "GradeCost("), numeric)
		mods.upgrade[part[1]] = {}
		for grade = 1, 3 do
			local cost = W.run(lua, { grade = grade, make_tuple = function(a, b) return { gold = a, fragments = b } end }, "get" .. part[2] .. "GradeCost")
			mods.upgrade[part[1]][grade] = cost
		end
	end
	t.check(mods.upgrade.basic[1] and mods.upgrade.basic[3] and mods.upgrade.supreme[3], string.format("upgrade costs: basic %s, supreme %s", W.serialize(mods.upgrade.basic), W.serialize(mods.upgrade.supreme)))
	data.mods = mods
	-- the vessel match (c04): a gem in a vessel at its own resonance adds damage and healing. The if / else if chain in
	-- processActiveGems that adds them (the rest of that function is more than the translator takes), run for each gem
	-- quality at resonance 0-3; by quality (0 lesser, 1 regular, 2 greater): { resonance, bonus }
	local active = W.body(PW, "void PlayerWheel::processActiveGems(")
	local matchLua
	for s in active:gmatch("()%f[%w_]if%s*%(") do
		local chain = W.ifChain(active, s)
		if chain:find("stats.damage", 1, true) then
			matchLua = W.translate(chain, numeric)
			break
		end
	end
	local qualities, qualityOrder = W.enum(EN, "WheelGemQuality_t")
	local matchProblems, matchText = {}, {}
	data.vesselMatch = {}
	for _, q in ipairs(qualityOrder) do
		local found
		for count = 0, 3 do
			local bonusData = { stats = { damage = 0, healing = 0 } }
			if matchLua then
				W.run(matchLua, { quality = q, count = count, m_playerBonusData = bonusData }, "processActiveGems")
			end
			local s = bonusData.stats
			if s.damage ~= 0 or s.healing ~= 0 then
				-- (one resonance per quality, the same to damage and healing: the client shows it as one number)
				if found or s.damage ~= s.healing then
					matchProblems[#matchProblems + 1] = q
				end
				found = { resonance = count, bonus = s.damage }
			end
		end
		if not found then
			matchProblems[#matchProblems + 1] = q
		end
		data.vesselMatch[qualities[q]] = found
		matchText[#matchText + 1] = found and string.format("%s at %d +%d", q:lower(), found.resonance, found.bonus) or (q:lower() .. " none")
	end
	t.check(matchLua ~= nil and #matchProblems == 0, "the vessel match (processActiveGems): " .. (matchLua and table.concat(matchText, ", ") or "the chain that adds damage and healing is not in the source")
		.. (#matchProblems > 0 and ("; unclear for " .. table.concat(matchProblems, ", ")) or ""))

	-- 6. gems, fragments, costs, scrolls, points (config.lua and the running server)
	-- (the server's own config.lua, read from its folder: the running server uses these numbers)
	local configText = assert(W.readFile("config.lua"), "cannot read config.lua")
	local config = {}
	for _, key in ipairs({ "wheelPointsPerLevel", "wheelMonkQuestBonus", "monkQuestTotalShrines", "wheelAtelierRevealLesserCost", "wheelAtelierRevealRegularCost", "wheelAtelierRevealGreaterCost", "wheelAtelierRotateLesserCost", "wheelAtelierRotateRegularCost", "wheelAtelierRotateGreaterCost" }) do
		config[key] = tonumber(configText:match("\n" .. key .. "%s*=%s*(%d+)"))
	end
	data.pointsPerLevel = config.wheelPointsPerLevel
	data.monkQuest = { points = config.wheelMonkQuestBonus, shrines = config.monkQuestTotalShrines, monksOnly = W.body(PW, "bool PlayerWheel::hasCompletedMonkQuest("):find("VOCATION_MONK_CIP", 1, true) ~= nil }
	data.gems = {
		reveal = { config.wheelAtelierRevealLesserCost, config.wheelAtelierRevealRegularCost, config.wheelAtelierRevealGreaterCost },
		rotate = { config.wheelAtelierRotateLesserCost, config.wheelAtelierRotateRegularCost, config.wheelAtelierRotateGreaterCost },
		fragments = { lesser = tonumber(UD:match("ITEM_LESSER_FRAGMENT%s*=%s*(%d+)")), greater = tonumber(UD:match("ITEM_GREATER_FRAGMENT%s*=%s*(%d+)")) },
		items = {},
		limit = tonumber(PW:match("MAX_REVEALED_GEMS%s*=%s*(%d+)")),
	}
	local vocationsXml = assert(W.readFile("data/XML/vocations.xml"), "cannot read data/XML/vocations.xml")
	local itemProblems = {}
	for voc, v in ipairs(VOCATIONS) do
		local block = vocationsXml:match('<vocation id="' .. v.promoted .. '".-</vocation>')
		local ids = {}
		for quality = 0, 2 do
			local gemName = block and block:match('<gem quality="' .. quality .. '" name="([^"]+)"')
			local item = gemName and ItemType(gemName)
			ids[quality + 1] = item and item:getId() or 0
			if ids[quality + 1] == 0 then
				itemProblems[#itemProblems + 1] = v.name .. " " .. tostring(gemName)
			end
		end
		data.gems.items[voc] = ids
	end
	t.check(#itemProblems == 0 and data.gems.fragments.lesser and data.gems.fragments.greater, "gem items per vocation (vocations.xml names, the server's item list) and the two fragments" .. (#itemProblems > 0 and (": " .. table.concat(itemProblems, ", ")) or ""))
	t.check(data.pointsPerLevel and data.gems.reveal[3] and data.gems.rotate[3] and data.monkQuest.points, string.format("config: %s point(s) a level, reveal %s, rotate %s, The Way of the Monk +%s (%s)", tostring(data.pointsPerLevel), table.concat(data.gems.reveal, "/"), table.concat(data.gems.rotate, "/"), tostring(data.monkQuest.points), data.monkQuest.monksOnly and "monks only" or "every vocation"))
	data.scrolls = {}
	for item, scrollName, points in W.braced(PW, "WheelOfDestinyPromotionScrolls"):gmatch('{%s*(%d+),%s*"([^"]+)",%s*(%d+)%s*}') do
		data.scrolls[#data.scrolls + 1] = { item = tonumber(item), name = scrollName, points = tonumber(points) }
	end
	t.check(#data.scrolls == 5, "the five promotion scrolls: " .. W.serialize(data.scrolls))

	-- 7. 15.11 expectations: real Tibia's values, typed in from deploy/WHEEL-RESEARCH.md (2.5, 2.12, 7.1) and
	-- deploy/WHEEL-ENGINE-PLAN.md (lists B and C), never read from this source. A fix that goes missing (a Canary update, a
	-- diff made again) fails here in the check and the write test alike; the snapshot below alone would only ask for the
	-- file to be written again
	local function sameList(a, b)
		return W.serialize(a or {}) == W.serialize(b)
	end
	-- a mod's effects at a grade (index 1-4) for a vocation (1-5), wherever the data keeps them
	local function effects(entry, voc, grade)
		local grades = entry and (entry.byVocation and entry.byVocation[voc] or entry.grades)
		return grades and grades[grade] or {}
	end
	local function modByKey(list, key)
		for _, entry in pairs(list) do
			if entry.key == key then
				return entry
			end
		end
		return nil
	end
	-- the first effect of a kind (and the count of that kind)
	local function effect(list, kind)
		local first, count = nil, 0
		for _, e in ipairs(list) do
			if e.kind == kind then
				first = first or e
				count = count + 1
			end
		end
		return first, count
	end

	-- b14 (2.5): the sorcerer's focus spells were Eternal Winter, Hell's Core, Rage of the Skies and Wrath of Nature; two
	-- are druid spells
	t.check(sameList(data.focusSpells, { "Hell's Core", "Rage of the Skies" }), "15.11 b14: the sorcerer's focus spells are Hell's Core and Rage of the Skies (" .. table.concat(data.focusSpells, ", ") .. ")")
	-- c01 (7.1, the Standard Client's own slice table): the monk's spell pairs
	local monkSpells, pairsText, pairsOk = {}, {}, true
	for _, spell in ipairs(data.spells[5] or {}) do
		monkSpells[spell.name] = spell
	end
	for _, want in ipairs({ { "Chained Penance", { 6, 21 } }, { "Flurry of Blows", { 13, 29 } }, { "Sweeping Takedown", { 16, 31 } } }) do
		local spell = monkSpells[want[1]]
		pairsOk = pairsOk and spell ~= nil and sameList(spell.slots, want[2])
		pairsText[#pairsText + 1] = want[1] .. " " .. (spell and table.concat(spell.slots, " + ") or "missing")
	end
	t.check(pairsOk, "15.11 c01: the monk's spells on 6 + 21 (Chained Penance), 13 + 29 (Flurry of Blows), 16 + 31 (Sweeping Takedown): " .. table.concat(pairsText, ", "))
	-- c02 (7.1): no spell augment gives critical hit chance
	local critical = {}
	for voc, list in pairs(data.spells) do
		for _, spell in ipairs(list) do
			for grade = 1, 2 do
				if spell.grades[grade] and spell.grades[grade].criticalChance then
					critical[#critical + 1] = VOCATIONS[voc].name .. " " .. spell.name .. " " .. grade
				end
			end
		end
	end
	t.check(#critical == 0, "15.11 c02: no spell augment adds critical hit chance" .. (#critical > 0 and (": " .. table.concat(critical, ", ")) or ""))
	-- c03 (2.12 row 6): Chained Penance II +18% damage, Flurry of Blows II +15%
	local penance = monkSpells["Chained Penance"] and monkSpells["Chained Penance"].grades[2] or {}
	local flurry = monkSpells["Flurry of Blows"] and monkSpells["Flurry of Blows"].grades[2] or {}
	t.check(penance.damage == 18 and flurry.damage == 15, string.format("15.11 c03: Chained Penance II +18%% damage (%s), Flurry of Blows II +15%% (%s)", tostring(penance.damage), tostring(flurry.damage)))
	-- c07 (2.12 rows 13 and 14, in whole percents: the plan's list C): Spirit Mend +6/6/7/9%, Focus Serenity -150 s
	local spiritMend, serenity = modByKey(data.mods.supreme, "Monk_SpiritMend_HealingIncreased"), modByKey(data.mods.supreme, "Monk_FocusSerenity_Cooldown")
	local heals, cooldowns = {}, {}
	for grade = 1, 4 do
		local mend, sere = effect(effects(spiritMend, 5, grade), "spell"), effect(effects(serenity, 5, grade), "spell")
		heals[grade] = mend and mend.bonus.heal or 0
		cooldowns[grade] = sere and sere.bonus.cooldown or 0
	end
	t.check(sameList(heals, { 6, 6, 7, 9 }) and sameList(cooldowns, { 150, 150, 150, 150 }), string.format("15.11 c07: Spirit Mend's supreme mod +6/6/7/9%% healing (%s), Focus Serenity's -150 s (%s)", table.concat(heals, "/"), table.concat(cooldowns, "/")))
	-- c08 (2.12 row 15): the second basic mod is a resistance, plain death resistance included
	local notResist, death = {}, false
	for _, id in ipairs(data.mods.pool2) do
		local entry = data.mods.basic[id]
		for _, e in ipairs(effects(entry, 1, 1)) do
			if e.kind ~= "resist" then
				notResist[#notResist + 1] = entry.key
				break
			end
		end
		death = death or (entry and entry.key == "General_DeathResistance")
	end
	t.check(#notResist == 0 and death, "15.11 c08: the second mod is always a resistance (" .. (#notResist > 0 and table.concat(notResist, ", ") or "every one") .. "), death resistance among them " .. tostring(death))
	-- b03 (2.12 row 5): a revelation mastery mod counts once
	local twice, masteries = {}, 0
	for _, entry in pairs(data.mods.supreme) do
		if entry.key:find("RevelationMastery", 1, true) then
			masteries = masteries + 1
			for _, voc in ipairs(entry.vocations) do
				for grade = 1, 4 do
					local _, count = effect(effects(entry, voc, grade), "revelation")
					if count ~= 1 then
						twice[#twice + 1] = string.format("%s %s grade %d: %d", entry.key, VOCATIONS[voc].name, grade, count)
					end
				end
			end
		end
	end
	t.check(masteries > 0 and #twice == 0, string.format("15.11 b03: each of the %d revelation mastery mods adds its points once", masteries) .. (#twice > 0 and (": " .. table.concat(twice, ", ")) or ""))
	-- b13 (2.12 row 6): the monk's capacity mods, 250 oz (+1% of an element) and 500 oz
	local capacities, capacityOk = {}, true
	for _, want in ipairs({ { "Vocation_Capacity_FireResistance", 250 }, { "Vocation_Capacity_EnergyResistance", 250 }, { "Vocation_Capacity_EarthResistance", 250 }, { "Vocation_Capacity_IceResistance", 250 }, { "Vocation_Capacity", 500 } }) do
		local stat = effect(effects(modByKey(data.mods.basic, want[1]), 5, 1), "stat")
		local value = stat and stat.stat == "capacity" and stat.value or 0
		capacityOk = capacityOk and value == want[2]
		capacities[#capacities + 1] = value
	end
	t.check(capacityOk, "15.11 b13: the monk's capacity mods at grade I: 250 oz x4 and 500 oz (" .. table.concat(capacities, "/") .. ")")
	-- b05 (the plan's list B): Drain Body (Blue, the sorcerer) at stage 1, 2 and 3, not one stage high
	local drain = data.revelation[2] and data.revelation[2][3] or {}
	t.check(sameList(drain.spellsByStage, { 1, 2, 3 }), "15.11 b05: Drain Body's stages 1/2/3 (" .. table.concat(drain.spellsByStage or {}, "/") .. ")")
	-- c04 (2.12 row 10): +1 damage and healing for a lesser gem in a vessel at I and a regular one at II, +2 for a greater
	-- one at III
	local match = data.vesselMatch
	local matchOk = true
	for quality, want in pairs({ [0] = { 1, 1 }, [1] = { 2, 1 }, [2] = { 3, 2 } }) do
		matchOk = matchOk and match[quality] ~= nil and match[quality].resonance == want[1] and match[quality].bonus == want[2]
	end
	t.check(matchOk, "15.11 c04: the vessel match: lesser at I +1, regular at II +1, greater at III +2 (" .. W.serialize(match) .. ")")
	-- c06 (2.12 row 12) and 7.1: a supreme mod to grade III costs 12,500,000; at most 600 revealed gems
	local third = data.mods.upgrade.supreme[2] or {}
	t.check(third.gold == 12500000 and data.gems.limit == 600, string.format("15.11 c06 and the gem limit: a supreme mod to grade III costs 12,500,000 (%s), 600 gems at most (%s)", tostring(third.gold), tostring(data.gems.limit)))

	-- 8. b16, the Cyclopedia's wheel units, read in the source: the dodge as a fraction (/ 10,000) and the momentum (/ 100).
	-- (The wheel suite cannot see these two: only a greater gem's supreme mod gives a knight dodge or momentum, and which
	-- one a gem rolls is chance)
	local PG = W.stripComments(assert(W.readFile(SRC .. "/server/network/protocol/protocolgame.cpp"), "cannot read protocolgame.cpp"))
	local dodge = W.body(PG, "void ProtocolGame::sendCyclopediaCharacterDefenceStats("):find("WheelStat_t::DODGE%)%s*/%s*10000%.") ~= nil
	local momentum = W.body(PG, "void ProtocolGame::sendCyclopediaCharacterMiscStats("):find("%.momentum%s*/%s*100%.") ~= nil
	t.check(dodge and momentum, string.format("b16: the Cyclopedia's wheel dodge divided by 10,000 %s, its momentum by 100 %s", tostring(dodge), tostring(momentum)))

	-- the result (only the fixes that change a file read here: one elsewhere in the engine leaves this data as it is, and
	-- would otherwise call for a new client)
	local dataFixes = {}
	for _, name in ipairs(fixes) do
		for path in (W.readFile(DEPLOY .. "/canary/fixes/" .. name) or ""):gmatch("diff %-%-git a/src/(%S+)") do
			if INPUTS[path] then
				dataFixes[#dataFixes + 1] = name
				break
			end
		end
	end
	data.source = { canary = "3.6.1", fixes = dataFixes }
	local text = "-- Lunaris Client Wheel of Destiny (D52): data made from our server's C++ source by deploy/tests/p4_wheel_data.lua\n"
		.. "-- (run.ps1 p4_wheel_data_write). Do not edit by hand: run.ps1 p4_wheel_data fails when this file and the server\n"
		.. "-- no longer match. Vocations: 1 Knight, 2 Paladin, 3 Sorcerer, 4 Druid, 5 Monk. Domains: 0 Green (top left),\n"
		.. "-- 1 Red (top right), 2 Blue (bottom left), 3 Purple (bottom right). Mod grades: index 1-4 = Canary's grades 0-3.\n"
		.. "WheelData = " .. W.serialize(data) .. "\n"
	if write then
		-- (never data from a server that fails a check: the client would show what the server does not do)
		if t.failed > 0 then
			t.check(false, string.format("not written: %d checks failed above", t.failed))
		else
			local file = assert(io.open(OUT, "wb"))
			file:write(text)
			file:close()
			t.check(W.readFile(OUT) == text, "wrote " .. OUT .. " (" .. #text .. " bytes)")
		end
	else
		local current = W.readFile(OUT)
		t.check(current == text, "the client's wheel data match the server (" .. OUT .. (current and "" or ": missing") .. ")")
	end
	t.done()
end
