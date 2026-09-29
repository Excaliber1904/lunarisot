-- Phase 3 (#4): Walter Jaeger (Thais) sells real Tibia's Hunting Task Points rewards. "Bot Tester 1" with 3,500 HTP:
-- "have", a gozzler trophy (3,000 HTP, arrives in the Store inbox as a decoration kit), "spent" (offered by his greeting,
-- never answered before), the Falconer outfit and the Antelope mount without enough points (no answer before), then the
-- Falconer outfit with enough. Everything is put back. Needs 1 bot.
local SPENT_KEY = "walter-jaeger.htp-spent"
local FALCONER = { 1282, 1283 }

local function besideWalter(bot)
	local npc = Npc("Walter Jaeger")
	if not npc then
		return false
	end
	local p = npc:getPosition()
	for _, d in ipairs({ { 0, 1 }, { 1, 0 }, { -1, 0 }, { 0, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
		local pos = Position(p.x + d[1], p.y + d[2], p.z)
		local tile = Tile(pos)
		if tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:getTopCreature() then
			return bot:teleportTo(pos)
		end
	end
	return false
end

local function decoKits(bot, unwrapId)
	local kits = {}
	for _, item in ipairs(bot:getStoreInbox():getItems()) do
		if item:getId() == ITEM_DECORATION_KIT and item:getCustomAttribute("unWrapId") == unwrapId then
			kits[#kits + 1] = item
		end
	end
	return kits
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId = bot:getId()
	local home, savedPoints, savedSpent = bot:getPosition(), bot:getTaskHuntingPoints(), bot:kv():get(SPENT_KEY)
	local hadFalconer = bot:hasOutfit(FALCONER[1]) or bot:hasOutfit(FALCONER[2])
	bot:removeTaskHuntingPoints(savedPoints)
	bot:addTaskHuntingPoints(3500)
	bot:kv():remove(SPENT_KEY)
	local heard = {}
	local realSay = NpcHandler.say
	NpcHandler.say = function(self, message, npc, player, ...)
		if player and Player(player) and Player(player):getId() == botId then
			heard[#heard + 1] = type(message) == "table" and table.concat(message, " ") or tostring(message)
		end
		return realSay(self, message, npc, player, ...)
	end
	local function lastHeard()
		return heard[#heard] or "(nothing)"
	end

	local steps = {}
	local function say(text, first)
		steps[#steps + 1] = function(b)
			heard = {}
			b:say(text, first and TALKTYPE_SAY or TALKTYPE_PRIVATE_PN)
		end
	end
	local function check(fn)
		steps[#steps + 1] = fn
	end

	check(function(b)
		t.check(besideWalter(b), "the bot stands beside Walter Jaeger in Thais")
	end)
	say("hi", true)
	check(function()
		t.check(lastHeard():find("spent") ~= nil, "his greeting offers 'spent': " .. lastHeard())
	end)
	say("have")
	check(function()
		t.check(lastHeard():find("3500 HTP") ~= nil, "have: " .. lastHeard())
	end)
	say("rewards")
	say("trophies")
	say("gozzler trophy")
	check(function(b)
		t.check(lastHeard() == "Here you have it." and b:getTaskHuntingPoints() == 500 and #decoKits(b, 32751) == 1, "a gozzler trophy for 3,000 HTP, in the Store inbox (" .. b:getTaskHuntingPoints() .. " HTP left)")
	end)
	say("spent")
	check(function()
		t.check(lastHeard() == "You have already spent 3000 HTP.", "spent: " .. lastHeard())
	end)
	say("rewards")
	say("outfit")
	say("falconer")
	say("base")
	check(function(b)
		t.check(lastHeard():find("enough hunting task points") ~= nil and not b:hasOutfit(FALCONER[1]), "the Falconer outfit with 500 HTP is refused with an answer: " .. lastHeard())
	end)
	say("rewards")
	say("mount")
	say("antelope")
	say("yes")
	check(function(b)
		t.check(lastHeard():find("enough hunting task points") ~= nil and not b:hasMount(163), "the Antelope with 500 HTP is refused with an answer: " .. lastHeard())
		b:addTaskHuntingPoints(100000)
	end)
	say("rewards")
	say("outfit")
	say("falconer")
	say("base")
	check(function(b)
		t.check((b:hasOutfit(FALCONER[1]) or b:hasOutfit(FALCONER[2])) and b:getTaskHuntingPoints() == 500, "the Falconer outfit for 100,000 HTP (" .. b:getTaskHuntingPoints() .. " left)")
	end)
	say("spent")
	check(function()
		t.check(lastHeard() == "You have already spent 103000 HTP.", "spent after both: " .. lastHeard())
	end)

	local function finish(b)
		NpcHandler.say = realSay
		if b then
			for _, kit in ipairs(decoKits(b, 32751)) do
				kit:remove()
			end
			if not hadFalconer then
				b:removeOutfitsForever(FALCONER)
			end
			b:removeTaskHuntingPoints(b:getTaskHuntingPoints())
			b:addTaskHuntingPoints(savedPoints)
			if savedSpent ~= nil then
				b:kv():set(SPENT_KEY, savedSpent)
			else
				b:kv():remove(SPENT_KEY)
			end
			b:teleportTo(home)
		end
		t.done()
	end
	local i = 0
	local function nextStep()
		i = i + 1
		local b = Player(botId)
		if not b then
			t.check(false, "Bot Tester 1 stayed online")
			return finish(nil)
		end
		if i > #steps then
			return finish(b)
		end
		local ok, err = pcall(steps[i], b)
		if not ok then
			t.check(false, "step " .. i .. ": " .. tostring(err))
		end
		t.after(1600, nextStep)
	end
	nextStep()
end
