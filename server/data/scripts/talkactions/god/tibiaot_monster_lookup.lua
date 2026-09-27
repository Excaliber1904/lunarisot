-- TibiaOT: monster-name lookup for the /m and /s god commands.
-- Canary's commands answered "There is not enough room." for every failure, including a misspelled or
-- non-existent monster name. These helpers let them say what actually went wrong and suggest real names.

local function levenshtein(a, b)
	local lenA, lenB = #a, #b
	if lenA == 0 then
		return lenB
	end
	if lenB == 0 then
		return lenA
	end
	local previous = {}
	for j = 0, lenB do
		previous[j] = j
	end
	for i = 1, lenA do
		local current = { [0] = i }
		local charA = a:byte(i)
		for j = 1, lenB do
			local cost = (charA == b:byte(j)) and 0 or 1
			current[j] = math.min(previous[j] + 1, current[j - 1] + 1, previous[j - 1] + cost)
		end
		previous = current
	end
	return previous[lenB]
end

local function trim(text)
	return (tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

--- Returns the MonsterType for `name` (nil if none) and up to 3 similar existing monster names.
function TibiaOTMonsterLookup(name)
	name = trim(name)
	local wanted = name:lower()
	-- Game.getMonsterTypes() is keyed by lower-case name. (MonsterType(name) would log an *error* for
	-- every unknown name, so a typo in a GM command doesn't show up as a server error.)
	local monsterTypes = Game.getMonsterTypes()
	local monsterType = wanted ~= "" and monsterTypes[wanted] or nil
	if monsterType then
		return monsterType, {}
	end

	local candidates = {}
	for _, mType in pairs(monsterTypes) do
		local realName = mType:name()
		local lower = realName:lower()
		local score
		if #wanted >= 3 and (lower:find(wanted, 1, true) or wanted:find(lower, 1, true)) then
			score = math.abs(#lower - #wanted) / 100 -- one name contains the other, e.g. "enraged morshabaal"
		else
			score = levenshtein(wanted, lower) -- typos, e.g. "orshaabal"
		end
		candidates[#candidates + 1] = { name = realName, score = score }
	end
	table.sort(candidates, function(x, y)
		if x.score == y.score then
			return x.name < y.name
		end
		return x.score < y.score
	end)

	local maxDistance = math.max(2, math.floor(#wanted / 4))
	local suggestions = {}
	for _, candidate in ipairs(candidates) do
		if #suggestions >= 3 or candidate.score > maxDistance then
			break
		end
		suggestions[#suggestions + 1] = candidate.name
	end
	return nil, suggestions
end

--- Tells the player why a monster couldn't be created. Returns the MonsterType when the name is valid.
function TibiaOTCheckMonsterName(player, name)
	local monsterType, suggestions = TibiaOTMonsterLookup(name)
	if monsterType then
		return monsterType
	end
	local message = string.format('There is no monster named "%s".', trim(name))
	if #suggestions > 0 then
		message = message .. " Did you mean: " .. table.concat(suggestions, ", ") .. "?"
	end
	player:sendTextMessage(MESSAGE_ADMINISTRATOR, message)
	player:sendCancelMessage(message)
	return nil
end

--- Explains a failed placement of an existing monster at `position`.
function TibiaOTPlacementFailed(player, position)
	local tile = Tile(position)
	if tile and tile:hasFlag(TILESTATE_PROTECTIONZONE) then
		player:sendCancelMessage("Monsters can't be placed in a protection zone. Step outside it first.")
	else
		player:sendCancelMessage("There is not enough room.")
	end
	position:sendMagicEffect(CONST_ME_POFF)
end
