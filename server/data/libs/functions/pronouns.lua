Pronouns = {}

local pronounTable = {
	[PLAYERPRONOUN_THEY] = { subject = "they", object = "them", possessive = "their" },
	[PLAYERPRONOUN_SHE] = { subject = "she", object = "her", possessive = "her" },
	[PLAYERPRONOUN_HE] = { subject = "he", object = "him", possessive = "his" },
	[PLAYERPRONOUN_ZE] = { subject = "ze", object = "zir", possessive = "zir" },
}

-- LunarisOT (the Lua fixes chat, 2026-10-16; the reward wall chat's (12), the quality backlog chat's (5)): the player's own
-- pronoun, else by sex, as the engine's Player::getSubjectPronoun. A pronoun not in the table (PLAYERPRONOUN_UNSET, the
-- database's default 0, so nearly every character) raised "attempt to index a nil value": the Desert Dungeon lever's
-- line failed for them.
local function entryFor(pronoun, sex)
	return pronounTable[pronoun] or pronounTable[sex == PLAYERSEX_FEMALE and PLAYERPRONOUN_SHE or PLAYERPRONOUN_HE]
end

function Pronouns.getPlayerSubjectPronoun(pronoun, name, sex)
	if pronoun == PLAYERPRONOUN_NAME then
		return name
	end
	return entryFor(pronoun, sex).subject
end

function Pronouns.getPlayerObjectPronoun(pronoun, name, sex)
	if pronoun == PLAYERPRONOUN_NAME then
		return name
	end
	return entryFor(pronoun, sex).object
end

function Pronouns.getPlayerPossessivePronoun(pronoun, name, sex)
	if pronoun == PLAYERPRONOUN_NAME then
		return name .. "'s"
	end
	return entryFor(pronoun, sex).possessive
end

function Pronouns.getVerbForPronoun(pronoun, pastTense)
	if pronoun == PLAYERPRONOUN_THEY then
		return pastTense and "were" or "are"
	else
		return pastTense and "was" or "is"
	end
end
