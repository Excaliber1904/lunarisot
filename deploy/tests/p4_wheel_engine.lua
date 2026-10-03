-- Wheel of Destiny engine fixes (wheel chat, D54/D55), the parts server Lua reaches without a player: the two fragment
-- items (D5, data/items/items.xml) and the gem drops of forge monsters (D6, data/libs/functions/gematelier.lua: every roll
-- on its own). The rest runs in the wheel suite (deploy/ltc/feasibility/wheel-run.ps1 with p4_wheel_suite.lua), where a
-- test client plays "Wheel Tester". No bots (run.ps1 p4_wheel_engine).
return function(t)
	-- D5: the fragments have item entries (they had none)
	for _, f in ipairs({ { 46625, "lesser fragment", 5 }, { 46626, "greater fragment", 10 } }) do
		local it = ItemType(f[1])
		t.check(it and it:getName() == f[2] and it:getWeight() == f[3] and it:isStackable(),
			string.format("item %d: %s, %s weight, stackable %s (want %s, %d)", f[1], it and it:getName() or "?", it and it:getWeight() or "?", tostring(it and it:isStackable()), f[2], f[3]))
	end

	-- D6: Monster:generateGemAtelierLoot with stand-ins for the monster (its forge class) and its type: the average count
	-- per kill must follow the chances (influenced: two rolls of 9% for a lesser gem, 0.18 a kill; the old loop stopped at
	-- the first failed roll: 0.098)
	local function averages(category, kills)
		local fakeType = { bossRace = function() return category == "archfoe" and "archfoe" or "" end }
		local fake = {
			getType = function() return fakeType end,
			getMonsterForgeClassification = function()
				if category == "influenced" then
					return FORGE_INFLUENCED_MONSTER
				elseif category == "fiendish" then
					return FORGE_FIENDISH_MONSTER
				end
				return FORGE_NORMAL_MONSTER
			end,
		}
		local counts = { lesser = 0, regular = 0, greater = 0 }
		local kind = {}
		for _, prefix in ipairs({ "guardian", "marksman", "sage", "mystic", "spiritualist" }) do
			kind[ItemType("lesser " .. prefix .. " gem"):getId()] = "lesser"
			kind[ItemType(prefix .. " gem"):getId()] = "regular"
			kind[ItemType("greater " .. prefix .. " gem"):getId()] = "greater"
		end
		for _ = 1, kills do
			for id, entry in pairs(Monster.generateGemAtelierLoot(fake)) do
				local k = kind[id]
				if k then
					counts[k] = counts[k] + entry.count
				end
			end
		end
		return { lesser = counts.lesser / kills, regular = counts.regular / kills, greater = counts.greater / kills }
	end
	local kills = 40000
	local inf = averages("influenced", kills)
	t.check(inf.lesser > 0.165 and inf.lesser < 0.195 and inf.regular == 0 and inf.greater == 0,
		string.format("influenced: %.4f lesser gems a kill (want 0.18: 2 rolls of 9%%; the old loop gave 0.098), %.4f regular, %.4f greater", inf.lesser, inf.regular, inf.greater))
	local fie = averages("fiendish", kills)
	t.check(fie.lesser > 0.050 and fie.lesser < 0.070 and fie.regular > 0.050 and fie.regular < 0.070 and fie.greater > 0.080 and fie.greater < 0.100,
		string.format("fiendish: %.4f lesser (want 0.06), %.4f regular (0.06), %.4f greater (0.09)", fie.lesser, fie.regular, fie.greater))
	local arc = averages("archfoe", kills)
	t.check(arc.lesser == 0 and arc.regular > 0.165 and arc.regular < 0.195 and arc.greater > 0.025 and arc.greater < 0.035,
		string.format("archfoe: %.4f lesser (want 0), %.4f regular (0.18), %.4f greater (0.03)", arc.lesser, arc.regular, arc.greater))
	local none = averages("none", 1000)
	t.check(none.lesser == 0 and none.regular == 0 and none.greater == 0, "a monster outside the forge drops no gems")
	t.done()
end
