-- VIP and Loyalty v2, step 2 (owner D78, 2026-10-04; deploy/VIP-LOYALTY-PLAN.md section 5): the VIP perks built in Lua,
-- with Bot Tester 1 (deploy\tests\p2_vip_perks.ps1 puts its VIP time, bank, blessings and Inquisition storage back):
--   +2.5% critical hit chance while VIP (data/libs/systems/vip.lua), gone when VIP ends;
--   a VIP's familiar hits 25% harder (data/scripts/eventcallbacks/creature/tibiaot_vip_familiar.lua): the callback
--   itself (VIP, not VIP, healing, another summon), then a real hit on a rotworm in one tick;
--   Full Protection at Henricus (data/libs/systems/blessing.lua, henricus.lua): a VIP gets all seven blessings without
--   the surcharge, the others the five at the inquisition's price, and nobody without The Inquisition Quest.
local BOT = "Bot Tester 1"
local DAY = 86400
local OUTSIDE = Position(32312, 32122, 7) -- outside the temple: monsters can be placed there
local QUESTLINE = Storage.Quest.U8_2.TheInquisitionQuest.Questline

local function setVip(pl, on)
	pl:setVipUntil(on and os.time() + DAY or 0)
	pl:syncVip(false)
end

local function clearBlessings(pl)
	for id = 1, #Blessings.All do
		local count = pl:getBlessingCount(id)
		if count > 0 then
			pl:removeBlessing(id, count)
		end
	end
end

local function blessings(pl)
	local list = {}
	for id = 1, #Blessings.All do
		if pl:hasBlessing(id) then
			list[#list + 1] = id
		end
	end
	return table.concat(list, ",")
end

-- what NpcHandler:say got, with |PLAYERNAME| as written or already replaced
local function said(answers, want, pl)
	for _, a in ipairs(answers) do
		if a == want or a == want:gsub("|PLAYERNAME|", pl:getName()) then
			return true
		end
	end
	return false
end

return function(t)
	local bot = Player(BOT)
	if not t.check(bot ~= nil, BOT .. " is online") then
		return t.done()
	end

	-- +2.5% critical hit chance ---------------------------------------------------------------------------------------------
	t.check(VipPerks.critChance == 250 and VipPerks.familiarDamagePercent == 25, "the settings (D78): +2.5% critical hit chance (250 hundredths of a percent), familiars +25%")
	-- the Store's VIP Shop offers name them (gamestore/catalog/premium_time.lua)
	local description
	for _, category in ipairs(GameStore.Categories) do
		for _, o in ipairs(category.offers or {}) do
			if o.id == 3030 then
				description = o.description
			end
		end
	end
	description = description or ""
	t.check(description:find("+2.5% critical hit chance", 1, true) and description:find("your familiar hits 25% harder", 1, true) and description:find("all 7 blessings from Henricus without the surcharge", 1, true) and description:find("1 loyalty point for every 30 days bought", 1, true),
		"the Store's VIP offers describe the new perks and the loyalty point")
	setVip(bot, false)
	local critBefore = bot:getEffectiveSkillLevel(SKILL_CRITICAL_HIT_CHANCE)
	setVip(bot, true)
	local critVip = bot:getEffectiveSkillLevel(SKILL_CRITICAL_HIT_CHANCE)
	t.check(bot:getCondition(CONDITION_ATTRIBUTES, CONDITIONID_DEFAULT, VipPerks.critSubId) ~= nil and critVip - critBefore == 250, string.format("VIP: the critical hit condition, critical hit chance %d -> %d (+2.5%%)", critBefore, critVip))
	setVip(bot, false)
	t.check(bot:getCondition(CONDITION_ATTRIBUTES, CONDITIONID_DEFAULT, VipPerks.critSubId) == nil and bot:getEffectiveSkillLevel(SKILL_CRITICAL_HIT_CHANCE) == critBefore, "VIP ended: the condition and the extra chance are gone")

	-- +25% familiar damage ------------------------------------------------------------------------------------------------
	local callback
	for _, object in ipairs(t.capture("data/scripts/eventcallbacks/creature/tibiaot_vip_familiar.lua")) do
		if object.kind == "EventCallback" then
			callback = object
		end
	end
	local home = bot:getPosition()
	local results = {}
	local ok, err = pcall(function()
		-- one tick: no creature acts in between
		bot:teleportTo(OUTSIDE)
		local familiar = Game.createMonster("Knight familiar", OUTSIDE, true, true)
		local other = Game.createMonster("Rat", OUTSIDE, true, true)
		local target = Game.createMonster("Rotworm", OUTSIDE, true, true) -- 65 health, fire 0%
		if not (familiar and other and target) then
			error("could not create the familiar or the rats")
		end
		familiar:setMaster(bot)
		other:setMaster(bot)
		local function hit(caster, primary, primaryType, secondary)
			local damage = { primary = { value = primary, type = primaryType }, secondary = { value = secondary or 0, type = COMBAT_FIREDAMAGE }, origin = ORIGIN_SPELL }
			callback.creatureOnCombat(caster, target, damage)
			return damage.primary.value, damage.secondary.value
		end
		setVip(bot, true)
		results.vip = { hit(familiar, -100, COMBAT_PHYSICALDAMAGE, -40) }
		results.heal = { hit(familiar, 100, COMBAT_HEALING) }
		results.other = { hit(other, -100, COMBAT_PHYSICALDAMAGE, -40) }
		-- a real hit (the registered callback, through the engine's combat)
		local healthBefore = target:getHealth()
		doTargetCombatHealth(familiar:getId(), target, COMBAT_FIREDAMAGE, -24, -24, CONST_ME_NONE)
		results.realVip = healthBefore - target:getHealth()
		setVip(bot, false)
		results.plain = { hit(familiar, -100, COMBAT_PHYSICALDAMAGE, -40) }
		healthBefore = target:getHealth()
		doTargetCombatHealth(familiar:getId(), target, COMBAT_FIREDAMAGE, -24, -24, CONST_ME_NONE)
		results.realPlain = healthBefore - target:getHealth()
		familiar:remove()
		other:remove()
		if not target:isRemoved() then
			target:remove()
		end
	end)
	bot:teleportTo(home)
	if not t.check(ok, "the familiar test ran (" .. tostring(err or "ok") .. ")") then
		return t.done()
	end
	t.check(results.vip[1] == -125 and results.vip[2] == -50, string.format("a VIP's familiar: 100 + 40 damage become %d + %d (+25%%)", -results.vip[1], -results.vip[2]))
	t.check(results.heal[1] == 100, "its healing is not changed (" .. results.heal[1] .. ")")
	t.check(results.other[1] == -100 and results.other[2] == -40, "another summon of a VIP (a rat) is not changed")
	t.check(results.plain[1] == -100 and results.plain[2] == -40, "the familiar of a player without VIP is not changed")
	-- the engine's later steps scale both hits alike (a rotworm took about 90%), so the two are compared: 1.25 times (+-1)
	t.check(results.realPlain > 0 and math.abs(results.realVip - results.realPlain * 1.25) <= 1, string.format("a real fire hit of 24 on a rotworm (the registered callback): %d for a VIP's familiar, %d without VIP (x%.2f)", results.realVip, results.realPlain, results.realVip / math.max(1, results.realPlain)))

	-- Full Protection at Henricus -------------------------------------------------------------------------------------------
	local level = bot:getLevel()
	local regular, enhanced = Blessings.getBlessingCost(level, false, false), Blessings.getBlessingCost(level, false, true)
	local vipPrice = 5 * regular + 2 * enhanced
	local plainPrice = Blessings.getBlessingCost(level, false) * 5 * Blessings.Config.InquisitonBlessPriceMultiplier
	local BANK = 200000
	bot:setStorageValue(QUESTLINE, 25)
	clearBlessings(bot)
	bot:setBankBalance(BANK)
	setVip(bot, true)
	t.log(string.format("level %d: a regular blessing %d gold, an enhanced one %d; VIP %d, others %s", level, regular, enhanced, vipPrice, tostring(plainPrice)))
	local cases = {
		{ npc = "Henricus", lines = {
			{ "hi", function(answers)
				return #answers > 0, "greeted: " .. (answers[1] or "(nothing)")
			end },
			{ "bless", "As a VIP, you receive the blessing of the inquisition with the two blessings of the mountain and without the surcharge - all seven available blessings for " .. vipPrice .. " gold. Do you want them?" },
			{ "yes", function(answers, pl)
				local good = said(answers, "You have been blessed with all seven blessings, |PLAYERNAME|.", pl) and blessings(pl) == "2,3,4,5,6,7,8" and pl:getBankBalance() == BANK - vipPrice
				local detail = string.format("VIP: %s; blessings %s (not the Twist of Fate); paid %d", table.concat(answers, " | "), blessings(pl), BANK - pl:getBankBalance())
				-- the next lines: a player without VIP
				clearBlessings(pl)
				pl:setBankBalance(BANK)
				setVip(pl, false)
				return good, detail
			end },
			{ "bless", "Do you want to receive the blessing of the inquisition - which means all five available blessings - for " .. plainPrice .. " gold?" },
			{ "yes", function(answers, pl)
				local good = said(answers, "You have been blessed by all of five gods!, |PLAYERNAME|.", pl) and blessings(pl) == "2,3,4,5,6" and pl:getBankBalance() == BANK - math.floor(plainPrice)
				local detail = string.format("without VIP: %s; blessings %s; paid %d", table.concat(answers, " | "), blessings(pl), BANK - pl:getBankBalance())
				-- the next line: The Inquisition Quest not done
				pl:setStorageValue(QUESTLINE, 24)
				setVip(pl, true)
				return good, detail
			end },
			{ "bless", "You cannot get this blessing unless you have completed The Inquisition Quest." },
			{ "bye", function(answers, pl)
				setVip(pl, false)
				return true, "bye: " .. (answers[1] or "(nothing)")
			end },
		} },
	}
	return dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")(cases)(t)
end
