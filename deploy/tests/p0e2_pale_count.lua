-- run.ps1 -Bots 1 -Seconds 30 p0e2_pale_count
-- P0-E2 (2026-10-05), Part B finding (26c): The Pale Count as TibiaWiki tells it.
-- 1. A Pale Count carries the "ThePaleCountKill" think event (registered on the creature type at startup).
-- 2. Its handler: at 61% health nothing; below 60% (yellow) he says his line, goes to the mirror (32972,32418,15) and is
--    healed in full; once only (at 50% again he stays).
-- 3. The raid (started for the test, its Discord webhook silenced): the message "The Pale Count has risen from his
--    crypt deep under Drefia. Blood will flow." reaches Bot Tester 1, then he rises at 32965,32423,14.
-- Puts back: removes every Pale Count it made, resets the raid and its last-occurrence time, the webhook.
local SPAWN = Position(32965, 32423, 14)
local MIRROR = Position(32972, 32418, 15)
local LINE = "Dare to follow me to my Sanctuary below and you shall DIE!"
local RAID = "drefia.the-pale-count"

local function paleCountsNear(pos)
	local found = {}
	for _, c in ipairs(Game.getSpectators(pos, false, false, 8, 8, 8, 8)) do
		if c:isMonster() and c:getName() == "The Pale Count" then
			found[#found + 1] = c
		end
	end
	return found
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local raid = Raid.registry[RAID]
	local realWebhook = Webhook and rawget(Webhook, "sendMessage")
	local realSay = rawget(Creature, "say")
	local said, heard = {}, {}
	local savedLast = raid and raid.kv:get("last-occurrence")
	local monster

	local function finish()
		rawset(Creature, "say", realSay)
		if Webhook then
			rawset(Webhook, "sendMessage", realWebhook)
		end
		for _, pos in ipairs({ SPAWN, MIRROR }) do
			for _, m in ipairs(paleCountsNear(pos)) do
				m:remove()
			end
		end
		if raid then
			raid:reset()
			if savedLast == nil then
				raid.kv:remove("last-occurrence")
			else
				raid.kv:set("last-occurrence", savedLast)
			end
		end
		t.check(#paleCountsNear(SPAWN) == 0 and #paleCountsNear(MIRROR) == 0, "no Pale Count left")
		t.done()
	end

	local ok, err = pcall(function()
		monster = Game.createMonster("The Pale Count", SPAWN, true, true)
		if not t.check(monster ~= nil, "a Pale Count at his spawn") then
			return
		end
		t.check(table.contains(monster:getEvents(CREATURE_EVENT_THINK), "ThePaleCountKill"), "he carries the ThePaleCountKill event")
		local handler = t.capture("data-otservbr-global/scripts/creaturescripts/monster/the_pale_count_kill.lua")[1]
		rawset(Creature, "say", function(self, text, ...)
			if self:getId() == monster:getId() then
				said[#said + 1] = text
			end
			return realSay(self, text, ...)
		end)
		local max = monster:getMaxHealth()
		monster:addHealth(math.floor(max * 0.61) - monster:getHealth())
		handler.onThink(monster)
		t.check(monster:getPosition().z == 14 and #said == 0, "at 61% health nothing happens")
		monster:addHealth(math.floor(max * 0.55) - monster:getHealth())
		handler.onThink(monster)
		t.check(monster:getPosition() == MIRROR and monster:getHealth() == max and said[1] == LINE, string.format("below 60%%: \"%s\", in front of the mirror (%s), full health (%d of %d)", tostring(said[1]), monster:getPosition():toString(), monster:getHealth(), max))
		monster:addHealth(math.floor(max * 0.5) - monster:getHealth())
		handler.onThink(monster)
		t.check(monster:getPosition() == MIRROR and #said == 1, "once only: at 50% again he stays")
		rawset(Creature, "say", realSay)
		monster:remove()
		monster = nil

		if not t.check(raid ~= nil, "the raid " .. RAID .. " is registered") then
			return
		end
		if Webhook then
			rawset(Webhook, "sendMessage", function() end)
		end
		local realText = rawget(Player, "sendTextMessage")
		rawset(Player, "sendTextMessage", function(self, kind, text, ...)
			if self:getId() == bot:getId() then
				heard[#heard + 1] = tostring(text)
			end
			return (realText or Creature.sendTextMessage)(self, kind, text, ...)
		end)
		raid:tryStart(true)
		rawset(Player, "sendTextMessage", realText)
		t.check(heard[1] == "The Pale Count has risen from his crypt deep under Drefia. Blood will flow.", "the raid's message: " .. tostring(heard[1]))
	end)
	if not ok then
		t.check(false, "no Lua error: " .. tostring(err))
		return finish()
	end
	t.after(9000, function(t)
		local up = paleCountsNear(SPAWN)
		t.check(#up == 1 and up[1]:getPosition().z == 14 and up[1]:getPosition():getDistance(SPAWN) <= 1, "the raid raised him at 32965,32423,14 (" .. (up[1] and up[1]:getPosition():toString() or "none") .. ")")
		finish()
	end)
end
