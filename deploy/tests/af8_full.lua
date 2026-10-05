-- An Ancient Feud from start to finish in one run (deploy/LION-SANCTUM-DESIGN.md), Bot Tester 1 from "never started" to
-- the end: Daniel, Domizian, the three places, a talking skull at night, Domizian's report, Rhargu's demand, the food
-- made with the real item scripts, her torch, the torch failing, Domizian's ritual, the phrase heard by the real
-- listener next to the door, the flower chopped, the torch blessed at the altar, the shrine burnt, the three hundred
-- (two real kills and the last one, the counter set in between), the Lion Ring worn, the column, the statue, the
-- four beasts' items from the reward rule, the mosaic into Heliodor's room, Heliodor, the mosaic back (caught), and
-- Domizian's reward and trade. The bot never stays in a hunting area (one-tick visits; the NPCs among monsters come
-- to the temple for the talk). Everything given or gained (items, experience, the achievement, the werehyaenas'
-- Bestiary counts) is taken back; the kills give the bot no weapon proficiency (a small hit for the credit, the
-- killing blow by no one, as rm_lib). Needs 1 bot (run.ps1 -Bots 1 -Seconds 160 af8_full).
local AF = AncientFeud
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")

-- the Bestiary kill counters of the two real kills' races (storage 61305000 + race id): werehyaena, werehyaena shaman
local RACES = { 1963, 1964 }

local T, snap, home, expBefore, hadAchievement, bestiary
local items, entrances, sanctum, listener
local realNight = AF.isNight
local restoreSkulls, restoreRhargu = function() end, function() end

local SQUARES = { PoolOfBlood = Position(33153, 32436, 11), Stonepile = Position(33200, 32443, 11), Pagoda = Position(33204, 32432, 10) }
local SHRINE = Position(33200, 32440, 11)
local DOOR_SOUTH = Position(33124, 32262, 10)
local RAT_SPOT = Position(32312, 32122, 7)
local CAMPFIRE = Position(33160, 32394, 11)
local TO_MOSAIC = Position(33120, 32310, 12)
local BACK_MOSAIC = Position(33129, 32320, 12)
local ACHIEVEMENT = "Drama in Darama"

local function key(p)
	return string.format("%d,%d,%d", p.x, p.y, p.z)
end

local function starts(text)
	return function(answers)
		local first = answers[1] or ""
		return #answers == 1 and first:sub(1, #text) == text, first:sub(1, 70) .. "..."
	end
end

local function stageAfter(text, stage)
	return function(answers, bot)
		local first = answers[1] or ""
		local ok = #answers == 1 and first:sub(1, #text) == text and AF.stage(bot) == stage
		return ok, string.format("%s... (stage %d)", first:sub(1, 60), AF.stage(bot))
	end
end

local function byeThen(fn)
	return function(answers, bot)
		local ok, err = pcall(fn, bot)
		if not ok then
			T.check(false, "Lua error: " .. tostring(err))
		end
		return #answers >= 1, table.concat(answers, " | ")
	end
end

local function cleanUp(bot)
	restoreSkulls()
	restoreSkulls = function() end
	restoreRhargu()
	restoreRhargu = function() end
	AF.isNight = realNight
	if bot then
		AFT.reset(bot)
		AFT.restoreItems(bot, snap)
		local gained = bot:getExperience() - expBefore
		if gained > 0 then
			bot:removeExperience(gained, false)
		end
		if not hadAchievement then
			bot:removeAchievement(ACHIEVEMENT)
		end
		for race, value in pairs(bestiary or {}) do
			bot:setStorageValue(61305000 + race, value)
		end
	end
end

-- after Domizian's first speech: the three places, and the skulls come to the temple for the night talk
local function investigate(bot)
	local here = bot:getPosition()
	local found = 0
	for _, place in ipairs(AF.PLACES) do
		if AFT.visit(bot, SQUARES[place.key], here, function(v)
			return AF.flag(v, place.key)
		end) then
			found = found + 1
		end
	end
	T.check(found == 3, "the three places found (" .. found .. " of 3)")
	local skulls = AFT.npcsNear(Position(33164, 32492, 11), "a Skull", 2)
	restoreSkulls = AFT.moveNpcs(skulls, AFT.freeRow(home, 2))
	AF.isNight = function()
		return true
	end
end

local function afterSkull()
	restoreSkulls()
	restoreSkulls = function() end
	AF.isNight = realNight
	local rhargu = AFT.npcsNear(Position(33171, 32536, 12), "Rhargu", 3)
	restoreRhargu = AFT.moveNpcs(rhargu, AFT.freeRow(home, 1))
end

-- Rhargu's food, made with the real item scripts (the rats are created away from the bot)
local function makeFood(bot)
	bot:addItem(AF.ITEM.NET, 1)
	local netItem = bot:getItemById(AF.ITEM.NET, true)
	AF.NET_CHANCE = 100
	for _ = 1, 5 do
		local rat = Game.createMonster("Cave Rat", RAT_SPOT, true, true)
		items[AF.ITEM.NET].onUse(bot, netItem, netItem:getPosition(), rat, rat:getPosition(), false)
	end
	AF.NET_CHANCE = 20
	bot:addItem(AF.ITEM.SALT, 5)
	for _ = 1, 5 do
		local salt, rat = bot:getItemById(AF.ITEM.SALT, true), bot:getItemById(AF.ITEM.CAVE_RAT, true)
		items[AF.ITEM.SALT].onUse(bot, salt, salt:getPosition(), rat, rat:getPosition(), false)
	end
	local cask = bot:getItemById(AF.ITEM.EMPTY_CASK, true)
	for _ = 1, 5 do
		local salted = bot:getItemById(AF.ITEM.SALTED_RAT, true)
		items[AF.ITEM.SALTED_RAT].onUse(bot, salted, salted:getPosition(), cask, cask:getPosition(), false)
	end
	bot:addItem(AF.ITEM.HYDRA_EGG, 1)
	local egg = bot:getItemById(AF.ITEM.HYDRA_EGG, true)
	items[AF.ITEM.HYDRA_EGG].onUse(bot, egg, egg:getPosition(), Tile(CAMPFIRE):getItemById(AF.ITEM.POT_CAMPFIRE), CAMPFIRE, false)
	bot:addItem(AF.ITEM.HAUNCH, 1)
	bot:addItem(AF.ITEM.LIONS_MANE, 5)
	T.check(AF.hasFood(bot), "Rhargu's food made: a full cask (net, salt, five rats), a hard-boiled egg (the campfire), the haunch, five lion's manes")
end

local function torchFails(bot)
	restoreRhargu()
	restoreRhargu = function() end
	local torch = bot:getItemById(AF.ITEM.TORCH, true)
	items[AF.ITEM.TORCH].onUse(bot, torch, torch:getPosition(), Tile(SHRINE):getItemById(1783), SHRINE, false)
	T.check(AF.stage(bot) == AF.STAGE.TORCH_FAILED, "the torch at the bone shrine: it fails (stage 5)")
end

local function ritual(bot)
	local here = bot:getPosition()
	-- the phrase, heard by the real listener (the talkaction's handler) next to the door
	AFT.visit(bot, DOOR_SOUTH, here, function(v)
		listener.onSay(v, "The sun guides our hearts. The moon guards our dreams", "", TALKTYPE_SAY)
	end)
	T.check(bot:getStorageValue(AF.DOOR) == 1, "the phrase next to the sanctum's door: the door's key")
	-- a picked flower, chopped with a cleaver
	bot:addItem(AF.ITEM.FLOWER, 1)
	bot:addItem(3471, 1)
	local cleaver, flower = bot:getItemById(3471, true), bot:getItemById(AF.ITEM.FLOWER, true)
	items[3471].onUse(bot, cleaver, cleaver:getPosition(), flower, flower:getPosition(), false)
	-- the petals sprinkled at the altar (a one-tick visit in the sanctum)
	AFT.visit(bot, AF.POS.altar, here, function(v)
		local torch, petals = v:getItemById(AF.ITEM.TORCH, true), v:getItemById(AF.ITEM.PETALS, true)
		items[AF.ITEM.PETALS].onUse(v, petals, petals:getPosition(), torch, torch:getPosition(), false)
	end)
	local sparkling = bot:getItemById(AF.ITEM.SPARKLING_TORCH, true)
	T.check(sparkling ~= nil, "the flower chopped with a cleaver, the petals sprinkled at the altar: the torch sparkles")
	items[AF.ITEM.SPARKLING_TORCH].onUse(bot, sparkling, sparkling:getPosition(), Tile(SHRINE):getItemById(1783), SHRINE, false)
	T.check(AF.stage(bot) == AF.STAGE.SHRINE_BURNT, "the sparkling torch burns the shrine (stage 7)")
end

-- the three hundred: two real kills, the counter set to 299, the last one real (outside the Thais temple)
local function hunt(bot)
	local here = bot:getPosition()
	bot:teleportTo(RAT_SPOT)
	local victim = Position(RAT_SPOT.x + 1, RAT_SPOT.y, RAT_SPOT.z)
	-- the bot's small hit puts it in the damage map (the kill rule's credit); the killing blow by no one, its target
	-- cleared first, so no one gets the weapon proficiency (Monster::death gives it to the last hitter or the target)
	local function kill(player, name)
		local m = Game.createMonster(name, victim, false, true)
		doTargetCombatHealth(player:getId(), m, COMBAT_ENERGYDAMAGE, -5, -5, CONST_ME_NONE)
		m:setTarget(nil)
		local amount = m:getMaxHealth() * 5
		doTargetCombatHealth(0, m, COMBAT_PHYSICALDAMAGE, -amount, -amount, CONST_ME_NONE)
	end
	kill(bot, "werehyaena")
	kill(bot, "werehyaena shaman")
	addEvent(function()
		local b = Player(bot:getId())
		if not b then
			return
		end
		T.check(AF.kills(b) == 2, "two real kills counted (" .. AF.kills(b) .. ")")
		b:setStorageValue(AF.STORAGE.Kills, 299)
		kill(b, "werehyaena")
		addEvent(function()
			local c = Player(bot:getId())
			if c then
				T.check(AF.kills(c) == 300, "the 300th kill (" .. AF.kills(c) .. ")")
				c:teleportTo(here)
			end
		end, 300)
	end, 300)
end

local function sanctumWay(bot)
	-- the Lion Ring worn, the column down (a one-tick visit), the statue
	bot:removeItem(AF.ITEM.RING, 1)
	bot:addItem(AF.ITEM.RING, 1, false, 1, CONST_SLOT_RING)
	local here = bot:getPosition()
	local down = AFT.visit(bot, AF.POS.upperSanctum, here, function(v)
		local column = Tile(AF.POS.columnDown):getItemById(33085)
		entrances[key(AF.POS.columnDown)].onUse(v, column, AF.POS.columnDown, column, AF.POS.columnDown, false)
		return v:getPosition()
	end)
	T.check(down == AF.POS.lowerSanctum, "wearing the Lion Ring, the column takes the bot down")
	local statue = Tile(AF.POS.statue):getItemById(34110)
	sanctum[key(AF.POS.statue)].onUse(bot, statue, AF.POS.statue, statue, AF.POS.statue, false)
	T.check(AF.stage(bot) == AF.STAGE.STATUE and bot:getStorageValue(AF.STORAGE.BossDoor) == 1, "the statue: prove yourself, the boss room's key (stage 10)")
	-- the four beasts: their reward rule gives each item to a player on this step (what the reward chest holds)
	for name, id in pairs(AF.BOSS_ITEMS) do
		local loot = AF.addBossItem(Game.getMonsterTypes()[name], bot, {})
		if loot[id] then
			bot:addItem(id, loot[id].count)
		end
	end
	sanctum[key(AF.POS.statue)].onUse(bot, statue, AF.POS.statue, statue, AF.POS.statue, false)
	T.check(AF.stage(bot) == AF.STAGE.AUDIENCE, "the four items at the statue: the way to Heliodor (stage 11)")
	-- the mosaic: the bot lands in Heliodor's room on the next cycle (no monsters there)
	AFT.visit(bot, TO_MOSAIC, here, function() end)
end

local function heliodorBack(bot)
	-- the mosaic back: its teleport to the statue room (werelions) is caught
	local own = rawget(Player, "teleportTo")
	local real = Player.teleportTo
	local botId = bot:getId()
	AncientFeudCaught = nil
	Player.teleportTo = function(self, destination, ...)
		-- only the mosaic's move: the talk helper moves the bot to Domizian in the same tick, before it
		if self:getId() == botId and AncientFeudCaught == nil and destination.z == AF.POS.statueRoom.z and destination.x == AF.POS.statueRoom.x and destination.y == AF.POS.statueRoom.y then
			AncientFeudCaught = Position(destination.x, destination.y, destination.z)
			rawset(Player, "teleportTo", own)
			return true
		end
		return real(self, destination, ...)
	end
	real(bot, BACK_MOSAIC)
	addEvent(function()
		rawset(Player, "teleportTo", own)
	end, 600)
end

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Daniel Steelsoul", lines = {
		{ "hi", function(a) return #a == 1, a[1] or "" end },
		{ "lion", starts("Lately I heard rumours about the curse.") },
		{ "yes", stageAfter("Then please travel to Darashia", AF.STAGE.SENT) },
		{ "bye", "PRAISE TO BANOR!" },
	} },
	{ npc = "Domizian", lines = {
		{ "hi", "Greetings, traveller!" },
		{ "curse", stageAfter("So, Daniel Steelsoul sent you?", AF.STAGE.INVESTIGATE) },
		{ "bye", byeThen(investigate) },
	} },
	{ npc = "a Skull", lines = {
		{ "hi", "Greetings, traveller!" },
		{ "undead", starts("Listen: The undead of Drefia") },
		{ "leader", starts("A fierce and cunning hyaena named Rhargu.") },
		{ "bye", byeThen(afterSkull) },
	} },
	{ npc = "Domizian", lines = {
		{ "hi", "Greetings, traveller!" },
		{ "mission", stageAfter("So, the werehyaenas are indeed working together", AF.STAGE.REPORTED) },
		{ "bye", "Farewell." },
	} },
	{ npc = "Rhargu", lines = {
		{ "hi", "Grr. Intruder!" },
		{ "curse", starts("None of your business, the undead!") },
		{ "bye", byeThen(makeFood) },
	} },
	{ npc = "Rhargu", lines = {
		{ "hi", "Grr. Intruder!" },
		{ "curse", "Do you have my food?" },
		{ "yes", stageAfter("Give me! And take this. A special torch", AF.STAGE.TORCH) },
		{ "bye", byeThen(torchFails) },
	} },
	{ npc = "Domizian", lines = {
		{ "hi", "Greetings, traveller!" },
		{ "destroy", stageAfter("I guess you need something holy", AF.STAGE.RITUAL) },
		{ "bye", byeThen(ritual) },
	} },
	{ npc = "Domizian", lines = {
		{ "hi", "Greetings, traveller!" },
		{ "mission", stageAfter("You destroyed the pact", AF.STAGE.KILLS) },
		{ "bye", byeThen(hunt) },
	} },
	{ npc = "Domizian", lines = {
		{ "hi", "Greetings, traveller!" },
		{ "kill", function(answers, bot)
			local first = answers[1] or ""
			return first:sub(1, 22) == "Yes, there are less of" and AF.stage(bot) == AF.STAGE.RING and bot:getItemCount(AF.ITEM.RING) == 1, "the ring speech, the Lion Ring, stage 9"
		end },
		{ "bye", byeThen(sanctumWay) },
		-- (a step for the mosaic's move, which comes on the next cycle; Domizian is far away by then)
		{ "hi", function(answers, bot)
			return bot:getPosition() == AF.POS.heliodorRoom, "the mosaic took the bot into Heliodor's room"
		end },
	} },
	{ npc = "Heliodor", lines = {
		{ "hi", function(answers, bot)
			-- (before this talk the mosaic took the bot into Heliodor's room)
			return #answers == 1 and answers[1] == "Greetings!", answers[1] or ""
		end },
		{ "curse", function(answers, bot)
			local first = answers[1] or ""
			return first:sub(1, 30) == "Alas, this is a very interesti" and AF.stage(bot) == AF.STAGE.HELIODOR and bot:hasAchievement(ACHIEVEMENT), "Heliodor's story, stage 12, Drama in Darama"
		end },
		{ "bye", byeThen(heliodorBack) },
	} },
	{ npc = "Domizian", lines = {
		{ "hi", function(answers)
			local caught = AncientFeudCaught
			AncientFeudCaught = nil
			T.check(caught ~= nil and caught == AF.POS.statueRoom, "Heliodor's mosaic sends the bot back to the statue room")
			return #answers == 1 and answers[1] == "Greetings, traveller!", answers[1] or ""
		end },
		{ "mission", function(answers, bot)
			local first = answers[1] or ""
			local done = AF.stage(bot) == AF.STAGE.DONE and bot:getStorageValue(AF.SHORTCUT) == 1 and bot:getItemCount(AF.ITEM.MOSAIC_MANE) == 1 and bot:getItemCount(AF.ITEM.MOSAIC_HEAD) == 1
			return first:sub(1, 32) == "You found Heliodor and told him " and done, "the reward: both lion mosaics, the shortcuts, stage 13"
		end },
		{ "trade", "Of course, let me see what you have." },
		{ "bye", function(answers, bot)
			-- the Quest Log: both missions completed
			local questId
			for id, q in pairs(Quests) do
				if q.name == "Grimvale Quest" then
					questId = id
				end
			end
			local completed = questId and bot:missionIsCompleted(questId, 1) and bot:missionIsCompleted(questId, 2)
			T.check(completed == true, "the Quest Log: An Ancient Feud and Rhargu's Demand completed")
			cleanUp(bot)
			return #answers == 1, table.concat(answers, " | ") .. " (everything taken back)"
		end },
	} },
})

return function(t)
	T = t
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	AFT.reset(bot)
	snap = AFT.snapshot(bot)
	home = bot:getPosition()
	expBefore = bot:getExperience()
	hadAchievement = bot:hasAchievement(ACHIEVEMENT)
	bestiary = {}
	for _, race in ipairs(RACES) do
		bestiary[race] = bot:getStorageValue(61305000 + race)
	end
	items = AFT.handlers(t, AFT.ITEMS_SCRIPT)
	local _, byPos = AFT.handlers(t, "data-otservbr-global/scripts/quests/grimvale/actions_ancient_feud_entrances.lua")
	entrances = byPos
	_, sanctum = AFT.handlers(t, "data-otservbr-global/scripts/quests/grimvale/ancient_feud_sanctum.lua")
	for _, object in ipairs(t.capture("data-otservbr-global/scripts/quests/grimvale/ancient_feud_events.lua")) do
		if object.kind == "TalkAction" then
			listener = object
		end
	end
	t.check(listener ~= nil and listener.onSay ~= nil, "the phrase listener (a talkaction) is there")
	addEvent(function()
		cleanUp(nil)
	end, 150 * 1000)
	dialogue(t)
end
