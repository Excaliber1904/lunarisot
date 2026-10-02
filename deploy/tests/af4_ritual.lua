-- An Ancient Feud, step 4 (deploy/LION-SANCTUM-DESIGN.md): Rhargu's torch fails at the bone shrine (TibiaWiki's
-- message, stage 5); Domizian: "mission" the report again, then his ritual for "destroy"/"shrine" (stage 6) and again
-- for "mission"; the phrase (AncientFeud.onPhrase: the words,
-- near the door, from stage 6; GOD's client says it for real in af4_phrase_*); the three doors' keys and the
-- sanctum door opened for real in a one-tick visit; the lion's mane flower chopped by every tool TibiaWiki names, in
-- the backpack and on the ground; the petals anywhere (lost, our message) and on the mosaic square in front of the
-- book altar (one-tick visit: the torch sparkles); the sparkling torch burns the shrine (stage 7); Domizian's
-- three hundred for "shrine destroyed" (stage 8: "shrine" no longer means the ritual). The visits happen between talks (a teleport would end a talk). Bot Tester 1's quest
-- storages and items are reset before and after. Needs 1 bot (run.ps1 -Bots 1 -Seconds 80 af4_ritual).
local AF = AncientFeud
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")

local SHRINE = Position(33200, 32440, 11)
local DOOR = AF.POS.phraseDoor
local DOOR_SOUTH = Position(33124, 32262, 10)
local RITUAL = "I guess you need something holy or at least blessed to destroy this evil site. The werelions know a ritual that allows you to bless fire in general. It should work with this torch, too. ... But you can do that only at a special altar in our sanctum. Go to the Lion's Rock in the north-west of Darashia. Descend to the area where the most noble lions are guarding a secret entrance. ... There is a door, you can only open if you know the right phrase. It is: 'The sun guides our hearts. The moon guards our dreams'. Down there you will find a room with a mosaic, showing a sun and a moon. ... There is an altar where you can bless the torch. You have to find a lion mane flower and chop the petals up small. Then sprinkle the chopped petals into the flame while standing at the altar. ... Thus, the fire will be blessed and should be able to burn down the evil bone shrine."
local REPORT = "So, the werehyaenas are indeed working together with Drefia's undead. That's very dangerous, to say the least. Please, if you can, find a way to stop this."
local KILLS = "You destroyed the pact between the werehyaenas and the undead! You did Darashia a great favour, that's for sure. But there are still so many of them, they could be a real threat to the caravans that try to reach the city. ... Please, kill three hundred of those ferocious werehyaenas and their shamans."
local PHRASE = "The sun guides our hearts. The moon guards our dreams"

local T -- the test (extra checks inside the talk's steps)
local snap, items, skinning, door

local function one(text, extra)
	return function(answers, bot)
		local ok = #answers == 1 and answers[1] == text
		local detail = table.concat(answers, " | ")
		if ok and extra and bot then
			local good, more = extra(bot)
			ok, detail = good, detail .. " (" .. more .. ")"
		end
		return ok, detail
	end
end

local function shrineItem()
	return Tile(SHRINE) and Tile(SHRINE):getItemById(1783)
end

-- after a farewell: run fn(bot) (visits and item checks), then check the farewell itself
local function byeThen(fn)
	return function(answers, bot)
		local ok, err = pcall(fn, bot)
		if not ok then
			T.check(false, "Lua error: " .. tostring(err))
		end
		return #answers == 1 and answers[1] == "Farewell.", table.concat(answers, " | ")
	end
end

-- the phrase: refused before the ritual, far away, half of it, in a private channel; accepted next to the door
local function phraseChecks(bot)
	local here = bot:getPosition()
	AF.setStage(bot, AF.STAGE.TORCH_FAILED)
	local early = AFT.visit(bot, DOOR_SOUTH, here, function(v)
		return AF.onPhrase(v, PHRASE, TALKTYPE_SAY)
	end)
	AF.setStage(bot, AF.STAGE.RITUAL)
	local far = AF.onPhrase(bot, PHRASE, TALKTYPE_SAY)
	local keyBefore = bot:getStorageValue(AF.DOOR)
	local said = AFT.visit(bot, DOOR_SOUTH, here, function(v)
		return {
			wrong = AF.onPhrase(v, "The sun guides our hearts", TALKTYPE_SAY),
			private = AF.onPhrase(v, PHRASE, TALKTYPE_PRIVATE_PN),
			right = AF.onPhrase(v, "'the SUN guides our hearts, the moon guards our dreams!'", TALKTYPE_SAY),
		}
	end)
	T.check(early == false and far == false and keyBefore == -1 and said.wrong == false and said.private == false and said.right == true and bot:getStorageValue(AF.DOOR) == 1,
		"the phrase: refused before the ritual, far away, half of it and in a private channel; accepted next to the door in any case and punctuation; the door's key set")
end

-- the sanctum's door for real: without the key sealed, with it open (one-tick visits; it closes behind the bot)
local function doorChecks(bot)
	local here = bot:getPosition()
	local msgs = AFT.captureMessages(bot)
	bot:setStorageValue(AF.DOOR, -1)
	local sealed = AFT.visit(bot, DOOR_SOUTH, here, function(v)
		local d = Tile(DOOR):getItemById(5122)
		door[5122].onUse(v, d, DOOR, d, DOOR, false)
		return Tile(DOOR):getItemById(5122) ~= nil and v:getPosition() == DOOR_SOUTH
	end)
	bot:setStorageValue(AF.DOOR, 1)
	local opened = AFT.visit(bot, DOOR_SOUTH, here, function(v)
		local d = Tile(DOOR):getItemById(5122)
		door[5122].onUse(v, d, DOOR, d, DOOR, false)
		return Tile(DOOR):getItemById(5123) ~= nil and v:getPosition() == DOOR
	end)
	local closed = Tile(DOOR):getItemById(5122) ~= nil
	if not closed then
		local open = Tile(DOOR):getItemById(5123)
		if open then
			open:transform(5122)
		end
	end
	msgs.stop()
	T.check(sealed and msgs.messages[1] == "The door seems to be sealed against unwanted intruders." and opened and closed,
		string.format("the sanctum's door: sealed without the key (%s), opens with it and the bot steps in (%s), closed again behind it (%s)", tostring(sealed), tostring(opened), tostring(closed)))
end

-- every tool TibiaWiki names chops a flower in the backpack; the kitchen knife one on the ground too; then the petals
-- in the wrong place
local function chopChecks(bot)
	local cap = AFT.captureMessages(bot)
	local function knife(it, flower)
		return onUseKitchenKnife(bot, it, it:getPosition(), flower, flower:getPosition(), false)
	end
	local tools = {
		{ id = 3469, name = "kitchen knife", use = knife },
		{ id = 9594, name = "sneaky stabber of eliteness", use = knife },
		{ id = 9598, name = "whacking driller of fate", use = knife },
		{ id = 5908, name = "obsidian knife", use = function(it, flower) return skinning[5908].onUse(bot, it, it:getPosition(), flower, flower:getPosition(), false) end },
		{ id = 3471, name = "cleaver", use = function(it, flower) return items[3471].onUse(bot, it, it:getPosition(), flower, flower:getPosition(), false) end },
		{ id = 3462, name = "small axe", use = function(it, flower) return items[3462].onUse(bot, it, it:getPosition(), flower, flower:getPosition(), false) end },
	}
	for _, tool in ipairs(tools) do
		cap.clear()
		bot:addItem(tool.id, 1)
		bot:addItem(AF.ITEM.FLOWER, 1)
		local before = bot:getItemCount(AF.ITEM.PETALS)
		local ret = tool.use(bot:getItemById(tool.id, true), bot:getItemById(AF.ITEM.FLOWER, true))
		T.check(ret == true and bot:getItemCount(AF.ITEM.PETALS) == before + 1 and bot:getItemCount(AF.ITEM.FLOWER) == 0 and cap.messages[1] == AF.MSG.CHOP,
			string.format("the %s chops the flower: petals %d -> %d, \"%s\"", tool.name, before, bot:getItemCount(AF.ITEM.PETALS), tostring(cap.messages[1])))
		bot:removeItem(tool.id, 1)
	end
	-- a flower on the ground
	local row = AFT.freeRow(bot:getPosition(), 1)
	local ground = row and Game.createItem(AF.ITEM.FLOWER, 1, row[1])
	bot:addItem(3469, 1)
	local kitchenKnife = bot:getItemById(3469, true)
	local ret = ground and onUseKitchenKnife(bot, kitchenKnife, kitchenKnife:getPosition(), ground, row[1], false)
	local petals = row and Tile(row[1]):getItemById(AF.ITEM.PETALS)
	T.check(ret == true and petals ~= nil, "a flower on the ground turns into petals where it lies")
	if petals then
		petals:remove()
	end
	bot:removeItem(3469, 1)

	-- the petals anywhere else: lost
	cap.clear()
	local torchItem = bot:getItemById(AF.ITEM.TORCH, true)
	local petalItem = bot:getItemById(AF.ITEM.PETALS, true)
	local count = bot:getItemCount(AF.ITEM.PETALS)
	items[AF.ITEM.PETALS].onUse(bot, petalItem, petalItem:getPosition(), torchItem, torchItem:getPosition(), false)
	T.check(cap.messages[1] == AF.MSG.WRONG_PLACE and bot:getItemCount(AF.ITEM.PETALS) == count - 1 and bot:getItemCount(AF.ITEM.TORCH) == 1,
		"the petals in Darashia: \"" .. tostring(cap.messages[1]) .. "\", one petal lost, the torch unchanged")
	cap.stop()
end

-- on the mosaic square in front of the book altar (a one-tick visit in the sanctum), then the shrine burns
local function altarChecks(bot)
	local here = bot:getPosition()
	local msgs = AFT.captureMessages(bot)
	local sparkled = AFT.visit(bot, AF.POS.altar, here, function(v)
		local torchNow = v:getItemById(AF.ITEM.TORCH, true)
		local petalsNow = v:getItemById(AF.ITEM.PETALS, true)
		items[AF.ITEM.PETALS].onUse(v, petalsNow, petalsNow:getPosition(), torchNow, torchNow:getPosition(), false)
		return v:getItemCount(AF.ITEM.SPARKLING_TORCH) == 1 and v:getItemCount(AF.ITEM.TORCH) == 0
	end)
	local book = Tile(Position(33097, 32266, 11)) and Tile(Position(33097, 32266, 11)):getItemById(11440)
	T.check(sparkled and msgs.messages[1] == AF.MSG.SPRINKLE and book ~= nil, "on the north-east mosaic square in front of the book altar: \"" .. tostring(msgs.messages[1]) .. "\", the torch sparkles")
	msgs.clear()
	local sparkling = bot:getItemById(AF.ITEM.SPARKLING_TORCH, true)
	local ret = items[AF.ITEM.SPARKLING_TORCH].onUse(bot, sparkling, sparkling:getPosition(), shrineItem(), SHRINE, false)
	-- the shrine's message first, then the Quest Log's update
	T.check(ret == true and msgs.messages[1] == AF.MSG.SHRINE_BURNS and AF.stage(bot) == AF.STAGE.SHRINE_BURNT and bot:getItemCount(AF.ITEM.SPARKLING_TORCH) == 1,
		"the sparkling torch on the shrine: \"" .. table.concat(msgs.messages, "\" + \"") .. "\", stage 7, the torch kept")
	msgs.stop()
end

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Domizian", lines = {
		{ "hi", "Greetings, traveller!" },
		{ "mission", one(REPORT, function(bot)
			return AF.stage(bot) == AF.STAGE.TORCH_FAILED, "still stage 5"
		end) },
		{ "destroy", one(RITUAL, function(bot)
			return AF.stage(bot) == AF.STAGE.RITUAL and AF.questLog(bot):find("The sun guides our hearts", 1, true) ~= nil, "stage 6, the Quest Log has the phrase"
		end) },
		{ "shrine", one(RITUAL, function(bot)
			return AF.stage(bot) == AF.STAGE.RITUAL, "still stage 6"
		end) },
		{ "mission", one(RITUAL) }, -- the current step's line again (D-AF4)
		{ "bye", byeThen(phraseChecks) },
	} },
	{ npc = "Domizian", lines = {
		{ "hi", "Greetings, traveller!" },
		{ "name", "I am Domizian." },
		{ "bye", byeThen(doorChecks) },
	} },
	{ npc = "Domizian", lines = {
		{ "hi", "Greetings, traveller!" },
		{ "job", "You might deem me a sage and a scholar." },
		{ "bye", byeThen(chopChecks) },
	} },
	{ npc = "Domizian", lines = {
		{ "hi", "Greetings, traveller!" },
		{ "destroyed", function(answers, bot)
			return #answers == 0 and AF.stage(bot) == AF.STAGE.RITUAL, "nothing yet (the shrine still stands): " .. table.concat(answers, " | ")
		end },
		{ "bye", byeThen(altarChecks) },
	} },
	{ npc = "Domizian", lines = {
		{ "hi", "Greetings, traveller!" },
		{ "shrine destroyed", one(KILLS, function(bot)
			return AF.stage(bot) == AF.STAGE.KILLS and AF.questLog(bot):find("Killed: 0 of 300", 1, true) ~= nil, "stage 8, the Quest Log counts the kills"
		end) },
		{ "bye", function(answers, bot)
			AFT.reset(bot)
			local fixed = AFT.restoreItems(bot, snap)
			return #answers == 1 and answers[1] == "Farewell.", table.concat(answers, " | ") .. " (storages reset; items: " .. fixed .. ")"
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
	items = AFT.handlers(t, AFT.ITEMS_SCRIPT)
	skinning = AFT.handlers(t, "data-otservbr-global/scripts/actions/tools/skinning.lua")
	door = AFT.handlers(t, "data/scripts/actions/doors/quest_door.lua")

	-- the doors' keys (startup/tables/door_quest.lua)
	local sanctum = Tile(DOOR) and Tile(DOOR):getItemById(5122)
	local boss = Tile(Position(33123, 32230, 12)) and Tile(Position(33123, 32230, 12)):getItemById(31570)
	local lairs = Tile(Position(33159, 32322, 12)) and Tile(Position(33159, 32322, 12)):getItemById(31570)
	t.check(sanctum and sanctum:getActionId() == AF.DOOR and boss and boss:getActionId() == AF.STORAGE.BossDoor and lairs and lairs:getActionId() == AF.SHORTCUT,
		string.format("door keys: sanctum %s, boss room %s, Hyaena Lairs %s", sanctum and sanctum:getActionId() or "?", boss and boss:getActionId() or "?", lairs and lairs:getActionId() or "?"))

	-- stage 4: the torch does not burn the shrine
	AF.setStage(bot, AF.STAGE.TORCH)
	bot:addItem(AF.ITEM.TORCH, 1)
	local cap = AFT.captureMessages(bot)
	local torch = bot:getItemById(AF.ITEM.TORCH, true)
	local ret = items[AF.ITEM.TORCH].onUse(bot, torch, torch:getPosition(), shrineItem(), SHRINE, false)
	t.check(ret == true and cap.messages[1] == AF.MSG.SHRINE_FAILS and AF.stage(bot) == AF.STAGE.TORCH_FAILED, "the torch on the shrine: \"" .. tostring(cap.messages[1]) .. "\", stage 5")
	local other = Tile(AF.POS.pagoda) and Tile(AF.POS.pagoda):getItemById(AF.ITEM.PAGODA)
	t.check(items[AF.ITEM.TORCH].onUse(bot, torch, torch:getPosition(), other, AF.POS.pagoda, false) == false, "the torch on something else (the pagoda): nothing")
	-- a sparkling torch before the ritual does nothing either
	bot:addItem(AF.ITEM.SPARKLING_TORCH, 1)
	local early = bot:getItemById(AF.ITEM.SPARKLING_TORCH, true)
	t.check(items[AF.ITEM.SPARKLING_TORCH].onUse(bot, early, early:getPosition(), shrineItem(), SHRINE, false) == false and AF.stage(bot) == AF.STAGE.TORCH_FAILED, "a sparkling torch before Domizian's ritual: nothing, still stage 5")
	bot:removeItem(AF.ITEM.SPARKLING_TORCH, 1)
	cap.stop()

	t.after(1000, dialogue)
end
