-- The Store's names follow the website's rules (owner, 2026-10-04, D77; data/libs/gamestore/name_check.lua): the
-- Character Name Change refuses what the website's Create Character refuses, in its words (staff-like names only for
-- staff accounts, vulgar names for nobody), hireling names get the same staff and vulgar rules, and a name a character
-- leaves stays reserved (90 days for other characters, for good after a namelock). With "Bot Tester 10":
--   1. the checks' answers as the Store asks them (GameStore.canChangeToName, canUseHirelingName), a staff account too;
--   2. a taken name: the website's words (the Store's own purchase function, which raises the message);
--   3. real purchases (parseBuyStoreOffer, fed a stub of the client's buy message, as p2_store does): refused names
--      take no coins and change nothing; then a fine name renames the bot, takes the price, and reserves its old name.
-- The renamed bot is logged out by the rename. Run with deploy\tests\p2_name_rules_store.ps1 (it resets the bot first,
-- and afterwards renames it back and removes the reserved names this test made).
local BOT = "Bot Tester 10"
local NEW_NAME = "Zorvald Meriton"
local STAFF = "This name looks like a staff name (GM, CM, God, Admin, Support ...). Please pick another one."
local NOT_ALLOWED = "This name isn't allowed. Please pick another one."
local RESERVED = "Another character used this name until recently. Please pick another one."
local TAKEN = "A character with this name already exists. Please pick another one."

return function(t)
	local p = Player(BOT)
	if not t.check(p ~= nil, BOT .. " is online") then
		return t.done()
	end
	p:teleportTo(p:getTown():getTemplePosition())
	local guid = p:getGuid()
	local staffAccount = {
		getAccountType = function()
			return ACCOUNT_TYPE_GOD
		end,
		getGuid = function()
			return 0
		end,
	}

	-- 1. the checks' answers --------------------------------------------------------------------------------------------
	local function says(name, player)
		local result = GameStore.canChangeToName(name, player)
		return result.ability and "ok" or result.reason
	end
	local function hireling(name, player)
		local result = GameStore.canUseHirelingName(name, player)
		return result.ability and "ok" or result.reason
	end
	local wrong = {}
	local function expect(answer, name, want)
		if answer ~= want then
			wrong[#wrong + 1] = string.format("'%s': %s", name, answer)
		end
	end
	for _, case in ipairs({
		-- staff look-alikes and vulgar tricks (the website's NameFilter, through name_rules.lua)
		{ "Gm Bob", STAFF }, { "Lunaris Support", STAFF }, { "Adrnin", STAFF }, { "Lunarls", STAFF }, { "Lunarisot", STAFF },
		{ "Fvck", NOT_ALLOWED }, { "Shlt Head", NOT_ALLOWED }, { "Gold Seller", NOT_ALLOWED }, { "Pol Pot", NOT_ALLOWED },
		-- what Canary's old znote list refused, and the website allows
		{ "Bassett", "ok" }, { "Essex", "ok" }, { "Godric", "ok" }, { "Sextant", "ok" }, { "Admiral", "ok" },
		-- Create Character's other rules, in its words
		{ "Ab", "The name needs 3 to 29 characters." }, { "Bob2", "Use only the letters A-Z and spaces." },
		{ "Bob Two Three Four", "A name can have at most 3 words." }, { "Bob A", "Each word of the name needs at least two letters." },
		{ "Bob Brr", "Each word of the name needs a vowel (a, e, i, o or u)." }, { "Noob Slayer", NOT_ALLOWED },
		{ "Demon", "This is a monster's name. Please pick another one." }, { "Exura Vita", "This is a spell's name. Please pick another one." },
	}) do
		expect(says(case[1], p), case[1], case[2])
	end
	t.check(#wrong == 0, "Character Name Change: the website's answer for staff look-alikes, vulgar tricks, Canary's old false refusals and Create Character's other rules" .. (#wrong > 0 and (": " .. table.concat(wrong, "; ")) or ""))

	-- an NPC's name as a whole word (the first of these NPCs the world has)
	local npcName
	for _, name in ipairs({ "Sam", "Frodo", "Benjamin", "Oswald", "Gorn", "Muriel", "Tom", "Cipfried", "Norma", "Rachel" }) do
		if Npc(name) then
			npcName = name
			break
		end
	end
	t.check(npcName ~= nil and says(npcName .. " Ardent", p) == "This name contains an NPC's name. Please pick another one.",
		"an NPC's name inside the name is refused (" .. tostring(npcName) .. " Ardent)")

	-- staff accounts may take staff-like names, never vulgar ones
	wrong = {}
	expect(says("Gm Bob", staffAccount), "Gm Bob (staff)", "ok")
	expect(says("Admin Helper", staffAccount), "Admin Helper (staff)", "ok")
	expect(says("Fvck", staffAccount), "Fvck (staff)", NOT_ALLOWED)
	expect(hireling("Gm Helper", staffAccount), "hireling Gm Helper (staff)", "ok")
	t.check(#wrong == 0, "a staff account may take a staff-like name (\"Gm Bob\", \"Admin Helper\"), not a vulgar one" .. (#wrong > 0 and (": " .. table.concat(wrong, "; ")) or ""))

	-- hireling names: their own shape, the same staff and vulgar rules
	wrong = {}
	for _, case in ipairs({
		{ "Gm Helper", STAFF }, { "Fvck", NOT_ALLOWED }, { "Lunaris Maid", STAFF }, { "Storehelper", "ok" }, { "Godric", "ok" },
		{ "Ab", "A hireling's name needs 3 to 18 characters." }, { "Bob Bob Bob", "A hireling's name can have at most 2 words." },
		{ " Bob", "A hireling's name can't start with a space." }, { "Bob2", "Use only the letters A-Z and spaces." },
	}) do
		expect(hireling(case[1], p), "hireling " .. case[1], case[2])
	end
	t.check(#wrong == 0, "hireling names: the staff and vulgar rules, their own shape (3-18 characters, letters, at most one space)" .. (#wrong > 0 and (": " .. table.concat(wrong, "; ")) or ""))

	-- reserved names (rows of a test name, removed again)
	local reservedName = "Zelquorin Vastrel"
	local function reserveAs(reason, playerId, secondsAgo)
		db.query("DELETE FROM `lunaris_old_names` WHERE `name` = " .. db.escapeString(reservedName))
		db.query(string.format("INSERT INTO `lunaris_old_names` (`name`, `player_id`, `reason`, `changed_at`) VALUES (%s, %d, %s, %d)", db.escapeString(reservedName), playerId, db.escapeString(reason), os.time() - secondsAgo))
	end
	local free = says(reservedName, p)
	reserveAs("rename", 0, 3600)
	local recent = says(reservedName, p)
	reserveAs("rename", guid, 3600)
	local own = says(reservedName, p)
	reserveAs("rename", 0, 91 * 24 * 3600)
	local old = says(reservedName, p)
	reserveAs("namelock", guid, 200 * 24 * 3600)
	local locked = says(reservedName, p)
	db.query("DELETE FROM `lunaris_old_names` WHERE `name` = " .. db.escapeString(reservedName))
	t.check(free == "ok" and recent == RESERVED and own == "ok" and old == "ok" and locked == NOT_ALLOWED,
		string.format("reserved names: another character's for 90 days (%s), the character's own old name free (%s), after 91 days free (%s), a locked one for good (%s)", recent, own, old, locked))

	-- 2. a taken name: the Store's purchase function raises the website's words ------------------------------------------
	local offer
	for _, category in ipairs(GameStore.Categories) do
		for _, o in ipairs(category.offers or {}) do
			if o.type == GameStore.OfferTypes.OFFER_TYPE_NAMECHANGE then
				offer = o
			end
		end
	end
	if not t.check(offer ~= nil, "the Store sells a Character Name Change") then
		return t.done()
	end
	local taken
	local resultId = db.storeQuery("SELECT `name` FROM `players` WHERE `name` REGEXP '^[A-Z][a-z]+( [A-Z][a-z]+)?$' AND `id` <> " .. guid .. " ORDER BY `id` LIMIT 40")
	if resultId then
		repeat
			local name = Result.getString(resultId, "name")
			if not taken and says(name, p) == "ok" then
				taken = name
			end
		until not Result.next(resultId)
		Result.free(resultId)
	end
	if taken then
		local ok, err = pcall(GameStore.processNameChangePurchase, p, offer, GameStore.ClientOfferTypes.CLIENT_STORE_OFFER_NAMECHANGE, taken:lower())
		t.check(not ok and type(err) == "table" and err.message == TAKEN and p:getName() == BOT, "a taken name (" .. taken .. "): \"" .. TAKEN .. "\"")
	else
		t.log("no existing character with a name the rules allow: the taken-name message is checked by p2_store's run instead")
	end

	-- 3. real purchases ---------------------------------------------------------------------------------------------------
	local function stubMsg(values)
		local i = 0
		local function nextValue()
			i = i + 1
			return values[i]
		end
		return { getU32 = nextValue, getByte = nextValue, getU16 = nextValue, getString = nextValue }
	end
	local function coins(pl)
		return pl:getTibiaCoins() + pl:getTransferableCoins()
	end
	local function buy(pl, o, productType, extra)
		pl:kv():set(GameStore.Kv.purchaseCooldown, 0)
		local values = { o.id, productType or 0 }
		for _, v in ipairs(extra or {}) do
			values[#values + 1] = v
		end
		local before = coins(pl)
		parseBuyStoreOffer(pl:getId(), stubMsg(values))
		return before - coins(pl)
	end
	if p:getTibiaCoins() < 1000 then
		p:addTibiaCoins(1000 - p:getTibiaCoins())
	end
	local refusedTook = 0
	for _, bad in ipairs({ "gm bob", "fvck", "lunaris support", "noob slayer" }) do
		refusedTook = refusedTook + buy(p, offer, GameStore.ClientOfferTypes.CLIENT_STORE_OFFER_NAMECHANGE, { bad })
	end
	t.check(refusedTook == 0 and p:getName() == BOT, "refused names bought nothing: no coins taken (" .. refusedTook .. "), the name unchanged")

	local hirelingOffer, hirelingNameOffer
	for _, category in ipairs(GameStore.Categories) do
		for _, o in ipairs(category.offers or {}) do
			if o.type == GameStore.OfferTypes.OFFER_TYPE_HIRELING then
				hirelingOffer = o
			elseif o.type == GameStore.OfferTypes.OFFER_TYPE_HIRELING_NAMECHANGE then
				hirelingNameOffer = o
			end
		end
	end
	local hirelings = p:getHirelingsCount()
	local tookHireling = hirelingOffer and buy(p, hirelingOffer, GameStore.ClientOfferTypes.CLIENT_STORE_OFFER_HIRELING, { "Gm Helper", 1 }) or -1
	local tookHirelingName = hirelingNameOffer and buy(p, hirelingNameOffer, GameStore.ClientOfferTypes.CLIENT_STORE_OFFER_NAMECHANGE, { "Fvck" }) or -1
	t.check(tookHireling == 0 and tookHirelingName == 0 and p:getHirelingsCount() == hirelings,
		string.format("a hireling named \"Gm Helper\" and a hireling rename to \"Fvck\" are refused: coins taken %d and %d, hirelings %d", tookHireling, tookHirelingName, p:getHirelingsCount()))

	-- a fine name: renamed, the price taken, the old name reserved (the rename logs the bot out)
	local took = buy(p, offer, GameStore.ClientOfferTypes.CLIENT_STORE_OFFER_NAMECHANGE, { NEW_NAME:lower() })
	t.after(3000, function(t)
		local name, reason = "?", "none"
		local id = db.storeQuery("SELECT `name` FROM `players` WHERE `id` = " .. guid)
		if id then
			name = Result.getString(id, "name")
			Result.free(id)
		end
		id = db.storeQuery("SELECT `reason` FROM `lunaris_old_names` WHERE `name` = " .. db.escapeString(BOT) .. " AND `player_id` = " .. guid .. " ORDER BY `id` DESC LIMIT 1")
		if id then
			reason = Result.getString(id, "reason")
			Result.free(id)
		end
		t.check(took == offer.price and name == NEW_NAME and not Player(BOT), string.format("Character Name Change to \"%s\": took %d coins (price %d), renamed, logged out", NEW_NAME, took, offer.price))
		t.check(reason == "rename" and GameStore.reservedNameReason(BOT, 0) == "rename" and GameStore.reservedNameReason(BOT, guid) == nil,
			"the old name \"" .. BOT .. "\" is reserved (" .. reason .. ") for other characters, not for the character itself")
		t.done()
	end)
end
