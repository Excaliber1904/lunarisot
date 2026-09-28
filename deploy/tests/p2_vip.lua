-- Phase 2: VIP (owner decisions D10, D12). Bot Tester 2 buys "30 Days of VIP" in the store; Bot Tester 1 stays without
-- VIP and is the comparison. Checks: the VIP Shop offers, the purchase (coins, history, days), +10% experience on a
-- kill and in the client's exp display, exercise weapons 10% faster, +10 health / +20 mana every 3 seconds outside
-- protection zones, the VIP outfit and mounts, the house limit, !serverinfo, and that everything goes when VIP ends.
-- Run with deploy\tests\p2_vip.ps1 (2 bots; it takes the VIP days and coins away again afterwards).
local EXPECTED_PRICES = { 300, 850, 1600, 3000 } -- premium_time.lua (D12)

local function withEventScripts(fn)
	local before = {}
	for k in pairs(Player) do
		before[k] = true
	end
	local ok, err = pcall(function()
		dofile("data/events/scripts/player.lua")
		fn()
	end)
	for k in pairs(Player) do
		if not before[k] then
			Player[k] = nil
		end
	end
	if not ok then
		error(err, 0)
	end
end

local function setCoins(pl, amount)
	local transferable = pl:getTransferableCoins()
	if transferable > 0 then
		pl:removeTransferableCoins(transferable)
	end
	local current = pl:getTibiaCoins()
	if current > amount then
		pl:removeTibiaCoins(current - amount)
	elseif current < amount then
		pl:addTibiaCoins(amount - current)
	end
end

local function hasRegen(pl)
	return pl:getCondition(CONDITION_REGENERATION, CONDITIONID_DEFAULT, VipPerks.regenSubId) ~= nil
end

-- a free (walkable, empty, no house) tile near `pos` that is (pz = true) or is not a protection zone
local function findTile(pos, pz)
	for radius = 1, 12 do
		for dx = -radius, radius do
			for dy = -radius, radius do
				local tile = Tile(Position(pos.x + dx, pos.y + dy, pos.z))
				if tile and tile:getGround() and not tile:getHouse() and tile:hasFlag(TILESTATE_PROTECTIONZONE) == pz and not tile:hasProperty(CONST_PROP_BLOCKSOLID) and not tile:getTopCreature() and #tile:getItems() == 0 then
					return tile:getPosition()
				end
			end
		end
	end
end

return function(t)
	local a, b = Player("Bot Tester 1"), Player("Bot Tester 2")
	if not t.check(a ~= nil and b ~= nil, "Bot Tester 1 and 2 are online") then
		return t.done()
	end
	-- LunarisOT VIP, not Canary's (which would count the free premium days as VIP)
	t.check(not configManager.getBoolean(configKeys.VIP_SYSTEM_ENABLED) and configManager.getNumber(configKeys.VIP_BONUS_EXP) == 0, "Canary's own VIP is off (vipSystemEnabled false, vipBonusExp 0)")
	t.check(VipPerks and VipPerks.enabled and VipPerks.expPercent == 10, "LunarisOT VIP is on: +10% experience")
	t.check(TibiaOTHouseUpkeep and TibiaOTHouseUpkeep.VIP_INACTIVITY_DAYS == 10, "VIP keeps a house for 10 days offline (house upkeep)")
	local columnId = db.storeQuery("SHOW COLUMNS FROM `accounts` LIKE 'vip_until'")
	t.check(columnId ~= false and columnId ~= nil, "accounts.vip_until exists")
	if columnId then
		Result.free(columnId)
	end

	-- free premium: every account is kept at a year of premium days, so the client shows a year (not "1 day")
	t.check(a:isPremium() and b:isPremium(), "both bots are premium (freePremium)")
	t.check(a:getPremiumDays() >= VipPerks.freePremiumDays - 1 and b:getPremiumDays() >= VipPerks.freePremiumDays - 1, string.format("login kept the accounts at a year of premium (%d and %d days)", a:getPremiumDays(), b:getPremiumDays()))
	t.check(not a:isVip() and not b:isVip(), "premium days do not make them VIP")

	-- the store: VIP Shop with four offers
	local category = GameStore.getCategoryByName("VIP Shop")
	if t.check(category ~= nil and #category.offers == 4, "the store has a VIP Shop with 4 offers") then
		for i, offer in ipairs(category.offers) do
			local days = ({ 30, 90, 180, 360 })[i]
			t.check(offer.name == days .. " Days of VIP" and offer.price == EXPECTED_PRICES[i] and offer.validUntil == days, string.format("%s: %d coins", offer.name, offer.price))
		end
		local d = category.offers[1].description
		t.check(d:find("10%% more experience") and d:find("10%% faster") and d:find("%+10 health and %+20 mana") and d:find("10 days offline") and d:find("Celestial Avenger") and d:find("Pegasus"), "the VIP description lists the perks")
	end

	-- clean start for Bot Tester 2 (an earlier run may have left the cosmetics)
	for _, lookType in ipairs(VipPerks.outfits) do
		b:removeOutfit(lookType)
	end
	for _, mount in ipairs(VipPerks.mounts) do
		b:removeMount(mount)
	end
	t.check(not hasRegen(a) and not hasRegen(b), "no VIP regeneration without VIP")

	-- buy 30 days of VIP through the real purchase code
	local offer = category and category.offers[1]
	if not offer then
		return t.done()
	end
	setCoins(b, offer.price + 50)
	b:kv():set(GameStore.Kv.purchaseCooldown, 0)
	parseBuyStoreOffer(b:getId(), {
		getU32 = function()
			return offer.id
		end,
		getByte = function()
			return 0
		end,
	})
	t.check(b:getTibiaCoins() + b:getTransferableCoins() == 50, "30 Days of VIP took " .. offer.price .. " coins")
	t.check(b:isVip() and b:getVipDays() == 30 and not a:isVip(), "Bot Tester 2 is VIP for 30 days (" .. b:getVipDays() .. "), Bot Tester 1 is not")
	local rowId = db.storeQuery("SELECT `vip_until` FROM `accounts` WHERE `id` = " .. b:getAccountId())
	local saved = rowId and Result.getNumber(rowId, "vip_until") or 0
	if rowId then
		Result.free(rowId)
	end
	t.check(math.abs(saved - (os.time() + 30 * 86400)) <= 5, "the VIP time is saved on the account (the website reads it)")
	t.check(b:getPremiumDays() >= VipPerks.freePremiumDays - 1, "buying VIP leaves the premium days alone (" .. b:getPremiumDays() .. ")")
	t.check(not b:getDescription(1):find("VIP"), "the engine's own description has no VIP line (Canary's VIP is off)")
	local male = b:getSex() == PLAYERSEX_MALE
	t.check(b:hasOutfit(male and VipPerks.outfits[1] or VipPerks.outfits[2], 3), "VIP gives the Celestial Avenger outfit with both addons")
	local mounts = 0
	for _, mount in ipairs(VipPerks.mounts) do
		mounts = mounts + (b:hasMount(mount) and 1 or 0)
	end
	t.check(mounts == 3, "VIP gives the 3 Pegasus mounts (" .. mounts .. ")")
	t.check(hasRegen(b) and not hasRegen(a), "only the VIP has the VIP regeneration")

	-- the look text (the eventcallback adds it; Canary's own VIP line is off)
	local lookCallback = t.capture("data/scripts/eventcallbacks/player/on_look.lua")[1]
	local seen = {}
	local realSend = Player.sendTextMessage
	Player.sendTextMessage = function(pl, kind, text, ...)
		if kind == MESSAGE_LOOK then
			seen[#seen + 1] = text
			return true
		end
		return realSend(pl, kind, text, ...)
	end
	local okLook, errLook = pcall(function()
		lookCallback.playerOnLook(a, b, b:getPosition(), 1)
		lookCallback.playerOnLook(b, b, b:getPosition(), -1)
		lookCallback.playerOnLook(b, a, a:getPosition(), 1)
	end)
	Player.sendTextMessage = realSend
	local pronoun = b:getSex() == PLAYERSEX_FEMALE and "She is VIP." or "He is VIP."
	t.check(okLook and seen[1] and seen[1]:find(pronoun, 1, true) and seen[2] and seen[2]:find("You are VIP.", 1, true) and seen[3] and not seen[3]:find("VIP"), "look: others see '" .. pronoun .. "', the VIP sees 'You are VIP.', no VIP line for others (" .. tostring(errLook or seen[1]) .. ")")

	-- experience: the client display and a kill, each against the bot's own stage (the bots may differ in level)
	a:updateBaseXpGain()
	b:updateBaseXpGain()
	local stageA, stageB = a:getFinalBaseRateExperience(), b:getFinalBaseRateExperience()
	t.check(a:getBaseXpGain() == math.floor(stageA * 100 + 0.5) and b:getBaseXpGain() == math.floor(stageB * 110 + 0.5), string.format("client exp display: %d%% without VIP (stage x%s), %d%% with (stage x%s +10%%)", a:getBaseXpGain(), tostring(stageA), b:getBaseXpGain(), tostring(stageB)))
	local monsterName = Game.getBoostedCreature():lower() == "rat" and "cave rat" or "rat"
	local monster = Game.createMonster(monsterName, Position(32314, 32123, 7), false, true)
	if t.check(monster ~= nil, "created a " .. monsterName .. " to be the killed monster") then
		withEventScripts(function()
			local staminaA, staminaB = a:getStamina(), b:getStamina()
			local gotA = a:onGainExperience(monster, 100, 100)
			local gotB = b:onGainExperience(monster, 100, 100)
			a:setStamina(staminaA)
			b:setStamina(staminaB)
			local lowA = a:getLevel() <= 50 and configManager.getNumber(configKeys.LOW_LEVEL_BONUS_EXP) or 0
			local lowB = b:getLevel() <= 50 and configManager.getNumber(configKeys.LOW_LEVEL_BONUS_EXP) or 0
			local wantA = 100 * (1 + lowA / 100) * a:getFinalBonusStamina() * stageA
			local wantB = 110 * (1 + lowB / 100) * b:getFinalBonusStamina() * stageB
			t.check(math.abs(gotA - wantA) < 0.01 and math.abs(gotB - wantB) < 0.01, string.format("a kill: 100 raw exp gives %s without VIP (want %s) and %s with VIP (want %s, +10%%)", tostring(gotA), tostring(wantA), tostring(gotB), tostring(wantB)))
		end)
		monster:remove()
	end

	-- !serverinfo
	local infoB, infoA = TibiaOTServerInfoText(b), TibiaOTServerInfoText(a)
	local long = {}
	for line in (infoB .. "\n"):gmatch("(.-)\n") do
		if #line > TibiaOTServerInfo.MAX_LINE then
			long[#long + 1] = line
		end
	end
	t.check(infoB:find("\nVIP\n") and infoB:find("You: VIP, 30 days left") and infoA:find("You: no VIP") and infoB:find("%(VIP: 10 days%)"), "!serverinfo has the VIP section and each player's VIP time")
	t.check(#long == 0, "!serverinfo lines fit in 30 letters" .. (#long > 0 and (": " .. table.concat(long, " | ")) or ""))

	-- regeneration outside a protection zone: one tick of +10 health / +20 mana after 3 seconds
	local homeA, homeB = a:getPosition(), b:getPosition()
	local spotA, spotB = findTile(homeA, false), findTile(homeB, false)
	if spotB == spotA then
		spotB = findTile(Position(homeB.x + 3, homeB.y + 3, homeB.z), false)
	end
	if not t.check(spotA and spotB, "found two free tiles outside the protection zone") then
		return t.done()
	end
	a:teleportTo(spotA)
	b:teleportTo(spotB)
	for _, pl in ipairs({ a, b }) do
		pl:addHealth(-(pl:getHealth() - 20))
		pl:addMana(-pl:getMana())
	end
	local startA, startB = { a:getHealth(), a:getMana() }, { b:getHealth(), b:getMana() }
	t.after(3500, function(t)
		local pa, pb = Player("Bot Tester 1"), Player("Bot Tester 2")
		local healthA, manaA = pa:getHealth() - startA[1], pa:getMana() - startA[2]
		local healthB, manaB = pb:getHealth() - startB[1], pb:getMana() - startB[2]
		t.check(healthB - healthA >= 10 and manaB - manaA >= 20, string.format("3.5 s outside the protection zone: VIP +%d health +%d mana, without VIP +%d +%d", healthB, manaB, healthA, manaA))
		pa:teleportTo(homeA)
		pb:teleportTo(homeB)
		pa:addHealth(pa:getMaxHealth())
		pb:addHealth(pb:getMaxHealth())

		-- exercise weapons: the delay between two hits (the real training script; addEvent is watched)
		local captured = t.capture("data/scripts/actions/items/exercise_training_weapons.lua")
		local useWeapon = captured[1].onUse
		local dummyId
		for id, rate in pairs(Game.getDummies()) do
			if rate == 100 then
				dummyId = id
				break
			end
		end
		local delays = { [pa:getId()] = {}, [pb:getId()] = {} }
		local realAddEvent = addEvent
		addEvent = function(fn, delay, first, ...)
			if delays[first] then
				table.insert(delays[first], delay)
			end
			return realAddEvent(fn, delay, first, ...)
		end
		local created = {}
		for _, pl in ipairs({ pa, pb }) do
			local dummyPos = findTile(pl:getPosition(), true)
			local dummy = dummyId and dummyPos and Game.createItem(dummyId, 1, dummyPos)
			local weapon = pl:addItem(28555, 1) -- exercise bow (can be used from a distance)
			if weapon then
				weapon:setAttribute(ITEM_ATTRIBUTE_CHARGES, 500)
			end
			created[#created + 1] = dummy
			created[#created + 1] = weapon
			if dummy and weapon then
				pl:kv():scoped("exhaustion"):remove("training-exhaustion")
				useWeapon(pl, weapon, weapon:getPosition(), dummy, dummyPos, false)
			end
		end
		t.after(800, function(t)
			addEvent = realAddEvent
			local p1, p2 = Player("Bot Tester 1"), Player("Bot Tester 2")
			for _, pl in ipairs({ p1, p2 }) do
				local training = _G.OnExerciseTraining[pl:getId()]
				if training then
					stopEvent(training.event)
					_G.OnExerciseTraining[pl:getId()] = nil
				end
				pl:setTraining(false)
			end
			for _, thing in ipairs(created) do
				if thing and thing:isItem() then
					thing:remove()
				end
			end
			local d1, d2 = delays[p1:getId()][2], delays[p2:getId()][2]
			local base = p1:getVocation():getBaseAttackSpeed() / configManager.getFloat(configKeys.RATE_EXERCISE_TRAINING_SPEED)
			local ok = d1 and d2 and math.abs(d1 - base) < 1 and math.abs(d2 - base / 1.1) < 1
			t.check(ok, string.format("exercise: next hit after %s ms without VIP, %s ms with VIP (base %s ms, VIP 10%% faster)", tostring(d1), tostring(d2), tostring(base)))

			-- VIP ends: the days run out, then the login check takes the perks away
			p2:setVipUntil(os.time() - 1)
			t.check(not p2:isVip() and p2:isPremium(), "after the VIP time ends Bot Tester 2 is not VIP (still premium)")
			p2:checkVipOnLogin() -- what the next login does
			t.check(not hasRegen(p2), "VIP regeneration removed")
			t.check(not p2:hasOutfit(VipPerks.outfits[1]) and not p2:hasOutfit(VipPerks.outfits[2]), "VIP outfit removed")
			local left = 0
			for _, mount in ipairs(VipPerks.mounts) do
				left = left + (p2:hasMount(mount) and 1 or 0)
			end
			t.check(left == 0, "VIP mounts removed")
			t.check(not p2:kv():scoped("account"):get("vip-system"), "the VIP flag is cleared (the next VIP purchase gives everything again)")
			setCoins(p2, 0)
			t.done()
		end)
	end)
end
