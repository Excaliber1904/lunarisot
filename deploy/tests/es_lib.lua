-- Shared helpers of The Explorer Society tests (P0-D, quest lane 1, 2026-10-07; truth sheet
-- deploy/quests/truth/the-explorer-society.md).
--   local ES_T = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/es_lib.lua")
-- The walkthroughs run through qw_lib.lua with opts.bring: every NPC comes to Bot Tester 1 on a quiet square (the Queen
-- of the Banshees lives among banshees) and goes home after its talk.
local ES_T = {}
local S = Storage.Quest.U7_6.ExplorerSociety

-- every storage the quest writes (the society's block, nested ones too), the quest boxes' own flags (the box's unique id
-- is the storage), and the other quests' values the batch reads or sets
ES_T.KEYS = {}
local function addKeys(tbl)
	for _, value in pairs(tbl) do
		if type(value) == "table" then
			addKeys(value)
		elseif type(value) == "number" then
			ES_T.KEYS[#ES_T.KEYS + 1] = value
		end
	end
end
addKeys(S)
for _, uid in ipairs({ 14029, 14030, 14031, 14032, 14033, 14034, 14035, 40041 }) do
	ES_T.KEYS[#ES_T.KEYS + 1] = uid
end
ES_T.OTHER_KEYS = { Storage.Quest.U8_0.TheIceIslands.Questline, Storage.Quest.U8_1.TheTravellingTrader.Mission03 }

-- every item the quest gives or takes (coins are counted as money)
ES_T.ITEMS = {
	4845, 4834, 4872, 4837, 4863, 4864, 4865, 4866, 4867, 4868, 4869, 4870, 4846, 173, 4838, 13974, 4847, 4844, 4841,
	4842, 4843, 4852, 4853, 4836, 4840, 5021, 9605, 3207, 3208, 12510, 4871, 7314, 7242, 7315, 6124, 21378, 5460, 6108,
}
ES_T.ACHIEVEMENTS = { "Explorer", "Sea Scout", "Just in Time" }
ES_T.QUESTS = { "The Explorer Society" }

function ES_T.save(bot)
	local saved = { keys = {}, items = {}, money = bot:getMoney(), bank = bot:getBankBalance(), achievements = {}, capacity = bot:getCapacity() }
	for _, key in ipairs(ES_T.KEYS) do
		saved.keys[key] = bot:getStorageValue(key)
	end
	for _, key in ipairs(ES_T.OTHER_KEYS) do
		saved.keys[key] = bot:getStorageValue(key)
	end
	for _, id in ipairs(ES_T.ITEMS) do
		saved.items[id] = bot:getItemCount(id)
	end
	for _, name in ipairs(ES_T.ACHIEVEMENTS) do
		saved.achievements[name] = bot:hasAchievement(name)
	end
	return saved
end

-- every quest storage to "never started"
function ES_T.reset(bot)
	for _, key in ipairs(ES_T.KEYS) do
		bot:setStorageValue(key, -1)
	end
end

-- puts back what save() recorded; returns a list of what it changed (for the log)
function ES_T.restore(bot, saved, forgetTracker)
	local fixed = {}
	-- the capacity first (a test may take it away; the coins and items below need it)
	if saved.capacity and bot:getCapacity() ~= saved.capacity then
		bot:setCapacity(saved.capacity)
		fixed[#fixed + 1] = "capacity"
	end
	for key, value in pairs(saved.keys) do
		if bot:getStorageValue(key) ~= value then
			bot:setStorageValue(key, value)
		end
	end
	for id, before in pairs(saved.items) do
		local now = bot:getItemCount(id)
		if now > before then
			bot:removeItem(id, now - before, -1, false)
			fixed[#fixed + 1] = string.format("-%d x %d", now - before, id)
		elseif now < before then
			bot:addItem(id, before - now)
			fixed[#fixed + 1] = string.format("+%d x %d", before - now, id)
		end
	end
	local money = bot:getMoney()
	if money > saved.money then
		bot:removeMoney(money - saved.money)
		fixed[#fixed + 1] = string.format("-%d gold", money - saved.money)
	elseif money < saved.money then
		bot:addMoney(saved.money - money)
		fixed[#fixed + 1] = string.format("+%d gold", saved.money - money)
	end
	if bot:getBankBalance() ~= saved.bank then
		fixed[#fixed + 1] = string.format("bank %+d", saved.bank - bot:getBankBalance())
		bot:setBankBalance(saved.bank)
	end
	for name, had in pairs(saved.achievements) do
		if not had and bot:hasAchievement(name) then
			bot:removeAchievement(name)
			fixed[#fixed + 1] = "achievement " .. name
		end
	end
	if forgetTracker then
		for _, quest in ipairs(ES_T.QUESTS) do
			forgetTracker(bot, quest)
		end
	end
	return table.concat(fixed, ", ")
end

-- a member of the society at the given rank, every mission of the ranks below done (for the tests that start later)
function ES_T.makeRank(bot, rank)
	bot:setStorageValue(S.JoiningTheExplorers, 5)
	bot:setStorageValue(S.QuestLine, 5)
	local done = {
		{ { "TheIceDelivery", 8 }, { "TheButterflyHunt", 17 }, { "ThePlantCollection", 26 } },
		{ { "TheLizardUrn", 29 }, { "TheBonelordSecret", 32 }, { "TheOrcPowder", 35 } },
		{ { "TheElvenPoetry", 38 }, { "TheMemoryStone", 41 }, { "TheRuneWritings", 44 } },
	}
	for r = 1, rank - 1 do
		for _, pair in ipairs(done[r]) do
			bot:setStorageValue(S[pair[1]], pair[2])
		end
	end
	ExplorerSociety.syncQuestLine(bot)
end

-- the map items the quest uses (positions from our map; deploy/quests/truth/the-explorer-society.md)
ES_T.MAP = {
	icicles = { Position(32133, 31688, 9), 4994 }, -- Folda
	bells = { Position(32577, 32815, 7), 3874 },
	cauldron = { Position(32764, 32710, 7), 3885 },
	rose = { Position(32771, 32743, 7), 3878 },
	obelisk = { Position(32754, 32559, 9), 2199 }, -- Banuta, uid 3010
	dragon = { Position(32321, 31455, 9), 7295 }, -- Okolnir, uid 40042
	stalagmites = { Position(32078, 31217, 7), 6966 }, -- Hrodmir, uid 40043
	carvingPortHope = { Position(32665, 32736, 6), 25018 },
	carvingNorthport = { Position(32497, 31622, 6), 25019 },
	carvingLibertyBay = { Position(32358, 32807, 6), 25020 },
	carvingSvargrond = { Position(32321, 31137, 6), 25021 },
	frozenHuman = { Position(32358, 31393, 12), 15032 },
}
-- the quest boxes: [uid] = position
ES_T.BOXES = {
	[14029] = Position(32598, 31934, 15), -- Dwacatra, Uzgod's brooch
	[14030] = Position(33308, 32279, 12), -- the dark pyramid, the wrinkled parchment
	[14031] = Position(32967, 31719, 2), -- Ulderek's Rock, the strange powder
	[14032] = Position(32704, 31605, 14), -- Hellgate, the elven poetry book
	[14033] = Position(33152, 31640, 11), -- Edron, the memory stone
	[14034] = Position(32259, 31949, 14), -- Ghostlands, the spectral dress
	[14035] = Position(31937, 32771, 13), -- Calassa, the damaged logbook
	[40041] = Position(32957, 32834, 8), -- Chor, the funeral urn (a large amphora)
}

function ES_T.item(spot)
	local tile = Tile(spot[1])
	return tile and tile:getItemById(spot[2])
end

-- the item with this unique id on a square (ground included)
function ES_T.byUid(pos, uid)
	local tile = Tile(pos)
	for _, item in ipairs(tile and tile:getItems() or {}) do
		if item:getUniqueId() == uid then
			return item
		end
	end
	local ground = tile and tile:getGround()
	return ground and ground:getUniqueId() == uid and ground or nil
end

-- the messages the server sent the bot while fn ran
function ES_T.messagesOf(bot, fn)
	local got = {}
	local real = rawget(Player, "sendTextMessage")
	rawset(Player, "sendTextMessage", function(self, kind, text, ...)
		if self:getId() == bot:getId() then
			got[#got + 1] = tostring(text)
		end
		return real(self, kind, text, ...)
	end)
	local ok, err = pcall(fn)
	rawset(Player, "sendTextMessage", real)
	if not ok then
		error(err, 2)
	end
	return got
end

-- the Quest Log: a mission's name and text as the client shows them (nil when the quest or mission is not started)
function ES_T.mission(bot, index)
	local questId = Game.getQuestIdByName("The Explorer Society")
	if not questId or not bot:questIsStarted(questId) or not bot:missionIsStarted(questId, index) then
		return nil
	end
	return bot:getMissionName(questId, index), bot:getMissionDescription(questId, index)
end

-- an answer check for qw_lib: exactly these answers, in this order
function ES_T.exactly(...)
	local want = { ... }
	return function(answers)
		local ok = #answers == #want
		for i, w in ipairs(want) do
			ok = ok and answers[i] == w
		end
		return ok, (ok and "" or ("expected " .. table.concat(want, " | ") .. "; got ")) .. (#answers == 0 and "(nothing)" or table.concat(answers, " | "):sub(1, 400))
	end
end

-- a walkable protection-zone square near `center` with no NPC within 8 squares (so only the brought NPC hears the bot)
function ES_T.quietSpot(center)
	for radius = 0, 12 do
		for dx = -radius, radius do
			for dy = -radius, radius do
				if math.max(math.abs(dx), math.abs(dy)) == radius then
					local pos = Position(center.x + dx, center.y + dy, center.z)
					local tile = Tile(pos)
					if tile and tile:getGround() and tile:hasFlag(TILESTATE_PROTECTIONZONE) and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:getTopCreature() then
						local npcNear = false
						for _, c in ipairs(Game.getSpectators(pos, false, false, 9, 9, 9, 9)) do
							if c:isNpc() and c:getPosition():getDistance(pos) <= 8 then
								npcNear = true
							end
						end
						if not npcNear then
							return pos
						end
					end
				end
			end
		end
	end
	return nil
end

-- the NPCs' homes (spawn file, main map)
ES_T.NPCS = {
	Angus = Position(32670, 32730, 7),
	Mortimer = Position(32500, 31627, 7),
	Lurik = Position(32318, 31135, 7),
	Berenice = Position(32359, 32812, 7),
	Uzgod = Position(32664, 31894, 9),
	["The Queen of the Banshees"] = Position(32260, 31866, 14),
	["Captain Max"] = Position(32298, 32895, 6),
	Elvith = Position(32670, 31607, 7),
}

return ES_T
