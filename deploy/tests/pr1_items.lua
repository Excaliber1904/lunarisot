-- The Phase Regalia: the 26 items (deploy/quests/phase-regalia.md 6 and 13; test pr1_items of 13). Proves, on the
-- loaded server: S2's ids (deploy/content-research/phase-regalia/ids.json) are the library's (PhaseRegalia.ITEM_IDS)
-- and every piece maps back to its library entry; each item type's name, article, slot, weapon type, ammunition, range,
-- attack, defense, hit chance, element, weight, level 300 and vocation (as Canary read items.xml), imbuement slots and
-- the perk text; every other number (armor, mantra, skills, magic levels, protections) as the Look shows it to players
-- (Item:getDescription, the engine's own text), with the forge classification 4 read from the appearances (the Market
-- row has no Lua getter: pr9_trade sells a piece; the owner's R12 takes the server's rows off until the client check); the Look lines through the real on_look callback (a
-- found piece's "Found by ...", a gamemaster's "Given by a gamemaster.", a Market piece without either); no NPC buys or
-- sells them; and the server's startup log has no warning or error about them. The expected numbers below are the
-- research file's section 5.1 typed again (not read from the generator), so a wrong generator fails here.
-- No bot needed (run.ps1 -Seconds 20 pr1_items).
local PR = PhaseRegalia

-- name -> { id, article, slot, vocation text, imbuement slots, weight, the Look's numbers, extra item type checks }
local SPEC = {
	["zenith helm"] = { 64000, "a", "head", "knights", 2, 2400, { "Arm:11", "sword fighting +2", "axe fighting +2", "club fighting +2", "protection physical +5%, ice +6%" } },
	["zenith plate"] = { 64001, "a", "armor", "knights", 2, 18800, { "Arm:19", "sword fighting +3", "axe fighting +3", "club fighting +3", "protection physical +10%, ice +3%" } },
	["zenith greaves"] = { 64002, "", "legs", "knights", 0, 3600, { "Arm:11", "sword fighting +3", "axe fighting +3", "club fighting +3", "protection physical +8%, death +6%" } },
	["ascendant coif"] = { 64003, "an", "head", "paladins", 2, 3600, { "Arm:10", "distance fighting +2", "protection physical +4%, death +6%" } },
	["ascendant mail"] = { 64004, "an", "armor", "paladins", 2, 13500, { "Arm:18", "distance fighting +4", "protection physical +3%, ice +8%" } },
	["ascendant leggings"] = { 64005, "", "legs", "paladins", 0, 3600, { "Arm:11", "distance fighting +3", "protection physical +7%, death +7%" } },
	["moonless cowl"] = { 64006, "a", "head", "sorcerers", 2, 1600, { "Arm:8", "magic level +2", "protection physical +3%, death +6%" } },
	["moonless robe"] = { 64007, "a", "armor", "sorcerers", 2, 4300, { "Arm:16", "magic level +3", "death magic level +1", "protection physical +3%, ice +6%" } },
	["moonless leggings"] = { 64008, "", "legs", "sorcerers", 0, 3000, { "Arm:9", "magic level +2", "death magic level +1", "protection physical +2%, death +6%" } },
	["waning circlet"] = { 64009, "a", "head", "druids", 2, 1500, { "Arm:8", "magic level +2", "healing magic level +1", "protection physical +2%, ice +6%" } },
	["waning mantle"] = { 64010, "a", "armor", "druids", 2, 3800, { "Arm:16", "magic level +4", "protection physical +3%, death +6%" } },
	["waning sarong"] = { 64011, "a", "legs", "druids", 0, 3500, { "Arm:9", "magic level +2", "ice magic level +1", "protection physical +2%, ice +6%" } },
	["meridian mengu"] = { 64012, "a", "head", "monks", 2, 1900, { "Arm:6", "Mantra:11", "fist fighting +2", "magic level +1", "protection physical +3%, ice +6%" } },
	["meridian tanko"] = { 64013, "a", "armor", "monks", 2, 2900, { "Arm:10", "Mantra:17", "fist fighting +4", "magic level +1", "protection physical +3%, death +7%" } },
	["meridian hakama"] = { 64014, "a", "legs", "monks", 0, 3300, { "Arm:6", "Mantra:9", "fist fighting +3", "magic level +1", "protection physical +3%, ice +5%" } },
	["zenith blade"] = { 64015, "a", "one", "knights", 2, 6400, { "Atk:8 physical + 44 ice", "Def:32 +3", "sword fighting +3" }, { weapon = WEAPON_SWORD, attack = 8, defense = 32, extra = 3, element = { COMBAT_ICEDAMAGE, 44 } } },
	["zenith longsword"] = { 64016, "a", "two", "knights", 2, 8600, { "Atk:10 physical + 47 holy", "Def:34", "sword fighting +4" }, { weapon = WEAPON_SWORD, attack = 10, defense = 34, extra = 0, element = { COMBAT_HOLYDAMAGE, 47 } } },
	["zenith hatchet"] = { 64017, "a", "one", "knights", 2, 6700, { "Atk:8 physical + 44 death", "Def:32 +3", "axe fighting +3" }, { weapon = WEAPON_AXE, attack = 8, defense = 32, extra = 3, element = { COMBAT_DEATHDAMAGE, 44 } } },
	["zenith greataxe"] = { 64018, "a", "two", "knights", 2, 8500, { "Atk:10 physical + 47 ice", "Def:34", "axe fighting +4" }, { weapon = WEAPON_AXE, attack = 10, defense = 34, extra = 0, element = { COMBAT_ICEDAMAGE, 47 } } },
	["zenith mace"] = { 64019, "a", "one", "knights", 2, 6500, { "Atk:8 physical + 44 holy", "Def:33 +3", "club fighting +3" }, { weapon = WEAPON_CLUB, attack = 8, defense = 33, extra = 3, element = { COMBAT_HOLYDAMAGE, 44 } } },
	["zenith warhammer"] = { 64020, "a", "two", "knights", 2, 8600, { "Atk:10 physical + 47 death", "Def:34", "club fighting +4" }, { weapon = WEAPON_CLUB, attack = 10, defense = 34, extra = 0, element = { COMBAT_DEATHDAMAGE, 47 } } },
	["ascendant bow"] = { 64021, "an", "two", "paladins", 3, 5600, { "Range: 6, Atk +8, Hit% +5", "distance fighting +2", "protection ice +6%" }, { weapon = WEAPON_DISTANCE, attack = 8, hit = 5, range = 6, ammo = AMMO_ARROW } },
	["ascendant crossbow"] = { 64022, "an", "two", "paladins", 3, 10200, { "Range: 6, Atk +9, Hit% +6", "distance fighting +2", "protection death +5%" }, { weapon = WEAPON_DISTANCE, attack = 9, hit = 6, range = 6, ammo = AMMO_BOLT } },
	["moonless wand"] = { 64023, "a", "one", "sorcerers", 2, 2400, { "magic level +3", "death magic level +1", "protection death +8%" }, { weapon = WEAPON_WAND, range = 6 } },
	["waning rod"] = { 64024, "a", "one", "druids", 2, 2200, { "magic level +3", "ice magic level +1", "protection ice +8%" }, { weapon = WEAPON_WAND, range = 6 } },
	["meridian claws"] = { 64025, "", "two", "monks", 2, 8400, { "Atk:46", "Def:21", "fist fighting +4", "Elemental Bond: Physical." }, { weapon = WEAPON_FIST, attack = 46, defense = 21, extra = 0, bond = COMBAT_PHYSICALDAMAGE } },
}

local SLOT_BITS = { head = SLOTP_HEAD, armor = SLOTP_ARMOR, legs = SLOTP_LEGS }

-- the perks' names as the Look shows them (the generator writes each one's whole line; regalia-items.php --check
-- compares every text with its spec) and the weapons' shared lines in full (our lines; the owner confirms them)
local PERK_NAMES = {
	moonfall = "Moonfall", lastLight = "Last Light", moonward = "Moonward", risingFocus = "Rising Focus", huntersCalm = "Hunter's Calm",
	endlessQuiver = "Endless Quiver", finalDark = "Final Dark", starlessVeil = "Starless Veil", deepReserve = "Deep Reserve",
	ebbTide = "Ebb Tide", recedingWounds = "Receding Wounds", lowTide = "Low Tide", balanceOfLight = "Balance of Light",
	stillWater = "Still Water", tidalStep = "Tidal Step", moonsRhythm = "Moon's Rhythm", longLight = "Long Light",
	shadowmark = "Shadowmark", undertow = "Undertow", twinMoons = "Twin Moons",
}
local PERK_TEXT = {
	moonsRhythm = "Moon's Rhythm: every 5th weapon attack on the same creature deals 20% more damage (30% under the full moon).",
	longLight = "Long Light: your shots at creatures 5 or more squares away deal 5% more damage (7.5% under the full moon).",
}

local function readFile(path)
	local file = io.open(path, "r")
	if not file then
		return nil
	end
	local text = file:read("*a")
	file:close()
	return text
end

return function(t)
	local god = t.player
	local bag = Game.createItem(2853, 1) -- outside the world: the test's pieces live in it and go with it
	local realSend = rawget(Player, "sendTextMessage")
	local sendFn = Player.sendTextMessage -- (the method itself: the wrapper calls it, never Player.sendTextMessage, which is the wrapper)
	local ok, err = pcall(function()
		t.check(bag ~= nil and bag:isContainer(), "a bag outside the world for the test's pieces")

		-- S2's ids are the library's
		-- (only the top level: the "proficiency" block below it names the weapons again with their trees)
		local json = (readFile(os.getenv("TIBIAOT_TEST_DIR") .. "/../content-research/phase-regalia/ids.json") or ""):match("^(.-)\"proficiency\"") or ""
		local fromJson, n = {}, 0
		for name, id in json:gmatch('"([a-z ]+)":%s*(%d+)') do
			if PR.BY_NAME[name] then
				fromJson[name] = tonumber(id)
				n = n + 1
			end
		end
		local same, mapped = 0, 0
		for _, piece in ipairs(PR.PIECE_LIST) do
			if fromJson[piece.name] ~= nil and fromJson[piece.name] == PR.ITEM_IDS[piece.name] and piece.id == fromJson[piece.name] then
				same = same + 1
			end
			if piece.id and PR.PIECES[piece.id] == piece then
				mapped = mapped + 1
			end
		end
		t.check(n == 26 and same == 26, string.format("ids.json names 26 pieces and PhaseRegalia.ITEM_IDS has the same 26 ids (%d of %d)", same, n))
		t.check(mapped == 26, "every id leads back to its piece in the library (" .. mapped .. " of 26)")

		local pieceCount, typeFails, lookFails = 0, {}, {}
		for _, piece in ipairs(PR.PIECE_LIST) do
			local spec = SPEC[piece.name]
			pieceCount = pieceCount + 1
			local id, article, slot, vocText, imbue, weight, look, w = spec[1], spec[2], spec[3], spec[4], spec[5], spec[6], spec[7], spec[8]
			local it = ItemType(id)
			local bad = {}
			local function want(cond, what)
				if not cond then
					bad[#bad + 1] = what
				end
			end
			want(it:getId() == id, "id")
			want(it:getName() == piece.name, "name " .. tostring(it:getName()))
			want(it:getArticle() == article, "article " .. tostring(it:getArticle()))
			want(it:isPickupable() and it:isMovable() and not it:isStackable() and not it:isContainer(), "pickupable, movable, not stackable")
			want(it:getWeight() == weight, "weight " .. tostring(it:getWeight()))
			want(it:getRequiredLevel() == PR.LEVEL, "level " .. tostring(it:getRequiredLevel()))
			want(it:getVocationString() == vocText, "vocations \"" .. tostring(it:getVocationString()) .. "\"")
			want(it:getImbuementSlot() == imbue, "imbuement slots " .. tostring(it:getImbuementSlot()))
			-- (ItemType:getDescription is the whole Look without an item: the perk's line is its last line)
			local perkLine = PERK_TEXT[piece.perk] or ((PERK_NAMES[piece.perk] or "?") .. ":")
			local description = it:getDescription()
			want(description:find("\n" .. perkLine, 1, true) ~= nil, "the perk's line (" .. perkLine .. ")")
			local slotBits = it:getSlotPosition()
			if SLOT_BITS[slot] then
				want(bit.band(slotBits, SLOT_BITS[slot]) ~= 0 and piece.kind == "armor" and piece.slot == ({ head = CONST_SLOT_HEAD, armor = CONST_SLOT_ARMOR, legs = CONST_SLOT_LEGS })[slot], "slot " .. slot .. " (" .. slotBits .. ")")
				want(it:getWeaponType() == WEAPON_NONE and it:getArmor() > 0, "no weapon, armor")
			else
				want(piece.kind == "weapon" and bit.band(slotBits, bit.bor(SLOTP_LEFT, SLOTP_RIGHT)) ~= 0, "a hand weapon (" .. slotBits .. ")")
				want((bit.band(slotBits, SLOTP_TWO_HAND) ~= 0) == (slot == "two"), (slot == "two" and "two-handed" or "one-handed") .. " (" .. slotBits .. ")")
				want(it:getWeaponType() == w.weapon, "weapon type " .. tostring(it:getWeaponType()))
				if w.attack then
					want(it:getAttack() == w.attack, "attack " .. tostring(it:getAttack()))
				end
				if w.defense then
					want(it:getDefense() == w.defense and it:getExtraDefense() == w.extra, string.format("defense %s +%s", tostring(it:getDefense()), tostring(it:getExtraDefense())))
				end
				if w.element then
					want(it:getElementType() == w.element[1] and it:getElementDamage() == w.element[2], string.format("element %s %s", tostring(it:getElementType()), tostring(it:getElementDamage())))
				end
				if w.hit then
					want(it:getHitChance() == w.hit, "hit chance " .. tostring(it:getHitChance()))
				end
				if w.range then
					want(it:getShootRange() == w.range, "range " .. tostring(it:getShootRange()))
				end
				if w.ammo then
					want(it:getAmmoType() == w.ammo, "ammunition " .. tostring(it:getAmmoType()))
				end
				-- a monk's weapon gives its spells its element (combat.cpp, getCombatDamage): every 15.11 fist weapon has one
				if w.bond then
					want(it:getElementalBond() == w.bond, "elemental bond " .. tostring(it:getElementalBond()))
				end
			end
			if #bad > 0 then
				typeFails[#typeFails + 1] = piece.name .. ": " .. table.concat(bad, ", ")
			end

			-- the Look (the engine's own text, what the client shows)
			local item = Game.createItem(id, 1) -- (outside the world, removed below: a bag holds only 8)
			local text = item and item:getDescription(1) or ""
			if pieceCount <= 2 or piece.name == "ascendant bow" or piece.name == "moonless wand" or piece.name == "meridian tanko" then
				t.log(piece.name .. ": " .. text:gsub("\n", " | "))
			end
			local missing = {}
			local expected = {}
			for _, part in ipairs(look) do
				expected[#expected + 1] = part
			end
			expected[#expected + 1] = string.format("It can only be wielded properly by %s of level 300 or higher.", vocText)
			expected[#expected + 1] = "Classification: 4 Tier: 0."
			expected[#expected + 1] = "\n" .. perkLine
			expected[#expected + 1] = string.format("It weighs %.2f oz.", weight / 100)
			if imbue > 0 then
				local slots = {}
				for i = 1, imbue do
					slots[i] = "Empty Slot"
				end
				expected[#expected + 1] = "Imbuements: (" .. table.concat(slots, ", ") .. ")."
			end
			for _, part in ipairs(expected) do
				if not text:find(part, 1, true) then
					missing[#missing + 1] = "\"" .. part .. "\""
				end
			end
			if imbue == 0 and text:find("Imbuements:", 1, true) then
				missing[#missing + 1] = "no imbuement slots"
			end
			if not (item and item:getClassification() == 4 and item:getTier() == 0) then
				missing[#missing + 1] = "classification 4 tier 0 (" .. tostring(item and item:getClassification()) .. ")"
			end
			if #missing > 0 then
				lookFails[#lookFails + 1] = piece.name .. ": " .. table.concat(missing, ", ")
			end
			if item then
				item:remove()
			end
		end
		t.check(#typeFails == 0, "the 26 item types as Canary read items.xml (name, article, slot, weapon, numbers, level 300, vocation, imbuement slots, perk text)" .. (#typeFails > 0 and (": " .. table.concat(typeFails, "; ")) or ""))
		t.check(#lookFails == 0, "the 26 Looks show every number, the level and vocation, the imbuement slots, Classification 4 Tier 0, the perk and the weight" .. (#lookFails > 0 and (": " .. table.concat(lookFails, "; ")) or ""))

		-- the Look lines through the real on_look callback (an EventCallback captured, called as the engine calls it)
		local captured = t.capture("data/scripts/eventcallbacks/player/on_look.lua")
		local onLook = captured[1] and rawget(captured[1], "playerOnLook")
		if t.check(type(onLook) == "function" and god ~= nil, "the on_look callback captured") then
			local seen = {}
			rawset(Player, "sendTextMessage", function(self, messageType, message, ...)
				if self:getId() == god:getId() and messageType == MESSAGE_LOOK then
					seen[#seen + 1] = tostring(message)
					return true
				end
				return sendFn(self, messageType, message, ...)
			end)
			local found = bag:addItem(64001, 1)
			found:setCustomAttribute("regalia-finder", "Bot Tester 1")
			found:setCustomAttribute("regalia-found", os.time())
			found:setCustomAttribute("regalia-number", 3)
			local given = bag:addItem(64021, 1)
			given:setCustomAttribute("regalia-gm", god:getName())
			local plain = bag:addItem(64025, 1)
			for _, it in ipairs({ found, given, plain }) do
				onLook(god, it, god:getPosition(), 1)
			end
			rawset(Player, "sendTextMessage", realSend)
			local today = string.format("%d %s", tonumber(os.date("%d")), os.date("%b %Y"))
			t.check(seen[1] ~= nil and seen[1]:find("Last Light:", 1, true) ~= nil and seen[1]:find("\nFound by Bot Tester 1 on " .. today .. " (no. 3).", 1, true) ~= nil, "a found zenith plate: its perk, then \"Found by Bot Tester 1 on " .. today .. " (no. 3).\"")
			t.check(seen[2] ~= nil and seen[2]:find("Long Light:", 1, true) ~= nil and seen[2]:find("\nGiven by a gamemaster.", 1, true) ~= nil and not seen[2]:find("Found by", 1, true), "a gamemaster's ascendant bow: \"Given by a gamemaster.\"")
			t.check(seen[3] ~= nil and seen[3]:find("Twin Moons:", 1, true) ~= nil and not seen[3]:find("Found by", 1, true) and not seen[3]:find("Given by", 1, true), "a piece from the Market (no line of its own): only its perk")
		end

		-- no NPC buys or sells a piece (no NPC price): the NPC shops' item ids and names
		local npcHits = {}
		local list = io.popen and io.popen('dir /b "' .. (CORE_DIRECTORY:gsub("/", "\\")) .. '\\..\\data-otservbr-global\\npc\\*.lua" 2>nul')
		if list then
			local files = 0
			for name in list:lines() do
				files = files + 1
				local text = readFile("data-otservbr-global/npc/" .. name) or ""
				for _, piece in ipairs(PR.PIECE_LIST) do
					-- (the id as a whole number: a price of 640000 is no piece)
					if text:find("%f[%d]" .. piece.id .. "%f[%D]") or text:find(piece.name, 1, true) then
						npcHits[#npcHits + 1] = name .. ": " .. piece.name
					end
				end
			end
			list:close()
			t.check(files > 500 and #npcHits == 0, string.format("no NPC names a piece (%d NPC files read)%s", files, #npcHits > 0 and (": " .. table.concat(npcHits, ", ")) or ""))
		else
			t.log("io.popen is missing: the NPC files were not read")
		end

		-- the server's startup log (the newest canary-*.log of this server): no warning or error about the pieces
		local server2 = configManager.getNumber(configKeys.GAME_PORT) == 7272
		local logDir = os.getenv("TIBIAOT_TEST_DIR") .. "/../../logs" .. (server2 and "/server2" or "")
		local newest = io.popen and io.popen('dir /b /o-d "' .. logDir:gsub("/", "\\") .. '\\canary-2*.log" 2>nul')
		local logName
		if newest then
			for name in newest:lines() do
				if not name:find("%.err%.log$") then
					logName = name
					break
				end
			end
			newest:close()
		end
		local logText = logName and readFile(logDir .. "/" .. logName)
		if t.check(logText ~= nil, "the startup log " .. tostring(logName)) then
			local startup = logText:match("^(.-server online)") or ""
			local ours, all = {}, 0
			for line in startup:gmatch("[^\n]+") do
				if line:find("%[warning%]") or line:find("%[error%]") or line:find("%[critical%]") then
					all = all + 1
					if line:find("640[0-2]%d") or line:lower():find("regalia") or line:find("items%.xml") then
						ours[#ours + 1] = line
					end
				end
			end
			t.check(startup ~= "" and #ours == 0, string.format("the startup (%s): no warning or error about the pieces%s", logName, #ours > 0 and (": " .. table.concat(ours, " | ")) or ""))
			t.log(string.format("warnings and errors at that startup in all: %d", all))
		end
	end)
	rawset(Player, "sendTextMessage", realSend)
	if bag then
		bag:remove()
	end
	if not ok then
		t.check(false, "no Lua error: " .. tostring(err))
	end
	t.done()
end
