-- The wheel review's datapack fixes (2026-10-04), run through the scripts' own functions with stand-ins: nothing is
-- registered (Spell, Combat and Action are recorders while a script loads), no real character, item or spell changes.
-- No bots (run.ps1 p4_wheel_datapack).
--   Magic Shield (data/scripts/spells/support/magic_shield.lua) and the Magic Shield Potion (actions/items/potions.lua):
--     7.6 x level + 7 x magic level, plus the larger of 300 and 0.4 x level, plus the equipment's magic shield capacity
--     (+N, then +N%), rounded up, at most the maximum mana (TibiaWiki); the wheel's Magic Shield I raises the factors to
--     8.6 and 8 (the spell only, WHEEL-ENGINE-PLAN D3). Canary's had a fixed 300 and no equipment
--   Executioner's Throw, Chained Penance and Spiritual Outburst (and its recast): a chain never hops to the caster, an
--     NPC, another player, a player's summon or a creature in a protection zone (such a hop took a bounce and hit
--     nothing); monsters and monsters' summons it does
local SPELLS = "data/scripts/spells/"

-- a script loaded with Spell, Combat and Action as recorders: { spells, combats, actions }, each object with .calls
local function capture(path)
	local lists, saved = { Spell = {}, Combat = {}, Action = {} }, {}
	for kind, list in pairs(lists) do
		saved[kind] = _G[kind]
		_G[kind] = function(...)
			local object = { kind = kind, args = { ... }, calls = {} }
			setmetatable(object, {
				__index = function(self, method)
					return function(_, ...)
						table.insert(self.calls, { method, ... })
						return true
					end
				end,
			})
			list[#list + 1] = object
			return object
		end
	end
	local ok, err = pcall(dofile, path)
	for kind, original in pairs(saved) do
		_G[kind] = original
	end
	if not ok then
		error(err, 2)
	end
	return lists.Spell, lists.Combat, lists.Action
end

-- a sorcerer as the scripts ask for one
local function sorcerer(level, magicLevel, flat, percent, grade, maxMana)
	local p = { conditions = {}, level = level }
	function p:getPlayer() return self end
	function p:getLevel() return level end
	function p:getMagicLevel() return magicLevel end
	function p:getMagicShieldCapacityFlat() return flat end
	function p:getMagicShieldCapacityPercent() return percent end
	function p:getMaxMana() return maxMana end
	function p:upgradeSpellsWOD() return grade end
	function p:addCondition(condition) self.conditions[#self.conditions + 1] = condition end
	function p:getGroup() return { getAccess = function() return false end } end
	function p:getVocation() return { getBaseId = function() return VOCATION.BASE_ID.SORCERER end } end
	function p:getPosition() return { sendMagicEffect = function() end, sendSingleSoundEffect = function() end } end
	function p:isInGhostMode() return false end
	function p:say() end
	function p:updateSupplyTracker() end
	function p:addAchievementProgress() end
	return p
end

-- the mana shield a call gave (the first CONDITION_MANASHIELD condition it added): Condition is a recorder meanwhile
local function shieldOf(call)
	local saved = Condition
	local made = {}
	Condition = function(kind)
		local c = { kind = kind, params = {} }
		function c:setParameter(key, value) self.params[key] = value end
		made[#made + 1] = c
		return c
	end
	local ok, err = pcall(call)
	Condition = saved
	if not ok then
		error(err, 2)
	end
	for _, c in ipairs(made) do
		if c.kind == CONDITION_MANASHIELD then
			return c.params[CONDITION_PARAM_MANASHIELD]
		end
	end
	return nil
end

-- a creature as the chain pickers see one
local function creature(isPlayer, isNpc, master, protectionZone)
	local c = {}
	function c:isPlayer() return isPlayer end
	function c:isNpc() return isNpc end
	function c:getMaster() return master end
	function c:getTile() return { hasFlag = function(_, flag) return flag == TILESTATE_PROTECTIONZONE and protectionZone end } end
	return c
end

return function(t)
	local ok, err = pcall(function()
		-- Magic Shield: { level, magic level, flat, percent, wheel grade, maximum mana, want } (the values worked out by
		-- hand from the formula above)
		local spells = capture(SPELLS .. "support/magic_shield.lua")
		local spell = spells[1]
		if not t.check(spell and type(spell.onCastSpell) == "function", "Magic Shield's script made its spell with an onCastSpell") then
			return
		end
		local cases = {
			{ 100, 80, 0, 0, 0, 5000, 1620, "level 100, magic level 80: 760 + 560 + 300" },
			{ 1000, 100, 0, 0, 0, 20000, 8700, "level 1000: 7,600 + 700 + 400 (0.4 x level over 300)" },
			{ 100, 80, 100, 12, 0, 5000, 1927, "with gear +100 and +12%: (1,620 + 100) x 1.12 = 1,926.4, rounded up" },
			{ 100, 80, 0, 0, WHEEL_GRADE_REGULAR, 5000, 1800, "the wheel's Magic Shield I: 860 + 640 + 300" },
			{ 100, 80, 0, 0, 0, 1000, 1000, "at most the maximum mana (1,000)" },
		}
		for _, c in ipairs(cases) do
			local p = sorcerer(c[1], c[2], c[3], c[4], c[5], c[6])
			local shield = shieldOf(function()
				spell.onCastSpell(p, nil)
			end)
			t.check(shield == c[7], string.format("Magic Shield, %s: %s (want %d)", c[8], tostring(shield), c[7]))
		end

		-- the Magic Shield Potion (35563): the same formula, no wheel grade
		local _, _, actions = capture("data/scripts/actions/items/potions.lua")
		local potion = actions[1]
		if not t.check(potion and type(potion.onUse) == "function", "the potions' script made its action with an onUse") then
			return
		end
		for _, c in ipairs({ cases[1], cases[2], cases[3], cases[5] }) do
			local p = sorcerer(c[1], c[2], c[3], c[4], 0, c[6])
			local item = { getId = function() return 35563 end, getCount = function() return 1 end, remove = function() end, getPosition = p.getPosition }
			local shield = shieldOf(function()
				potion.onUse(p, item, { x = CONTAINER_POSITION, y = 0, z = 0 }, p, nil, false)
			end)
			t.check(shield == c[7], string.format("the Magic Shield Potion, %s: %s (want %d)", c[8], tostring(shield), c[7]))
		end

		-- the chain pickers: the function each chain's combat names (CALLBACK_PARAM_CHAINPICKER), right after its script
		-- loaded (two scripts name a global "canChain")
		local function pickers(path)
			local found = {}
			local _, combats = capture(SPELLS .. path)
			for _, combat in ipairs(combats) do
				for _, call in ipairs(combat.calls) do
					if call[1] == "setCallback" and call[2] == CALLBACK_PARAM_CHAINPICKER then
						found[#found + 1] = { name = call[3], fn = _G[call[3]] }
					end
				end
			end
			return found
		end
		local caster = creature(true, false, nil, false)
		local monster = creature(false, false, nil, false)
		local cases2 = {
			{ caster, false, "the caster" },
			{ creature(false, true, nil, false), false, "an NPC" },
			{ creature(true, false, nil, false), false, "another player" },
			{ creature(false, false, creature(true, false, nil, false), false), false, "a player's summon" },
			{ creature(false, false, nil, true), false, "a monster in a protection zone" },
			{ monster, true, "a monster" },
			{ creature(false, false, monster, false), true, "a monster's summon" },
		}
		for _, spellFile in ipairs({ { "attack/executioners_throw.lua", 1 }, { "attack/chained_penance.lua", 1 }, { "attack/spiritual_outburst.lua", 2 } }) do
			local list = pickers(spellFile[1])
			local wrong = {}
			for _, picker in ipairs(list) do
				for _, c in ipairs(cases2) do
					local hops = type(picker.fn) == "function" and picker.fn(caster, c[1])
					if (hops and true or false) ~= c[2] then
						wrong[#wrong + 1] = string.format("%s %s %s", picker.name, c[2] and "skips" or "hops to", c[3])
					end
				end
			end
			t.check(#list == spellFile[2] and #wrong == 0, string.format("%s: %d chain picker(s) (want %d), each hops to a monster and a monster's summon only%s",
				spellFile[1], #list, spellFile[2], #wrong > 0 and (": " .. table.concat(wrong, ", ")) or ""))
		end
	end)
	if not ok then
		t.check(false, "Lua error: " .. tostring(err))
	end
	t.done()
end
