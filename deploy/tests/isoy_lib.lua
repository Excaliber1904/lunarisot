-- In Service of Yalahar walkthroughs (P0-E, 2026-10-05; the truth sheet deploy/quests/truth/in-service-of-yalahar.md):
-- what isoy_palimuth.lua (Palimuth's side) and isoy_azerus.lua (Azerus' side) share. Bot Tester 1 talks to every NPC in
-- the order a player would (the answers checked against our lines, which follow CipSoft's transcripts), and the steps
-- that are not talk run through the quest's own handlers on the real map items. Kills without a death: a boss's death
-- handler gets it with the bot in its damage map. L.run puts the bot back afterwards: every quest storage, the guard
-- reports, the items, its gold, both Yalaharian looks and their addons, the achievements, the Quest Log tracker and its
-- place; the map items the walkthrough opened as they were.
--   local L = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/isoy_lib.lua")
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local L = { QW = QW }
local S = Storage.Quest.U8_4.InServiceOfYalahar
L.S = S
local KEYS = {}
for _, v in pairs(S) do
	if type(v) == "number" then
		KEYS[#KEYS + 1] = v
	end
end
local ES = Storage.Quest.U7_6.ExplorerSociety
local EXTRA_KEYS = { ES.QuestLine, ES.JoiningTheExplorers }
local ITEMS = { 9171, 2820, 8818, 8819, 8820, 8822, 8826, 8827, 8828, 8829, 8862, 8863, 8864, 50289, 9041, 3304 }
local ACHIEVEMENTS = { "Follower of Palimuth", "Follower of Azerus", "Turncoat", "Yalahari of Wisdom", "Yalahari of Power" }
local GUARDS = { "Barry", "Bruce", "Hal", "Oliver", "Peter", "Reed", "Tony" }

L.NPCS = {
	Wyrdin = Position(33266, 31835, 6),
	Timothy = Position(32787, 31226, 7),
	Palimuth = Position(32801, 31223, 7),
	Yalahari = Position(32801, 31188, 7),
	Reed = Position(32801, 31103, 7),
	Bruce = Position(32740, 31113, 7),
	Barry = Position(32884, 31160, 7),
	Hal = Position(32687, 31190, 7),
	Oliver = Position(32894, 31228, 7),
	Tony = Position(32694, 31256, 7),
	Peter = Position(32856, 31302, 7),
	["Mr. West"] = Position(32771, 31357, 6),
	Tamerin = Position(32659, 31211, 8),
	Siflind = Position(32360, 31030, 6),
	Maritima = Position(32902, 31167, 13),
}

local saved
function L.saved()
	return saved
end

local function storage(bot, key)
	return bot:getStorageValue(key)
end
L.storage = storage

-- calls a captured handler with a player's teleports recorded instead of done (the bot stays where it is)
function L.withoutTeleports(bot, fn)
	local real = rawget(Player, "teleportTo")
	local went = {}
	rawset(Player, "teleportTo", function(self, pos, ...)
		if self:getId() == bot:getId() then
			went[#went + 1] = Position(pos.x, pos.y, pos.z)
			return true
		end
		return real(self, pos, ...)
	end)
	local ok, err = pcall(fn)
	rawset(Player, "teleportTo", real)
	if not ok then
		error(err, 2)
	end
	return went
end

-- calls a captured handler and returns the server messages the bot got meanwhile
function L.messagesOf(bot, fn)
	local got = {}
	local realText, realCancel = rawget(Player, "sendTextMessage"), rawget(Player, "sendCancelMessage")
	rawset(Player, "sendTextMessage", function(self, kind, text, ...)
		if self:getId() == bot:getId() then
			got[#got + 1] = tostring(text)
		end
		return realText(self, kind, text, ...)
	end)
	rawset(Player, "sendCancelMessage", function(self, text, ...)
		if self:getId() == bot:getId() then
			got[#got + 1] = tostring(text)
		end
		return realCancel(self, text, ...)
	end)
	local ok, err = pcall(fn)
	rawset(Player, "sendTextMessage", realText)
	rawset(Player, "sendCancelMessage", realCancel)
	if not ok then
		error(err, 2)
	end
	return table.concat(got, " | ")
end

-- a quest_system2 chest; returns what the bot was told
function L.openChest(t, bot, pos, uid)
	local chest = QW.itemByUid(pos, uid)
	if not t.check(chest ~= nil, "the chest (uid " .. uid .. ") is on the map") then
		return ""
	end
	local handlers = t.capture("data-otservbr-global/scripts/actions/other/others/quest_system2.lua")
	return L.messagesOf(bot, function()
		handlers[1].onUse(bot, chest, chest:getPosition(), nil, chest:getPosition(), false)
	end)
end

-- a notes chest: a bag with both parts of the book, once; the bag is taken away again afterwards
local function notesChest(t, bot, pos, uid, key, title)
	local books = bot:getItemCount(2820)
	local said = L.openChest(t, bot, pos, uid)
	t.check(bot:getItemCount(2820) == books + 2 and storage(bot, S[key]) == 2 and said == "You have found a bag.",
		string.format('the chest gave both parts of the "%s" in a bag (%s 2; said: %s)', title, key, said))
	said = L.openChest(t, bot, pos, uid)
	t.check(bot:getItemCount(2820) == books + 2 and said:find("is empty", 1, true) ~= nil, "a second time, the chest is empty (" .. said .. ")")
	local backpack = bot:getSlotItem(CONST_SLOT_BACKPACK)
	for _, item in ipairs(backpack and backpack:getItems(true) or {}) do
		if item:getId() == 2853 and item:getItemCountById(2820) == 2 then
			item:remove()
			break
		end
	end
end

-- a boss's death handler, the bot in its damage map (created outside the Thais temple's protection zone: combat is
-- refused inside one). combatType: one the bosses neither block with armor nor resist (physical by default; armor can
-- swallow a test's small hit)
function L.killBosses(t, bot, script, names, combatType)
	local handlers = t.capture(script)
	local spot = Position(32312, 32122, 7)
	bot:teleportTo(Position(32313, 32122, 7))
	for _, name in ipairs(names) do
		local boss = Game.createMonster(name, spot, false, true)
		if t.check(boss ~= nil, name .. " for the test") then
			doTargetCombatHealth(bot:getId(), boss, combatType or COMBAT_PHYSICALDAMAGE, -10, -10, CONST_ME_NONE)
			boss:setTarget(nil)
			handlers[1].onDeath(boss)
			boss:remove()
		end
	end
	bot:teleportTo(saved.home)
end

-- one of Mr. West's men dies (P0-E2): created on a square of the Trade Quarter (`pos`, default beside a smuggler's spawn
-- in his tower), the bot put in its damage map from where it stands, its death handler (mr_west_men_kills.lua) given the
-- live creature, then removed (no real death: no Bestiary, no loot). Returns where it stood.
function L.killInTradeQuarter(t, bot, name, pos)
	local handlers = t.capture("data-otservbr-global/scripts/quests/in_service_of_yalahar/mr_west_men_kills.lua")
	local monster = Game.createMonster(name, pos or Position(32774, 31347, 5), true, true)
	if not t.check(monster ~= nil, name .. " for the test") then
		return nil
	end
	local at = monster:getPosition()
	bot:teleportTo(Position(32313, 32122, 7)) -- out of any protection zone, as killBosses
	doTargetCombatHealth(bot:getId(), monster, COMBAT_ENERGYDAMAGE, -5, -5, CONST_ME_NONE)
	monster:setTarget(nil)
	handlers[1].onDeath(monster)
	monster:remove()
	bot:teleportTo(saved.home)
	return at
end

function L.talk(npc, say, expect, extra)
	local s = { npc = npc, say = say, expect = expect }
	for k, v in pairs(extra or {}) do
		s[k] = v
	end
	return s
end
local talk = L.talk

function L.act(label, fn)
	return { act = fn, label = label }
end
local act = L.act

function L.checkState(t, bot, label, want)
	local wrong = {}
	for key, value in pairs(want) do
		local now = bot:getStorageValue(S[key])
		if now ~= value then
			wrong[#wrong + 1] = string.format("%s %d (want %d)", key, now, value)
		end
	end
	t.check(#wrong == 0, label .. (#wrong == 0 and "" or (": " .. table.concat(wrong, ", "))))
end
local checkState = L.checkState

function L.state(label, want)
	return act(label, function(t, bot)
		checkState(t, bot, label, want)
	end)
end
local state = L.state

-- appends the steps of list b to list a
function L.join(a, b)
	for _, s in ipairs(b) do
		a[#a + 1] = s
	end
	return a
end

-- The Way to Yalahar, missions 1 and 2, and mission 3 up to the alchemists' formulas in the bot's hands (the sides part
-- there: burnt for Palimuth, handed to Azerus)
function L.opening()
	return {
		-- The Way to Yalahar
		talk("Wyrdin", "hi", "Hello, what brings you {here}?"),
		talk("Wyrdin", "mission", "There is indeed something that needs our attention. In the far north, a new city named Yalahar has been discovered."),
		talk("Timothy", "hi", "Oh, hello! It's a pleasure to see a {visitor} from the continent."),
		talk("Timothy", "research notes", "Oh, you are the contact person of the academy? Here are the notes"),
		act("Timothy hands over the notes", function(t, bot)
			t.check(bot:getItemCount(9171) == saved.items[9171] + 1 and storage(bot, S.TheWayToYalahar) == 2, "Timothy gave the research notes with his first words (TheWayToYalahar 2)")
		end),
		talk("Timothy", "yes", "Excellent! You will find Palimuth near the entrance of the city centre."),
		talk("Timothy", "research notes", "You've already received my notes."),
		talk("Wyrdin", "hi", "Hello, what brings you {here}?"),
		talk("Wyrdin", "mission", "Did you bring the papers I asked you for?"),
		talk("Wyrdin", "yes", "Oh marvellous, please excuse me. I need to read this text immediately."),
		act("Wyrdin's reward", function(t, bot)
			t.check(bot:getMoney() == saved.money + 500 and bot:getItemCount(9171) == saved.items[9171] and storage(bot, S.TheWayToYalahar) == 3, "Wyrdin took the notes and paid 500 gold")
		end),
		talk("Wyrdin", "mission", "You've already delivered the research notes."),
		talk("Wyrdin", "bye", "Good luck on your travels, Bot Tester 1."),

		-- Mission 01: Something Rotten
		talk("Palimuth", "hi", "Greetings."),
		talk("Palimuth", "job", "I'm an Augur of the city of {Yalahar}."),
		talk("Palimuth", "mission", "You probably heard that we have numerous problems in different quarters of our city."),
		talk("Palimuth", "yes", "I'm pleased to hear that. We rarely meet outsiders that care about our problems."),
		talk("Palimuth", "mission", "I hope your first mission will not scare you off."),
		state("mission 1 taken", { Questline = 5, Mission01 = 1 }),
		act("the four sewer controls with a crowbar", function(t, bot)
			local crowbar = bot:addItem(3304, 1)
			for _, pipe in ipairs({ { 3071, Position(32823, 31161, 8) }, { 3072, Position(32842, 31250, 8) }, { 3073, Position(32795, 31152, 8) }, { 3074, Position(32796, 31191, 8) } }) do
				local target = QW.itemByUid(pipe[2], pipe[1])
				t.check(target ~= nil, "sewer control " .. pipe[1] .. " is on the map")
				if target then
					onUseCrowbar(bot, crowbar, bot:getPosition(), target, pipe[2], false)
				end
			end
			for _, c in ipairs(Game.getSpectators(bot:getPosition(), false, false, 3, 3, 3, 3)) do
				if c:isMonster() and c:getName() == "Rat" then
					c:remove() -- the second control's rats (they come where the player stands)
				end
			end
			checkState(t, bot, "all four sewer controls done", { SewerPipe01 = 1, SewerPipe02 = 1, SewerPipe03 = 1, SewerPipe04 = 1, Mission01 = 5 })
		end),
		talk("Palimuth", "hi", "Greetings."),
		talk("Palimuth", "mission", "So are you done with your work?"),
		talk("Palimuth", "yes", "Thank you very much. You have no idea how hard it was to find someone volunteering for that job."),

		-- Mission 02: Watching the Watchmen (the reports fetched in an order from the middle of the city: any order works
		-- since P0-E)
		talk("Palimuth", "mission", "We are still present at each quarter's city wall"),
		talk("Palimuth", "yes", "I must warn you, the quarters are in a horrible state."),
		state("mission 2 taken", { Questline = 7, Mission02 = 1 }),
		talk("Reed", "hi", nil),
		talk("Reed", "report", "You have NO idea what we have to endure each day"),
		talk("Reed", "report", false),
		talk("Barry", "hi", nil),
		talk("Barry", "report", "Oh my, where to begin with"),
		talk("Hal", "hi", nil),
		talk("Hal", "report", "Hicks! I... I..."),
		talk("Peter", "hi", nil),
		talk("Peter", "report", "A report? What do they think is happening here?"),
		talk("Bruce", "hi", nil),
		talk("Bruce", "report", "Well, .. <gives a short and precise report>."),
		talk("Tony", "hi", nil),
		talk("Tony", "report", "Uhm, report, eh?"),
		talk("Oliver", "hi", nil),
		talk("Oliver", "report", "Nobody knows the trouble I've seen"),
		state("all seven reports, middle of the city first", { Questline = 14, Mission02 = 8 }),
		talk("Palimuth", "hi", "Greetings."),
		talk("Palimuth", "mission", "Did you get all the reports my superiors asked for?"),
		talk("Palimuth", "yes", "Excellent! My superiors will be pleased to get these reports."),

		-- Mission 03: Death to the Deathbringer, up to the formulas
		talk("Palimuth", "mission", "I did my best to impress my superiors with your accomplishments"),
		state("mission 3 taken", { Questline = 16, NotesPalimuth = 1, Mission03 = 1 }),
		act("Palimuth's notes from the chest in his small room", function(t, bot)
			notesChest(t, bot, Position(32796, 31226, 7), 14037, "NotesPalimuth", "History of the Augur")
		end),
		talk("Palimuth", "hi", "Greetings."),
		talk("Palimuth", "mission", "Now you know as much as we do about the things happening in Yalahar."),
		talk("Yalahari", "hi", "Greetings."),
		talk("Yalahari", "mission", "With all the coming and going of strangers here"),
		act("Azerus' manifesto from the chest behind him", function(t, bot)
			notesChest(t, bot, Position(32795, 31185, 7), 14038, "NotesAzerus", "Manifest of the Yalahari")
		end),
		talk("Yalahari", "hi", "Greetings."),
		talk("Yalahari", "mission", "I'm mildly impressed by your previous deeds in our service."),
		talk("Yalahari", "mission", "The former alchemist quarter was struck by even more disasters"),
		talk("Palimuth", "hi", "Greetings."),
		talk("Palimuth", "mission", "This quarter has been sealed off years ago."),
		state("Palimuth's advice taken", { Questline = 21, DoorToBog = 1, Mission03 = 5 }),
		act("the diseased trio dies (their death handler, the bot in each damage map)", function(t, bot)
			L.killBosses(t, bot, "data-otservbr-global/scripts/quests/in_service_of_yalahar/creaturescritps_diseased_trio_kill.lua", { "Diseased Dan", "Diseased Bill", "Diseased Fred" })
			checkState(t, bot, "the three plague carriers count", { DiseasedDan = 1, DiseasedBill = 1, DiseasedFred = 1, AlchemistFormula = 0 })
		end),
		act("the alchemists' formulas from their box", function(t, bot)
			local said = L.openChest(t, bot, Position(32701, 31082, 8), 14039)
			t.check(bot:getItemCount(8818) == saved.items[8818] + 1 and storage(bot, S.AlchemistFormula) == 1, "the box gave the alchemists' formulas (AlchemistFormula 1; said: " .. said .. ")")
		end),
	}
end

-- Mission 06: the ghost charm on the strange carving, charged with four ghost residues (the same on both sides)
function L.charm()
	return act("the ghost charm on the strange carving, four ghost residues", function(t, bot)
		local carvingPos = Position(32776, 31062, 7)
		local carving = Tile(carvingPos):getItemById(596)
		local charm = bot:getItemById(8822, true)
		t.check(carving ~= nil and carving:getActionId() == 100 and charm ~= nil, "the strange carving (aid 100) and Azerus' ghost charm")
		local place = t.capture("data-otservbr-global/scripts/quests/in_service_of_yalahar/actions_charm.lua")
		place[1].onUse(bot, charm, bot:getPosition(), carving, carvingPos, false)
		local residues = t.capture("data-otservbr-global/scripts/quests/in_service_of_yalahar/actions_ghost.lua")
		for _ = 1, 4 do
			local placed
			for _, id in ipairs({ 8823, 8824, 8825, 8859 }) do
				placed = placed or Tile(carvingPos):getItemById(id)
			end
			local residue = bot:addItem(8826, 1)
			if placed and residue then
				residues[1].onUse(bot, residue, bot:getPosition(), placed, carvingPos, false)
			end
		end
		local charged = Tile(carvingPos):getItemById(8827)
		checkState(t, bot, "the charm charged (four residues)", { Questline = 37, Mission06 = 3 })
		if t.check(charged ~= nil, "a charged ghost charm lies on the carving") then
			charged:moveTo(bot:getSlotItem(CONST_SLOT_BACKPACK))
		end
		for _, c in ipairs(Game.getSpectators(bot:getPosition(), false, false, 3, 3, 3, 3)) do
			if c:isMonster() and c:getName() == "Tormented Ghost" then
				c:remove()
			end
		end
	end)
end

-- Mission 08: a matrix crystal from its chest on the factory's machine (8829 food, chest 3084; 8828 weapons, chest 3085)
function L.matrix(itemId, chestPos, chestUid, matrixState)
	return act("the matrix crystal on the factory's machine", function(t, bot)
		local said = L.openChest(t, bot, chestPos, chestUid)
		local crystal = bot:getItemById(itemId, true)
		t.check(crystal ~= nil, "the chest gave the " .. ItemType(itemId):getName() .. " (said: " .. said .. ")")
		local machinePos = Position(32884, 31248, 8)
		local machine = Tile(machinePos):getItemById(842)
		local use = t.capture("data-otservbr-global/scripts/quests/in_service_of_yalahar/actions_matrix.lua")
		if crystal and machine then
			use[1].onUse(bot, crystal, bot:getPosition(), machine, machinePos, false)
		end
		checkState(t, bot, "the machine runs the crystal's pattern", { MatrixState = matrixState, Questline = 46, Mission08 = 3 })
		t.check(bot:getItemCount(itemId) == saved.items[itemId], "the crystal is used up")
	end)
end

-- Mission 10: the last fight's teleport, Azerus' death, the final square (the same on both sides)
function L.lastFight()
	return act("the last fight (its teleports, Azerus' death, the final square)", function(t, bot)
		checkState(t, bot, "mission 10 taken", { Questline = 51, DoorToLastFight = 1, Mission10 = 2 })
		local teleports = t.capture("data-otservbr-global/scripts/quests/in_service_of_yalahar/movements_last_fight_teleport.lua")
		local into = QW.itemByUid(Position(32784, 31177, 9), 7809)
		local went = L.withoutTeleports(bot, function()
			teleports[1].onStepIn(bot, into, into:getPosition(), Position(32784, 31178, 9))
		end)
		t.check(#went == 1 and went[1] == Position(32783, 31174, 10), "the teleport takes the bot into the battle room")
		t.check(QW.itemByUid(Position(32783, 31166, 10), 3086) ~= nil, "the apparatus (the fight's globe, uid 3086) is there")
		local death = t.capture("data-otservbr-global/scripts/quests/in_service_of_yalahar/creaturescritps_azerus_kill.lua")
		local azerus = Game.createMonster("Azerus", Position(32783, 31166, 10), false, true)
		if t.check(azerus ~= nil, "an Azerus for his death handler") then
			local at = azerus:getPosition()
			death[1].onDeath(azerus)
			local portal = Tile(at):getItemById(1949)
			local teleport = portal and Teleport(portal:getUniqueId())
			t.check(teleport ~= nil and teleport:getDestination() == Position(32780, 31168, 14), "Azerus leaves a magic forcefield to the rift (32780,31168,14)")
			if portal then
				portal:remove()
			end
			local left = Monster(azerus:getId())
			if left then
				left:remove()
			end
		end
		local final = t.capture("data-otservbr-global/scripts/quests/in_service_of_yalahar/movements_morik.lua")
		local square = QW.itemByUid(Position(32781, 31162, 14), 3087)
		final[1].onStepIn(bot, square, square:getPosition(), Position(32781, 31163, 14))
		checkState(t, bot, "the army stopped (the final square)", { Questline = 52, Mission10 = 3 })
	end)
end

-- the outfit and one treasure chest (uid 3088 armor 8862, 3090 leg piece 8863, 3089 mask 8864, 30091 footwraps 50289),
-- then a vampiric crest for the addon (Blood Brothers)
function L.treasure(uid, itemId)
	return act("the outfit and the treasure room", function(t, bot)
		checkState(t, bot, "the reward step", { Questline = 53, DoorToReward = 1, Mission10 = 4 })
		-- hasOutfit knows only the bot's own sex's look (female 324, male 325)
		t.check(bot:hasOutfit(bot:getSex() == PLAYERSEX_FEMALE and 324 or 325), "the Yalaharian outfit")
		local chest
		for y = 31200, 31215 do
			for x = 32770, 32782 do
				chest = chest or QW.itemByUid(Position(x, y, 7), uid)
			end
		end
		if t.check(chest ~= nil, "the treasure chest (uid " .. uid .. ") is there") then
			local handlers = t.capture("data-otservbr-global/scripts/quests/in_service_of_yalahar/actions_reward.lua")
			handlers[1].onUse(bot, chest, chest:getPosition(), nil, chest:getPosition(), false)
		end
		t.check(bot:getItemCount(itemId) == saved.items[itemId] + 1, "the chest gave the " .. ItemType(itemId):getName())
		checkState(t, bot, "one prize only", { Questline = 54, Mission10 = 5 })
		bot:addItem(9041, 1)
	end)
end

-- the addon from Palimuth for the crest (1 for Palimuth's side, 2 for Azerus'), and the Quest Log at the end
function L.addon(addon, achievement)
	return {
		talk("Palimuth", "hi", "Greetings."),
		talk("Palimuth", "addon", "Did you bring me the vampiric crest?"),
		talk("Palimuth", "yes", "Great! Here, take this yalaharian addon in a return."),
		talk("Palimuth", "addon", "There are no more addons available for you at this time."),
		act("the addon, the crest turned in", function(t, bot)
			local own = bot:getSex() == PLAYERSEX_FEMALE and 324 or 325
			local other = 3 - addon
			local hadOther = math.floor((saved.outfits[own] or 0) / other) % 2 == 1
			t.check(bot:hasOutfit(own, addon) and bot:hasOutfit(own, other) == hadOther, "the Yalaharian addon " .. addon .. " only")
			t.check(bot:getItemCount(9041) == saved.items[9041] and bot:hasAchievement(achievement), "the crest turned in; \"" .. achievement .. "\"")
			local questId = Game.getQuestIdByName("In Service of Yalahar")
			local open = {}
			for index, mission in ipairs(Game.getQuest(questId).missions) do
				if not bot:missionIsCompleted(questId, index) then
					open[#open + 1] = mission.name
				end
			end
			t.check(#open == 0, "the Quest Log: all ten missions completed" .. (#open > 0 and (" (open: " .. table.concat(open, ", ") .. ")") or ""))
		end),
	}
end

-- the walkthrough with the bot's state saved first and put back at the end; restore(t, bot) for a side's own map items
function L.run(t, steps, restore)
	QW.run(t, {
		npcs = L.NPCS,
		steps = steps,
		setup = function(t, bot)
			saved = { storages = {}, items = {}, money = bot:getMoney(), outfits = {}, achievements = {}, guards = {}, home = bot:getPosition() }
			for _, key in ipairs(KEYS) do
				saved.storages[key] = bot:getStorageValue(key)
				bot:setStorageValue(key, -1)
			end
			for _, key in ipairs(EXTRA_KEYS) do
				saved.storages[key] = bot:getStorageValue(key)
			end
			bot:setStorageValue(ES.QuestLine, math.max(5, saved.storages[ES.QuestLine]))
			bot:setStorageValue(ES.JoiningTheExplorers, math.max(5, saved.storages[ES.JoiningTheExplorers]))
			for _, id in ipairs(ITEMS) do
				saved.items[id] = bot:getItemCount(id)
			end
			-- both Yalaharian looks (Palimuth gives both; hasOutfit sees only the bot's own sex's), as last saved: the
			-- engine keeps a character's outfits as storage keys 10001001.. with value lookType * 65536 + addons
			local resultId = db.storeQuery(string.format("SELECT `value` FROM `player_storage` WHERE `player_id` = %d AND `key` > 10001000 AND `key` <= 10001500", bot:getGuid()))
			if resultId then
				repeat
					local value = Result.getNumber(resultId, "value")
					local lookType = math.floor(value / 65536)
					if lookType == 324 or lookType == 325 then
						saved.outfits[lookType] = value % 4
					end
				until not Result.next(resultId)
				Result.free(resultId)
			end
			for _, name in ipairs(ACHIEVEMENTS) do
				saved.achievements[name] = bot:hasAchievement(name)
			end
			local kv = bot:kv():scoped(InServiceOfYalahar.KV)
			for _, guard in ipairs(GUARDS) do
				saved.guards[guard] = kv:get("report-" .. guard:lower()) or false -- false, not nil: pairs() must see it
				kv:remove("report-" .. guard:lower())
			end
		end,
		finish = function(t, bot)
			if restore then
				restore(t, bot)
			end
			for key, value in pairs(saved.storages) do
				bot:setStorageValue(key, value)
			end
			for id, count in pairs(saved.items) do
				local now = bot:getItemCount(id)
				if now > count then
					bot:removeItem(id, now - count)
				end
			end
			local money = bot:getMoney()
			if money > saved.money then
				bot:removeMoney(money - saved.money)
			elseif money < saved.money then
				bot:addMoney(saved.money - money)
			end
			local gone = {}
			for _, lookType in ipairs({ 324, 325 }) do
				local addons = saved.outfits[lookType]
				if not addons then
					gone[#gone + 1] = lookType
				else
					for _, addon in ipairs({ 1, 2 }) do
						if math.floor(addons / addon) % 2 == 0 then
							bot:removeOutfitAddon(lookType, addon)
						end
					end
				end
			end
			if #gone > 0 then
				bot:removeOutfitsForever(gone)
			end
			for name, had in pairs(saved.achievements) do
				if not had and bot:hasAchievement(name) then
					bot:removeAchievement(name)
				end
			end
			local kv = bot:kv():scoped(InServiceOfYalahar.KV)
			for guard, value in pairs(saved.guards) do
				if value then
					kv:set("report-" .. guard:lower(), value)
				else
					kv:remove("report-" .. guard:lower())
				end
			end
			AFT.forgetTracker(bot, "In Service of Yalahar")
			local wrongItems = {}
			for id, count in pairs(saved.items) do
				if bot:getItemCount(id) ~= count then
					wrongItems[#wrongItems + 1] = id .. ":" .. bot:getItemCount(id)
				end
			end
			t.check(#wrongItems == 0 and bot:getMoney() == saved.money and bot:getStorageValue(S.Questline) == saved.storages[S.Questline], "the bot is as before (items, gold, questline)" .. (#wrongItems > 0 and (": " .. table.concat(wrongItems, " ")) or ""))
		end,
	})
end

return L
