-- Fafnar's Wrath and Gifts for Moe, Eshaya's mission of the Kilmaresh Quest (P0-F, quest lane 2, 2026-10-08; truth sheet
-- deploy/quests/truth/kilmaresh-quest.md; lib/quests/kilmaresh_fafnar.lua). Bot Tester 1 walks the mission end to end:
--   * the Empress turns away whoever has no audience (to the palace's entrance), at the start, without the shards and
--     after the mission;
--   * Eshaya's, the Ambassador's, Moe's, the Librarian's, Faloriel's and the Empress's lines as CipSoft wrote them
--     (TibiaWiki BR; CipSoft's transcripts for the Ambassador's thanks, the Librarian's artefact and Moe's "thief");
--   * the Ambassador's house: the three clues in any order, the roof last;
--   * Urmahlullu's Ring of Secret Thoughts for a participant on the step (the reward chest's hook), not off the step;
--   * Moe: ten sphinx feathers, the hour, the charged ring; Faloriel: two flasks, gold taken only with a flask;
--   * the Temple of Bastesh: the flask with the charged ring worn leads into the Ambassador's Mind; the shards on the
--     Memory Enlightener, an energy field taking a shard;
--   * the Empress: the shards taken, the sceptre; the four masks (again when lost), the five statues (a wrong target
--     raises no error), the Sun Medal; a full bag makes every reward wait;
--   * the Quest Log's two missions at the steps.
-- Everything is put back (storages, items, gold, the ring slot, position, health, doors). Needs 1 bot.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Server 2 -Bots 1 -Seconds 240 km2_fafnar
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local KM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/km_lib.lua")

-- (the test's own copies of the mission's keys, ids and places: the old code's run, without lib/quests/kilmaresh_fafnar.lua,
-- must fail in its steps, not when the test loads; lesson L31)
local K = Storage.Quest.U12_20.KilmareshQuest
local S = {
	Title = K.First.Title, Investigating = K.Second.Investigating, Clues = K.Second.Clues or 46939, Recovering = K.Third.Recovering,
	Moe = K.Fourth.Moe, MoeTimer = K.Fourth.MoeTimer, Memories = K.Fifth.Memories, Shards = K.Fifth.MemoriesShards,
	Favor = K.Sixth.Favor, Masks = K.Sixth.FourMasks, Statues = K.Sixth.BlessedStatues,
}
local QUESTLINE = K.Questline
local MASK_DOORS = { K.Sixth.GryphonMask, K.Sixth.SilverMask, K.Sixth.IvoryMask, K.Sixth.MirrorMask }
local KEYS = { QUESTLINE, S.Title, S.Investigating, S.Clues, S.Recovering, S.Moe, S.MoeTimer, S.Memories, S.Shards, S.Favor, S.Masks, S.Statues }
for _, key in ipairs(MASK_DOORS) do
	KEYS[#KEYS + 1] = key
end
local ITEM = { RING = 31263, CHARGED_RING = 31306, FEATHER = 31437, FLASK = 31350, SHARDS = { 31354, 31355, 31356 }, SCEPTRE = 31414, SUN_MEDAL = 31573, SMALL_EMERALD = 3032 }
local MASK = { GRYPHON = 31369, SILVER = 31370, IVORY = 31371, MIRROR = 31372 }
local ITEMS = { ITEM.RING, ITEM.CHARGED_RING, ITEM.FEATHER, ITEM.FLASK, ITEM.SCEPTRE, ITEM.SUN_MEDAL, ITEM.SMALL_EMERALD, MASK.GRYPHON, MASK.SILVER, MASK.IVORY, MASK.MIRROR }
for _, shard in ipairs(ITEM.SHARDS) do
	ITEMS[#ITEMS + 1] = shard
end
local FEATHERS = 10
local PALACE_DOOR = Position(33887, 31502, 7)
local ROOF_AID = 50307
local KICK_OUT = "You have not been granted an audience, mortal being."
local NO_PROOF = "Where is the proof of the Ambassador's treason, mortal being?"
local NO_SHARDS = "Bring me the three memory shards. They are the proof we need." -- Eshaya (ours)
local UPDATED = "Your questlog has been updated."

-- CipSoft's lines as the new code has them (KilmareshLines, generated); a placeholder when they are missing (the old code)
local function L(npc, key, index)
	local lines = KilmareshLines and KilmareshLines[npc] and KilmareshLines[npc][key]
	if not lines then
		return "(no line " .. npc .. "." .. key .. ")"
	end
	if index == "all" then
		return lines
	end
	return lines[index == "last" and #lines or (index or 1)]
end
-- a sentence of a line (the NPC's own words as a reminder), as the NPC files cut it
local function part(line, pattern)
	return line:match(pattern) or line
end

local NPCS = {
	["Eshaya"] = Position(33916, 31498, 6),
	["Ambassador Of Rathleton"] = Position(33872, 31490, 3),
	["Moe"] = Position(33910, 31494, 5),
	["The Librarian"] = Position(33872, 31490, 5),
	["Faloriel"] = Position(33909, 31513, 7),
	["The Empress"] = Position(33870, 31497, 3),
}

local CLUES = { -- the clue items (startup/tables/item.lua ItemUnique)
	[40029] = Position(33955, 31502, 4), [40030] = Position(33955, 31501, 3), [40031] = Position(33956, 31504, 3),
}
local ROOF = Position(33955, 31503, 2)
local HOUSE_DOOR = { Position(33959, 31501, 4), 31568, 31569 }
local IVORY_DOOR = { Position(33911, 31496, 9), 9558, 9559 }
local TEMPLE = Position(33865, 31533, 7)
local BRAIN = { Position(33913, 31653, 9), Position(33921, 31650, 9) }
local ENLIGHTENER = { pos = Position(33914, 31639, 9), uid = 57507 }
local FIELD = Position(33915, 31635, 9)
local MASK_PLACES = { [40033] = Position(33841, 31682, 3), [40034] = Position(33780, 31664, 7), [40035] = Position(33793, 31553, 8) }
local ANKH = { pos = Position(33879, 31490, 6), uid = 40032 }
local STATUES = {
	[40036] = Position(33854, 31521, 9), [40037] = Position(33879, 31545, 9), [40038] = Position(33891, 31504, 9),
	[40039] = Position(33853, 31464, 9), [40040] = Position(33874, 31433, 9),
}

local CATALOG = dofile(DATA_DIRECTORY .. "/lib/core/quests/catalog/059_kilmaresh_quest.lua")
local function catalogState(name, value)
	for _, mission in ipairs(CATALOG.missions) do
		if mission.name == name then
			return mission.states and mission.states[value]
		end
	end
	return "(no mission " .. name .. ")"
end

local function says(line)
	return function(answers)
		local text = table.concat(answers, " ")
		return text:find(line, 1, true) ~= nil, text:sub(1, 140)
	end
end

local function saysAll(lines)
	if type(lines) ~= "table" then
		lines = { lines }
	end
	return function(answers)
		local text = table.concat(answers, " ")
		for _, line in ipairs(lines) do
			if not text:find(line, 1, true) then
				return false, "missing: " .. line:sub(1, 60) .. " | got: " .. text:sub(1, 140)
			end
		end
		return true, text:sub(1, 140)
	end
end

local function bits(value)
	local n = 0
	for i = 0, 7 do
		if bit.band(math.max(0, value), bit.lshift(1, i)) ~= 0 then
			n = n + 1
		end
	end
	return n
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

	local saved, savedItems, savedBank = nil, {}, 0
	local questDoor, clueAction, roofMove, maskAction, sceptreAction, gemAction, potion, shardAction, field
	local heard = {}
	local stubbed, realAddItemEx = false, nil
	local paymentStubbed, realRemoveMoney = false, nil
	local farAway = nil

	-- back to the quiet square; true when the bot stands there (the Ambassador's Mind has earworms: never leave it there)
	local function home(b)
		b:teleportTo(spot)
		b:addHealth(b:getMaxHealth())
		return b:getPosition() == spot
	end

	local function log(b, name)
		return (KM.questLog(b, CATALOG, name))
	end

	local function count(b, itemId)
		return b:getItemCount(itemId)
	end

	-- the engine refuses every item for the bot (as full bags do) until refuseNoMore; other players are not touched
	local function refuseItems()
		if stubbed then
			return
		end
		local method = Player.addItemEx
		realAddItemEx, stubbed = rawget(Player, "addItemEx"), true
		rawset(Player, "addItemEx", function(self, ...)
			local ok, isBot = pcall(function()
				return self:getId() == botId
			end)
			if ok and isBot then
				return RETURNVALUE_NOTENOUGHCAPACITY
			end
			return method(self, ...)
		end)
	end
	local function refuseNoMore()
		if stubbed then
			rawset(Player, "addItemEx", realAddItemEx)
			stubbed = false
		end
	end

	-- the engine refuses the bot's payments (player:removeMoney answers false, nothing taken) until payAgain
	local function refusePayment()
		if paymentStubbed then
			return
		end
		local method = Player.removeMoney
		realRemoveMoney, paymentStubbed = rawget(Player, "removeMoney"), true
		rawset(Player, "removeMoney", function(self, ...)
			local ok, isBot = pcall(function()
				return self:getId() == botId
			end)
			if ok and isBot then
				return false
			end
			return method(self, ...)
		end)
	end
	local function payAgain()
		if paymentStubbed then
			rawset(Player, "removeMoney", realRemoveMoney)
			paymentStubbed = false
		end
	end

	local function captureOr(path)
		local ok, objects = pcall(t.capture, path)
		if not ok then
			t.log("cannot load " .. path .. ": " .. tostring(objects))
			return {}
		end
		return objects
	end

	-- a handler's function, or false when the script or the handler is missing (the old code)
	local function call(handler, method, ...)
		if not handler or type(handler[method]) ~= "function" then
			return false
		end
		local ok, result = pcall(handler[method], ...)
		if not ok then
			t.log(method .. ": " .. tostring(result))
			return false
		end
		return result
	end

	-- the first message after index `after` that is `text` (its index), or nil: a step out of a protection zone can add
	-- the engine's own messages in between (Canary's stamina refill in protection zones, when the bot's stamina is not
	-- full: "You are no longer refilling stamina, since you left a regeneration zone.")
	local function heardAfter(after, text)
		for i = after + 1, #heard do
			if heard[i] == text then
				return i
			end
		end
		return nil
	end

	local function door(d)
		local tile = Tile(d[1])
		return tile and (tile:getItemById(d[2]) or tile:getItemById(d[3]))
	end
	local function closeDoor(d)
		local item = door(d)
		if item and item:getId() == d[3] then
			item:transform(d[2])
		end
	end
	local function useDoor(b, d)
		local item = door(d)
		if not item then
			return false
		end
		call(questDoor, "onUse", b, item, d[1], { uid = 0, itemid = 0, actionid = 0, type = 0 }, d[1], false)
		return Tile(d[1]):getItemById(d[3]) ~= nil
	end

	QW.run(t, {
		bring = true,
		npcs = NPCS,
		setup = function(t, b)
			saved = KM.saveStorages(b, KEYS)
			for _, itemId in ipairs(ITEMS) do
				savedItems[itemId] = b:getItemCount(itemId)
			end
			savedBank = b:getBankBalance()
			-- (Faloriel takes the bags' coins first: the gold checks read the bank and could not put coins back)
			t.check(b:getMoney() == 0, "Bot Tester 1 carries no coins (" .. b:getMoney() .. ")")
			for _, key in ipairs(KEYS) do
				b:setStorageValue(key, -1)
			end
			questDoor = captureOr("data/scripts/actions/doors/quest_door.lua")[1]
			local treason = captureOr("data-otservbr-global/scripts/quests/kilmaresh_quest/1-fafnars-wrath/2-ambassadors-treason.lua")
			clueAction = KM.captured(treason, "Action", "uid", 40029)
			roofMove = KM.captured(treason, "MoveEvent", "aid", ROOF_AID)
			maskAction = KM.captured(captureOr("data-otservbr-global/scripts/quests/kilmaresh_quest/1-fafnars-wrath/7-four-masks.lua"), "Action", "uid", 40033)
			sceptreAction = KM.captured(captureOr("data-otservbr-global/scripts/quests/kilmaresh_quest/1-fafnars-wrath/8-blessing-the-statues.lua"), "Action", "id", ITEM.SCEPTRE)
			gemAction = KM.captured(captureOr("data-otservbr-global/scripts/actions/other/gems.lua"), "Action", "id", nil)
			local mind = captureOr("data-otservbr-global/scripts/quests/kilmaresh_quest/1-fafnars-wrath/6-mind-travel.lua")
			potion = KM.captured(mind, "Action", "id", ITEM.FLASK)
			shardAction = KM.captured(mind, "Action", "id", ITEM.SHARDS[1])
			field = KM.captured(mind, "MoveEvent", "aid", 40004)
			heard = KM.listen(b)
			home(b)
		end,
		steps = {
			-- ------------------------------------------------ the Empress, no audience
			{ npc = "The Empress", say = "hi", expect = KICK_OUT },
			{
				label = "the Empress sends a visitor without an audience away",
				act = function(t, b)
					t.check(b:getPosition() == PALACE_DOOR, "the bot stands at the palace's entrance (" .. b:getPosition():toString() .. ")")
					home(b)
				end,
			},
			-- (adversarial review: the kick-out moves only a visitor still near her, and a later talk she answers voids it;
			-- the Empress stands beside the quiet square since the step before)
			{
				label = "a kick-out, then the bot walks away",
				gap = 2000,
				act = function(t, b)
					local empress = QW.npcNear("The Empress", b:getPosition(), 2)
					if not t.check(empress ~= nil, "the Empress beside the bot") then
						return
					end
					b:say("hi", TALKTYPE_SAY)
					local away = KM.freeNear(Position(spot.x + 12, spot.y, spot.z), 4)
					if away then
						b:teleportTo(away)
					end
					farAway = b:getPosition()
				end,
			},
			{
				label = "no kick-out from afar",
				act = function(t, b)
					t.check(farAway ~= nil and farAway ~= spot and b:getPosition() == farAway, "the bot stays where it went (" .. b:getPosition():toString() .. ")")
					home(b)
				end,
			},
			{
				-- (second review: a kick-out after a talk she answered took the older one's token, which then fired early)
				label = "a kick-out, a talk she answers, a newer kick-out",
				gap = 3000,
				act = function(t, b)
					local empress = QW.npcNear("The Empress", b:getPosition(), 2)
					if not t.check(empress ~= nil, "the Empress beside the bot again") then
						return
					end
					b:say("hi", TALKTYPE_SAY) -- the first kick-out, due in 1.1 s
					b:say("bye", TALKTYPE_PRIVATE_PN)
					b:setStorageValue(S.Memories, 5) -- the audience granted, the shards missing: she asks for the proof
					b:say("hi", TALKTYPE_SAY)
					b:say("bye", TALKTYPE_PRIVATE_PN)
					b:setStorageValue(S.Memories, -1)
					addEvent(function()
						local bot = Player(botId)
						if bot then
							bot:say("hi", TALKTYPE_SAY) -- the newer kick-out, due at 1.6 s
						end
					end, 500)
					addEvent(function()
						local bot = Player(botId)
						t.check(bot ~= nil and bot:getPosition() == spot, "at 1.35 s the older kick-out has moved nobody (" .. (bot and bot:getPosition():toString() or "offline") .. ")")
					end, 1350)
					addEvent(function()
						local bot = Player(botId)
						t.check(bot ~= nil and bot:getPosition() == PALACE_DOOR, "the newer kick-out sends the bot out (" .. (bot and bot:getPosition():toString() or "offline") .. ")")
						if bot then
							home(bot)
						end
					end, 2300)
				end,
			},
			-- ------------------------------------------------ Eshaya
			{ npc = "Eshaya", say = "hi", expect = L("eshaya", "greet") },
			{ npc = "Eshaya", say = "mission", expect = L("eshaya", "missionOffer") },
			{ npc = "Eshaya", say = "no", expect = false },
			{ npc = "Eshaya", say = "mission", expect = L("eshaya", "missionOffer") },
			{ npc = "Eshaya", say = "yes", expect = saysAll(L("eshaya", "missionAccepted", "all")) },
			{
				label = "the mission taken",
				act = function(t, b)
					t.check(b:getStorageValue(S.Title) == 1 and b:getStorageValue(S.Investigating) == 1 and b:getStorageValue(QUESTLINE) == 1, "Fafnar's Wrath is taken (Title 1, Investigating 1, the Quest Log's Kilmaresh)")
					local text = log(b, "Fafnar's Wrath")
					t.check(text ~= nil and text:find("Search his residence", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
				end,
			},
			{ npc = "Eshaya", say = "mission", expect = L("eshaya", "missionAccepted", "last") },
			-- ------------------------------------------------ the Ambassador's house
			{
				label = "the Ambassador's house: its door and three clues in any order",
				act = function(t, b)
					t.check(useDoor(b, HOUSE_DOOR), "the house's door opens on the mission")
					closeDoor(HOUSE_DOOR)
					home(b)
					local before = #heard
					local paper = QW.itemByUid(CLUES[40031], 40031)
					local ok = paper ~= nil and call(clueAction, "onUse", b, paper, CLUES[40031], nil, CLUES[40031], false)
					t.check(ok and heard[before + 1] == L("messages", "ambassadorTornPaper"), "the torn paper first: " .. tostring(heard[before + 1]))
					call(roofMove, "onStepIn", b, nil, ROOF, ROOF)
					t.check(b:getStorageValue(S.Investigating) == 1, "the roof before every clue ends nothing")
					for _, uid in ipairs({ 40030, 40029 }) do
						local item = QW.itemByUid(CLUES[uid], uid)
						if item then
							call(clueAction, "onUse", b, item, CLUES[uid], nil, CLUES[uid], false)
						end
					end
					t.check(heard[before + 2] == L("messages", "ambassadorBurntScroll") and heard[before + 3] == L("messages", "ambassadorScrolls"), "the burnt scroll and the pile of scrolls tell theirs (" .. tostring(heard[before + 2]) .. ")")
					t.check(b:getStorageValue(S.Clues) == 7, "all three clues found (" .. b:getStorageValue(S.Clues) .. ")")
				end,
			},
			{
				label = "the roof",
				act = function(t, b)
					local before = #heard
					local stepped = KM.stepOnto(b, ROOF)
					local investigating = b:getStorageValue(S.Investigating)
					home(b)
					local roof = heardAfter(before, L("messages", "ambassadorRoof"))
					t.check(stepped and investigating == 5 and roof ~= nil, "a real step onto the roof ends the search: " .. tostring(roof and heard[roof] or heard[before + 1]))
					t.check(roof ~= nil and heardAfter(roof, UPDATED) ~= nil, "the Quest Log says it changed, after the roof's message")
					local text = log(b, "Fafnar's Wrath")
					t.check(text ~= nil and text:find("holds no evidence", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
				end,
			},
			{ npc = "Eshaya", say = "hi", expect = L("eshaya", "greet") },
			{ npc = "Eshaya", say = "mission", expect = saysAll(L("eshaya", "noEvidence", "all")) },
			-- ------------------------------------------------ the Ring of Secret Thoughts
			{
				label = "Urmahlullu's ring for a participant on the step",
				act = function(t, b)
					local hook = Kilmaresh and Kilmaresh.addBossItem
					local weakened = MonsterType("Urmahlullu the Weakened")
					local loot, other, rolled, after = {}, {}, { [ITEM.RING] = { count = 1 } }, {}
					if hook then
						hook(weakened, b, loot)
						hook(MonsterType("Urmahlullu the Immaculate"), b, other)
						hook(weakened, b, rolled)
						b:setStorageValue(S.Recovering, 3)
						hook(weakened, b, after)
						b:setStorageValue(S.Recovering, -1)
					end
					t.check(loot[ITEM.RING] ~= nil and loot[ITEM.RING].count == 1, "the reward hook adds one Ring of Secret Thoughts on the step")
					t.check(hook and not other[ITEM.RING], "no ring from another form")
					t.check(rolled[ITEM.RING].count == 1, "a ring the roll gave is not doubled")
					t.check(hook and not after[ITEM.RING], "none once the ring is the Ambassador's")
					local source = io.open("data/scripts/systems/reward_chest.lua", "r")
					local text = source and source:read("*a") or ""
					if source then
						source:close()
					end
					t.check(text:find("pcall(Kilmaresh.addBossItem, monsterType, player, playerLoot)", 1, true) ~= nil, "the reward chest calls the hook for every participant")
					t.check(text:find('logger.error("[bossDeath] Kilmaresh.addBossItem for {} failed: {}"', 1, true) ~= nil, "the hook's errors go to the log")
					b:addItem(ITEM.RING, 1)
				end,
			},
			{ npc = "Eshaya", say = "hi", expect = L("eshaya", "greet") },
			{ npc = "Eshaya", say = "mission", expect = L("eshaya", "ringFound") },
			{ npc = "Ambassador Of Rathleton", say = "hi", expect = L("ambassador", "greet") },
			{ npc = "Ambassador Of Rathleton", say = "present", expect = L("ambassador", "present") },
			{
				label = "the present",
				act = function(t, b)
					t.check(b:getStorageValue(S.Recovering) == 3 and count(b, ITEM.RING) == savedItems[ITEM.RING], "the Ambassador took the ring (Recovering 3)")
				end,
			},
			{ npc = "Ambassador Of Rathleton", say = "ring", expect = L("ambassador", "thanks") },
			-- ------------------------------------------------ the theft
			{ npc = "Moe", say = "hi", expect = L("moe", "greet") },
			{ npc = "Moe", say = "thief", expect = L("moe", "busy") },
			{ npc = "Eshaya", say = "hi", expect = L("eshaya", "greet") },
			{ npc = "Eshaya", say = "mission", expect = L("eshaya", "ringGiven") },
			{ npc = "Eshaya", say = "ring of secret thoughts back", expect = L("eshaya", "ringBack") },
			{ npc = "Eshaya", say = "theft", expect = L("eshaya", "theft") },
			{ npc = "Eshaya", say = "mission", expect = L("eshaya", "theft") },
			-- ------------------------------------------------ Gifts for Moe
			{ npc = "Moe", say = "hi", expect = L("moe", "greet") },
			{ npc = "Moe", say = "thief", expect = L("moe", "offer") },
			{
				label = "Gifts for Moe in the Quest Log",
				act = function(t, b)
					t.check(b:getStorageValue(S.Moe) == 2 and log(b, "Gifts for Moe") == catalogState("Gifts for Moe", 2), "Gifts for Moe: " .. tostring(log(b, "Gifts for Moe")))
				end,
			},
			{ npc = "Moe", say = "feathers", expect = "If you bring me ten sphinx feathers I will steal this ring for you." },
			{
				label = "ten sphinx feathers",
				act = function(t, b)
					b:addItem(ITEM.FEATHER, FEATHERS)
				end,
			},
			{ npc = "Moe", say = "feathers", expect = L("moe", "feathers") },
			{
				label = "Moe has the feathers",
				act = function(t, b)
					t.check(b:getStorageValue(S.Moe) == 3 and count(b, ITEM.FEATHER) == savedItems[ITEM.FEATHER], "the ten feathers taken (Moe 3)")
					local wait = b:getStorageValue(S.MoeTimer) - os.time()
					t.check(wait > 3500 and wait <= 3600, "an hour to wait (" .. wait .. " s)")
				end,
			},
			{ npc = "Moe", say = "ring", expect = "Just be patient, I have to wait for a good moment." },
			{
				label = "an hour later, the bags full",
				act = function(t, b)
					b:setStorageValue(S.MoeTimer, os.time() - 1)
					refuseItems()
				end,
			},
			{ npc = "Moe", say = "ring", expect = false },
			{
				label = "the ring waits for room",
				act = function(t, b)
					refuseNoMore()
					t.check(b:getStorageValue(S.Moe) == 3 and count(b, ITEM.CHARGED_RING) == savedItems[ITEM.CHARGED_RING], "no ring into full bags, the step waits (Moe 3)")
				end,
			},
			{ npc = "Moe", say = "ring", expect = L("moe", "ringStolen") },
			{
				label = "the charged ring",
				act = function(t, b)
					t.check(b:getStorageValue(S.Moe) == 4 and count(b, ITEM.CHARGED_RING) == savedItems[ITEM.CHARGED_RING] + 1, "Moe gives the charged Ring of Secret Thoughts (Moe 4)")
					t.check(log(b, "Gifts for Moe") == catalogState("Gifts for Moe", 4), "Gifts for Moe: " .. tostring(log(b, "Gifts for Moe")))
				end,
			},
			-- ------------------------------------------------ the Librarian, Faloriel
			{ npc = "Eshaya", say = "hi", expect = L("eshaya", "greet") },
			{ npc = "Eshaya", say = "ring", expect = L("eshaya", "ringReturned") },
			{ npc = "The Librarian", say = "hi", expect = L("librarian", "greet") },
			{ npc = "The Librarian", say = "memory", expect = saysAll(L("librarian", "ring", "all")) },
			{
				label = "the Librarian's instructions, then the charged ring lost",
				act = function(t, b)
					t.check(b:getStorageValue(S.Moe) == 6 and b:getStorageValue(S.Memories) == 1, "Moe 6, Memories 1")
					b:removeItem(ITEM.CHARGED_RING, 1)
				end,
			},
			{ npc = "Moe", say = "hi", expect = L("moe", "greet") },
			{ npc = "Moe", say = "ring", expect = L("moe", "ringStolen") },
			{
				label = "Moe gets a lost ring back",
				act = function(t, b)
					t.check(count(b, ITEM.CHARGED_RING) == savedItems[ITEM.CHARGED_RING] + 1 and b:getStorageValue(S.Moe) == 6, "the charged ring again, the step kept (Moe 6)")
					-- (second review: one ring an hour at most; a ring at every "ring" was an endless supply)
					local wait = b:getStorageValue(S.MoeTimer) - os.time()
					t.check(wait > 3500 and wait <= 3600, "the next one in an hour (" .. wait .. " s)")
					b:removeItem(ITEM.CHARGED_RING, 1)
				end,
			},
			{ npc = "Moe", say = "ring", expect = "Just be patient, I have to wait for a good moment." },
			{
				label = "no second ring within the hour",
				act = function(t, b)
					t.check(count(b, ITEM.CHARGED_RING) == savedItems[ITEM.CHARGED_RING], "no ring within the hour")
					b:addItem(ITEM.CHARGED_RING, 1)
					b:setBankBalance(savedBank + 3000)
				end,
			},
			{ npc = "Faloriel", say = "hi", expect = L("faloriel", "greet") },
			{ npc = "Faloriel", say = "hallucinogen", expect = L("faloriel", "offer") },
			{ npc = "Faloriel", say = "yes", expect = L("faloriel", "sold") },
			{ npc = "Faloriel", say = "ring", expect = L("faloriel", "offer") },
			{
				label = "a second flask, the bags full",
				act = function(t, b)
					t.check(count(b, ITEM.FLASK) == savedItems[ITEM.FLASK] + 1 and b:getBankBalance() == savedBank + 2000, "a flask for 1000 gold")
					refuseItems()
				end,
			},
			{ npc = "Faloriel", say = "yes", expect = false },
			{
				label = "no flask, no gold",
				act = function(t, b)
					refuseNoMore()
					t.check(count(b, ITEM.FLASK) == savedItems[ITEM.FLASK] + 1 and b:getBankBalance() == savedBank + 2000, "full bags: no flask and the gold kept")
				end,
			},
			{ npc = "Faloriel", say = "ring", expect = L("faloriel", "offer") },
			{ npc = "Faloriel", say = "yes", expect = L("faloriel", "sold") },
			{
				label = "two flasks, then no gold",
				act = function(t, b)
					t.check(count(b, ITEM.FLASK) == savedItems[ITEM.FLASK] + 2 and b:getBankBalance() == savedBank + 1000, "a second flask for another 1000 gold")
					b:setBankBalance(500)
				end,
			},
			{ npc = "Faloriel", say = "ring", expect = L("faloriel", "offer") },
			{ npc = "Faloriel", say = "yes", expect = "You don't have enough money." },
			{
				label = "not enough gold",
				act = function(t, b)
					t.check(count(b, ITEM.FLASK) == savedItems[ITEM.FLASK] + 2 and b:getBankBalance() == 500, "no flask without the gold")
					b:setBankBalance(savedBank)
					-- (adversarial review: the payment's answer counted; OTServBR's removeMoneyBank ignores the engine's)
					refusePayment()
				end,
			},
			{ npc = "Faloriel", say = "ring", expect = L("faloriel", "offer") },
			{ npc = "Faloriel", say = "yes", expect = "You don't have enough money." },
			{
				label = "the engine refuses the payment",
				act = function(t, b)
					payAgain()
					t.check(count(b, ITEM.FLASK) == savedItems[ITEM.FLASK] + 2 and b:getBankBalance() == savedBank, "no flask when the payment fails, the gold kept")
				end,
			},
			-- ------------------------------------------------ the Ambassador's Mind
			{
				label = "the Temple of Bastesh: the flask with the charged ring worn",
				act = function(t, b)
					b:addItem(ITEM.CHARGED_RING, 1, false, 1, CONST_SLOT_RING)
					local worn = b:getSlotItem(CONST_SLOT_RING)
					t.check(worn ~= nil and worn:getId() == ITEM.CHARGED_RING, "the charged ring on the finger")
					local inTemple = KM.freeNear(TEMPLE, 3)
					if inTemple then
						b:teleportTo(inTemple)
					end
					local flask = b:getItemById(ITEM.FLASK, true)
					-- (the bot never enters the Mind: its earworms killed the bot in one run, 2026-10-08; the potion's
					-- teleport is refused once, then recorded instead of made, and put back at once; call() catches any
					-- error in between)
					local target, refuse, savedTeleport = nil, true, rawget(Player, "teleportTo")
					local teleport = Player.teleportTo
					rawset(Player, "teleportTo", function(self, pos, ...)
						local ok, isBot = pcall(function()
							return self:getId() == botId
						end)
						if ok and isBot then
							if refuse then
								return false
							end
							target = pos
							return true
						end
						return teleport(self, pos, ...)
					end)
					-- (second review: a refused teleport took the flask, 1000 gold, and moved nobody)
					local refused = flask ~= nil and call(potion, "onUse", b, flask, b:getPosition(), b, b:getPosition(), false)
					local kept = count(b, ITEM.FLASK) == savedItems[ITEM.FLASK] + 2
					refuse = false
					flask = b:getItemById(ITEM.FLASK, true)
					local used = flask ~= nil and call(potion, "onUse", b, flask, b:getPosition(), b, b:getPosition(), false)
					rawset(Player, "teleportTo", savedTeleport)
					t.check(not refused and kept, "a refused way into the Mind keeps the flask")
					local where = target and Position(target.x, target.y, target.z)
					local back = home(b)
					t.check(used and where ~= nil and (where == BRAIN[1] or where == BRAIN[2]), "the flask leads into the Ambassador's Mind (" .. (where and where:toString() or "no teleport") .. ")")
					t.check(back, "the bot is back at its square (" .. b:getPosition():toString() .. ")")
					t.check(count(b, ITEM.FLASK) == savedItems[ITEM.FLASK] + 1, "the flask is drunk")
					local worn = b:getSlotItem(CONST_SLOT_RING)
					if worn and worn:getId() == ITEM.CHARGED_RING then
						worn:remove()
					end
				end,
			},
			{
				label = "the memory shards",
				act = function(t, b)
					for _, shard in ipairs(ITEM.SHARDS) do
						b:addItem(shard, 1)
					end
					local fieldItem = Tile(FIELD) and Tile(FIELD):getItemById(2126)
					local before, after, lost = 0, 0, nil
					for _, shard in ipairs(ITEM.SHARDS) do
						before = before + count(b, shard)
					end
					if fieldItem then
						call(field, "onStepIn", b, fieldItem, FIELD, FIELD)
					end
					for _, shard in ipairs(ITEM.SHARDS) do
						after = after + count(b, shard)
						if count(b, shard) == savedItems[shard] then
							lost = shard
						end
					end
					t.check(after == before - 1 and lost ~= nil, "an energy field takes one shard")
					if lost then
						b:addItem(lost, 1)
					end
					local enlightener = QW.itemByUid(ENLIGHTENER.pos, ENLIGHTENER.uid)
					for _, shard in ipairs(ITEM.SHARDS) do
						local item = b:getItemById(shard, true)
						if item and enlightener then
							call(shardAction, "onUse", b, item, b:getPosition(), enlightener, ENLIGHTENER.pos, false)
						end
					end
					t.check(b:getStorageValue(S.Memories) == 4 and b:getStorageValue(S.Shards) == 7, "each shard once on the Memory Enlightener (Memories 4)")
					local again = b:getItemById(ITEM.SHARDS[1], true)
					local twice = again and enlightener and call(shardAction, "onUse", b, again, b:getPosition(), enlightener, ENLIGHTENER.pos, false)
					t.check(not twice and b:getStorageValue(S.Memories) == 4, "a shard used twice shows nothing more")
					-- (adversarial review: with the shards' bits out of step, a fourth memory skipped Eshaya)
					b:setStorageValue(S.Shards, 3)
					local green = b:getItemById(ITEM.SHARDS[3], true)
					local fourth = green and enlightener and call(shardAction, "onUse", b, green, b:getPosition(), enlightener, ENLIGHTENER.pos, false)
					t.check(not fourth and b:getStorageValue(S.Memories) == 4, "no fourth memory")
					b:setStorageValue(S.Shards, 7)
					local text = log(b, "Fafnar's Wrath")
					t.check(text ~= nil and text:find("Report to Eshaya with the three memory shards", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
				end,
			},
			{
				label = "a shard lost before the report",
				act = function(t, b)
					b:removeItem(ITEM.SHARDS[3], 1)
				end,
			},
			{ npc = "Eshaya", say = "hi", expect = L("eshaya", "greet") },
			{ npc = "Eshaya", say = "mission", expect = NO_SHARDS },
			{
				label = "no audience without the three shards",
				act = function(t, b)
					t.check(b:getStorageValue(S.Memories) == 4, "Eshaya grants no audience without the shards (Memories 4)")
					b:addItem(ITEM.SHARDS[3], 1)
				end,
			},
			{ npc = "Eshaya", say = "mission", expect = L("eshaya", "proof") },
			{ npc = "Eshaya", say = "mission", expect = part(L("eshaya", "proof"), "(You have to report this.*)$") },
			-- (a shard lost after the audience is fetched again: Faloriel still sells the flask)
			{ npc = "Faloriel", say = "hi", expect = L("faloriel", "greet") },
			{ npc = "Faloriel", say = "ring", expect = L("faloriel", "offer") },
			{ npc = "Faloriel", say = "no", expect = false },
			-- ------------------------------------------------ the Empress's audience
			{
				label = "one shard missing",
				act = function(t, b)
					t.check(b:getStorageValue(S.Memories) == 5, "the audience granted (Memories 5)")
					b:removeItem(ITEM.SHARDS[2], 1)
				end,
			},
			{ npc = "The Empress", say = "hi", expect = NO_PROOF },
			{
				label = "the audience waits for the proof",
				act = function(t, b)
					t.check(b:getPosition() ~= PALACE_DOOR and b:getStorageValue(S.Favor) < 1 and b:getStorageValue(S.Memories) == 5, "the Empress asks for the proof and keeps the audience (no kick-out)")
					home(b)
					b:addItem(ITEM.SHARDS[2], 1)
					refuseItems()
				end,
			},
			{ npc = "The Empress", say = "hi", expect = false },
			{
				label = "the sceptre waits for room",
				act = function(t, b)
					refuseNoMore()
					t.check(b:getStorageValue(S.Memories) == 5 and count(b, ITEM.SCEPTRE) == savedItems[ITEM.SCEPTRE] and count(b, ITEM.SHARDS[1]) == savedItems[ITEM.SHARDS[1]] + 1, "full bags: no sceptre, the shards kept, the audience still open")
				end,
			},
			{ npc = "The Empress", say = "hi", expect = saysAll(L("empress", "audience", "all")) },
			{
				label = "the Empress's favour",
				act = function(t, b)
					t.check(b:getStorageValue(S.Memories) == 6 and b:getStorageValue(S.Favor) == 1 and count(b, ITEM.SCEPTRE) == savedItems[ITEM.SCEPTRE] + 1, "the sceptre given (Memories 6, Favor 1)")
					local kept = 0
					for _, shard in ipairs(ITEM.SHARDS) do
						kept = kept + count(b, shard) - savedItems[shard]
					end
					t.check(kept == 0, "she took the three shards")
					local text = log(b, "Fafnar's Wrath")
					t.check(text ~= nil and text:find("Statues blessed: 0/5", 1, true) ~= nil, "the Quest Log: " .. tostring(text))
				end,
			},
			{ npc = "The Empress", say = "hi", expect = says(L("empress", "audience", 4)) },
			-- ------------------------------------------------ the masks
			{
				label = "the gryphon, silver and mirror masks",
				act = function(t, b)
					for uid, pos in pairs(MASK_PLACES) do
						local place = QW.itemByUid(pos, uid)
						if place then
							call(maskAction, "onUse", b, place, pos, nil, pos, false)
						end
					end
					t.check(count(b, MASK.GRYPHON) == savedItems[MASK.GRYPHON] + 1 and count(b, MASK.SILVER) == savedItems[MASK.SILVER] + 1 and count(b, MASK.MIRROR) == savedItems[MASK.MIRROR] + 1, "the nest, the palm and the sarcophagus give their masks")
					local nest = QW.itemByUid(MASK_PLACES[40033], 40033)
					if nest then
						call(maskAction, "onUse", b, nest, MASK_PLACES[40033], nil, MASK_PLACES[40033], false)
					end
					t.check(count(b, MASK.GRYPHON) == savedItems[MASK.GRYPHON] + 1 and heard[#heard] == "The gryphon nest is empty.", "no second mask while the bot carries one: " .. tostring(heard[#heard]))
					b:removeItem(MASK.GRYPHON, 1)
					if nest then
						call(maskAction, "onUse", b, nest, MASK_PLACES[40033], nil, MASK_PLACES[40033], false)
					end
					t.check(count(b, MASK.GRYPHON) == savedItems[MASK.GRYPHON] + 1, "a lost mask is found again")
				end,
			},
			{
				label = "the ivory mask under the ankh mosaic",
				act = function(t, b)
					local emerald = b:addItem(ITEM.SMALL_EMERALD, 1)
					local ankh = QW.itemByUid(ANKH.pos, ANKH.uid)
					local used = emerald and ankh and call(gemAction, "onUse", b, emerald, b:getPosition(), ankh, ANKH.pos, false)
					t.check(used and count(b, MASK.IVORY) == savedItems[MASK.IVORY] + 1 and count(b, ITEM.SMALL_EMERALD) == savedItems[ITEM.SMALL_EMERALD], "a small emerald on the ankh mosaic: the ivory mask, the emerald used up")
					t.check(b:getStorageValue(S.Masks) == 15, "all four masks found (" .. b:getStorageValue(S.Masks) .. ")")
					t.check(useDoor(b, IVORY_DOOR), "the ivory-adorned door opens")
					closeDoor(IVORY_DOOR)
					home(b)
				end,
			},
			-- ------------------------------------------------ the statues
			{
				label = "the five statues of Fafnar",
				act = function(t, b)
					local sceptre = b:getItemById(ITEM.SCEPTRE, true)
					local ok, result = false, nil
					if sceptreAction and sceptre then
						ok, result = pcall(sceptreAction.onUse, b, sceptre, b:getPosition(), { uid = 0, itemid = 0, actionid = 0, type = 0 }, b:getPosition(), false)
					end
					t.check(ok and not result, "the sceptre on nothing: no error and no use (" .. tostring(result) .. ")")
					for uid, pos in pairs(STATUES) do
						local statue = QW.itemByUid(pos, uid)
						if statue and sceptre then
							call(sceptreAction, "onUse", b, sceptre, b:getPosition(), statue, pos, false)
						end
					end
					t.check(b:getStorageValue(S.Statues) == 31, "all five statues blessed (" .. b:getStorageValue(S.Statues) .. ")")
					local text = log(b, "Fafnar's Wrath")
					t.check(text ~= nil and text:find("Statues blessed: 5/5", 1, true) ~= nil and text:find("Masks found: 4/4", 1, true) ~= nil, "the Quest Log counts them: " .. tostring(text))
					local statue = QW.itemByUid(STATUES[40036], 40036)
					if statue and sceptre then
						call(sceptreAction, "onUse", b, sceptre, b:getPosition(), statue, STATUES[40036], false)
					end
					t.check(heard[#heard] == "You already blessed this statue.", "a statue twice: " .. tostring(heard[#heard]))
					refuseItems()
				end,
			},
			{ npc = "The Empress", say = "hi", expect = false },
			{
				label = "the medal waits for room",
				act = function(t, b)
					refuseNoMore()
					t.check(b:getStorageValue(S.Favor) == 1 and count(b, ITEM.SUN_MEDAL) == savedItems[ITEM.SUN_MEDAL], "full bags: no medal yet (Favor 1)")
				end,
			},
			{ npc = "The Empress", say = "hi", expect = saysAll(L("empress", "medal", "all")) },
			{
				label = "the Sun Medal",
				act = function(t, b)
					t.check(b:getStorageValue(S.Favor) == 11 and b:getStorageValue(S.Title) == 2 and count(b, ITEM.SUN_MEDAL) == savedItems[ITEM.SUN_MEDAL] + 1, "the Sun Medal, the mission done (Favor 11, Title 2)")
					local text, done = KM.questLog(b, CATALOG, "Fafnar's Wrath")
					t.check(done and text ~= nil and text:find("Sun Medal", 1, true) ~= nil, "the Quest Log: completed: " .. tostring(text))
				end,
			},
			{ npc = "The Empress", say = "hi", expect = KICK_OUT },
			{
				label = "after the mission",
				act = function(t, b)
					t.check(b:getPosition() == PALACE_DOOR, "after the mission the Empress sends the bot away again")
					home(b)
				end,
			},
			{ npc = "Eshaya", say = "hi", expect = L("eshaya", "greet") },
			{ npc = "Eshaya", say = "mission", expect = false },
			-- (adversarial review: OTServBR's code finished the mission at Favor 11, Midnight Rituals then set 12, and never
			-- Title 2: such a character has the mission done)
			{
				label = "a character OTServBR's code finished",
				act = function(t, b)
					b:setStorageValue(S.Title, 1)
					b:setStorageValue(S.Favor, 12)
					b:setStorageValue(QUESTLINE, -1) -- (its code never set the Quest Log's Kilmaresh entry: second review)
				end,
			},
			{ npc = "Eshaya", say = "mission", expect = false },
			{
				label = "its Quest Log",
				act = function(t, b)
					t.check(b:getStorageValue(QUESTLINE) == 1, "Eshaya's word brings the Quest Log's Kilmaresh entry")
					local text = log(b, "Fafnar's Wrath")
					t.check(text ~= nil and text:find("Sun Medal", 1, true) ~= nil, "the Quest Log tells the mission done: " .. tostring(text))
				end,
			},
		},
		finish = function(t, b)
			KM.stopListening()
			refuseNoMore()
			payAgain()
			closeDoor(HOUSE_DOOR)
			closeDoor(IVORY_DOOR)
			local worn = b:getSlotItem(CONST_SLOT_RING)
			if worn and worn:getId() == ITEM.CHARGED_RING then
				worn:remove()
			end
			for itemId, n in pairs(savedItems) do
				local extra = b:getItemCount(itemId) - n
				if extra > 0 then
					b:removeItem(itemId, extra)
				end
			end
			b:setBankBalance(savedBank)
			KM.restoreStorages(b, saved)
			home(b)
		end,
	})
end
