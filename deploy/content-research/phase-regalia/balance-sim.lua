-- LunarisOT (C4, 2026-10-06): the Phase Regalia's balance simulation (deploy/quests/phase-regalia.md section 9,
-- the research file's section 5). A model, not a measurement: every number below is an assumption stated here, and
-- the beta (T1) measures the perks in real hunts. Run: luajit balance-sim.lua (LuaJIT 2.1, the one Canary uses).
--
-- What it does: one character of each vocation fights for SECONDS in two places, a level-300 hunt (packs of 5
-- creatures of the 5k-8k experience band, F-balance 1.A) and Antirra Grayhound (one target, her own attacks from
-- monster/quests/almanac/antirra_grayhound.lua, a team of 3). Every second it rolls the character's attacks and
-- spells and the creatures' hits, then applies each perk of the plan's section 7 by its rule (and nothing else), and
-- reports what the perk changes: damage dealt, damage taken, healing done. The perks are applied one at a time
-- (each against the same random stream), then all of a vocation's pieces together, then under the full moon.

local SECONDS = 3600 * 20 -- 20 hours of fighting per run, so the conditional perks settle
local SEED = 20261006

-- ------------------------------------------------------------------------------------------- the assumptions
-- Damage per hit before the creature's resistances (level 300, skill/ML of a level-300 character with level-300 gear;
-- relative sizes matter, not the absolute numbers). attackEvery/spellEvery in seconds (attack and spell cooldowns).
local VOC = {
	knight = {
		hp = 4565, attack = 520, attackEvery = 2, spell = 850, spellEvery = 2, spellArea = 0.7, adjacent = 4,
		heals = { each = 2, amount = 650 }, -- exura med ico / potions
		pieces = { "zenith helm", "zenith plate", "zenith greaves", "zenith weapon" },
	},
	paladin = {
		hp = 3105, attack = 650, attackEvery = 2, spell = 700, spellEvery = 2, spellArea = 0.6, adjacent = 1, range = 5.2,
		heals = { each = 2, amount = 500 },
		pieces = { "ascendant coif", "ascendant mail", "ascendant leggings", "ascendant weapon" },
	},
	sorcerer = {
		hp = 1645, attack = 110, attackEvery = 2, spell = 950, spellEvery = 2, spellArea = 0.75, adjacent = 0.6, shield = true,
		heals = { each = 2, amount = 380 },
		pieces = { "moonless cowl", "moonless robe", "moonless leggings", "moonless wand" },
	},
	druid = {
		hp = 1645, attack = 105, attackEvery = 2, spell = 900, spellEvery = 2, spellArea = 0.75, adjacent = 0.6, shield = true,
		heals = { each = 2, amount = 520 }, -- the druid also heals the team: healing spells counted for Ebb Tide
		pieces = { "waning circlet", "waning mantle", "waning sarong", "waning rod" },
	},
	monk = {
		hp = 3105, attack = 600, attackEvery = 2, spell = 700, spellEvery = 2, spellArea = 0.5, adjacent = 2.5, spender = 1900,
		heals = { each = 2, amount = 500 },
		pieces = { "meridian mengu", "meridian tanko", "meridian hakama", "meridian claws" },
	},
}
-- the places
local PLACE = {
	hunt = {
		pack = 5, creatureHp = 7900, -- F-balance 1.A, band 5k-8k (median health)
		hitEvery = 2, melee = 260, spellHit = 320, spellChance = 0.25, -- per creature attacking you
		dotShare = 0.15, -- share of the damage taken that is damage over time (poison, fire, bleeding...)
		walk = 6, -- squares walked between packs
		undead = 0.25, -- share of creatures weak to holy (+20% holy damage, Moonfall's moonlight)
		lowHpEvents = 4, -- times per hour a hit leaves the character below 25-30% health (the last stands)
	},
	antirra = {
		pack = 1, creatureHp = 170000, team = 3,
		hitEvery = 2, melee = 175, spellHit = 420, spellChance = 0.5, -- her melee 0-350; beam, death ring, drain
		dotShare = 0, -- her attacks carry no condition
		walk = 0, undead = 1, -- she is undead (holy -20%: she takes 20% more)
		lowHpEvents = 6, -- the marks and the beam: about six close calls per hour
		mirrorsLit = 1.2, -- lit mirrors on average (15% less damage to her each)
	},
}

-- the perks (the plan's section 7; v1 numbers; the second value is the full moon)
local P = {
	moonfall = { chance = { 0.10, 0.15 }, share = 0.40 },
	lastLight = { heal = { 0.12, 0.18 }, every = { 120, 90 }, below = 0.25 },
	moonward = { each = { 0.01, 0.015 }, max = { 0.05, 0.075 } },
	risingFocus = { each = 0.01, max = { 0.06, 0.09 }, reset = 5 },
	huntersCalm = { quiet = 3, cut = { 0.30, 0.45 } }, -- C4 tuned: v1 was 4 s and 25%/37% (the model: -0.3% at a hunt)
	endlessQuiver = { chance = { 0.10, 0.15 } },
	finalDark = { below = 0.30, bonus = { 0.10, 0.15 } },
	starlessVeil = { cut = { 0.20, 0.30 }, seconds = 4, every = { 120, 90 }, below = 0.30 },
	deepReserve = { refill = { 0.10, 0.15 }, every = { 120, 90 } },
	ebbTide = { below = 0.50, bonus = { 0.10, 0.15 } },
	recedingWounds = { cut = { 0.30, 0.45 } },
	lowTide = { every = { 120, 90 }, below = 0.30 },
	balanceOfLight = { bonus = { 0.08, 0.12 } },
	stillWater = { after = 2, cut = { 0.05, 0.075 } },
	tidalStep = { squares = 3, bonus = { 0.12, 0.18 } },
	moonsRhythm = { every = 5, bonus = { 0.20, 0.30 } },
	longLight = { range = 5, bonus = { 0.05, 0.075 } },
	shadowmark = { seconds = 4, bonus = { 0.04, 0.06 } },
	undertow = { seconds = 3, cut = { 0.05, 0.075 } },
	twinMoons = { every = 5, share = { 0.40, 0.60 } },
}

-- which perk each piece carries
local PIECE_PERK = {
	["zenith helm"] = "moonfall", ["zenith plate"] = "lastLight", ["zenith greaves"] = "moonward", ["zenith weapon"] = "moonsRhythm",
	["ascendant coif"] = "risingFocus", ["ascendant mail"] = "huntersCalm", ["ascendant leggings"] = "endlessQuiver", ["ascendant weapon"] = "longLight",
	["moonless cowl"] = "finalDark", ["moonless robe"] = "starlessVeil", ["moonless leggings"] = "deepReserve", ["moonless wand"] = "shadowmark",
	["waning circlet"] = "ebbTide", ["waning mantle"] = "recedingWounds", ["waning sarong"] = "lowTide", ["waning rod"] = "undertow",
	["meridian mengu"] = "balanceOfLight", ["meridian tanko"] = "stillWater", ["meridian hakama"] = "tidalStep", ["meridian claws"] = "twinMoons",
}

-- ------------------------------------------------------------------------------------------- the model
-- a small deterministic random stream (the same for every run, so each perk is measured against the same fight)
local function rng(seed)
	local s = seed
	return function()
		s = (s * 1103515245 + 12345) % 2147483648
		return s / 2147483648
	end
end

local function run(vocName, placeName, perks, full)
	local v, pl = VOC[vocName], PLACE[placeName]
	local m = full and 2 or 1
	-- one stream per process, so a perk's own rolls never shift the fight's other rolls (common random numbers)
	local rA, rC, rP, rE = rng(SEED), rng(SEED + 1), rng(SEED + 2), rng(SEED + 3)
	local has = {}
	for _, k in ipairs(perks) do
		has[k] = true
	end
	local out = { dealt = 0, taken = 0, healed = 0, ammoSaved = 0, shots = 0, shield = 0, packs = 0 }
	-- the creatures in front of the character (health as a share of full)
	local creatures, target = {}, 1
	local function newPack()
		creatures = {}
		for i = 1, pl.pack do
			creatures[i] = 1.0
		end
		target = 1
	end
	newPack()
	local stack, stackTarget, lastHitOnTarget = 0, 0, -99
	local rhythm, twin = 0, 0
	local lastTakenAt, stillSince, walkedSquares = -99, 0, 0
	local veilUntil, lastVeil, lastLight, lastLow, lastReserve = -99, -999, -999, -999, -999
	local lowTideReady = false
	local markUntil, undertowUntil = -99, -99
	local harmony = 0
	local function alive()
		local n = 0
		for i = 1, #creatures do
			if creatures[i] > 0 then
				n = n + 1
			end
		end
		return n
	end
	local function pickTarget()
		for i = 1, #creatures do
			if creatures[i] > 0 then
				return i
			end
		end
		return nil
	end
	-- damage to one creature (value before resistances), with the offence perks; returns what was dealt
	local function hit(i, value, kind, t)
		local c = creatures[i]
		if not c or c <= 0 then
			return 0
		end
		local bonus = 1
		if placeName == "antirra" then
			bonus = bonus * (1 - 0.15 * pl.mirrorsLit)
		end
		if has.risingFocus and i == target then
			bonus = bonus * (1 + stack)
		end
		if has.finalDark and kind == "spell" and c < P.finalDark.below then
			bonus = bonus * (1 + P.finalDark.bonus[m])
		end
		if has.shadowmark and kind == "spell" and i == target and t < markUntil then
			bonus = bonus * (1 + P.shadowmark.bonus[m])
		end
		local dealt = value * bonus
		-- Moonfall: a second strike of moonlight (holy; undead take 20% more), never chained into other perks
		if has.moonfall and rP() < P.moonfall.chance[m] then
			local holy = value * P.moonfall.share * ((rP() < pl.undead) and 1.2 or 1.0)
			dealt = dealt + holy
		end
		local hp = pl.creatureHp
		creatures[i] = c - dealt / hp
		out.dealt = out.dealt + dealt
		return dealt
	end
	local hp = v.hp
	for t = 1, SECONDS do
		local tgt = pickTarget()
		if not tgt then
			-- the pack is down: walk to the next one
			walkedSquares = walkedSquares + pl.walk
			stillSince = t
			out.packs = out.packs + 1
			newPack()
			tgt = 1
		end
		if tgt ~= target then
			target = tgt
			stack = 0
		end
		-- the character's weapon attack
		if t % v.attackEvery == 0 then
			local value = v.attack * (0.6 + rA() * 0.8)
			local far = rA() < 0.6 -- a ranged character's target stands 5 or more squares away
			if has.tidalStep and walkedSquares >= P.tidalStep.squares then
				walkedSquares = walkedSquares - P.tidalStep.squares
				value = value * (1 + P.tidalStep.bonus[m])
			end
			if has.longLight and (v.range or 0) >= P.longLight.range and far then
				value = value * (1 + P.longLight.bonus[m])
			end
			if v.range then
				out.shots = out.shots + 1
				if has.endlessQuiver and rP() < P.endlessQuiver.chance[m] then
					out.ammoSaved = out.ammoSaved + 1
				end
			end
			rhythm = rhythm + 1
			if has.moonsRhythm and rhythm % P.moonsRhythm.every == 0 then
				value = value * (1 + P.moonsRhythm.bonus[m])
			end
			local dealt = hit(target, value, "attack", t)
			twin = twin + 1
			if has.twinMoons and twin % P.twinMoons.every == 0 then
				out.dealt = out.dealt + dealt * P.twinMoons.share[m]
				creatures[target] = creatures[target] - dealt * P.twinMoons.share[m] / pl.creatureHp
			end
			if has.shadowmark then
				markUntil = t + P.shadowmark.seconds
			end
			if has.undertow then
				undertowUntil = t + P.undertow.seconds
			end
			if has.risingFocus then
				stack = math.min(P.risingFocus.max[m], stack + P.risingFocus.each)
			end
			lastHitOnTarget = t
		end
		-- the character's attack spell (area: every creature alive; else the target)
		if t % v.spellEvery == 1 then
			local value = v.spell * (0.7 + rA() * 0.6)
			local area = rA() < v.spellArea
			local fullHarmony = false
			if v.spender then
				harmony = harmony + 1
				if harmony >= 6 then
					value, fullHarmony, harmony = v.spender, true, 0
				end
			end
			if has.balanceOfLight and fullHarmony then
				value = value * (1 + P.balanceOfLight.bonus[m])
			end
			if area and pl.pack > 1 then
				for i = 1, #creatures do
					hit(i, value * 0.8, "spell", t)
				end
			else
				hit(target, value, "spell", t)
			end
			if has.risingFocus then
				stack = math.min(P.risingFocus.max[m], stack + P.risingFocus.each)
			end
			lastHitOnTarget = t
		end
		if has.risingFocus and t - lastHitOnTarget >= P.risingFocus.reset then
			stack = 0
		end
		-- the creatures' hits on the character
		local attackers = (pl.pack > 1) and math.min(alive(), v.adjacent + 1) or 1
		if t % pl.hitEvery == 0 then
			for _ = 1, math.floor(attackers + rC()) do
				local dmg = (rC() < pl.spellChance) and pl.spellHit or pl.melee
				dmg = dmg * (0.5 + rC())
				local adj = math.min(alive(), math.floor(v.adjacent + rC()))
				local cut = 1
				if has.moonward and pl.pack > 1 then
					cut = cut * (1 - math.min(P.moonward.max[m], adj * P.moonward.each[m]))
				end
				if has.huntersCalm and t - lastTakenAt >= P.huntersCalm.quiet then
					cut = cut * (1 - P.huntersCalm.cut[m])
				end
				if has.stillWater and t - stillSince >= P.stillWater.after then
					cut = cut * (1 - P.stillWater.cut[m])
				end
				if has.starlessVeil and t < veilUntil then
					cut = cut * (1 - P.starlessVeil.cut[m])
				end
				if has.undertow and t < undertowUntil then
					cut = cut * (1 - P.undertow.cut[m])
				end
				local dot = dmg * pl.dotShare
				if has.recedingWounds then
					dot = dot * (1 - P.recedingWounds.cut[m])
				end
				out.taken = out.taken + (dmg - dmg * pl.dotShare) * cut + dot
				lastTakenAt = t
			end
		end
		-- close calls: a hit leaves the character low (the last-stand perks)
		if rE() < pl.lowHpEvents / 3600 then
			if has.lastLight and t - lastLight >= P.lastLight.every[m] then
				lastLight = t
				out.healed = out.healed + v.hp * P.lastLight.heal[m]
			end
			if has.starlessVeil and t - lastVeil >= P.starlessVeil.every[m] then
				lastVeil, veilUntil = t, t + P.starlessVeil.seconds
			end
			if has.lowTide and t - lastLow >= P.lowTide.every[m] then
				lastLow, lowTideReady = t, true
			end
			if has.deepReserve and t - lastReserve >= P.deepReserve.every[m] then
				lastReserve = t
				out.shield = out.shield + v.hp * 1.5 * P.deepReserve.refill[m] -- max mana about 1.5 x health at 300 (mages)
			end
		end
		-- healing spells (Ebb Tide on a target below half health: a quarter of the heals; Low Tide's double heal)
		if t % v.heals.each == 0 then
			local amount = v.heals.amount * (0.8 + rE() * 0.4)
			local lowTarget = rE() < 0.25
			if has.ebbTide and lowTarget then
				amount = amount * (1 + P.ebbTide.bonus[m])
			end
			if has.lowTide and lowTideReady then
				amount, lowTideReady = amount * 2, false
			end
			out.healed = out.healed + amount
		end
	end
	return out
end

-- ------------------------------------------------------------------------------------------- the report
local function pct(a, b)
	if b == 0 then
		return "0.0"
	end
	return string.format("%+.1f", (a - b) * 100 / b)
end

local order = { "knight", "paladin", "sorcerer", "druid", "monk" }
-- offence: at the hunt, packs killed an hour (kill speed: damage on creatures already dead counts for nothing);
-- at Antirra, damage dealt an hour
local D
for _, placeName in ipairs({ "hunt", "antirra" }) do
	D = function(o)
		return placeName == "hunt" and o.packs or o.dealt
	end
	print(string.format("\n%s (%d h simulated per row)", placeName == "hunt" and "Level-300 hunt (packs of 5, 5k-8k band)" or "Antirra Grayhound (one target, team of 3)", SECONDS / 3600))
	print("| Vocation | Piece: perk | Kill speed / damage dealt | Damage taken | Healing / shield | Full moon (dealt / taken / healing) |")
	print("|---|---|---|---|---|---|")
	for _, vocName in ipairs(order) do
		local base = run(vocName, placeName, {}, false)
		local all = {}
		for _, piece in ipairs(VOC[vocName].pieces) do
			local perk = PIECE_PERK[piece]
			all[#all + 1] = perk
			local o = run(vocName, placeName, { perk }, false)
			local f = run(vocName, placeName, { perk }, true)
			local heal = pct(o.healed + o.shield, base.healed + base.shield)
			local extra = ""
			if perk == "endlessQuiver" then
				extra = string.format(" (%.1f%% of shots free)", o.shots > 0 and o.ammoSaved * 100 / o.shots or 0)
			end
			print(string.format("| %s | %s: %s | %s%% | %s%% | %s%%%s | %s / %s / %s%% |", vocName, piece, perk, pct(D(o), D(base)), pct(o.taken, base.taken), heal, extra,
				pct(D(f), D(base)), pct(f.taken, base.taken), pct(f.healed + f.shield, base.healed + base.shield)))
		end
		local o = run(vocName, placeName, all, false)
		local f = run(vocName, placeName, all, true)
		print(string.format("| %s | **all four** | %s%% | %s%% | %s%% | %s / %s / %s%% |", vocName, pct(D(o), D(base)), pct(o.taken, base.taken), pct(o.healed + o.shield, base.healed + base.shield),
			pct(D(f), D(base)), pct(f.taken, base.taken), pct(f.healed + f.shield, base.healed + base.shield)))
	end
end
