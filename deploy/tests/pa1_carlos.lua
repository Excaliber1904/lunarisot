-- A1 (playtest chat A, 2026-10-14; owner D107), D113 (chat G, 2026-10-16): an NPC that ends the talk after a long
-- answer waits for its last part. Carlos (the Rookgaard tutorial island, safe) ended it 1 s after his three-part
-- "outfit" answer (one part said; ending the talk cancels the parts not yet said), at once in another branch and 5 s on
-- in his "ready" branch, the moment the third part was due with 2 s between parts. Bot Tester 1 on the tutorial's step 1
-- (CarlosNpcGreetStorage 1) says "hi" and "outfit": the server must send all three parts in one moment, 1 s after the
-- word (his first part by Npc.say, the others by Npc.sayNpcFrom, CipSoft's NPC_FROM), and the talk must end only after
-- the third. The tutorial's two storages and the bot's place are put back. Needs 1 bot (run.ps1 -Bots 1 -Seconds 45
-- pa1_carlos).
local TBQ = Storage.Quest.U8_2.TheBeginningQuest

local function beside(player, npc)
	local p = npc:getPosition()
	for _, d in ipairs({ { 0, 1 }, { 1, 0 }, { -1, 0 }, { 0, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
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
	local bot, npc = Player("Bot Tester 1"), Npc("Carlos")
	if not t.check(bot ~= nil and npc ~= nil, "Bot Tester 1 is online and Carlos is spawned") then
		return t.done()
	end
	local botId, npcId, home = bot:getId(), npc:getId(), bot:getPosition()
	local saved = { greet = bot:getStorageValue(TBQ.CarlosNpcGreetStorage), log = bot:getStorageValue(TBQ.CarlosQuestLog), trade = bot:getStorageValue(TBQ.CarlosNpcTradeStorage) }
	local sent, spoke, endedAt = {}, nil, nil

	-- what Carlos sends the bot (every call forwarded as it came): Npc.say and the library's Npc.sayNpcFrom (npc.lua)
	local rawSay, sayFn = rawget(Npc, "say"), Npc.say
	local rawFrom = rawget(Npc, "sayNpcFrom")
	local function record(npc, who, text)
		pcall(function()
			if who == botId and npc:getName() == "Carlos" and spoke then
				sent[#sent + 1] = { at = systemTime() - spoke, text = tostring(text) }
			end
		end)
	end
	rawset(Npc, "say", function(self, ...)
		local text, _, _, target = ...
		record(self, type(target) == "number" and target or (type(target) == "userdata" and target:getId()), text)
		return sayFn(self, ...)
	end)
	rawset(Npc, "sayNpcFrom", function(self, player, text)
		record(self, player and player:getId(), text)
		return rawFrom(self, player, text)
	end)
	local finish = t.done
	t.done = function()
		if rawget(Npc, "say") ~= rawSay then
			rawset(Npc, "say", rawSay)
		end
		if rawget(Npc, "sayNpcFrom") ~= rawFrom then
			rawset(Npc, "sayNpcFrom", rawFrom)
		end
		local b = Player(botId)
		if b then
			for key, value in pairs({ [TBQ.CarlosNpcGreetStorage] = saved.greet, [TBQ.CarlosQuestLog] = saved.log, [TBQ.CarlosNpcTradeStorage] = saved.trade }) do
				b:setStorageValue(key, value)
			end
			b:teleportTo(home)
			t.check(b:getStorageValue(TBQ.CarlosNpcGreetStorage) == saved.greet and b:getPosition() == home, "the bot put back (the tutorial's storages, its place)")
		end
		t.done = finish
		finish()
	end

	bot:setStorageValue(TBQ.CarlosNpcGreetStorage, 1)
	if not t.check(beside(bot, npc), "the bot stands beside Carlos") then
		return t.done()
	end
	bot:say("hi", TALKTYPE_SAY)
	t.after(1500, function(t)
		local b = Player(botId)
		if not b then
			return t.done()
		end
		spoke = systemTime()
		b:say("outfit", TALKTYPE_PRIVATE_PN)
	end)
	-- when the talk ends (polled every 250 ms)
	for ms = 1750, 9000, 250 do
		t.after(ms, function(t)
			local b, n = Player(botId), Npc(npcId)
			if not endedAt and spoke and b and n and not n:isInteractingWithPlayer(b) then
				endedAt = systemTime() - spoke
			end
		end)
	end
	t.after(9500, function(t)
		local times = {}
		for _, s in ipairs(sent) do
			times[#times + 1] = tostring(s.at)
		end
		local together = #sent == 3 and sent[1].at >= 900 and sent[1].at <= 1200
		for i = 2, #sent do
			together = together and sent[i].at == sent[1].at
		end
		t.check(#sent == 3 and together, string.format("Carlos' three parts to \"outfit\" in one moment, 1 s after the word (D113; %d sent, ms after the word: %s)", #sent, table.concat(times, ", ")))
		-- (after the third part: with fewer parts sent, the talk ended too early)
		t.check(endedAt ~= nil and #sent == 3 and endedAt > sent[3].at, string.format("the talk ends only after his third part (ended at %s ms, the third part at %s ms)", tostring(endedAt), #sent >= 3 and tostring(sent[3].at) or "never"))
		t.done()
	end)
end
