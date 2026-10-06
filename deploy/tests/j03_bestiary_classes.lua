-- run.ps1 -Server 2 -Seconds 20 j03_bestiary_classes   (after a restart that loaded the monster files)
-- Engine chat J (2026-10-05), the Bestiary as 15.11 (owner: "Yes, as 15.11"; TibiaWiki Bestiary/Classes, Wayback
-- 2025-08-29; LAUNCH-PLAN Quests finding (36)): the classes the engine counts (a monster's `race = BESTY_RACE_X`, one
-- entry per race id, as Game::getBestiaryList and the Cyclopedia's class overview count them). Every class holds its
-- 15.11 entries except the 33 creatures our server does not have (events and 15.10 content: PATCHES "Our own engine
-- build", j03). A new creature with a Bestiary block changes these numbers: update them with it.
local EXPECTED = {
	[BESTY_RACE_AMPHIBIC] = 11, [BESTY_RACE_AQUATIC] = 40, [BESTY_RACE_BIRD] = 17, [BESTY_RACE_CONSTRUCT] = 33,
	[BESTY_RACE_DEMON] = 42, [BESTY_RACE_DRAGON] = 19, [BESTY_RACE_ELEMENTAL] = 21, [BESTY_RACE_EXTRA_DIMENSIONAL] = 12,
	[BESTY_RACE_FEY] = 20, [BESTY_RACE_GIANT] = 15, [BESTY_RACE_HUMAN] = 69, [BESTY_RACE_HUMANOID] = 91,
	[BESTY_RACE_LYCANTHROPE] = 15, [BESTY_RACE_MAGICAL] = 57, [BESTY_RACE_MAMMAL] = 70, [BESTY_RACE_PLANT] = 18,
	[BESTY_RACE_REPTILE] = 33, [BESTY_RACE_SLIME] = 13, [BESTY_RACE_UNDEAD] = 79, [BESTY_RACE_VERMIN] = 59,
	[21] = 13, -- Inkborn
}
local MOVED = {
	{ "Animated Feather", 21, "Inkborn" }, { "Brain Squid", 21, "Inkborn" }, { "Burning Book", 21, "Inkborn" },
	{ "Cursed Book", 21, "Inkborn" }, { "Energetic Book", 21, "Inkborn" }, { "Energuardian of Tales", 21, "Inkborn" },
	{ "Flying Book", 21, "Inkborn" }, { "Guardian of Tales", 21, "Inkborn" }, { "Icecold Book", 21, "Inkborn" },
	{ "Rage Squid", 21, "Inkborn" }, { "Squid Warden", 21, "Inkborn" }, { "Biting Book", 21, "Inkborn" }, { "Ink Blob", 21, "Inkborn" },
	{ "Misguided Thief", BESTY_RACE_HUMANOID, "Humanoid" }, { "Agrestic Chicken", BESTY_RACE_BIRD, "Bird" },
	{ "Haunted Dragon", BESTY_RACE_DRAGON, "Dragon" }, { "Terrified Elephant", BESTY_RACE_MAMMAL, "Mammal" },
	{ "Crypt Defiler", BESTY_RACE_HUMAN, "Human" }, { "Lavafungus", BESTY_RACE_PLANT, "Plant" },
	{ "Naga Archer", BESTY_RACE_REPTILE, "Reptile" }, { "Naga Warrior", BESTY_RACE_REPTILE, "Reptile" },
	{ "Tainted Soul", BESTY_RACE_MAGICAL, "Magical" },
}

return function(t)
	t.check(BESTY_RACE_INKBORN == 21, "BESTY_RACE_INKBORN is 21 in Lua (" .. tostring(BESTY_RACE_INKBORN) .. ")")
	local perClass = {}
	for _, mType in pairs(Game.getMonsterTypes()) do
		local raceId, class = mType:raceId(), mType:Bestiaryrace()
		if raceId and raceId > 0 and class and class > 0 then
			perClass[class] = perClass[class] or {}
			perClass[class][raceId] = true
		end
	end
	local total = 0
	for class = 1, 21 do
		local n = 0
		for _ in pairs(perClass[class] or {}) do
			n = n + 1
		end
		total = total + n
		t.check(n == (EXPECTED[class] or 0), string.format("class %d holds %d entries (expected %d)", class, n, EXPECTED[class] or 0))
	end
	t.check(total == 747, "747 Bestiary entries with a class (15.11: 780, of which our server lacks 33): " .. total)
	for _, row in ipairs(MOVED) do
		local mType = MonsterType(row[1])
		t.check(mType ~= nil and mType:Bestiaryrace() == row[2] and mType:Bestiaryclass() == row[3], string.format("%s is %s (%s)", row[1], row[3], mType and tostring(mType:Bestiaryclass()) or "missing"))
	end
	local butterfly = MonsterType("Yellow Butterfly")
	t.check(butterfly ~= nil and butterfly:raceId() == 0, "the Yellow Butterfly is no Bestiary entry (race id " .. tostring(butterfly and butterfly:raceId()) .. ")")
	t.done()
end
