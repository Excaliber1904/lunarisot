-- An Ancient Feud, step 7 (deploy/LION-SANCTUM-DESIGN.md): the statue in the lower sanctum (first use: prove yourself
-- and the boss room's key; the four beasts' items only together; our messages), the boss room's door for real (sealed,
-- then open, one-tick visits), the bosses' items in the reward roll for a player on that step (AncientFeud.addBossItem
-- and its call in reward_chest.lua), the mosaic to Heliodor (nothing before the statue accepted the items; then the
-- bot lands in his closed room, which has no monsters), the mosaic back (its teleport to the statue room is caught,
-- so the bot never stands among the werelions), and Heliodor: "Greetings!", "curse" with TibiaWiki's lines, stage 12
-- and the achievement Drama in Darama. Bot Tester 1's quest storages, items and achievements are reset after.
-- Needs 1 bot (run.ps1 -Bots 1 -Seconds 60 af6_heliodor).
local AF = AncientFeud
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")

local SANCTUM = "data-otservbr-global/scripts/quests/grimvale/ancient_feud_sanctum.lua"
local BOSS_DOOR = Position(33123, 32230, 12)
local BOSS_DOOR_NORTH = Position(33123, 32229, 12)
local TO_MOSAIC = Position(33120, 32310, 12)
local BACK_MOSAIC = Position(33129, 32320, 12)
local STORY = "Alas, this is a very interesting story you are telling me! Thank you, human, for acquainting me! I will consider to pardon Domizian but I have to take my time to think it through. ... But now, please leave this place. You did us a certain favour but for all that, humans are not welcome here."
local ACHIEVEMENT = "Drama in Darama"

local T, snap, hadAchievement, home

local function key(p)
	return string.format("%d,%d,%d", p.x, p.y, p.z)
end

local function has(cap, text)
	for _, m in ipairs(cap.messages) do
		if m == text then
			return true
		end
	end
	return false
end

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

local dialogue = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({
	{ npc = "Heliodor", lines = {
		{ "hi", "Greetings!" },
		{ "curse", one(STORY, function(bot)
			return AF.stage(bot) == AF.STAGE.HELIODOR and bot:hasAchievement(ACHIEVEMENT) and AF.questLog(bot):find("Tell Domizian", 1, true) ~= nil, "stage 12, the achievement Drama in Darama, the Quest Log sends the player to Domizian"
		end) },
		{ "curse", one(STORY, function(bot)
			return AF.stage(bot) == AF.STAGE.HELIODOR, "the same story again, still stage 12"
		end) },
		{ "bye", function(answers, bot)
			AFT.reset(bot)
			local fixed = AFT.restoreItems(bot, snap)
			if not hadAchievement then
				bot:removeAchievement(ACHIEVEMENT)
			end
			return #answers == 1, table.concat(answers, " | ") .. " (storages reset; items: " .. fixed .. "; achievement removed again: " .. tostring(not bot:hasAchievement(ACHIEVEMENT) or hadAchievement) .. ")"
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
	hadAchievement = bot:hasAchievement(ACHIEVEMENT)
	home = bot:getPosition()
	local idHandlers, posHandlers = AFT.handlers(t, SANCTUM)
	local door = AFT.handlers(t, "data/scripts/actions/doors/quest_door.lua")
	local statueItem = Tile(AF.POS.statue) and Tile(AF.POS.statue):getItemById(34110)
	t.check(statueItem ~= nil and posHandlers[key(AF.POS.statue)] ~= nil, "the statue (34110) stands at 33116,32307,12 with its handler")

	-- the reward roll: the bosses' items for a player on the boss step (AncientFeud.addBossItem)
	local file = io.open("data/scripts/systems/reward_chest.lua", "r")
	local text = file and file:read("*a") or ""
	if file then
		file:close()
	end
	t.check(text:find("AncientFeud.addBossItem", 1, true) ~= nil, "reward_chest.lua calls AncientFeud.addBossItem for each participant")
	local mapping = true
	for name, id in pairs(AF.BOSS_ITEMS) do
		local mType = Game.getMonsterTypes()[name]
		AF.setStage(bot, AF.STAGE.STATUE)
		local loot = AF.addBossItem(mType, bot, {})
		mapping = mapping and mType ~= nil and loot[id] ~= nil and loot[id].count == 1
	end
	t.check(mapping, "each of the four beasts adds its own item for a player on the boss step")
	local katex = Game.getMonsterTypes()["katex blood tongue"]
	AF.setStage(bot, AF.STAGE.RING)
	local before = AF.addBossItem(katex, bot, {})
	AF.setStage(bot, AF.STAGE.STATUE)
	local rolled = AF.addBossItem(katex, bot, { [34100] = { count = 1, gut = false } })
	bot:addItem(34100, 1)
	local holding = AF.addBossItem(katex, bot, {})
	bot:removeItem(34100, 1)
	local other = AF.addBossItem(Game.getMonsterTypes()["feroxa"], bot, {})
	t.check(before[34100] == nil and rolled[34100].count == 1 and holding[34100] == nil and next(other) == nil,
		"not before the statue, not twice when the roll gave it, not when the player holds one, nothing for other bosses")
	AF.setStage(bot, AF.STAGE.RING)

	local cap = AFT.captureMessages(bot)
	local steps = {
		function(b)
			-- the statue, first use (stage 9)
			cap.clear()
			posHandlers[key(AF.POS.statue)].onUse(b, statueItem, AF.POS.statue, statueItem, AF.POS.statue, false)
			t.check(has(cap, AF.MSG.STATUE_PROVE) and b:getStorageValue(AF.STORAGE.BossDoor) == 1 and AF.stage(b) == AF.STAGE.STATUE and AF.questLog(b):find("Katex' blood: no", 1, true) ~= nil,
				"the statue's first use: \"" .. AF.MSG.STATUE_PROVE .. "\", the boss room's key, stage 10, the Quest Log lists the four items")
		end,
		function(b)
			-- the boss room's door: sealed without the key, open with it (closed again behind the bot)
			b:setStorageValue(AF.STORAGE.BossDoor, -1)
			cap.clear()
			local sealed = AFT.visit(b, BOSS_DOOR_NORTH, home, function(v)
				local d = Tile(BOSS_DOOR):getItemById(31570)
				door[31570].onUse(v, d, BOSS_DOOR, d, BOSS_DOOR, false)
				return Tile(BOSS_DOOR):getItemById(31570) ~= nil and v:getPosition() == BOSS_DOOR_NORTH
			end)
			b:setStorageValue(AF.STORAGE.BossDoor, 1)
			local opened = AFT.visit(b, BOSS_DOOR_NORTH, home, function(v)
				local d = Tile(BOSS_DOOR):getItemById(31570)
				door[31570].onUse(v, d, BOSS_DOOR, d, BOSS_DOOR, false)
				return Tile(BOSS_DOOR):getItemById(31571) ~= nil and v:getPosition() == BOSS_DOOR
			end)
			local closed = Tile(BOSS_DOOR):getItemById(31570) ~= nil
			if not closed and Tile(BOSS_DOOR):getItemById(31571) then
				Tile(BOSS_DOOR):getItemById(31571):transform(31570)
			end
			t.check(sealed and has(cap, "The door seems to be sealed against unwanted intruders.") and opened and closed,
				string.format("the boss room's door: sealed without the key (%s), opens with it (%s), closed again behind the bot (%s)", tostring(sealed), tostring(opened), tostring(closed)))
		end,
		function(b)
			-- the four items: three are not enough; four vanish (stage 11)
			local statueUse = function()
				posHandlers[key(AF.POS.statue)].onUse(b, statueItem, AF.POS.statue, statueItem, AF.POS.statue, false)
			end
			cap.clear()
			statueUse()
			local none = has(cap, AF.MSG.STATUE_PROVE) and AF.stage(b) == AF.STAGE.STATUE
			b:addItem(34100, 1)
			b:addItem(34101, 1)
			b:addItem(34102, 1)
			cap.clear()
			statueUse()
			local three = has(cap, AF.MSG.STATUE_PROVE) and AF.stage(b) == AF.STAGE.STATUE and b:getItemCount(34100) == 1
			b:addItem(34103, 1)
			cap.clear()
			statueUse()
			local four = has(cap, AF.MSG.STATUE_ITEMS) and AF.stage(b) == AF.STAGE.AUDIENCE
			local gone = b:getItemCount(34100) + b:getItemCount(34101) + b:getItemCount(34102) + b:getItemCount(34103) == 0
			cap.clear()
			statueUse()
			local again = has(cap, AF.MSG.STATUE_ITEMS) and AF.stage(b) == AF.STAGE.AUDIENCE
			t.check(none and three and four and gone and again, string.format("the statue: no items (%s), three (%s): \"prove\"; four (%s): \"%s\", all taken (%s), stage 11; again (%s)", tostring(none), tostring(three), tostring(four), AF.MSG.STATUE_ITEMS, tostring(gone), tostring(again)))
			-- the mosaic before the statue accepted the items: nothing happens
			AF.setStage(b, AF.STAGE.STATUE)
			AFT.visit(b, TO_MOSAIC, home, function() end)
		end,
		function(b)
			t.check(b:getPosition() == home, "the mosaic at stage 10: nothing (the bot is still at home)")
			-- stage 11: the mosaic takes the bot into Heliodor's room (on the next dispatcher cycle)
			AF.setStage(b, AF.STAGE.AUDIENCE)
			AFT.visit(b, TO_MOSAIC, home, function() end)
		end,
		function(b)
			t.check(b:getPosition() == AF.POS.heliodorRoom, "stage 11: the mosaic took the bot into Heliodor's room (33131,32322,12)")
			-- the mosaic back: the teleport it schedules is caught (the statue room has werelions)
			local own = rawget(Player, "teleportTo")
			local real = Player.teleportTo
			local botId = b:getId()
			AncientFeudCaught = nil
			Player.teleportTo = function(self, destination, ...)
				if self:getId() == botId and AncientFeudCaught == nil then
					AncientFeudCaught = Position(destination.x, destination.y, destination.z)
					rawset(Player, "teleportTo", own)
					return true
				end
				return real(self, destination, ...)
			end
			real(b, BACK_MOSAIC)
			addEvent(function()
				rawset(Player, "teleportTo", own) -- (in case nothing was caught)
			end, 600)
		end,
		function(b)
			local caught = AncientFeudCaught
			AncientFeudCaught = nil
			t.check(caught ~= nil and caught == AF.POS.statueRoom, "the mosaic in Heliodor's room sends the bot back to the statue room (33122,32309,12)" .. (caught and string.format(" [%d,%d,%d]", caught.x, caught.y, caught.z) or " [nothing]"))
			b:teleportTo(home)
			cap.stop()
		end,
	}
	local function run(i)
		return function(t)
			local b = Player("Bot Tester 1")
			if not b then
				t.check(false, "Bot Tester 1 stayed online")
				return t.done()
			end
			b:addHealth(b:getMaxHealth())
			if i > #steps then
				return t.after(1500, dialogue)
			end
			local ok, err = pcall(steps[i], b)
			if not ok then
				t.check(false, "Lua error: " .. tostring(err))
			end
			t.after(1300, run(i + 1))
		end
	end
	t.after(500, run(1))
end
