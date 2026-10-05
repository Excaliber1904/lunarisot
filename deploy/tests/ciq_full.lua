-- Captain Iglues Treasure Quest, end to end (Q0 step 7, 2026-10-05: the example for the truth-sheet pipeline,
-- deploy/quests/truth/captain-iglues-treasure.md). Bot Tester 1:
--   1. the chest room below the Rookgaard poison spider tower (z13): two Skeletons guard it, a path leads from its
--      stairs to the chests (a one-tick visit: the guards get no turn)
--   2. the left chest is the daily-respawn container: 12 salmon and the stamped letter "Treasure of Captain Iglue"
--   3. the right chest (uid 5028, the quest_reward_common handler) gives 2 salmon once ("You have found 2 salmons."),
--      then "The chest is empty."
--   4. Amber (Rookgaard Academy) teaches two Orcish words and takes a salmon for a third, word for word as in CipSoft's
--      transcript (s2ward 97195f0ce55b); without salmon she says so
-- Puts back the bot's salmon, the quest's KV and its position (also from a fallback timer if the test stops early).
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 60 ciq_full
local n3 = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")
local QUEST, LEFT = Position(32039, 32121, 13), Position(32038, 32121, 13)
local CHEST, SALMON, LETTER = 2472, 3579, 3506
local OKAY = "Yeah! If you give me some salmon, I'll tell you another Orcish word. Okay?"

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId, home = bot:getId(), bot:getPosition()
	local hadSalmon, wasCompleted = bot:getItemCount(SALMON), bot:questKV("captainIglues"):get("completed")
	local restored = false
	local function restore()
		if restored then
			return true
		end
		restored = true
		local b = Player(botId)
		if not b then
			return false
		end
		local now = b:getItemCount(SALMON)
		if now > hadSalmon then
			b:removeItem(SALMON, now - hadSalmon)
		elseif now < hadSalmon then
			b:addItem(SALMON, hadSalmon - now)
		end
		if wasCompleted then
			b:questKV("captainIglues"):set("completed", wasCompleted)
		else
			b:questKV("captainIglues"):remove("completed")
		end
		return b:getItemCount(SALMON) == hadSalmon and b:questKV("captainIglues"):get("completed") == wasCompleted
	end
	addEvent(restore, 120000)
	if hadSalmon > 0 then
		bot:removeItem(SALMON, hadSalmon) -- Amber's last answer needs a player without salmon
	end
	bot:questKV("captainIglues"):remove("completed")

	-- 1. the room
	local guards = 0
	for _, creature in ipairs(Game.getSpectators(Position(32038, 32122, 13), false, false, 6, 6, 5, 5)) do
		if creature:isMonster() and creature:getName() == "Skeleton" then
			guards = guards + 1
		end
	end
	t.check(guards >= 2, string.format("two Skeletons guard the chest room (%d there)", guards))
	local quest, left = Tile(QUEST):getItemById(CHEST), Tile(LEFT):getItemById(CHEST)
	t.check(quest ~= nil and quest:getUniqueId() == 5028, "the right chest (32039,32121,13) carries the quest's unique id 5028")
	local start
	for _, p in ipairs({ Position(32035, 32120, 13), Position(32035, 32121, 13), Position(32034, 32121, 13), Position(32035, 32122, 13) }) do
		local tile = Tile(p)
		if not start and tile and tile:getGround() and not tile:getTopCreature() then
			start = p
		end
	end
	local path = false
	if start then
		bot:teleportTo(start)
		path = bot:getPosition() == start and bot:getPathTo(QUEST, 1, 1, true, true, 20)
		bot:teleportTo(home)
	end
	t.check(path and #path > 0, string.format("a path leads from the room's stairs to the chests (%d steps)", path and #path or 0))

	-- 2. the left chest: the daily respawn
	local salmon, letter = 0, nil
	if left and left:isContainer() then
		for _, item in ipairs(left:getItems()) do
			if item:getId() == SALMON then
				salmon = salmon + item:getCount()
			elseif item:getId() == LETTER then
				letter = item
			end
		end
	end
	t.check(salmon == 12, string.format("the left chest, the daily respawn, holds 12 salmon (%d)", salmon))
	local text = letter and tostring(letter:getAttribute(ITEM_ATTRIBUTE_TEXT) or "") or ""
	t.check(text:find("Treasure of Captain Iglue", 1, true) ~= nil, 'and the stamped letter "Treasure of Captain Iglue" (' .. (letter and ('its text: "' .. text .. '"') or "no letter") .. ")")

	-- 3. the quest chest, opened twice through its real handler
	local handler
	for _, object in ipairs(t.capture("data-otservbr-global/scripts/actions/system/quest_reward_common.lua")) do
		if object.kind == "Action" then
			handler = object
		end
	end
	local messages, raw, real = {}, rawget(Player, "sendTextMessage"), Player.sendTextMessage
	rawset(Player, "sendTextMessage", function(self, ...)
		if self:getId() == botId then
			messages[#messages + 1] = tostring(select(2, ...))
		end
		return real(self, ...)
	end)
	local ok, err = pcall(function()
		handler.onUse(bot, quest, QUEST, nil, QUEST, false)
		t.check(bot:getItemCount(SALMON) == 2 and messages[1] == "You have found 2 salmons.", string.format('the right chest gives 2 salmon: "%s" (salmon %d)', tostring(messages[1]), bot:getItemCount(SALMON)))
		handler.onUse(bot, quest, QUEST, nil, QUEST, false)
		t.check(bot:getItemCount(SALMON) == 2 and messages[2] == "The chest is empty.", string.format('once only: "%s" (salmon %d)', tostring(messages[2]), bot:getItemCount(SALMON)))
		t.check(bot:questKV("captainIglues"):get("completed") == true, "the character's quest KV (quest.captainIglues completed) is set")
	end)
	rawset(Player, "sendTextMessage", raw)
	if not ok then
		t.check(false, "Lua error: " .. tostring(err))
	end

	-- 4. Amber
	n3({
		{
			npc = "Amber",
			lines = {
				{ "hi", function(answers)
					return #answers > 0, answers[1] or "(nothing)"
				end },
				{ "orcs", "Not the nicest guys you can encounter. I had some clashes with them and finally ended up being their {prisoner} for a few months." },
				{ "prisoner", "I speak some Orcish words, not many though, just a few basics like '{yes}' and '{no}'." },
				{ "yes", "It's 'mok' in Orcish. I tell you more if you bring me some {food}." },
				{ "language", "I speak some Orcish words, not many though, just a few basics like '{yes}' and '{no}'." },
				{ "no", "In Orcish that's 'burp'. I tell you more if you bring me some {food}." },
				{ "food", "My favourite dish is {salmon}. Oh please, bring me some." },
				{ "salmon", OKAY },
				{ "yes", function(answers, b)
					return answers[1] == "Thank you. Orcs call arrows 'pixo'." and b:getItemCount(SALMON) == 1, string.format("%s (salmon left %d)", answers[1] or "(nothing)", b:getItemCount(SALMON))
				end },
				{ "salmon", OKAY },
				{ "no", function(answers, b)
					b:removeItem(SALMON, b:getItemCount(SALMON)) -- the next offer is made without salmon
					return answers[1] == "Ok, then I won't tell you another Orcish word.", answers[1] or "(nothing)"
				end },
				{ "salmon", OKAY },
				{ "yes", "You don't have any salmon!" },
				{ "bye", function(answers)
					local back = restore()
					return back, string.format("%s; the bot's salmon and the quest KV put back: %s", answers[1] or "(no farewell)", tostring(back))
				end },
			},
		},
	})(t)
end
