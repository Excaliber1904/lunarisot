-- NPC plan N1 (shops), the fixes made by hand. "Bot Tester 1" talks to:
-- Rock With A Soft Spot (the Gray Beach blessing rock carried the trader's name "Rock in a Hard Place", so both files
-- shared one NPC type), Rock In A Hard Place (category trader: its weapons window has the monk weapons CipSoft's data
-- lists), Iyad (a "trade" keyword only talked, so the window where he buys earmuffs never opened) and Albinius (a second
-- shop list replaced the one with the heavy old tomes). Everything is put back. Needs 1 bot.
local function beside(bot, name)
	local npc = Npc(name)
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

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId, home = bot:getId(), bot:getPosition()

	local soft, hard = Npc("Rock With A Soft Spot"), Npc("Rock In A Hard Place")
	t.check(soft ~= nil and soft:getName() == "Rock With A Soft Spot", "the blessing rock is called " .. (soft and soft:getName() or "?"))
	t.check(hard ~= nil and hard:getName() == "Rock In A Hard Place" and soft ~= hard, "the trader is a separate NPC called " .. (hard and hard:getName() or "?"))
	local albinius = t.npcConfig("data-otservbr-global/npc/albinius.lua")
	local tome
	for _, e in ipairs(albinius and albinius.shop or {}) do
		if e.clientId == 23986 then
			tome = e.sell
		end
	end
	t.check(albinius and #albinius.shop == 3 and tome == 30, "Albinius has one shop list of 3, buying heavy old tomes for " .. tostring(tome))

	local heard, windows = {}, {}
	local realSay, realOpen = NpcHandler.say, Npc.openShopWindowTable
	NpcHandler.say = function(self, message, npc, player, ...)
		if player and Player(player) and Player(player):getId() == botId then
			heard[#heard + 1] = type(message) == "table" and table.concat(message, " ") or tostring(message)
		end
		return realSay(self, message, npc, player, ...)
	end
	Npc.openShopWindowTable = function(self, player, items)
		if player and player:getId() == botId then
			windows[#windows + 1] = items
		end
		return realOpen(self, player, items)
	end
	local function last()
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
		t.check(beside(b, "Rock With A Soft Spot"), "beside the blessing rock")
	end)
	say("hi", true)
	check(function()
		t.check(last():find("Gray Beach temple", 1, true) ~= nil, "blessing rock greets: " .. last())
	end)
	say("twist of fate")
	check(function()
		t.check(last():find("Would you like to receive that protection", 1, true) ~= nil, "twist of fate offered: " .. last():sub(-80))
	end)
	say("no")
	say("bye")
	check(function(b)
		t.check(beside(b, "Rock In A Hard Place"), "beside the trader")
	end)
	say("hi", true)
	say("trade")
	check(function()
		t.check(last():find("{weapons}", 1, true) ~= nil, "trade lists the categories: " .. last())
	end)
	say("weapons")
	check(function()
		local found = {}
		for _, e in ipairs(windows[#windows] or {}) do
			found[e.clientId or e.clientid] = string.format("%s/%s", tostring(e.buy), tostring(e.sell))
		end
		t.check(found[50182] == "405/135" and found[3280] ~= nil, "weapons window: nunchaku " .. tostring(found[50182]) .. ", fire sword " .. tostring(found[3280]))
	end)
	say("bye")
	check(function(b)
		t.check(beside(b, "Iyad"), "beside Iyad")
	end)
	say("hi", true)
	say("trade")
	check(function()
		t.check(last() == "Th...there, in case you have {earmuffs}, I pay w...well!", "Iyad opens his trade window: " .. last())
	end)
	say("bye")

	local i = 0
	local function nextStep()
		i = i + 1
		local b = Player(botId)
		if not b or i > #steps then
			NpcHandler.say, Npc.openShopWindowTable = realSay, realOpen
			if b then
				b:teleportTo(home)
			else
				t.check(false, "Bot Tester 1 stayed online")
			end
			return t.done()
		end
		local ok, err = pcall(steps[i], b)
		if not ok then
			t.check(false, "step " .. i .. ": " .. tostring(err))
		end
		t.after(1500, nextStep)
	end
	nextStep()
end
