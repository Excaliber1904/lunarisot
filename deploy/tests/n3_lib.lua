-- N3 (NPC dialogue, deploy/LAUNCH-PLAN.md "NPC completeness") test helper, loaded by the n3_<city>.lua tests:
--   return dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/n3_lib.lua")({ cases })
-- "Bot Tester 1" is put beside each NPC, says each line (the first in Default chat like a player's "hi", the rest in
-- the NPC channel, or { channel = "say" }) and the NPC's answer is checked word for word against the transcript:
--   { npc = "Towncryer", lines = {
--       { "hi", "Sorry, I'm busy!" },              -- this exact answer (what NpcHandler:say got, {keywords} kept)
--       { "job", { "line 1", "line 2" } },          -- all of these (a table answer is joined with spaces)
--       { "bye", false },                           -- no answer at all
--       { "name", function(answers, bot) return ok, detail end },
--   }, at = Position(...) }                         -- optional: where to stand instead of beside the NPC
-- Answers are caught where every NPC speaks (NpcHandler.say). Lines are 1.2 s apart (NPCs answer after a delay,
-- teleports are rate-limited). The bot goes back to where it was and NpcHandler.say is restored. Needs 1 bot.
local GAP = 1200

local function beside(bot, npc)
	local p = npc:getPosition()
	for _, d in ipairs({ { 0, 1 }, { 1, 0 }, { -1, 0 }, { 0, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 }, { 0, 2 }, { 2, 0 }, { -2, 0 }, { 0, -2 } }) do
		local pos = Position(p.x + d[1], p.y + d[2], p.z)
		local tile = Tile(pos)
		-- (no teleport square either, playtest chat A; a square whose step-in script moves a player shows no flag: the
		-- engine logged "Blocked recursive teleport" beside a Lizard Tunnel Guard, so such an NPC's case has its `at`)
		if tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:hasFlag(TILESTATE_TELEPORT) and not tile:getTopCreature() then
			bot:teleportTo(pos)
			if bot:getPosition() == pos then
				return true
			end
		end
	end
	return false
end

return function(cases)
	return function(t)
		local bot = Player("Bot Tester 1")
		if not t.check(bot ~= nil, "Bot Tester 1 is online") then
			return t.done()
		end
		local botId, home = bot:getId(), bot:getPosition()
		local heard = {}
		local realSay = NpcHandler.say
		NpcHandler.say = function(self, message, npc, player, ...)
			if player and Player(player) and Player(player):getId() == botId then
				heard[#heard + 1] = { npc = npc and npc:getName() or "?", text = type(message) == "table" and table.concat(message, " ") or tostring(message) }
			end
			return realSay(self, message, npc, player, ...)
		end

		-- one step per line: check the answer to the line before, then say this one (an NPC's last line is checked by the
		-- next NPC's first step, or the closing step)
		local steps = {}
		local pending
		local function checkPending()
			if not pending then
				return
			end
			local p = pending
			pending = nil
			local answers = {}
			for _, h in ipairs(heard) do
				if h.npc == p.npc then
					answers[#answers + 1] = h.text
				end
			end
			local got = #answers == 0 and "(nothing)" or table.concat(answers, " | ")
			local label = string.format('%s, "%s"', p.npc, p.text)
			if p.expect == false then
				t.check(#answers == 0, label .. ": no answer (got " .. got .. ")")
			elseif type(p.expect) == "function" then
				local ok, detail = p.expect(answers, Player(botId))
				t.check(ok, label .. ": " .. tostring(detail or got))
			else
				local want = type(p.expect) == "table" and p.expect or { p.expect }
				local missing = {}
				for _, w in ipairs(want) do
					local found = false
					for _, a in ipairs(answers) do
						found = found or a == w
					end
					if not found then
						missing[#missing + 1] = w
					end
				end
				t.check(#missing == 0, label .. (#missing == 0 and (": " .. got) or (': expected "' .. table.concat(missing, '" and "') .. '", got ' .. got)))
			end
		end
		for _, case in ipairs(cases) do
			steps[#steps + 1] = function(b)
				checkPending()
				local npc = Npc(case.npc)
				local placed = false
				if case.at then
					b:teleportTo(case.at)
					placed = b:getPosition() == case.at
				elseif npc then
					placed = beside(b, npc)
				end
				t.check(npc ~= nil and placed, string.format("%s is spawned and the bot stands beside it%s", case.npc, npc and "" or " (not found)"))
				b:addHealth(b:getMaxHealth())
			end
			for i, line in ipairs(case.lines) do
				local text, expect, channel = line[1], line[2], line.channel
				steps[#steps + 1] = function(b)
					checkPending()
					-- some NPCs stand among monsters (An Ancient Priest's nomads and hyaenas killed the bot mid-test)
					b:addHealth(b:getMaxHealth())
					heard = {}
					pending = { npc = case.npc, text = text, expect = expect }
					b:say(text, (channel == "say" or (channel == nil and i == 1)) and TALKTYPE_SAY or TALKTYPE_PRIVATE_PN)
				end
			end
		end
		steps[#steps + 1] = function()
			checkPending()
		end
		local function finish(t)
			NpcHandler.say = realSay
			local b = Player(botId)
			if b then
				b:teleportTo(home)
			end
			t.done()
		end
		local function run(i)
			return function(t)
				local b = Player(botId)
				if not b then
					t.check(false, "Bot Tester 1 stayed online")
					return finish(t)
				end
				if i > #steps then
					return finish(t)
				end
				local ok, err = pcall(steps[i], b)
				if not ok then
					t.check(false, "Lua error: " .. tostring(err))
				end
				t.after(GAP, run(i + 1))
			end
		end
		run(1)(t)
	end
end
