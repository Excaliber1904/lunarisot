-- Lunaris Client: the Wheel of Destiny's names and texts, in our own words (never the Standard Client's). Every number
-- shown comes from wheel_data.lua (made from our server's source) or from the server's own wheel message: these texts
-- hold no values. Titles and labels in Title Case; running text in short plain sentences.

WheelTexts = {}
local T = WheelTexts

T.VOCATIONS = { "Knight", "Paladin", "Sorcerer", "Druid", "Monk" }

-- the four domains, told apart by their place and a sign, never by colour alone
T.DOMAINS = {
	[0] = { name = "Top Left", short = "TL", glyph = "leaf" },
	[1] = { name = "Top Right", short = "TR", glyph = "flame" },
	[2] = { name = "Bottom Left", short = "BL", glyph = "wave" },
	[3] = { name = "Bottom Right", short = "BR", glyph = "star" },
}
T.STAGES = { [0] = "Locked", "Stage 1", "Stage 2", "Stage 3" }
T.VESSEL_STAGES = { [0] = "Sealed", "Dormant", "Awakened", "Radiant" }
T.QUALITIES = { [0] = "Lesser", "Regular", "Greater" }
T.GRADES = { "I", "II", "III", "IV" }
T.ROMAN = T.GRADES

T.DEDICATION = {
	health = "Hit Points",
	mana = "Mana",
	capacity = "Capacity",
	mitigation = "Mitigation",
}

T.SKILLS = {
	melee = "Sword, Axe and Club Fighting",
	distance = "Distance Fighting",
	magic = "Magic Level",
	fist = "Fist Fighting",
}

-- the 200-point slices' perks (key = the server's own name)
T.INSTANT = {
	battleInstinct = { name = "Battle Instinct", text = "With five or more monsters next to you, your shielding and melee fighting rise." },
	battleHealing = { name = "Battle Healing", text = "Each monster you challenge with Challenge or Chivalrous Challenge heals you, based on your shielding; more when your health is low." },
	positionalTactics = { name = "Positional Tactics", text = "No monster next to you: more distance fighting. Otherwise: more holy and healing magic." },
	ballisticMastery = { name = "Ballistic Mastery", text = "Bolts deal more critical damage; arrows pierce part of a monster's physical and holy protection." },
	runicMastery = { name = "Runic Mastery", text = "A chance that a rune uses a higher magic level." },
	focusMastery = { name = "Focus Mastery", text = "After a focus spell, your next damage within a few seconds is stronger." },
	healingLink = { name = "Healing Link", text = "Nature's Embrace and Heal Friend also heal you for part of the healing." },
	guidingPresence = { name = "Guiding Presence", text = "Your party shares your mantra." },
	sanctuary = { name = "Sanctuary", text = "Harmony spenders raise your damage and healing for a few seconds." },
}

-- the revelation perks (key = the server's own name; avatars by their group); spell: the spell whose icon shows it
T.REVELATION = {
	giftOfLife = { name = "Gift of Life", text = "A killing blow you would barely not survive leaves you alive and heals you. It then rests for hours, counting down only while you fight." },
	executionersThrow = { name = "Executioner's Throw", spell = "Executioner's Throw", text = "A throw that hits weakened targets much harder and bounces to others." },
	divineGrenade = { name = "Divine Grenade", spell = "Divine Grenade", text = "A holy grenade that bursts after a moment." },
	beamMastery = { name = "Beam Mastery", spell = "Great Death Beam", text = "Teaches Great Death Beam." },
	blessingOfTheGrove = { name = "Blessing of the Grove", text = "Your healing heals hurt targets more." },
	spiritualOutburst = { name = "Spiritual Outburst", spell = "Spiritual Outburst", text = "A burst of spirit that chains between targets." },
	combatMastery = { name = "Combat Mastery", text = "Stronger attacks and defence in close combat." },
	divineEmpowerment = { name = "Divine Empowerment", spell = "Divine Empowerment", text = "Holy ground that strengthens you while you stand on it." },
	drainBody = { name = "Drain Body", text = "Monsters weakened by your spells give you mana and life back when you hit them." },
	twinBurst = { name = "Twin Bursts", spell = "Terra Burst", text = "Teaches Terra Burst and Ice Burst." },
	ascetic = { name = "Ascetic", text = "Strengthens your harmony." },
	steel = { name = "Avatar of Steel", spell = "Avatar of Steel", text = "Become an avatar for a short time: less damage taken and every hit critical." },
	light = { name = "Avatar of Light", spell = "Avatar of Light", text = "Become an avatar for a short time: less damage taken and every hit critical." },
	storm = { name = "Avatar of Storm", spell = "Avatar of Storm", text = "Become an avatar for a short time: less damage taken and every hit critical." },
	nature = { name = "Avatar of Nature", spell = "Avatar of Nature", text = "Become an avatar for a short time: less damage taken and every hit critical." },
	balance = { name = "Avatar of Balance", spell = "Avatar of Balance", text = "Become an avatar for a short time: less damage taken and every hit critical." },
}

-- a spell augment's effect, from the data's keys
local EFFECT = {
	damage = "+%d%% damage",
	heal = "+%d%% healing",
	criticalDamage = "+%d%% critical extra damage",
	criticalChance = "+%d%% critical hit chance",
	additionalTarget = "+%d target",
	damageReduction = "+%d%% damage reduction",
	duration = "+%d s duration",
	cooldown = "cooldown -%d s",
	secondaryGroupCooldown = "secondary cooldown -%d s",
	manaCost = "mana cost -%d",
	manaLeech = "+%d%% mana leech",
	lifeLeech = "+%d%% life leech",
}
local EFFECT_ORDER = { "damage", "heal", "criticalDamage", "criticalChance", "additionalTarget", "damageReduction", "area", "duration", "cooldown", "secondaryGroupCooldown", "manaCost", "manaLeech", "lifeLeech" }

function T.effectText(values)
	local parts = {}
	for _, key in ipairs(EFFECT_ORDER) do
		local v = values[key]
		if v ~= nil and v ~= 0 and v ~= false then
			if key == "area" then
				parts[#parts + 1] = "a larger area"
			else
				parts[#parts + 1] = string.format(EFFECT[key], v)
			end
		end
	end
	return table.concat(parts, ", ")
end

-- "1,234,567"
function T.number(n)
	local s = tostring(math.floor(n))
	local sign = ""
	if s:sub(1, 1) == "-" then
		sign, s = "-", s:sub(2)
	end
	while true do
		local before = s
		s = s:gsub("^(%d+)(%d%d%d)", "%1,%2")
		if s == before then
			break
		end
	end
	return sign .. s
end

-- 1.5 -> "1.5", 2 -> "2", 0.25 -> "0.25"
function T.decimal(v)
	local s = string.format("%.2f", v):gsub("0+$", ""):gsub("%.$", "")
	return s
end

-- a mod's effect line: "+3% Fire Resistance", "+200 Hit Points"
local ELEMENTS = { physical = "Physical", holy = "Holy", death = "Death", fire = "Fire", earth = "Earth", ice = "Ice", energy = "Energy", manadrain = "Mana Drain", lifedrain = "Life Drain" }
local STATS = { health = "Hit Points", mana = "Mana", capacity = "Capacity", mitigation = "Mitigation", dodge = "Dodge", critical_damage = "Critical Extra Damage", life_leech = "Life Leech", mana_leech = "Mana Leech" }
T.ELEMENTS, T.STATS = ELEMENTS, STATS
local ELEMENT_GLYPH = { physical = "physical", holy = "holy", death = "death", fire = "fire", earth = "earth", ice = "ice", energy = "energy", manadrain = "manaDrain", lifedrain = "lifeDrain" }
local STAT_GLYPH = { health = "health", mana = "mana", capacity = "capacity", mitigation = "mitigation", dodge = "dodge", critical_damage = "critical", life_leech = "lifeLeech", mana_leech = "manaLeech" }
local BONUS_NAMES = { damage = "Damage", heal = "Healing", criticalDamage = "Critical", criticalChance = "Critical Chance", cooldown = "Cooldown", duration = "Duration", manaCost = "Mana Cost", additionalTarget = "Targets", damageReduction = "Damage Reduction", secondaryGroupCooldown = "Cooldown", manaLeech = "Mana Leech", lifeLeech = "Life Leech" }
local SPELL_ALIASES = { Drain_Body_Spells = "Drain Body" }

local function spellName(name)
	return SPELL_ALIASES[name] or name
end

-- the icon that shows an effect: an element's badge, a stat's glyph, the spell's icon
function T.effectIcon(e)
	if not e then
		return nil
	elseif e.kind == "resist" then
		return { glyph = ELEMENT_GLYPH[e.element] }
	elseif e.kind == "stat" then
		return { glyph = STAT_GLYPH[e.stat] }
	elseif e.kind == "spell" then
		return { spell = spellName(e.spell), fallback = "magic" }
	elseif e.kind == "revelation" then
		return { glyph = (T.DOMAINS[e.domain] or {}).glyph or "star" }
	elseif e.kind == "momentum" then
		return { glyph = "momentum" }
	end
	return nil
end

-- the effects to show (data made before b03-revelation-mastery-once.diff had a mod's revelation entry twice, the second
-- marked direct: shown once)
function T.shownEffects(effects)
	local out = {}
	for _, e in ipairs(effects or {}) do
		if not e.direct then
			out[#out + 1] = e
		end
	end
	return out
end

-- a mod's name from its effects at grade I: "Fire Resistance and Earth Weakness", "Front Sweep: Critical"
function T.modName(effects, revelationName)
	local names = {}
	for _, e in ipairs(T.shownEffects(effects)) do
		if e.kind == "resist" then
			names[#names + 1] = (ELEMENTS[e.element] or e.element) .. (e.value >= 0 and " Resistance" or " Weakness")
		elseif e.kind == "stat" then
			names[#names + 1] = STATS[e.stat] or e.stat
		elseif e.kind == "spell" then
			local key = next(e.bonus or {})
			names[#names + 1] = spellName(e.spell) .. ": " .. (BONUS_NAMES[key] or key or "")
		elseif e.kind == "revelation" then
			names[#names + 1] = (revelationName or ((T.DOMAINS[e.domain] or {}).name or "?")) .. " Revelation"
		end
	end
	return table.concat(names, " and ")
end

-- a short line for a gem card: "Fire +2%", "Hit Points +300", "Front Sweep +12% Critical"
function T.modShort(e)
	if e.kind == "resist" then
		return string.format("%s %s%s%%", ELEMENTS[e.element] or e.element, e.value >= 0 and "+" or "-", T.decimal(math.abs(e.value) / 100))
	elseif e.kind == "stat" then
		if e.stat == "health" or e.stat == "mana" or e.stat == "capacity" then
			return string.format("%s +%s", STATS[e.stat], T.number(e.value))
		end
		return string.format("%s +%s%%", STATS[e.stat] or e.stat, T.decimal(e.value / 100))
	elseif e.kind == "revelation" then
		return string.format("Revelation +%d", e.value)
	elseif e.kind == "spell" then
		local key, value = next(e.bonus or {})
		if key == "cooldown" or key == "secondaryGroupCooldown" then
			return string.format("%s -%ss", spellName(e.spell), T.decimal(value))
		end
		return string.format("%s +%s%% %s", spellName(e.spell), T.decimal(value or 0), BONUS_NAMES[key] or "")
	elseif e.kind == "momentum" then
		-- (a chance in percent, as the server counts it: 0.33 is 0.33%)
		return string.format("Momentum +%s%%", T.decimal(e.value))
	end
	return "?"
end

-- a weakness (a resistance below 0): more damage taken, never shown as a gain
function T.isWeakness(e)
	return e ~= nil and e.kind == "resist" and (e.value or 0) < 0
end

function T.modEffectText(e)
	if e.kind == "resist" then
		-- (a weakness is more damage taken: "+1% Death Weakness"; "-1% Death Weakness" read as less weakness, a gain)
		local pct = T.decimal(math.abs(e.value) / 100)
		return string.format("+%s%% %s %s", pct, ELEMENTS[e.element] or e.element, e.value >= 0 and "Resistance" or "Weakness")
	elseif e.kind == "stat" then
		if e.stat == "health" or e.stat == "mana" or e.stat == "capacity" then
			return string.format("+%s %s", T.number(e.value), STATS[e.stat])
		end
		return string.format("+%s%% %s", T.decimal(e.value / 100), STATS[e.stat] or e.stat)
	elseif e.kind == "revelation" then
		return string.format("+%d Revelation (%s)", e.value, T.DOMAINS[e.domain].name)
	elseif e.kind == "spell" then
		return spellName(e.spell) .. ": " .. T.effectText(e.bonus)
	elseif e.kind == "momentum" then
		return string.format("+%s%% Momentum", T.decimal(e.value))
	end
	return "?"
end

-- the numbers the help names, from wheel_data.lua (made from our server's source) when a page is drawn
local COUNTS = { "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten" }

local function data()
	return (WheelModel and WheelModel.data and WheelModel.data()) or WheelData or {}
end

local function pointsLine()
	local d = data()
	local per, base = d.pointsPerLevel or 1, d.levelBase or 50
	local points = per == 1 and "one point" or ((COUNTS[per] or T.number(per)) .. " points")
	return "You get " .. points .. " for each level above " .. T.number(base) .. "."
end

local function stagesLine()
	local list = {}
	for _, threshold in ipairs(data().thresholds or {}) do
		list[#list + 1] = T.number(threshold)
	end
	local named = #list > 1 and (table.concat(list, ", ", 1, #list - 1) .. " and " .. list[#list]) or (list[1] or "")
	return "Each quarter's points open its big perk in " .. (COUNTS[#list] or tostring(#list)) .. " stages: " .. named .. "."
end

-- the help pages ("How It Works"): short lines, plain words (a line may be a function: worked out when drawn)
T.HELP = {
	{
		title = "Where Points Come From",
		lines = {
			pointsLine,
			"Promotion scrolls and The Way of the Monk add more.",
			"Each mod raised to grade IV adds one more.",
		},
	},
	{
		title = "Filling the Wheel",
		lines = {
			"Start at the four slices around the moon.",
			"A slice opens when a slice next to it is full.",
			"Work outwards from the centre.",
		},
	},
	{
		title = "Three Kinds of Perks",
		lines = {
			"Every point gives a little: hit points, mana, capacity or mitigation.",
			"A full slice gives its perk: a spell bonus, leech, a skill or a vessel.",
			stagesLine,
		},
	},
	{
		title = "Gems and Vessels",
		lines = {
			"Reveal a gem in the Gem Atelier, then place it in its quarter's vessel.",
			"Fill that quarter's vessel slices: each one switches on one more of the gem's mods.",
			"A gem whose size matches its vessel's stage adds a little damage and healing.",
		},
	},
	{
		title = "Saving",
		lines = {
			"Changes wait until you press Apply.",
			"Adding points works anywhere.",
			"Moving or removing points, and changing gems or mods, needs a protection zone (a temple, a depot, a house, a boat).",
		},
	},
}

-- (our server adds the gems' resistances of one element, then applies that total after the equipment's: wheel_gems.cpp,
-- player_wheel.cpp)
T.RESISTANCE_NOTE = "Gem resistances of one element add up. That total multiplies with your equipment's: 5% from gems and 5% from equipment make 9.75%, not 10%."
