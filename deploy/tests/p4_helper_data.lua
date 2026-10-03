-- Lunaris Client Helper 2 (D43, D46, D47): the lists the client's Helper works with, made from this server's own
-- datapack so they are never typed by hand: foods, the coins of change_gold.lua, exercise weapons and dummies,
-- skinning tools and their corpses, health and mana potions, healing, haste and attack spells, attack runes and their
-- areas. The server's scripts are run with stand-ins (nothing is registered); dummies, item names and vocations come
-- from the running server itself.
--   run.ps1 p4_helper_data        checks deploy/ltc/client/modules/game_lunaris_helpers/helper_data.lua (FAIL = the
--                                  server changed: run the write test, rebuild the client)
--   run.ps1 p4_helper_data_write  writes that file
-- No bots.
local DEPLOY = (os.getenv("TIBIAOT_TEST_DIR"):gsub("/[^/]+$", ""))
local OUT = DEPLOY .. "/ltc/client/modules/game_lunaris_helpers/helper_data.lua"

-- foods the Helper never eats (owner 2026-10-02, D47: "the first food carried in the server's list, skipping the 2
-- non-foods and souvenirs and event treats"). Everything else in foods.lua is eaten in the file's order.
local FOOD_SKIP = {
	[9537] = "not food (0): headache pill",
	[15795] = "not food (0): stale mushroom beer",
	[3250] = "special item: carrot of doom",
	[6125] = "quest item: tortoise egg from Nargor",
	[904] = "a throwing weapon: throwing cake",
	[901] = "a trophy: marlin",
	[14681] = "anniversary souvenir: anniversary cake",
	[24396] = "anniversary souvenir: birthday cake",
	[24948] = "anniversary souvenir: bottle of Tibian wine",
	[37530] = "anniversary souvenir: bottle of champagne",
	[37533] = "anniversary souvenir: birthday layer cake",
	[20310] = "event treat: christmas cookie tray",
	[6500] = "event treat: gingerbread man",
	[6392] = "event treat: valentine's cake",
	[6278] = "event treat: decorated cake",
	[8019] = "event treat: chocolate cake",
	[6541] = "event treat: coloured egg",
	[6542] = "event treat: coloured egg",
	[6543] = "event treat: coloured egg",
	[6544] = "event treat: coloured egg",
	[6545] = "event treat: coloured egg",
	[229] = "event treat: ice cream cone",
	[7373] = "event treat: ice cream cone",
	[7374] = "event treat: ice cream cone",
	[7375] = "event treat: ice cream cone",
	[7376] = "event treat: ice cream cone",
	[7377] = "event treat: ice cream cone",
	[37532] = "event treat: ice cream cone",
	[3599] = "event treat: candy cane",
	[6569] = "event treat: candy",
	[6574] = "event treat: bar of chocolate",
	[8177] = "event treat: yummy gummy worm",
	[30198] = "event treat: meringue cake",
	[30202] = "event treat: winterberry liquor",
	[32069] = "event treat: candy floss",
	[37531] = "event treat: candy floss",
	[48116] = "event treat: gummy rotworm",
	[48251] = "event treat: wafer paper flower",
	[48252] = "event treat: brigadeiro",
	[48253] = "event treat: beijinho",
	[48254] = "event treat: churro heart",
	[48255] = "event treat: lime tart",
	[48256] = "event treat: pastry dragon",
	[48273] = "event treat: taiyaki ice cream",
	[48508] = "event treat: amber souvenir",
	[48509] = "event treat: resinous fish fin",
	[48511] = "event treat: resin parasite",
	[48544] = "event treat: wad of fairy floss",
}

local function readFile(path)
	local file = io.open(path, "rb")
	if not file then
		return nil
	end
	local text = file:read("*a")
	file:close()
	return text
end

local function listFiles(dir)
	local files = {}
	local pipe = io.popen('dir /b /o:n "' .. dir:gsub("/", "\\") .. '\\*.lua" 2>nul')
	for line in pipe:lines() do
		files[#files + 1] = dir .. "/" .. line
	end
	pipe:close()
	return files
end

-- an object that accepts any method call and does nothing (registrations of the scripts we only read)
local function inert()
	return setmetatable({}, {
		__index = function()
			return function()
				return true
			end
		end,
	})
end

-- runs a datapack script with its top-level "local <name> =" tables made visible; nothing gets registered
local function scriptTables(path, names)
	local src = "\n" .. assert(readFile(path), "cannot read " .. path)
	for _, name in ipairs(names) do
		local replaced
		src, replaced = src:gsub("\nlocal " .. name .. " =", "\n" .. name .. " =", 1)
		assert(replaced == 1, path .. ": no top-level table " .. name)
	end
	local env = setmetatable({}, { __index = _G })
	for _, kind in ipairs({ "Action", "MoveEvent", "CreatureEvent", "GlobalEvent", "TalkAction", "EventCallback", "ZoneEvent" }) do
		env[kind] = inert
	end
	local chunk = assert(loadstring(src, "@" .. path))
	setfenv(chunk, env)
	chunk()
	local out = {}
	for _, name in ipairs(names) do
		out[name] = rawget(env, name)
	end
	return out, src
end

-- the AREA_* tables of data/scripts/lib/register_spells.lua, by identity
local areaNames = {}
for key, value in pairs(_G) do
	if type(key) == "string" and key:match("^AREA") and type(value) == "table" then
		areaNames[value] = key
	end
end

-- runs a spell or rune script with recording stand-ins for Spell, Combat, createCombatArea and Condition
local function captureSpells(path)
	local record = { spells = {}, combats = {}, conditions = {} }
	local env = setmetatable({}, { __index = _G })
	for _, kind in ipairs({ "Action", "MoveEvent", "CreatureEvent", "GlobalEvent", "TalkAction", "EventCallback" }) do
		env[kind] = inert
	end
	-- a misspelt constant is nil in Lua, and setParameter(nil, value) quietly sets parameter 0 instead: counted
	local function nilKey(method, key)
		if method == "setParameter" and key == nil then
			record.nilParams = (record.nilParams or 0) + 1
			return true
		end
		return false
	end
	env.createCombatArea = function(area, diagonal)
		return { area = area, diagonal = diagonal }
	end
	env.Combat = function()
		local combat = { params = {}, areas = {} }
		table.insert(record.combats, combat)
		return setmetatable(combat, {
			__index = function(self, method)
				return function(_, a, b)
					if nilKey(method, a) then
						return true
					elseif method == "setParameter" then
						self.params[a] = b
					elseif method == "setArea" then
						table.insert(self.areas, a)
					end
					return true
				end
			end,
		})
	end
	env.Condition = function(conditionType, ...)
		if conditionType ~= nil then
			record.conditions[conditionType] = true
		end
		return setmetatable({}, {
			__index = function(_, method)
				return function(_, a)
					nilKey(method, a)
					return true
				end
			end,
		})
	end
	env.Spell = function(kind)
		local spell = { kind = kind, calls = {}, vocations = {} }
		table.insert(record.spells, spell)
		return setmetatable(spell, {
			__index = function(self, method)
				return function(_, ...)
					local args = { ... }
					if method == "vocation" then
						for _, v in ipairs(args) do
							table.insert(self.vocations, v)
						end
					elseif method == "group" then
						self.calls.group = args
					else
						self.calls[method] = args[1] == nil and true or args[1]
					end
					return true
				end
			end,
		})
	end
	local chunk = assert(loadfile(path))
	setfenv(chunk, env)
	local ok, err = pcall(chunk)
	if not ok then
		record.error = tostring(err)
	end
	return record
end

-- vocations from data/XML/vocations.xml: name -> { id, clientId, baseId }
local function readVocations()
	local byName, byBase = {}, {}
	for tag in readFile("data/XML/vocations.xml"):gmatch("<vocation[^>]*>") do
		local id = tonumber(tag:match('%sid="(%d+)"'))
		local clientId = tonumber(tag:match('clientid="(%d+)"'))
		local baseId = tonumber(tag:match('baseid="(%d+)"'))
		local name = tag:match('name="([^"]+)"')
		if id and clientId and name then
			byName[name:lower()] = { id = id, clientId = clientId, baseId = baseId }
			byBase[baseId] = byBase[baseId] or {}
			table.insert(byBase[baseId], clientId)
		end
	end
	for _, list in pairs(byBase) do
		table.sort(list)
	end
	return byName, byBase
end

local function titleCase(text)
	return (text:gsub("(%a)([%w']*)", function(first, rest)
		return first:upper() .. rest
	end):gsub(" Of ", " of "):gsub(" The ", " the "):gsub(" From ", " from "))
end

local function itemName(id)
	local itemType = ItemType(id)
	local name = itemType and itemType:getName() or ""
	return name ~= "" and titleCase(name) or ("Item " .. id)
end

-- ------------------------------------------------------------------------------------------- serialising (sorted)
local function serialize(value, indent)
	indent = indent or ""
	local kind = type(value)
	if kind == "number" or kind == "boolean" then
		return tostring(value)
	elseif kind == "string" then
		return string.format("%q", value)
	end
	local keys, isList = {}, #value > 0
	for k in pairs(value) do
		keys[#keys + 1] = k
	end
	if isList and #keys == #value then
		local inline = true
		for _, v in ipairs(value) do
			if type(v) == "table" then
				inline = false
			end
		end
		local parts = {}
		for _, v in ipairs(value) do
			parts[#parts + 1] = serialize(v, indent .. "\t")
		end
		if inline then
			return "{ " .. table.concat(parts, ", ") .. " }"
		end
		return "{\n" .. indent .. "\t" .. table.concat(parts, ",\n" .. indent .. "\t") .. ",\n" .. indent .. "}"
	end
	table.sort(keys, function(a, b)
		if type(a) == type(b) then
			return a < b
		end
		return type(a) == "number"
	end)
	local parts = {}
	for _, k in ipairs(keys) do
		local key = type(k) == "number" and ("[" .. k .. "]") or (k:match("^[%a_][%w_]*$") and k or string.format("[%q]", k))
		parts[#parts + 1] = key .. " = " .. serialize(value[k], indent .. "\t")
	end
	if #parts == 0 then
		return "{}"
	end
	return "{\n" .. indent .. "\t" .. table.concat(parts, ",\n" .. indent .. "\t") .. ",\n" .. indent .. "}"
end

return function(t, write)
	local vocations, vocationsByBase = readVocations()
	local data = { areas = {} }
	local notes = {}

	-- coins: what change_gold.lua changes up (a stack of exactly 100) and down
	local gold = scriptTables("data/scripts/actions/items/change_gold.lua", { "config" }).config
	data.gold = {}
	for id, coin in pairs(gold) do
		if coin.changeTo and not coin.changeBack then
			data.gold.gold = id
		elseif coin.changeTo and coin.changeBack then
			data.gold.platinum = id
		elseif coin.changeBack and not coin.changeTo then
			data.gold.crystal = id
		end
	end
	t.check(data.gold.gold and data.gold.platinum and data.gold.crystal, string.format("coins: gold %s, platinum %s, crystal %s", tostring(data.gold.gold), tostring(data.gold.platinum), tostring(data.gold.crystal)))
	-- the Helper changes coins with "use with" on the stack itself when the game files say so (15.11: all three)
	t.check(data.gold.gold and data.gold.platinum and ItemType(data.gold.gold):isMultiUse() and ItemType(data.gold.platinum):isMultiUse(), "coins are \"use with\" items (the Helper uses a stack on itself)")

	-- foods, in the order of foods.lua, without the skipped ones
	local foodTables, foodSource = scriptTables("data/scripts/actions/items/foods.lua", { "foods" })
	local foods = foodTables.foods
	data.foods = {}
	local seen, skipped = {}, 0
	for id in foodSource:gmatch("\n%s*%[(%d+)%]%s*=%s*{") do
		id = tonumber(id)
		if foods[id] and not seen[id] then
			seen[id] = true
			if FOOD_SKIP[id] then
				skipped = skipped + 1
			elseif foods[id][1] > 0 then
				table.insert(data.foods, id)
			end
		end
	end
	local missingSkip = {}
	for id in pairs(FOOD_SKIP) do
		if not foods[id] then
			table.insert(missingSkip, id)
		end
	end
	t.check(#missingSkip == 0, "every skipped food is still in foods.lua (" .. table.concat(missingSkip, ", ") .. ")")
	t.check(#data.foods > 50, string.format("foods: %d eaten in the server's order, %d skipped", #data.foods, skipped))
	-- the Helper eats with a plain use (a hotkey's "Use"): a "use with" food would be refused
	local multiUseFoods = {}
	for _, id in ipairs(data.foods) do
		if ItemType(id):isMultiUse() then
			table.insert(multiUseFoods, id)
		end
	end
	t.check(#multiUseFoods == 0, "no food in the list is a \"use with\" item (" .. table.concat(multiUseFoods, ", ") .. ")")
	-- their names, for the food box (a player can drag one food into it)
	data.foodNames = {}
	for _, id in ipairs(data.foods) do
		data.foodNames[id] = itemName(id)
	end

	-- rings and amulets a player can wear (the Helper puts the chosen one back on). Many change their id when worn (a
	-- life ring is 3052 in a backpack, 3089 on the finger): the worn id leads back to the one carried, which is the id
	-- the Helper equips (Game::playerEquipItem looks for exactly that id)
	local SLOTP_NECKLACE, SLOTP_RING = 2, 256 -- items_definitions.hpp: 1 << 1, 1 << 8
	data.rings, data.wornRings, data.amulets, data.wornAmulets = {}, {}, {}, {}
	for id = 100, 65535 do
		local itemType = ItemType(id)
		if itemType and itemType:getId() == id and itemType:isPickupable() then
			local slot = itemType:getSlotPosition()
			local list, worn
			if bit.band(slot, SLOTP_RING) ~= 0 then
				list, worn = data.rings, data.wornRings
			elseif bit.band(slot, SLOTP_NECKLACE) ~= 0 then
				list, worn = data.amulets, data.wornAmulets
			end
			if list then
				local back = itemType:getTransformDeEquipId()
				if back ~= 0 then
					worn[id] = back
				else
					local equip = itemType:getTransformEquipId()
					list[id] = { name = itemName(id), worn = equip ~= 0 and equip or nil }
				end
			end
		end
	end
	local function wearCheck(list, worn, label)
		local count, wornCount, unmatched = 0, 0, {}
		for _ in pairs(list) do
			count = count + 1
		end
		for id, back in pairs(worn) do
			wornCount = wornCount + 1
			if not list[back] then
				table.insert(unmatched, id .. "->" .. back)
			end
		end
		table.sort(unmatched)
		t.check(count > 20 and #unmatched == 0, string.format("%s: %d to carry, %d worn ids, each worn id leads to one carried (%s)", label, count, wornCount, table.concat(unmatched, ", ")))
	end
	wearCheck(data.rings, data.wornRings, "rings")
	wearCheck(data.amulets, data.wornAmulets, "amulets")
	t.check(data.rings[3052] and data.rings[3052].worn == 3089 and data.wornRings[3089] == 3052, "life ring: 3052 carried, 3089 worn")
	t.check(data.amulets[3081] ~= nil and data.rings[3081] == nil, "stone skin amulet is an amulet (3081)")

	-- exercise weapons and dummies
	local exercise = scriptTables("data/scripts/actions/items/exercise_training_weapons.lua", { "exerciseWeaponsTable" }).exerciseWeaponsTable
	local skillNames = { [SKILL_FIST] = "fist", [SKILL_SWORD] = "sword", [SKILL_AXE] = "axe", [SKILL_CLUB] = "club", [SKILL_SHIELD] = "shield", [SKILL_DISTANCE] = "distance", [SKILL_MAGLEVEL] = "magic" }
	data.exerciseWeapons = {}
	for id, weapon in pairs(exercise) do
		data.exerciseWeapons[id] = { skill = skillNames[weapon.skill] or tostring(weapon.skill), far = weapon.allowFarUse and true or false, name = itemName(id) }
	end
	data.dummies = {}
	for id in pairs(Game.getDummies()) do
		data.dummies[id] = true
	end
	local weaponCount, dummyCount = 0, 0
	for _ in pairs(data.exerciseWeapons) do
		weaponCount = weaponCount + 1
	end
	for _ in pairs(data.dummies) do
		dummyCount = dummyCount + 1
	end
	t.check(weaponCount >= 32 and dummyCount >= 8, string.format("exercise weapons %d, dummies %d (Game.getDummies)", weaponCount, dummyCount))
	-- every exercise weapon the store sells trains on a dummy
	local storeMissing = {}
	for id in (readFile("data/modules/scripts/gamestore/catalog/consumables_exercise_weapons.lua") or ""):gmatch("itemtype%s*=%s*(%d+)") do
		if not data.exerciseWeapons[tonumber(id)] then
			table.insert(storeMissing, id)
		end
	end
	t.check(#storeMissing == 0, "every store exercise weapon is a training weapon (" .. table.concat(storeMissing, ", ") .. ")")

	-- skinning: the corpses each tool turns into a skinned corpse (entries with "after"; marble, ice and the
	-- Mutated Pumpkin are not corpses)
	local skinning = scriptTables("data-otservbr-global/scripts/actions/tools/skinning.lua", { "config" }).config
	data.skinning = {}
	for tool, targets in pairs(skinning) do
		data.skinning[tool] = {}
		for corpse, entry in pairs(targets) do
			if type(entry) == "table" and entry.after then
				data.skinning[tool][corpse] = true
			end
		end
	end
	local knife, stake = 0, 0
	for _ in pairs(data.skinning[5908] or {}) do
		knife = knife + 1
	end
	for _ in pairs(data.skinning[5942] or {}) do
		stake = stake + 1
	end
	t.check(knife > 20 and stake >= 10, string.format("corpses: obsidian knife %d, blessed wooden stake %d", knife, stake))

	-- potions: health and mana, with the level and the vocations (client ids) the server asks for
	local potions = scriptTables("data/scripts/actions/items/potions.lua", { "potions" }).potions
	data.healthPotions, data.manaPotions = {}, {}
	for id, potion in pairs(potions) do
		if potion.health or potion.mana then
			local entry = { name = itemName(id), level = potion.level or 0 }
			if potion.vocations then
				entry.vocations = {}
				for _, base in ipairs(potion.vocations) do
					for _, clientId in ipairs(vocationsByBase[base] or {}) do
						table.insert(entry.vocations, clientId)
					end
				end
				table.sort(entry.vocations)
			end
			if potion.health then
				data.healthPotions[id] = entry
			end
			if potion.mana then
				data.manaPotions[id] = entry
			end
		end
	end

	-- spells and runes
	local function clientVocations(names)
		local list = {}
		for _, text in ipairs(names) do
			local name = text:match("^([^;]+)")
			local vocation = name and vocations[name:lower()]
			if vocation then
				table.insert(list, vocation.clientId)
			end
		end
		table.sort(list)
		return list
	end
	local inlineAreas = {}
	local function areaOf(combat, words)
		local area = combat and combat.areas[1]
		if not area or not area.area then
			return nil
		end
		-- a named AREA_* table, or one the script builds itself (named after its spell)
		local name = areaNames[area.area] or inlineAreas[area.area]
		if not name then
			name = "inline:" .. tostring(words)
			inlineAreas[area.area] = name
		end
		data.areas[name] = area.area
		return name
	end
	data.spells, data.runes, data.healRunes, data.cureRunes = {}, {}, {}, {}
	local errors, nilParams, scanned = {}, {}, 0
	local function noteNilParams(path, record)
		scanned = scanned + 1
		if record.nilParams then
			table.insert(nilParams, path .. " (" .. record.nilParams .. ")")
		end
	end
	-- what a cure spell takes away (COMBAT_PARAM_DISPEL); every healing spell also takes away paralysis
	local CURES = { [CONDITION_POISON] = "poison", [CONDITION_FIRE] = "fire", [CONDITION_ENERGY] = "energy", [CONDITION_BLEEDING] = "bleeding", [CONDITION_CURSED] = "curse" }
	local function addSpells(dir)
		for _, path in ipairs(listFiles(dir)) do
			local record = captureSpells(path)
			noteNilParams(path, record)
			if record.error then
				table.insert(errors, path .. ": " .. record.error)
			end
			local source = readFile(path) or ""
			for _, spell in ipairs(record.spells) do
				local c = spell.calls
				local group = c.group and c.group[1]
				local words = c.words
				local combat = record.combats[1]
				local damage = combat and combat.params[COMBAT_PARAM_TYPE]
				local dispel = combat and combat.params[COMBAT_PARAM_DISPEL]
				local params = c.hasParams or c.hasPlayerNameParam
				if spell.kind == "instant" and type(words) == "string" and not words:match("^#") and not params then
					local entry = { id = c.id, name = c.name, level = c.level or 0, mana = c.mana or 0, vocations = clientVocations(spell.vocations), learn = c.needLearn and true or nil, premium = c.isPremium and true or nil }
					if group == "healing" and damage == COMBAT_HEALING then
						entry.kind = "heal"
						entry.cures = dispel == CONDITION_PARALYZE and "paralysis" or nil
					elseif group == "healing" and not damage and CURES[dispel] then
						entry.kind = "cure"
						entry.cures = CURES[dispel]
					elseif group == "support" and record.conditions[CONDITION_HASTE] then
						entry.kind = "haste"
					elseif group == "support" and source:find("%f[%w_]Condition%(CONDITION_MANASHIELD%)") then
						-- (magic shield makes its condition while it is cast, so only its text shows it; "removeCondition"
						-- of exana vita does not count)
						entry.kind = "shield"
					elseif group == "support" and record.conditions[CONDITION_LIGHT] then
						-- a light spell: no fight, no item made; the mana training spell can be one (or a healing spell)
						entry.kind = "light"
					elseif group == "attack" and damage and damage ~= COMBAT_HEALING then
						entry.kind = "attack"
						entry.area = areaOf(combat, words)
						if c.needDirection then
							entry.aim = "direction"
						elseif entry.area and c.needTarget then
							entry.aim = "targetArea"
						elseif entry.area then
							entry.aim = "self"
						else
							entry.aim = "target"
						end
						entry.range = c.range
					end
					if entry.kind then
						data.spells[words] = entry
					end
				elseif spell.kind == "rune" and c.runeId and group == "attack" and damage and damage ~= COMBAT_HEALING and not combat.params[COMBAT_PARAM_CREATEITEM] then
					local entry = { id = c.id, name = itemName(c.runeId), level = c.level or 0, magicLevel = c.magicLevel or 0, vocations = #spell.vocations > 0 and clientVocations(spell.vocations) or nil }
					entry.area = areaOf(combat, c.name)
					entry.aim = c.needTarget and (entry.area and "targetArea" or "target") or (entry.area and "area" or "target")
					data.runes[c.runeId] = entry
				elseif spell.kind == "rune" and c.runeId and group == "healing" then
					-- (D48) healing runes for the heal slots (they also take paralysis away), cure runes for the cures; the
					-- Helper uses them on the character itself
					local entry = { id = c.id, name = itemName(c.runeId), level = c.level or 0, magicLevel = c.magicLevel or 0, vocations = #spell.vocations > 0 and clientVocations(spell.vocations) or nil }
					if damage == COMBAT_HEALING then
						entry.cures = dispel == CONDITION_PARALYZE and "paralysis" or nil
						data.healRunes[c.runeId] = entry
					elseif CURES[dispel] then
						entry.cures = CURES[dispel]
						data.cureRunes[c.runeId] = entry
					end
				end
			end
		end
	end
	for _, dir in ipairs({ "data/scripts/spells/healing", "data/scripts/spells/support", "data/scripts/spells/attack", "data/scripts/runes" }) do
		addSpells(dir)
	end
	t.check(#errors == 0, "every spell and rune script ran with the stand-ins" .. (#errors > 0 and (": " .. table.concat(errors, " | ")) or ""))
	-- the other spells too (conjuring, house, party, familiars, monsters): no parameter by a misspelt name
	-- (inflict_wound.lua said COMBATPARAM_USECHARGES until 2026-10-02, which set the damage type instead)
	for _, dir in ipairs({ "data/scripts/spells/conjuring", "data/scripts/spells/familiar", "data/scripts/spells/house", "data/scripts/spells/party", "data-otservbr-global/scripts/spells/monster" }) do
		for _, path in ipairs(listFiles(dir)) do
			noteNilParams(path, captureSpells(path))
		end
	end
	t.check(#nilParams == 0 and scanned > 700, string.format("no spell or rune script names a parameter that does not exist (%d scripts)", scanned) .. (#nilParams > 0 and (": " .. table.concat(nilParams, ", ")) or ""))
	local counts = { heal = 0, haste = 0, attack = 0, cure = 0, shield = 0, light = 0 }
	for _, entry in pairs(data.spells) do
		counts[entry.kind] = counts[entry.kind] + 1
	end
	local runes = 0
	for _ in pairs(data.runes) do
		runes = runes + 1
	end
	-- (mass healing spells heal everyone around through a callback: left out, party healing is not built, owner)
	t.check(counts.heal >= 13 and counts.haste >= 4 and counts.attack >= 60 and runes >= 15, string.format("spells: healing %d, haste %d, attack %d; attack runes %d", counts.heal, counts.haste, counts.attack, runes))
	t.check(not data.spells["exura sio"] and not data.spells["exura gran mas res"], "no healing of others (exura sio, mass healing)")
	-- cures (D48): the five exana spells, paralysis by every healing spell; magic shield; light spells for mana training
	local cureWords = { ["exana pox"] = "poison", ["exana flam"] = "fire", ["exana vis"] = "energy", ["exana kor"] = "bleeding", ["exana mort"] = "curse" }
	local wrongCures = {}
	for words, condition in pairs(cureWords) do
		local spell = data.spells[words]
		if not spell or spell.kind ~= "cure" or spell.cures ~= condition then
			table.insert(wrongCures, words)
		end
	end
	local paralysisCures = 0
	for _, spell in pairs(data.spells) do
		if spell.kind == "heal" and spell.cures == "paralysis" then
			paralysisCures = paralysisCures + 1
		end
	end
	t.check(#wrongCures == 0 and counts.cure == 5, string.format("cure spells: %d (exana pox, flam, vis, kor, mort, each its condition) %s", counts.cure, table.concat(wrongCures, ", ")))
	t.check(paralysisCures >= 12 and data.spells["exura"] and data.spells["exura"].cures == "paralysis", string.format("healing spells that take away paralysis: %d of %d (exura among them)", paralysisCures, counts.heal))
	t.check(counts.shield == 1 and data.spells["utamo vita"] and data.spells["utamo vita"].kind == "shield" and not data.spells["exana vita"], "magic shield: utamo vita only (exana vita takes it away)")
	t.check(counts.light == 3 and data.spells["utevo lux"] and data.spells["utevo lux"].kind == "light", string.format("light spells for mana training: %d (utevo lux, gran lux, vis lux)", counts.light))
	-- every item for its part (owner: "make sure it works with all items for its respective functions such as mana and
	-- health potions, spirit potions, runes"): healing runes, the antidote rune, spirit potions in both potion lists
	t.check(data.healRunes[3152] and data.healRunes[3160] and data.healRunes[3160].cures == "paralysis" and data.healRunes[3160].magicLevel == 4, "healing runes: intense healing (3152) and ultimate healing (3160, magic level 4), both take paralysis away")
	t.check(data.cureRunes[3153] and data.cureRunes[3153].cures == "poison", "the cure poison rune (3153, once the antidote rune) cures poison")
	t.check(data.healthPotions[7642] and data.manaPotions[7642] and data.healthPotions[23374] and data.manaPotions[23374], "spirit potions (7642, 23374) in the health and the mana potion lists")
	t.check(data.healthPotions[7642].level == 80 and table.contains(data.healthPotions[7642].vocations, 2) and table.contains(data.healthPotions[7642].vocations, 12) and not table.contains(data.healthPotions[7642].vocations, 1), "great spirit potion: paladins and monks from level 80, not knights")
	t.check(data.spells["exura ico"] and data.spells["exura ico"].kind == "heal", "exura ico is a heal spell")
	t.check(data.spells["utani hur"] and data.spells["utani hur"].kind == "haste", "utani hur is a haste spell")
	t.check(data.spells["exori gran"] and data.spells["exori gran"].aim == "self" and data.spells["exori gran"].area == "AREA_SQUARE1X1", "exori gran hits the squares around you")
	t.check(data.spells["exevo flam hur"] and data.spells["exevo flam hur"].aim == "direction", "exevo flam hur fires in a direction")
	t.check(data.spells["exori vis"] and data.spells["exori vis"].aim == "target" and data.spells["exori vis"].range == 3, "exori vis hits the target 3 squares away at most")
	t.check(data.runes[3191] and data.runes[3191].aim == "area" and data.runes[3191].area == "AREA_CIRCLE3X3", "great fireball rune: an area at the target")
	t.check(data.runes[3155] and data.runes[3155].aim == "target", "sudden death rune: the target only")
	t.check(not data.runes[3192] and not data.runes[3180], "no field, bomb or wall runes (fire bomb, magic wall)")

	local text = "-- Lunaris Client Helper (D43, D46, D47): lists made from the server's datapack by deploy/tests/p4_helper_data.lua\n"
		.. "-- (run.ps1 p4_helper_data_write). Do not edit by hand: run.ps1 p4_helper_data fails when this file and the\n"
		.. "-- server no longer match. Vocations are the client's ids (Knight 1, Paladin 2, Sorcerer 3, Druid 4, Monk 5, +10 promoted).\n"
		.. "HelperData = " .. serialize(data) .. "\n"
	if write then
		local file = assert(io.open(OUT, "wb"))
		file:write(text)
		file:close()
		t.check(readFile(OUT) == text, "wrote " .. OUT .. " (" .. #text .. " bytes)")
	else
		local current = readFile(OUT)
		t.check(current == text, "the client's lists match the server (" .. OUT .. (current and "" or ": missing") .. ")")
	end
	t.done()
end
