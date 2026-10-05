-- VIP and Loyalty v2, step 4 (owner D78; deploy/VIP-LOYALTY-PLAN.md section 5): the VIP perks built in the engine
-- (deploy/canary/fixes g01-g04, g06's look text), with Bot Tester 1 (deploy\tests\p2_vip_engine.ps1 logs it in with two
-- "uteta res eq" lines for the Avatar part and puts back its VIP time, health, blessings and storages):
--   g01: the engine's VIP time follows vip.lua (setVipUntil, syncVip; player:getEngineVipUntil / isEngineVip);
--   g02: weapon proficiency experience x1.08 for VIP (read from the player's key-value store after a save);
--   g03: Gift of Life's cooldown 24 h instead of 30 h (stage 1) for VIP, through a real lethal hit it saves the bot from;
--        Avatar of Steel's cooldown 96 min instead of 2 h for VIP (cast by the bot's client, the condition's time);
--   g04: a non-aggressive imbuement (Swiftness on boots of haste) keeps its time in a protection zone for VIP and loses
--        it for others;
--   g06: looking at yourself: "You are an Eclipse Sage." ("a" before a consonant);
--   the Store's VIP offers and !serverinfo name the four engine perks.
-- The login queue (g05) and the Cyclopedia badges (g06) need logins of their own: p2_vip_engine_queue.ps1,
-- p2_vip_engine_badges.ps1. p2_vip_engine_cleanup (run by the wrapper after the bot logged out) puts back the bot's
-- weapon proficiency for the weapon used here.
local BOT = "Bot Tester 1"
local DAY = 86400
local OUTSIDE = Position(32312, 32122, 7) -- outside Thais' temple (no protection zone)
local GIFT_OF_LIFE_COOLDOWN = 43200 -- (storage, utils/const.hpp STORAGEVALUE_GIFT_OF_LIFE_COOLDOWN_WOD)
local AVATAR, AVATAR_ID = "Avatar of Steel", 264
local SUPPORT_GROUP = SPELLGROUP_SUPPORT or 3
local SWIFTNESS = 43 -- Swiftness (base 1, the 43rd entry of imbuements.xml), category "Increase Speed": not aggressive
local BOOTS_OF_HASTE = 3079
local IMBUEMENT_SLOT_ATTRIBUTE = "500" -- (item.cpp ITEM_IMBUEMENT_SLOT + slot 0: duration << 8 | imbuement id)
local WEAPONS = { 3264, 3286, 3274, 3265, 3270 } -- sword, mace, axe, two handed sword, longsword: the first with proficiency

local function setVip(pl, on)
	pl:setVipUntil(on and os.time() + DAY or 0)
	pl:syncVip(false)
end

-- the proficiency experience the player has saved for a weapon (nil when none)
local function proficiencyExperience(pl, weaponId)
	pl:save()
	local data = pl:kv():scoped("weapon-proficiency"):get(tostring(weaponId))
	return type(data) == "table" and tonumber(data.experience) or nil, data
end

-- a protection zone square next to the temple with nobody on it (no-pvp: spells need to be first on their square)
local function freeTempleSquare(pl)
	local temple = pl:getTown():getTemplePosition()
	for dy = -2, 2 do
		for dx = -2, 2 do
			local pos = Position(temple.x + dx, temple.y + dy, temple.z)
			local tile = Tile(pos)
			if tile and tile:hasFlag(TILESTATE_PROTECTIONZONE) and tile:getCreatureCount() == 0 and tile:getGround() and not tile:hasProperty(CONST_PROP_BLOCKSOLID) then
				return pos
			end
		end
	end
	return temple
end

local function imbuementTime(boots)
	local value = tonumber(boots:getCustomAttribute(IMBUEMENT_SLOT_ATTRIBUTE)) or 0
	return math.floor(value / 256), value % 256
end

local function avatarTicks(pl)
	local condition = pl:getCondition(CONDITION_SPELLCOOLDOWN, CONDITIONID_DEFAULT, AVATAR_ID)
	return condition and condition:getTicks() or nil
end

local function clearAvatarCooldowns(pl)
	pl:removeCondition(CONDITION_SPELLCOOLDOWN, CONDITIONID_DEFAULT, AVATAR_ID)
	pl:removeCondition(CONDITION_SPELLGROUPCOOLDOWN, CONDITIONID_DEFAULT, SUPPORT_GROUP)
end

return function(t)
	local bot = Player(BOT)
	if not t.check(bot ~= nil, BOT .. " is online") then
		return t.done()
	end
	if not t.check(bot.setEngineVipUntil ~= nil and bot.isEngineVip ~= nil, "the engine has the VIP bindings (our build with g01)") then
		return t.done()
	end
	TibiaotVipEngineTest = { guid = bot:getGuid() } -- for p2_vip_engine_cleanup

	-- g01: the engine's VIP time ------------------------------------------------------------------------------------------
	setVip(bot, true)
	t.check(bot:isEngineVip() and bot:getEngineVipUntil() == bot:getVipUntil(), string.format("VIP: the engine has the VIP time (%d, vip.lua %d)", bot:getEngineVipUntil(), bot:getVipUntil()))
	setVip(bot, false)
	t.check(not bot:isEngineVip() and bot:getEngineVipUntil() == 0, "VIP ended: the engine's VIP time is 0")
	bot:setVipUntil(os.time() + 3600) -- (a GM's /vip removedays calls only this)
	t.check(bot:isEngineVip() and bot:getEngineVipUntil() == bot:getVipUntil(), "setVipUntil alone reaches the engine at once")
	bot:setVipUntil(os.time() - 1)
	t.check(not bot:isEngineVip(), "a VIP time in the past is not VIP for the engine")
	setVip(bot, false)

	-- the texts name the engine's perks: the Store's VIP offers (gamestore/catalog/premium_time.lua), !serverinfo ---------
	local description = ""
	for _, category in ipairs(GameStore.Categories) do
		for _, o in ipairs(category.offers or {}) do
			if o.id == 3030 then
				description = o.description or ""
			end
		end
	end
	t.check(description:find("+8% weapon proficiency", 1, true) and description:find("Gift of Life and the Avatar spells: 20% shorter cooldowns", 1, true) and description:find("every imbuement pauses in protection zones", 1, true) and description:find("first in the login queue", 1, true),
		"the Store's VIP offers name the four engine perks")
	local info = TibiaOTServerInfoText(bot)
	t.check(info:find("+8% weapon proficiency\nGift of Life, Avatar spells:\n-20% cooldown\nImbuements pause in\nprotection zones\nFirst in the login queue\n", 1, true) ~= nil, "!serverinfo's VIP section names them")

	-- g06: the look text --------------------------------------------------------------------------------------------------
	local title = bot:getLoyaltyTitle()
	bot:setLoyaltyTitle("Eclipse Sage")
	local selfLook = bot:getDescription(-1)
	bot:setLoyaltyTitle("Moonlit Wanderer")
	local selfLook2 = bot:getDescription(-1)
	bot:setLoyaltyTitle(title)
	t.check(selfLook:find("You are an Eclipse Sage.", 1, true) ~= nil and selfLook2:find("You are a Moonlit Wanderer.", 1, true) ~= nil, "looking at yourself: \"You are an Eclipse Sage.\" and \"You are a Moonlit Wanderer.\"")

	-- g02: weapon proficiency ---------------------------------------------------------------------------------------------
	local multiplier = configManager.getFloat(configKeys.WEAPON_PROFICIENCY_GAIN_MULTIPLIER)
	local EXPERIENCE = 1000
	local weapon, before, plainGain
	for _, id in ipairs(WEAPONS) do
		local had, data = proficiencyExperience(bot, id)
		bot:addWeaponExperience(EXPERIENCE, id)
		local now = proficiencyExperience(bot, id)
		if now and now > (had or 0) then
			weapon, before, plainGain = id, data, now - (had or 0)
			break
		end
	end
	if t.check(weapon ~= nil, "a weapon with a proficiency: " .. tostring(weapon)) then
		TibiaotVipEngineTest.weapon, TibiaotVipEngineTest.before = weapon, before
		setVip(bot, true)
		local had = proficiencyExperience(bot, weapon)
		bot:addWeaponExperience(EXPERIENCE, weapon)
		local vipGain = proficiencyExperience(bot, weapon) - had
		setVip(bot, false)
		local wantPlain = math.floor(EXPERIENCE * multiplier + 0.5)
		local wantVip = math.floor(EXPERIENCE * multiplier * 1.08 + 0.5)
		t.check(plainGain == wantPlain and vipGain == wantVip, string.format("%d proficiency experience (gain multiplier %.2f): %d without VIP (want %d), %d for VIP (want %d, x1.08)", EXPERIENCE, multiplier, plainGain, wantPlain, vipGain, wantVip))
	end

	-- g03: Gift of Life ---------------------------------------------------------------------------------------------------
	local home = bot:getPosition()
	local savedCooldown = bot:getStorageValue(GIFT_OF_LIFE_COOLDOWN)
	local results = {}
	local ok, err = pcall(function()
		bot:teleportTo(OUTSIDE)
		-- a hit just over the bot's health: Gift of Life saves it (20% of its health back), then the cooldown starts
		local function savedByGift()
			-- stage 1 exactly (the Lua setter adds a stage with every "true": 0, then one)
			bot:revelationStageWOD("Gift of Life", 0)
			bot:instantSkillWOD("Gift of Life", true)
			if bot:revelationStageWOD("Gift of Life") ~= 1 then
				error("Gift of Life's stage is " .. tostring(bot:revelationStageWOD("Gift of Life")) .. ", not 1")
			end
			bot:setStorageValue(GIFT_OF_LIFE_COOLDOWN, 0)
			bot:addHealth(bot:getMaxHealth())
			bot:addHealth(-math.floor(bot:getMaxHealth() / 2)) -- (a full bot would be healed by nothing first)
			-- a probe hit of 100: how much of the energy damage arrives (the bot's gear takes some off); the lethal hit is
			-- then 3% over the bot's health, far below the 20% of its maximum Gift of Life saves from
			local health = bot:getHealth()
			doTargetCombatHealth(0, bot, COMBAT_ENERGYDAMAGE, -100, -100, CONST_ME_NONE)
			local share = (health - bot:getHealth()) / 100
			if share < 0.5 or share > 1 then
				error(string.format("the probe hit of 100 took %d health: no lethal hit", health - bot:getHealth()))
			end
			if not (bot:instantSkillWOD("Gift of Life") and bot:getStorageValue(GIFT_OF_LIFE_COOLDOWN) <= 0 and bot:revelationStageWOD("Gift of Life") >= 1) then
				error("Gift of Life is not ready: no lethal hit")
			end
			health = bot:getHealth()
			local hit = math.ceil(health / share * 1.03)
			doTargetCombatHealth(0, bot, COMBAT_ENERGYDAMAGE, -hit, -hit, CONST_ME_NONE)
			return bot:getHealth(), bot:getStorageValue(GIFT_OF_LIFE_COOLDOWN)
		end
		setVip(bot, true)
		results.vipHealth, results.vipCooldown = savedByGift()
		setVip(bot, false)
		results.plainHealth, results.plainCooldown = savedByGift()
	end)
	bot:setStorageValue(GIFT_OF_LIFE_COOLDOWN, savedCooldown)
	bot:revelationStageWOD("Gift of Life", 0)
	bot:instantSkillWOD("Gift of Life", false)
	bot:addHealth(bot:getMaxHealth())
	bot:teleportTo(home)
	if t.check(ok, "the Gift of Life test ran (" .. tostring(err or "ok") .. ")") then
		t.check(results.vipHealth > 0 and results.vipCooldown == 24 * 3600, string.format("VIP: saved by Gift of Life (%d health left), cooldown %d s (24 h)", results.vipHealth, results.vipCooldown))
		t.check(results.plainHealth > 0 and results.plainCooldown == 30 * 3600, string.format("without VIP: saved (%d health left), cooldown %d s (30 h)", results.plainHealth, results.plainCooldown))
	end

	-- g04: imbuements in a protection zone ---------------------------------------------------------------------------------
	local square = freeTempleSquare(bot)
	bot:teleportTo(square)
	local oldBoots = bot:getSlotItem(CONST_SLOT_FEET)
	local oldBootsId = oldBoots and oldBoots:getId()
	if oldBoots then
		oldBoots:remove()
	end
	local boots = Game.createItem(BOOTS_OF_HASTE, 1)
	boots:setCustomAttribute(IMBUEMENT_SLOT_ATTRIBUTE, 1000 * 256 + SWIFTNESS)
	local equipped = bot:addItemEx(boots, false, CONST_SLOT_FEET) == RETURNVALUE_NOERROR
	local imbuement = boots:getImbuement()
	local bootsGone = false
	local function putBootsBack()
		if not bootsGone then
			bootsGone = true
			boots:remove()
		end
		if oldBootsId and not bot:getSlotItem(CONST_SLOT_FEET) then
			bot:addItem(oldBootsId, 1, false, 1, CONST_SLOT_FEET)
		end
	end
	if not t.check(equipped and imbuement and imbuement.name == "Swiftness" and Tile(bot:getPosition()):hasFlag(TILESTATE_PROTECTIONZONE), string.format("boots of haste with Swiftness (1000 s) worn in a protection zone (%s)", imbuement and imbuement.name or "no imbuement")) then
		putBootsBack()
		return t.done()
	end
	setVip(bot, true)
	t.after(4500, function(t)
		local bot = Player(BOT)
		local vipTime = imbuementTime(boots)
		setVip(bot, false)
		t.after(4500, function(t)
			local bot = Player(BOT)
			local plainTime = imbuementTime(boots)
			putBootsBack()
			t.check(vipTime == 1000, string.format("VIP: Swiftness kept its time in the protection zone (%d of 1000 s after 4.5 s)", vipTime))
			-- (the decay check runs about once a second and drops what is under a whole second: 1-5 s go)
			t.check(plainTime >= 994 and plainTime < 1000, string.format("without VIP: it lost time (%d s after another 4.5 s)", plainTime))
			t.check(oldBootsId == nil or (bot:getSlotItem(CONST_SLOT_FEET) and bot:getSlotItem(CONST_SLOT_FEET):getId() == oldBootsId), "the bot's own boots are back")

			-- g03: Avatar of Steel, cast by the bot's client ("uteta res eq" at about 24 s and 36 s after its login) ---------
			local spell = Spell(AVATAR)
			local saved = { level = spell:level(), mana = spell:mana(), learned = bot:hasLearnedSpell(AVATAR), stage = bot:revelationStageWOD(AVATAR) }
			spell:level(1)
			spell:mana(0)
			bot:learnSpell(AVATAR)
			bot:revelationStageWOD(AVATAR, 0)
			bot:revelationStageWOD(AVATAR, 1)
			clearAvatarCooldowns(bot)
			bot:teleportTo(freeTempleSquare(bot))
			setVip(bot, true)
			local ticks = {}
			local function finish(t)
				local bot = Player(BOT)
				spell:level(saved.level)
				spell:mana(saved.mana)
				if bot then
					if not saved.learned then
						bot:forgetSpell(AVATAR)
					end
					bot:revelationStageWOD(AVATAR, 0) -- (each "1" adds a stage: back to 0, then the saved ones)
					for _ = 1, saved.stage do
						bot:revelationStageWOD(AVATAR, 1)
					end
					clearAvatarCooldowns(bot)
					bot:removeCondition(CONDITION_OUTFIT)
					setVip(bot, false)
				end
				local base = 2 * 60 * 60 * 1000
				t.check(ticks.vip and ticks.vip <= base * 0.8 and ticks.vip > base * 0.8 - 5000, string.format("VIP: Avatar of Steel's cooldown %s ms (96 min = %d)", tostring(ticks.vip), base * 0.8))
				t.check(ticks.plain and ticks.plain <= base and ticks.plain > base - 5000, string.format("without VIP: %s ms (2 h = %d)", tostring(ticks.plain), base))
				t.check(spell:level() == saved.level and spell:mana() == saved.mana, string.format("the spell's level and mana are back (%d, %d)", spell:level(), spell:mana()))
				t.done()
			end
			-- waits for the cast (the cooldown condition), every 250 ms for up to `ms`
			local function waitForCast(key, ms, after)
				local deadline = os.time() + math.ceil(ms / 1000)
				local function poll(t)
					local bot = Player(BOT)
					local left = bot and avatarTicks(bot)
					if left then
						ticks[key] = left
						return after(t)
					end
					if not bot or os.time() > deadline then
						t.log("no " .. AVATAR .. " cast seen (" .. key .. ")")
						return finish(t)
					end
					t.after(250, poll)
				end
				t.after(250, poll)
			end
			waitForCast("vip", 30000, function(t)
				local bot = Player(BOT)
				setVip(bot, false)
				clearAvatarCooldowns(bot)
				bot:removeCondition(CONDITION_OUTFIT)
				waitForCast("plain", 25000, finish)
			end)
		end)
	end)
end
