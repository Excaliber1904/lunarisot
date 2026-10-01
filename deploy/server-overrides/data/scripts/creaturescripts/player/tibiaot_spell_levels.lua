-- TibiaOT (owner, 2026-10-01): spells come with the level (toggleLearnSpells = false, see custom_modules.lua
-- SpellTeaching). On a level up the player is told which spells of their vocation they can cast from now on, so
-- nobody has to look it up or visit a teacher. Quest and Wheel of Destiny spells are not listed until they are earned.
local MAX_LISTED = 6

local login = CreatureEvent("TibiaOTSpellLevelsLogin")

function login.onLogin(player)
	player:registerEvent("TibiaOTSpellLevelsAdvance")
	return true
end

login:register()

local advance = CreatureEvent("TibiaOTSpellLevelsAdvance")

function advance.onAdvance(player, skill, oldLevel, newLevel)
	if skill ~= SKILL_LEVEL or newLevel <= oldLevel or configManager.getBoolean(configKeys.LEARN_SPELLS) then
		return true
	end

	local reached = {}
	for _, spell in ipairs(player:getInstantSpells()) do
		if spell.level > oldLevel and spell.level <= newLevel then
			reached[#reached + 1] = spell
		end
	end
	if #reached == 0 then
		return true
	end
	table.sort(reached, function(a, b)
		if a.level ~= b.level then
			return a.level < b.level
		end
		return a.name < b.name
	end)

	local magicLevel = player:getMagicLevel()
	local parts = {}
	for i = 1, math.min(#reached, MAX_LISTED) do
		local spell = reached[i]
		local note = spell.mlevel > magicLevel and string.format(", magic level %d", spell.mlevel) or ""
		parts[#parts + 1] = string.format("%s (%s%s)", spell.name, spell.words, note)
	end
	local text = (#reached == 1 and "New spell: " or "New spells: ") .. table.concat(parts, ", ")
	if #reached > MAX_LISTED then
		text = text .. string.format(" and %d more", #reached - MAX_LISTED)
	end
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, text .. ".")
	return true
end

advance:register()
