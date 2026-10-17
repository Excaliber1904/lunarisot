-- A3 (playtest chat A, 2026-10-14; the owner's playtest: "make sure it says quest log updated after accepting a quest or
-- completing"): when "Your questlog has been updated." reaches the player, against the NPC's line that moved the quest.
-- Real Tibia shows it right after that line (TibiaWiki's spoilers). Bot Tester 1 goes through The Curse Spreads' start
-- (Daniel Steelsoul: "curse", then "yes" once his five parts are said), a middle step (Milos: "curse", stage 1 -> 2)
-- and its end (Daniel: "curse" with the five alpha leaders, stage 11 -> 12, the foxtail amulet and Over the Moon), and
-- says words that change nothing in between (Daniel "curse" on stage 1, Milos "curse" on stage 2: no message). The
-- test logs what the server sends, at systemTime (Unix ms; the bots run on the same PC's clock): "STEP <name> <ms>" when
-- a step starts, "LINE <ms> <npc>: <text>" for an NPC's part to the bot, "MSG <ms> <text>" for a text message to it;
-- deploy/tests/pa3_questlog_check.php reads those and the bot's talk file (setup/bot.php TIBIAOT_BOT_TALK) and checks
-- the order on both sides. Everything put back (cs_lib's record and restore: the quest keys, the amulet, the
-- achievement, the Quest Log tracker). Needs 1 bot (run.ps1 -Bots 1 -Seconds 90 pa3_questlog); run by
-- npc-regression.ps1's part pa3_questlog.
local CS = CurseSpreads
local CST = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/cs_lib.lua")

local function beside(player, npc)
	local p = npc:getPosition()
	for _, d in ipairs({ { 0, 1 }, { 1, 0 }, { -1, 0 }, { 0, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 }, { 0, 2 }, { 2, 0 }, { -2, 0 }, { 0, -2 } }) do
		local pos = Position(p.x + d[1], p.y + d[2], p.z)
		local tile = Tile(pos)
		if tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:getHouse() and not tile:getTopCreature() then
			if player:teleportTo(pos) and player:getPosition() == pos then
				return true
			end
		end
	end
	return false
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil and Npc("Daniel Steelsoul") ~= nil and Npc("Milos") ~= nil, "Bot Tester 1 is online, Daniel Steelsoul and Milos are spawned") then
		return t.done()
	end
	local botId = bot:getId()
	local rec = CST.record(bot)
	if not t.check(CS.stage(bot) == 0, "the bot has not started The Curse Spreads") then
		return t.done()
	end
	local step = "none"
	local function startStep(name)
		step = name
		t.log(string.format("STEP %s %d", name, systemTime()))
	end

	-- what the server sends the bot: the NPCs' lines (Npc.say) and its text messages, every call forwarded as it came
	-- (the methods as they resolve now, captured before the wrappers: a wrapper calling Player.x would call itself)
	-- (an answer's further parts go by the library's Npc.sayNpcFrom, CipSoft's NPC_FROM: chat G, D113)
	local rawSay, rawMessage = rawget(Npc, "say"), rawget(Player, "sendTextMessage")
	local rawFrom = rawget(Npc, "sayNpcFrom")
	local sayFn, messageFn = Npc.say, Player.sendTextMessage
	local function line(npc, who, text)
		pcall(function()
			if who == botId then
				t.log(string.format("LINE %d %s: %s", systemTime(), npc:getName(), tostring(text)))
			end
		end)
	end
	rawset(Npc, "say", function(self, ...)
		local text, _, _, target = ...
		line(self, type(target) == "number" and target or (type(target) == "userdata" and target:getId()), text)
		return sayFn(self, ...)
	end)
	rawset(Npc, "sayNpcFrom", function(self, player, text)
		line(self, player and player:getId(), text)
		return rawFrom(self, player, text)
	end)
	rawset(Player, "sendTextMessage", function(self, ...)
		local _, text = ...
		pcall(function()
			if self:getId() == botId and type(text) == "string" then
				t.log(string.format("MSG %d %s", systemTime(), text))
			end
		end)
		return messageFn(self, ...)
	end)
	local function putBack()
		if rawget(Npc, "say") ~= rawSay then
			rawset(Npc, "say", rawSay)
		end
		if rawget(Npc, "sayNpcFrom") ~= rawFrom then
			rawset(Npc, "sayNpcFrom", rawFrom)
		end
		if rawget(Player, "sendTextMessage") ~= rawMessage then
			rawset(Player, "sendTextMessage", rawMessage)
		end
	end
	local finish = t.done
	t.done = function()
		putBack()
		local b = Player(botId)
		if b then
			local fixed = CST.restore(b, rec)
			b:teleportTo(rec.home)
			t.check(CS.stage(b) == 0 and b:getItemCount(CS.ITEM.AMULET) == rec.items[CS.ITEM.AMULET], "the bot put back (" .. (fixed == "" and "nothing to fix" or fixed) .. ")")
		end
		t.done = finish
		finish()
	end

	local plan = {
		-- the start: Daniel's question, then "yes" once his five parts are said (stage 0 -> 1)
		{ 0, function(b)
			startStep("daniel-start")
			return beside(b, Npc("Daniel Steelsoul")) and b:say("hi", TALKTYPE_SAY)
		end },
		{ 1500, function(b) b:say("curse", TALKTYPE_PRIVATE_PN) end },
		{ 12000, function(b) startStep("daniel-yes"); b:say("yes", TALKTYPE_PRIVATE_PN) end },
		-- a word that changes nothing (stage 1: Daniel's third part again)
		{ 20000, function(b) startStep("daniel-again"); b:say("curse", TALKTYPE_PRIVATE_PN) end },
		{ 23000, function(b) b:say("bye", TALKTYPE_PRIVATE_PN) end },
		-- a middle step: Milos (stage 1 -> 2), then "curse" again (nothing changes)
		{ 25000, function(b)
			startStep("milos-greet")
			return beside(b, Npc("Milos")) and b:say("hi", TALKTYPE_SAY)
		end },
		{ 26500, function(b) startStep("milos-curse"); b:say("curse", TALKTYPE_PRIVATE_PN) end },
		{ 36500, function(b) startStep("milos-again"); b:say("curse", TALKTYPE_PRIVATE_PN) end },
		{ 39500, function(b) b:say("bye", TALKTYPE_PRIVATE_PN) end },
		-- the end: the five alpha leaders done (stage 11, all five bits), Daniel's reward (stage 11 -> 12)
		{ 41500, function(b)
			startStep("daniel-greet2")
			CST.reset(b)
			b:setStorageValue(CS.STARTED, 1)
			b:setStorageValue(CS.STORAGE.Questline, CS.STAGE.ALPHAS)
			b:setStorageValue(CS.STORAGE.Alphas, CS.ALL_ALPHAS)
			return beside(b, Npc("Daniel Steelsoul")) and b:say("hi", TALKTYPE_SAY)
		end },
		{ 44000, function(b) startStep("daniel-reward"); b:say("curse", TALKTYPE_PRIVATE_PN) end },
		{ 53000, function(b) startStep("done"); b:say("bye", TALKTYPE_PRIVATE_PN) end },
	}
	for _, s in ipairs(plan) do
		t.after(s[1], function(t)
			local b = Player(botId)
			if not b then
				return t.done()
			end
			local ok, err = pcall(s[2], b)
			if not ok then
				t.check(false, "step " .. step .. ": " .. tostring(err))
			end
		end)
	end
	t.after(56000, function(t)
		local b = Player(botId)
		t.check(b ~= nil and CS.stage(b) == CS.STAGE.DONE, "the steps moved the quest to its end (stage " .. tostring(b and CS.stage(b)) .. ")")
		t.done()
	end)
end
