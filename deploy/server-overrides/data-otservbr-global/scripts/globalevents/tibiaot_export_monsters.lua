-- TibiaOT: on startup, export every loaded monster type into the website's `myaac_monsters` table.
-- MyAAC can only import monsters from XML files, while Canary defines them in Lua, so without this the
-- website's Monsters page is empty. Exporting from the engine uses exactly the data the game uses
-- (health, experience, loot with item ids and chances, elements, immunities, voices, summons, outfit).
-- Skipped silently when the website tables are not installed.

local COMBAT_NAMES = {
	[0] = "physical", [1] = "fire", [2] = "earth", [3] = "energy", [5] = "lifedrain", [6] = "manadrain",
	[8] = "drown", [9] = "ice", [10] = "holy", [11] = "death",
}
local CONDITION_NAMES = { [6] = "paralyze", [7] = "outfit", [8] = "invisible", [12] = "drunk", [29] = "root", [30] = "fear" }
local RACE_NAMES = { [0] = "", [1] = "venom", [2] = "blood", [3] = "undead", [4] = "fire", [5] = "energy", [6] = "ink" }

local function jsonString(s)
	s = tostring(s):gsub('[%c"\\]', function(c)
		local map = { ['"'] = '\\"', ["\\"] = "\\\\", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t" }
		return map[c] or string.format("\\u%04x", c:byte())
	end)
	return '"' .. s .. '"'
end

local function toJson(value)
	local t = type(value)
	if t == "table" then
		if next(value) == nil then
			return "[]"
		end
		if #value > 0 then
			local parts = {}
			for _, v in ipairs(value) do
				parts[#parts + 1] = toJson(v)
			end
			return "[" .. table.concat(parts, ",") .. "]"
		end
		local parts = {}
		for k, v in pairs(value) do
			parts[#parts + 1] = jsonString(k) .. ":" .. toJson(v)
		end
		return "{" .. table.concat(parts, ",") .. "}"
	elseif t == "string" then
		return jsonString(value)
	elseif t == "boolean" then
		return value and "true" or "false"
	elseif t == "number" then
		return tostring(value)
	end
	return "null"
end

local function flattenLoot(list, out)
	for _, entry in ipairs(list or {}) do
		if entry.itemId and entry.itemId > 0 then
			out[#out + 1] = { id = entry.itemId, chance = entry.chance or 100000, count = math.max(entry.maxCount or 1, 1) }
		end
		if entry.childLoot then
			flattenLoot(entry.childLoot, out) -- items inside bags/containers
		end
	end
	return out
end

local function monsterRow(mType)
	local outfit = mType:outfit() or {}
	local look = {}
	if (outfit.lookTypeEx or 0) > 0 then
		look.typeEx = outfit.lookTypeEx
	end
	if (outfit.lookType or 0) > 0 then
		look.type = outfit.lookType
		look.head, look.body, look.legs, look.feet, look.addons = outfit.lookHead, outfit.lookBody, outfit.lookLegs, outfit.lookFeet, outfit.lookAddons
	end

	local immunities = {}
	for index, flag in pairs(mType:combatImmunities() or {}) do
		if flag == 1 and COMBAT_NAMES[index] then
			immunities[#immunities + 1] = COMBAT_NAMES[index]
		end
	end
	for index, flag in pairs(mType:conditionImmunities() or {}) do
		if flag == 1 and CONDITION_NAMES[index] then
			immunities[#immunities + 1] = CONDITION_NAMES[index]
		end
	end
	table.sort(immunities)

	local elements = {}
	for index, percent in pairs(mType:getElementList() or {}) do
		if percent ~= 0 and COMBAT_NAMES[index] then
			elements[#elements + 1] = { name = COMBAT_NAMES[index]:gsub("^%l", string.upper), percent = percent }
		end
	end
	table.sort(elements, function(a, b)
		return a.name < b.name
	end)

	local voices = {}
	for _, voice in ipairs(mType:getVoices() or {}) do
		voices[#voices + 1] = voice.text
	end

	local summons = {}
	for _, summon in ipairs(mType:getSummonList() or {}) do
		summons[#summons + 1] = { name = summon.name, chance = summon.chance }
	end

	local speed = mType:baseSpeed() or 0
	local flag = function(v)
		return v and 1 or 0
	end

	return string.format(
		"(%s, %d, %d, %d, %s, %d, 0, %s, %s, %s, %d, %d, %d, %d, %d, %d, %d, %d, %d, %d, %d, %d, %d, %d, %s, %s, %s, %d)",
		db.escapeString(mType:name()),
		mType:manaCost() or 0,
		mType:experience() or 0,
		mType:maxHealth() or 0,
		db.escapeString(toJson(look)),
		speed <= 220 and 1 or math.floor((speed - 220) / 2),
		db.escapeString(toJson(voices)),
		db.escapeString(toJson(immunities)),
		db.escapeString(toJson(elements)),
		flag(mType:isSummonable()),
		flag(mType:isConvinceable()),
		flag(mType:isPushable()),
		flag(mType:canPushItems()),
		flag(mType:canPushCreatures()),
		(mType:runHealth() or 0) > 0 and 1 or 0,
		flag(mType:canWalkOnEnergy()),
		flag(mType:canWalkOnPoison()),
		flag(mType:canWalkOnFire()),
		flag(mType:isHostile()),
		flag(mType:isAttackable()),
		flag(mType:isRewardBoss()),
		mType:defense() or 0,
		mType:armor() or 0,
		db.escapeString(RACE_NAMES[mType:race()] or ""),
		db.escapeString(toJson(flattenLoot(mType:getLoot(), {}))),
		db.escapeString(toJson(summons)),
		-- hide creatures players can't fight (NPC-like helpers, event dummies) and ones without experience
		(not mType:isAttackable() or (mType:experience() or 0) <= 0) and 1 or 0
	)
end

local exportMonsters = GlobalEvent("TibiaOTExportMonsters")

function exportMonsters.onStartup()
	if not db.tableExists("myaac_monsters") then
		return true
	end

	local columns = "(`name`, `mana`, `exp`, `health`, `look`, `speed_lvl`, `use_haste`, `voices`, `immunities`, `elements`, "
		.. "`summonable`, `convinceable`, `pushable`, `canpushitems`, `canpushcreatures`, `runonhealth`, `canwalkonenergy`, "
		.. "`canwalkonpoison`, `canwalkonfire`, `hostile`, `attackable`, `rewardboss`, `defense`, `armor`, `race`, `loot`, `summons`, `hide`)"

	local rows, count, failed = {}, 0, 0
	local seen = {}
	db.query("DELETE FROM `myaac_monsters`")
	for _, mType in pairs(Game.getMonsterTypes()) do
		local name = mType:name()
		if name and name ~= "" and not seen[name:lower()] then
			seen[name:lower()] = true
			local ok, row = pcall(monsterRow, mType)
			if ok then
				rows[#rows + 1] = row
				count = count + 1
			else
				failed = failed + 1
			end
			if #rows >= 200 then
				db.query("INSERT INTO `myaac_monsters` " .. columns .. " VALUES " .. table.concat(rows, ","))
				rows = {}
			end
		end
	end
	if #rows > 0 then
		db.query("INSERT INTO `myaac_monsters` " .. columns .. " VALUES " .. table.concat(rows, ","))
	end

	if failed > 0 then
		logger.warn("[TibiaOT] Exported {} monsters to the website, {} could not be exported", count, failed)
	else
		logger.info("[TibiaOT] Exported {} monsters to the website", count)
	end
	return true
end

exportMonsters:register()
