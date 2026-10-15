-- A1 (playtest chat A, 2026-10-14; owner D107): the parts of a long NPC answer as the server sends them and as the
-- clients get them. Bot Tester 1 and GOD stand beside Daniel Steelsoul (Edron castle, safe) and ask "curse" (neither
-- holds The Curse Spreads: his five-part question), GOD 2.5 s after the bot; then both say "no" (his question closes, no
-- quest key changes) and "bye". This test records when the server sends each part to each of them (Npc.say, with
-- systemTime) and logs it as "SENT <who> <part> <ms after that player's line> <text>"; the client side is the bots'
-- talk files: deploy/tests/npc-regression.ps1 (part pa1_talk) sets TIBIAOT_BOT_TALK for the run and checks both sides
-- with deploy/tests/pa1_talk_check.php.
-- Both put back where they stood. Needs 1 bot (run.ps1 -Bots 1 -Seconds 45 pa1_talk).
local NPC_NAME = "Daniel Steelsoul"

local function beside(player, npc, taken)
	local p = npc:getPosition()
	for _, d in ipairs({ { 0, 1 }, { 1, 0 }, { -1, 0 }, { 0, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 }, { 0, 2 }, { 2, 0 }, { -2, 0 }, { 0, -2 } }) do
		local pos = Position(p.x + d[1], p.y + d[2], p.z)
		local tile = Tile(pos)
		local key = pos.x .. "," .. pos.y
		if not taken[key] and tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:getTopCreature() then
			player:teleportTo(pos)
			if player:getPosition() == pos then
				taken[key] = true
				return true
			end
		end
	end
	return false
end

return function(t)
	local bot, god = Player("Bot Tester 1"), t.player
	local npc = Npc(NPC_NAME)
	if not t.check(bot ~= nil and npc ~= nil, "Bot Tester 1 is online and Daniel Steelsoul is spawned") then
		return t.done()
	end
	local CS = CurseSpreads
	if not t.check(CS ~= nil and CS.stage(bot) == 0 and CS.stage(god) == 0, "neither the bot nor GOD has The Curse Spreads (stage 0)") then
		return t.done()
	end
	local botId, godId = bot:getId(), god:getId()
	local botHome, godHome = bot:getPosition(), god:getPosition()
	local spoke = {} -- when each of them said "curse" (systemTime)
	local sent = { [botId] = {}, [godId] = {} }

	-- what Daniel sends, as the engine is asked to send it (the last step before the client)
	local realSay = rawget(Npc, "say")
	local function putBack()
		if rawget(Npc, "say") ~= realSay then
			rawset(Npc, "say", realSay)
		end
	end
	-- (every call forwarded as it came: the engine reads its defaults from how many arguments there are)
	rawset(Npc, "say", function(self, ...)
		local text, _, _, target = ...
		pcall(function()
			if self:getName() == NPC_NAME then
				local who = type(target) == "number" and target or (type(target) == "userdata" and target:getId())
				if who and sent[who] then
					table.insert(sent[who], { at = systemTime(), text = tostring(text) })
				end
			end
		end)
		return realSay(self, ...)
	end)
	local finish = t.done
	t.done = function()
		putBack()
		local b, g = Player(botId), Player(godId)
		if b then
			b:teleportTo(botHome)
		end
		if g then
			g:teleportTo(godHome)
		end
		t.done = finish
		finish()
	end

	local taken = {}
	if not t.check(beside(bot, npc, taken) and beside(god, npc, taken), "the bot and GOD stand beside Daniel Steelsoul") then
		return t.done()
	end
	bot:say("hi", TALKTYPE_SAY)
	t.after(1500, function(t)
		local b = Player(botId)
		if not b then
			return t.done()
		end
		spoke[botId] = systemTime()
		b:say("curse", TALKTYPE_PRIVATE_PN)
	end)
	t.after(1800, function(t)
		local g = Player(godId)
		if g then
			g:say("hi", TALKTYPE_SAY)
		end
	end)
	t.after(4000, function(t)
		local g = Player(godId)
		if not g then
			return t.done()
		end
		spoke[godId] = systemTime()
		g:say("curse", TALKTYPE_PRIVATE_PN)
	end)
	-- the bot's last part at 1.5 + 1 + 4 x 2 = 10.5 s, GOD's at 4 + 9 = 13 s
	t.after(15000, function(t)
		local want = CS.LINES.DQ
		for _, who in ipairs({ { botId, "bot" }, { godId, "god" } }) do
			-- the answer to "curse" (his greeting came before it)
			local list = {}
			for _, s in ipairs(sent[who[1]]) do
				if spoke[who[1]] and s.at >= spoke[who[1]] then
					list[#list + 1] = s
				end
			end
			local times, texts = {}, true
			for i, s in ipairs(list) do
				times[#times + 1] = tostring(s.at - spoke[who[1]])
				texts = texts and s.text == want[i]
				t.log(string.format("SENT %s %d %d %s", who[2], i, s.at - spoke[who[1]], s.text))
			end
			local gapsOk = #list == 5
			for i = 2, #list do
				local gap = list[i].at - list[i - 1].at
				gapsOk = gapsOk and gap >= 1900 and gap <= 2100
			end
			t.check(#list == 5 and texts, string.format("the server sent the %s Daniel's five parts in order, word for word (%d sent)", who[2], #list))
			t.check(gapsOk and #list >= 1 and list[1].at - spoke[who[1]] >= 900 and list[1].at - spoke[who[1]] <= 1200, string.format("the %s's parts: the first 1 s after the line, then 2 s apart (ms after the line: %s)", who[2], table.concat(times, ", ")))
		end
		local b, g = Player(botId), Player(godId)
		if b then
			b:say("no", TALKTYPE_PRIVATE_PN)
		end
		if g then
			g:say("no", TALKTYPE_PRIVATE_PN)
		end
	end)
	t.after(16500, function(t)
		local b, g = Player(botId), Player(godId)
		if b then
			b:say("bye", TALKTYPE_PRIVATE_PN)
		end
		if g then
			g:say("bye", TALKTYPE_PRIVATE_PN)
		end
	end)
	t.after(19000, function(t)
		local b, g = Player(botId), Player(godId)
		t.check(b ~= nil and g ~= nil and CS.stage(b) == 0 and CS.stage(g) == 0, "after \"no\" neither holds The Curse Spreads (stage 0)")
		t.done()
	end)
end
