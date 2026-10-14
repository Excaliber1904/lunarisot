-- Wanted, Eshaya's mission of the Kilmaresh Quest (P0-F, quest lane 2, 2026-10-08; truth sheet
-- deploy/quests/truth/kilmaresh-quest.md; lib/quests/kilmaresh_wanted.lua). Bot Tester 1 walks the mission end to end:
--   * Eshaya in CipSoft's lines: "wanted", a "no", the "yes"; his words on the Midnight Flame and Kallimae (they close an
--     open question of Fafnar's Wrath: a "yes" after them answers nothing); his farewell;
--   * the ornate case put in the Ruins of Nuur at startup (object 28522, named in items.xml): shut before the mission and
--     to someone who carries a mirror, the golden hand mirror once while the innocent one is sought; nothing can be
--     dropped into it (the sealed containers' move check, as a Browse Field window would drop it);
--   * Kallimae's ritual (it closes an open question of Midnight Rituals); the mirror used on a fire bowl and on one of
--     the catacombs' lit wall lamps (blackened) and on anything else (nothing);
--   * the soot scratched off a carried mirror as the client can (the knives and the secret agent tools have "use with"),
--     through the tools' own Actions with the engine's positions (a carried mirror at 0xFFFF): the kitchen knife's, the
--     secret agent tools' (toolgear.lua; its jam's dice stubbed for the call), the obsidian knife's (skinning.lua): away
--     from the altar, on it without the ivory mask, on it with the mask worn (the vision, before the Quest Log's
--     message); the bot's position answered for the calls, the bot never among monsters;
--   * Eshaya after the ritual; the three outlaws' deaths by their damage maps (their death event registered on each);
--     the outfit; the two addon items (the outfit script's handler) and the achievement;
--   * the Quest Log at every step.
-- Everything is put back (storages, items, the head slot, the outfits and addons, the achievement, the creatures made,
-- position); the other sex's looktype is recorded, never given (Canary's hasOutfit cannot see it, so nothing could put
-- it back). Needs 1 bot.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 -Bots 1 -Seconds 300 km7_wanted
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local KM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/km_lib.lua")

-- (the test's own copies of the mission's keys, ids and places: the old code's run must fail in its steps, not when the
-- test loads; lesson L31)
local K = Storage.Quest.U12_20.KilmareshQuest
local WK = K.Wanted or {}
local S = { Mission = WK.Mission or 46951, Outlaws = WK.Outlaws or 46952, Questline = K.Questline }
-- (Fafnar's Wrath's and Midnight Rituals' keys: their open questions are opened for the topic checks, and put back)
local OTHER = { Title = K.First.Title, Investigating = K.Second.Investigating, Rituals = K.Rituals and K.Rituals.Mission or 46940 }
local KEYS = { S.Mission, S.Outlaws, S.Questline, OTHER.Title, OTHER.Investigating, OTHER.Rituals }
local ITEM = { MIRROR = 36875, BLACKENED = 36876, MASK = 31371, KNIFE = 3469, OBSIDIAN = 5908, GEAR = 9596, VEIL = 37003, SCABBARD = 37002 }
local LAMP, LAMP_ID = Position(33885, 31449, 9), 30961 -- one of the lit wall lamps in the catacombs under Issavi
local QUESTLOG = "Your questlog has been updated."
local ITEMS = {}
for _, id in pairs(ITEM) do
	ITEMS[#ITEMS + 1] = id
end
local NPCS = { ["Eshaya"] = Position(33916, 31498, 6), ["Kallimae"] = Position(33935, 31484, 5) }
local CASE, CASE_ID, CASE_AID = Position(33862, 31713, 10), 28522, 57523
local FIRE_BOWL = Position(33921, 31480, 7) -- one of Issavi's fire bowls (30965)
local ALTAR = Position(33810, 31459, 6) -- in front of the statue of Suon on the shrine
local OUTFIT = { FEMALE = 1387, MALE = 1386 }
local OUTLAWS = { "Neferi the Spy", "Sister Hetai", "Amenef the Burning" }
local DEATH_EVENT = "KilmareshWantedDeath"
local ACHIEVEMENT = "Citizen of Issavi"
local CATALOG = dofile(DATA_DIRECTORY .. "/lib/core/quests/catalog/059_kilmaresh_quest.lua")
local MISSION_NAME = "Wanted"
local EMPTY = "The ornate case is empty." -- (ours)
local FOUND = "You have found a golden hand mirror." -- (ours)

local function line(npc, key, index)
	local lines = KilmareshLines and KilmareshLines[npc] and KilmareshLines[npc][key]
	if not lines then
		return "(no line " .. npc .. "." .. key .. ")"
	end
	if index == "all" then
		return lines
	end
	return lines[index == "last" and #lines or (index or 1)]
end
local function LE(key, index)
	return line("eshaya", key, index)
end
local function LK(key, index)
	return line("kallimae", key, index)
end
local function saysAll(lines)
	if type(lines) ~= "table" then
		lines = { lines }
	end
	return function(answers)
		local text = table.concat(answers, " ")
		for _, l in ipairs(lines) do
			if not text:find(l, 1, true) then
				return false, "missing: " .. l:sub(1, 60) .. " | got: " .. text:sub(1, 140)
			end
		end
		return true, text:sub(1, 140)
	end
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId = bot:getId()
	local spot = KM.quietSpot(Position(32369, 32241, 7))
	if not t.check(spot ~= nil, "a quiet square for the talks") then
		return t.done()
	end

	local saved, savedItems = nil, {}
	local testBag = nil
	local savedHead, aside = nil, nil -- the bot's own helmet, put aside while the mask is worn
	local hadOutfit, hadAddons, hadAchievement = {}, {}, false
	local caseUse, mirrorUse, outlawDeath, skinningUse, outfitUse, knifeUse, gearUse, sealedMove
	local heard = {}
	local monsters = {}

	local function home(b)
		b:teleportTo(spot)
		b:addHealth(b:getMaxHealth())
		return b:getPosition() == spot
	end
	local function log(b)
		return KM.questLog(b, CATALOG, MISSION_NAME)
	end
	local function count(b, itemId)
		return b:getItemCount(itemId)
	end
	local function step(b)
		return b:getStorageValue(S.Mission)
	end
	local function heardOf(text)
		local n = 0
		for _, h in ipairs(heard) do
			if h == text then
				n = n + 1
			end
		end
		return n
	end
	local function captureOr(path)
		local ok, objects = pcall(t.capture, path)
		if not ok then
			t.log("cannot load " .. path .. ": " .. tostring(objects))
			return {}
		end
		return objects
	end
	local function removeQuietly(item)
		if item then
			pcall(function()
				item:remove()
			end)
		end
	end
	local function giveTest(id, n)
		local item = Game.createItem(id, n or 1)
		if item and testBag and testBag:addItemEx(item) == RETURNVALUE_NOERROR then
			return item
		end
		removeQuietly(item)
		return nil
	end
	local function itemAt(pos, id)
		local tile = Tile(pos)
		return tile and tile:getItemById(id)
	end
	-- the bot's position answered as `place` for one call (for the bot only; the bot stays where it is), put back on every
	-- path
	local function asIfAt(place, fn)
		local saved = rawget(Player, "getPosition")
		local method = Player.getPosition
		rawset(Player, "getPosition", function(self, ...)
			local ok, isBot = pcall(function()
				return self:getId() == botId
			end)
			if ok and isBot then
				return Position(place.x, place.y, place.z)
			end
			return method(self, ...)
		end)
		local ok, result = pcall(fn)
		rawset(Player, "getPosition", saved)
		if not ok then
			t.log("as if at " .. place:toString() .. ": " .. tostring(result))
			return false
		end
		return result
	end
	local function useCase(b)
		return KM.onUse(t, caseUse, b, itemAt(CASE, CASE_ID))
	end
	-- a tool used on the blackened mirror the bot carries, through the tool's own Action with the engine's positions (the
	-- kitchen knife's, the secret agent tools' toolgear.lua, the obsidian knife's skinning.lua), by the bot standing at
	-- place; the secret agent tools jam on 5 of 100 uses (math.random): their dice answer 100 for the one call
	local function scratch(b, toolId, place)
		local tool = giveTest(toolId)
		local mirror = b:getItemById(ITEM.BLACKENED, true)
		local action = toolId == ITEM.OBSIDIAN and skinningUse or toolId == ITEM.KNIFE and knifeUse or gearUse
		local realRandom = math.random
		if action == gearUse then
			-- (every other call passes through as it came: math.random(n) with one argument too)
			math.random = function(...)
				if select("#", ...) == 1 and select(1, ...) == 100 then
					return 100
				end
				return realRandom(...)
			end
		end
		local ok, result = pcall(asIfAt, place, function()
			return KM.onUse(t, action, b, tool, mirror)
		end)
		math.random = realRandom
		removeQuietly(tool)
		if not ok then
			t.log("scratch: " .. tostring(result))
			return false
		end
		return result
	end
	local function blacken(b)
		local mirror = b:getItemById(ITEM.MIRROR, true)
		return KM.onUse(t, mirrorUse, b, mirror, itemAt(FIRE_BOWL, 30965), FIRE_BOWL)
	end
	-- the mask on the head: the bot's own helmet goes into the test's bag (the same item, moved) and back by unwearMask
	local function wearMask(b)
		local worn = b:getSlotItem(CONST_SLOT_HEAD)
		if worn and worn:getId() ~= ITEM.MASK then
			if not worn:moveTo(testBag) then
				return false
			end
			aside = worn
		end
		b:addItem(ITEM.MASK, 1, false, 1, CONST_SLOT_HEAD)
		local now = b:getSlotItem(CONST_SLOT_HEAD)
		return now ~= nil and now:getId() == ITEM.MASK
	end
	local function unwearMask(b)
		local worn = b:getSlotItem(CONST_SLOT_HEAD)
		if worn and worn:getId() == ITEM.MASK then
			worn:remove()
		end
		if aside then
			aside:moveTo(b)
			aside = nil
		end
		local back = b:getSlotItem(CONST_SLOT_HEAD)
		return (back and back:getId() or nil) == savedHead
	end
	-- an outlaw's death as its event sees it: a stand-in with the outlaw's name and a damage map (real creature ids)
	local function outlawDies(name, map)
		if not outlawDeath or type(outlawDeath.onDeath) ~= "function" then
			return false
		end
		local ok, err = pcall(outlawDeath.onDeath, {
			getName = function()
				return name
			end,
			getDamageMap = function()
				return map or {}
			end,
		})
		if not ok then
			t.log("onDeath: " .. tostring(err))
		end
		return ok
	end
	-- the other sex's looktype: Canary's hasOutfit answers for the player's own sex only, so the test could neither see nor
	-- put back what the code gives for it (the first run left the bot's 1387 with both addons); its grants are recorded
	-- instead of made, the own sex's are real
	local otherGrants = {}
	local stubbedOutfits, realAddOutfit, realAddOutfitAddon = false, nil, nil
	local function recordOtherSex(b)
		local other = b:getSex() == PLAYERSEX_FEMALE and OUTFIT.MALE or OUTFIT.FEMALE
		realAddOutfit, realAddOutfitAddon = rawget(Player, "addOutfit"), rawget(Player, "addOutfitAddon")
		local addOutfit, addOutfitAddon = Player.addOutfit, Player.addOutfitAddon
		local function isBot(self)
			local ok, yes = pcall(function()
				return self:getId() == botId
			end)
			return ok and yes
		end
		rawset(Player, "addOutfit", function(self, look, ...)
			if look == other and isBot(self) then
				otherGrants[#otherGrants + 1] = "outfit"
				return true
			end
			return addOutfit(self, look, ...)
		end)
		rawset(Player, "addOutfitAddon", function(self, look, addon, ...)
			if look == other and isBot(self) then
				otherGrants[#otherGrants + 1] = "addon " .. tostring(addon)
				return true
			end
			return addOutfitAddon(self, look, addon, ...)
		end)
		stubbedOutfits = true
	end
	local function recordNoMore()
		if stubbedOutfits then
			rawset(Player, "addOutfit", realAddOutfit)
			rawset(Player, "addOutfitAddon", realAddOutfitAddon)
			stubbedOutfits = false
		end
	end
	local function granted(what)
		for _, g in ipairs(otherGrants) do
			if g == what then
				return true
			end
		end
		return false
	end
	local function make(name)
		local place = KM.freeNear(Position(33745, 31520, 7), 6)
		local m = place and Game.createMonster(name, place, false, true)
		if m then
			monsters[#monsters + 1] = m:getId()
		end
		return m
	end
	-- a creature made by the test taken away again: a reward boss (Amenef) got a reward list when it spawned
	-- (_G.GlobalBosses), which only its death would clear
	local function unmake(m)
		if m then
			pcall(function()
				m:setReward(false)
			end)
			m:remove()
		end
	end

	QW.run(t, {
		bring = true,
		npcs = NPCS,
		setup = function(t, b)
			local head = b:getSlotItem(CONST_SLOT_HEAD)
			savedHead = head and head:getId() or nil
			local main = b:getSlotItem(CONST_SLOT_BACKPACK)
			if not main or main:getEmptySlots(false) < 4 then
				error("Bot Tester 1's backpack needs 4 free places")
			end
			saved = KM.saveStorages(b, KEYS)
			for _, itemId in ipairs(ITEMS) do
				savedItems[itemId] = b:getItemCount(itemId)
			end
			for _, look in pairs(OUTFIT) do
				hadOutfit[look] = b:hasOutfit(look)
				hadAddons[look] = { b:hasOutfit(look, 1), b:hasOutfit(look, 2) }
			end
			hadAchievement = b:hasAchievement(ACHIEVEMENT)
			recordOtherSex(b)
			testBag = Game.createItem(2854, 1)
			t.check(testBag ~= nil and b:addItemEx(testBag, false) == RETURNVALUE_NOERROR, "an empty backpack for the test in the bot's")
			for _, key in ipairs(KEYS) do
				b:setStorageValue(key, -1)
			end
			t.check(b:isPremium(), "Bot Tester 1 is premium (the outfit's addon items need it)")
			local base = "data-otservbr-global/scripts/quests/kilmaresh_quest/"
			for _, o in ipairs(captureOr(base .. "actions_wanted.lua")) do
				for _, c in ipairs(o.calls) do
					if c[1] == "aid" and c[2] == CASE_AID then
						caseUse = o
					elseif c[1] == "id" and c[2] == ITEM.MIRROR then
						mirrorUse = o
					end
				end
				if o.kind == "CreatureEvent" and type(o.onDeath) == "function" then
					outlawDeath = o
				end
			end
			skinningUse = KM.captured(captureOr("data-otservbr-global/scripts/actions/tools/skinning.lua"), "Action", "id", ITEM.OBSIDIAN)
			knifeUse = KM.captured(captureOr("data/scripts/actions/tools/kitchen_knife.lua"), "Action", "id", ITEM.KNIFE)
			gearUse = KM.captured(captureOr("data/scripts/actions/tools/toolgear.lua"), "Action", "id", 9594)
			outfitUse = KM.captured(captureOr("data/scripts/actions/items/usable_outfit_items.lua"), "Action", "id", ITEM.VEIL)
			for _, o in ipairs(captureOr(base .. "sealed_containers.lua")) do
				if o.kind == "EventCallback" and type(o.playerOnMoveItem) == "function" then
					sealedMove = o
				end
			end
			t.check(caseUse ~= nil and mirrorUse ~= nil and outlawDeath ~= nil and skinningUse ~= nil and knifeUse ~= nil and gearUse ~= nil and outfitUse ~= nil, "the case's, the mirror's, the outlaws', the three tools' and the addon items' scripts are there")
			-- the case put in the Ruins of Nuur at startup, named as TibiaWiki BR names it
			local case = itemAt(CASE, CASE_ID)
			t.check(case ~= nil and case:getActionId() == CASE_AID and ItemType(CASE_ID):getName() == "ornate case", "the ornate case stands in the Ruins of Nuur with its action id: " .. tostring(case and ItemType(CASE_ID):getName()))
			t.check(itemAt(FIRE_BOWL, 30965) ~= nil, "a fire bowl in Issavi at " .. FIRE_BOWL:toString())
			t.check(itemAt(LAMP, LAMP_ID) ~= nil, "a lit wall lamp in the catacombs under Issavi at " .. LAMP:toString())
			-- the client's flags as the handlers take them: the mirror and the tools are used with something
			local aimable = true
			for _, id in ipairs({ ITEM.MIRROR, ITEM.BLACKENED, ITEM.KNIFE, ITEM.OBSIDIAN, ITEM.GEAR, 9594, 9598 }) do
				aimable = aimable and ItemType(id):isMultiUse()
			end
			t.check(aimable, "the mirror and the five tools have the client's \"use with\" (multiuse)")
			heard = KM.listen(b)
			home(b)
		end,
		steps = {
			-- ------------------------------------------------ before the mission; Eshaya's offer, a "no", the "yes"
			{
				label = "before the mission",
				act = function(t, b)
					t.check(step(b) < 1 and log(b) == nil, "no mission, no Quest Log entry")
					t.check(useCase(b) == true and count(b, ITEM.MIRROR) == savedItems[ITEM.MIRROR] and heardOf(EMPTY) == 1, "before the mission the case stays shut: " .. EMPTY)
				end,
			},
			{ npc = "Eshaya", say = "hi", expect = LE("greet") },
			-- Fafnar's Wrath's question open (its keys cleared in setup): his words on Kallimae close it
			{ npc = "Eshaya", say = "mission", expect = saysAll(LE("missionOffer", "all")) },
			{ npc = "Eshaya", say = "kallimae", expect = LE("kallimae") },
			{ npc = "Eshaya", say = "yes", expect = false },
			{
				label = "no other mission taken by that yes",
				act = function(t, b)
					t.check(b:getStorageValue(OTHER.Title) < 1, "the 'yes' after his words on Kallimae takes nothing: Fafnar's Wrath's question was closed")
				end,
			},
			{ npc = "Eshaya", say = "wanted", expect = saysAll(LE("wantedOffer", "all")) },
			{ npc = "Eshaya", say = "no", expect = false },
			{
				label = "nothing taken without a yes",
				act = function(t, b)
					t.check(step(b) < 1, "a 'no' takes nothing")
				end,
			},
			{ npc = "Eshaya", say = "wanted", expect = saysAll(LE("wantedOffer", "all")) },
			{ npc = "Eshaya", say = "yes", expect = saysAll(LE("wantedAccepted", "all")) },
			{
				label = "the mission taken",
				act = function(t, b)
					t.check(step(b) == 1 and b:getStorageValue(S.Questline) == 1, "step 1 and the Kilmaresh entry in the Quest Log")
					local text = log(b)
					t.check(text ~= nil and text:find("Kallimae", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
				end,
			},
			{ npc = "Eshaya", say = "wanted", expect = LE("wantedAccepted", "last") },
			{ npc = "Eshaya", say = "midnight flame", expect = saysAll(LE("midnightFlame", "all")) },
			{ npc = "Eshaya", say = "kallimae", expect = LE("kallimae") },
			-- ------------------------------------------------ the mirror from the ornate case
			{
				label = "the golden hand mirror",
				act = function(t, b)
					t.check(useCase(b) == true and count(b, ITEM.MIRROR) == savedItems[ITEM.MIRROR] + 1 and heardOf(FOUND) == 1, "the ornate case gives the golden hand mirror: " .. FOUND)
					t.check(useCase(b) == true and count(b, ITEM.MIRROR) == savedItems[ITEM.MIRROR] + 1 and heardOf(EMPTY) == 2, "no second mirror while one is carried")
					-- nothing goes into the case (as a Browse Field window would drop it: onto the case's place in the window, or
					-- into the case itself), nor into the Aspiring Oracle's sarcophagus; an ordinary move is let be
					local case, head = itemAt(CASE, CASE_ID), itemAt(Position(33544, 31554, 9), 1994)
					local stone = giveTest(3031)
					local function moveInto(cylinder, index)
						if not sealedMove or not stone then
							return nil
						end
						local ok, r = pcall(sealedMove.playerOnMoveItem, b, stone, 1, KM.enginePos(b, stone), Position(CONTAINER_POSITION, 0x40, index), testBag, cylinder)
						if not ok then
							t.log("playerOnMoveItem: " .. tostring(r))
							return nil
						end
						return r
					end
					local field = {
						isContainer = function()
							return true
						end,
						getItem = function(_, index)
							return index == 2 and case or nil
						end,
					}
					t.check(case ~= nil and moveInto(field, 2) == false, "an item dropped onto the ornate case in a window (a Browse Field) is refused")
					t.check(moveInto(case, 0) == false, "an item moved into the ornate case itself is refused")
					t.check(head ~= nil and moveInto(head, 0) == false, "the Aspiring Oracle's sarcophagus takes nothing either")
					t.check(moveInto(testBag, 0) == true and moveInto(field, 5) == true, "an ordinary move is let be (into a bag, onto another place in the window)")
					removeQuietly(stone)
				end,
			},
			-- ------------------------------------------------ Kallimae's ritual
			{ npc = "Kallimae", say = "hi", expect = LK("greet") },
			-- Midnight Rituals' question open (its first step for the call): the ritual's words close it
			{
				label = "Midnight Rituals at its first step",
				act = function(t, b)
					b:setStorageValue(OTHER.Rituals, 1)
				end,
			},
			{ npc = "Kallimae", say = "mission", expect = saysAll(LK("helpedAsk", "all")) },
			{ npc = "Kallimae", say = "wanted", expect = saysAll(LK("wanted", "all")) },
			{ npc = "Kallimae", say = "yes", expect = false },
			{
				label = "Kallimae told of the ritual",
				act = function(t, b)
					b:setStorageValue(OTHER.Rituals, -1)
					t.check(step(b) == 2, "step 2")
					local text = log(b)
					t.check(text ~= nil and text:find("shrine", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
				end,
			},
			{ npc = "Kallimae", say = "wanted", expect = LK("wanted", "last") },
			-- ------------------------------------------------ the soot and the scratch
			{
				label = "the soot and the scratch",
				act = function(t, b)
					local ritual = line("wanted", "ritual")
					t.check(KM.onUse(t, mirrorUse, b, b:getItemById(ITEM.MIRROR, true), testBag) == false and count(b, ITEM.MIRROR) == savedItems[ITEM.MIRROR] + 1, "the mirror on something that is no fire: nothing")
					t.check(blacken(b) == true and count(b, ITEM.BLACKENED) == savedItems[ITEM.BLACKENED] + 1 and count(b, ITEM.MIRROR) == savedItems[ITEM.MIRROR], "the mirror on a fire bowl: blackened with soot")
					t.check(scratch(b, ITEM.KNIFE, spot) == true and count(b, ITEM.MIRROR) == savedItems[ITEM.MIRROR] + 1 and step(b) == 2 and heardOf(ritual) == 0, "a kitchen knife away from the shrine: the soot is lost, no vision")
					t.check(blacken(b) == true, "blackened again")
					t.check(scratch(b, ITEM.OBSIDIAN, ALTAR) == true and count(b, ITEM.MIRROR) == savedItems[ITEM.MIRROR] + 1 and step(b) == 2 and heardOf(ritual) == 0, "an obsidian knife on the altar without the ivory mask: the soot is lost, no vision")
					t.check(KM.onUse(t, mirrorUse, b, b:getItemById(ITEM.MIRROR, true), itemAt(LAMP, LAMP_ID)) == true and count(b, ITEM.BLACKENED) == savedItems[ITEM.BLACKENED] + 1, "the mirror on a lit wall lamp of the catacombs (" .. LAMP_ID .. "): blackened once more")
					t.check(wearMask(b), "the ivory mask worn")
					t.check(scratch(b, ITEM.GEAR, ALTAR) == true and count(b, ITEM.MIRROR) == savedItems[ITEM.MIRROR] + 1 and step(b) == 3 and heardOf(ritual) == 1, "a secret agent tool on the carried mirror, on the altar with the mask worn: " .. ritual)
					local ri, qi = 0, 0
					for i, h in ipairs(heard) do
						if h == ritual then
							ri = i
						elseif h == QUESTLOG then
							qi = i
						end
					end
					t.check(ri > 0 and qi > ri, "the vision comes before the Quest Log's message (" .. ri .. ", " .. qi .. ")")
					t.check(unwearMask(b), "the mask off, the bot's head as before")
					local text = log(b)
					t.check(text ~= nil and text:find("Petaris", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
				end,
			},
			-- ------------------------------------------------ Eshaya after the ritual (the talk with Kallimae ended his)
			{ npc = "Eshaya", say = "hi", expect = LE("greet") },
			{ npc = "Eshaya", say = "wanted", expect = LE("wantedInnocent") },
			{
				label = "the hunt",
				act = function(t, b)
					t.check(step(b) == 4, "step 4")
					local text = log(b)
					t.check(text ~= nil and text:find("Outlaws: 0/3", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
				end,
			},
			{ npc = "Eshaya", say = "wanted", expect = "Bring the rest of them to justice now." },
			-- ------------------------------------------------ the three outlaws
			{
				label = "the outlaws",
				act = function(t, b)
					local registered = 0
					for _, name in ipairs(OUTLAWS) do
						local m = make(name)
						for _, e in ipairs(m and m:getEvents(CREATURE_EVENT_DEATH) or {}) do
							if e == DEATH_EVENT then
								registered = registered + 1
							end
						end
						local id = m and m:getId()
						unmake(m)
						t.check(not id or _G.GlobalBosses[id] == nil, name .. " taken away again, no reward list left behind")
					end
					t.check(registered == #OUTLAWS, "each outlaw carries the death event: " .. registered .. " of " .. #OUTLAWS)
					local now = systemTime()
					local byBot = { [botId] = { total = 1000, ticks = now } }
					outlawDies("Neferi the Spy", byBot)
					t.check(b:getStorageValue(S.Outlaws) == 1, "Neferi the Spy by the bot: bit 1")
					outlawDies("Neferi the Spy", byBot)
					outlawDies("Burning Gladiator", byBot)
					outlawDies("Sister Hetai", {})
					t.check(b:getStorageValue(S.Outlaws) == 1, "Neferi twice, a creature that is no outlaw, Hetai with no damage: nothing more")
					outlawDies("Sister Hetai", byBot)
					outlawDies("Amenef the Burning", byBot)
					t.check(b:getStorageValue(S.Outlaws) == 7 and step(b) == 4, "Sister Hetai and Amenef the Burning: all three (7)")
					local text = log(b)
					t.check(text ~= nil and text:find("Outlaws: 3/3", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
					-- an addon item before the outfit: nothing given, the item kept
					local veil = giveTest(ITEM.VEIL)
					local look = b:getSex() == PLAYERSEX_FEMALE and OUTFIT.FEMALE or OUTFIT.MALE
					t.check(KM.onUse(t, outfitUse, b, veil) == true and count(b, ITEM.VEIL) == savedItems[ITEM.VEIL] + 1 and not b:hasOutfit(look, 1), "the veil before the outfit: no addon, the veil kept")
				end,
			},
			-- ------------------------------------------------ the reward, the addons
			{ npc = "Eshaya", say = "wanted", expect = LE("wantedReward") },
			{
				label = "the Citizen of Issavi outfit and its addons",
				act = function(t, b)
					local look = b:getSex() == PLAYERSEX_FEMALE and OUTFIT.FEMALE or OUTFIT.MALE
					-- (hasOutfit answers for the player's own sex only; both looktypes are given, as the outfit items do)
					t.check(step(b) == 5 and b:hasOutfit(look) and granted("outfit"), "step 5: the Citizen of Issavi outfit (" .. look .. ", the other sex's given too)")
					local text, done = log(b)
					t.check(done and text ~= nil and text:find("Issavi citizen", 1, true) ~= nil, "the Quest Log: completed: " .. tostring(text))
					local veil = b:getItemById(ITEM.VEIL, true)
					t.check(KM.onUse(t, outfitUse, b, veil) == true and b:hasOutfit(look, 1) and count(b, ITEM.VEIL) == savedItems[ITEM.VEIL] and heardOf(line("wanted", "veil")) == 1, "the eye-embroidered veil: the first addon: " .. line("wanted", "veil"))
					local scabbard = giveTest(ITEM.SCABBARD)
					t.check(KM.onUse(t, outfitUse, b, scabbard) == true and b:hasOutfit(look, 2) and count(b, ITEM.SCABBARD) == savedItems[ITEM.SCABBARD] and heardOf(line("wanted", "scabbard")) == 1, "the tagralt-inlaid scabbard: the second addon: " .. line("wanted", "scabbard"))
					t.check(b:hasAchievement(ACHIEVEMENT) and granted("addon 1") and granted("addon 2"), "both addons (the other sex's too): the achievement " .. ACHIEVEMENT)
				end,
			},
			{ npc = "Eshaya", say = "wanted", expect = false },
			{ npc = "Eshaya", say = "bye", expect = LE("farewell") },
		},
		finish = function(t, b)
			KM.stopListening()
			recordNoMore()
			for _, id in ipairs(monsters) do
				local m = Monster(id)
				if m then
					unmake(m)
				end
				_G.GlobalBosses[id] = nil
			end
			for itemId, n in pairs(savedItems) do
				local extra = b:getItemCount(itemId) - n
				if extra > 0 then
					b:removeItem(itemId, extra)
				end
			end
			t.check(unwearMask(b), "the bot's head slot as before: " .. tostring(savedHead))
			removeQuietly(testBag)
			-- (the own sex's look only: the other sex's grants were recorded, never made)
			local own = b:getSex() == PLAYERSEX_FEMALE and OUTFIT.FEMALE or OUTFIT.MALE
			for addon = 1, 2 do
				if not hadAddons[own][addon] and b:hasOutfit(own, addon) then
					b:removeOutfitAddon(own, addon)
				end
			end
			-- (removeOutfitsForever: the outfit keys a save wrote stay in the database when the list shrinks, and would give the
			-- outfit back at the next login)
			if not hadOutfit[own] and b:hasOutfit(own) then
				b:removeOutfitsForever({ own })
			end
			if not hadAchievement and b:hasAchievement(ACHIEVEMENT) then
				b:removeAchievement(ACHIEVEMENT)
			end
			if saved then
				KM.restoreStorages(b, saved)
			end
			home(b)
		end,
	})
end
