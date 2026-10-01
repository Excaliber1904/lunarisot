-- Phase 3 #5 (D27): Orion the Moonhunter (npc/orion.lua) with a bot that talks to him like a client: greeting, help,
-- rank, "hunt" opens the pick-list window (the Take button is pressed through the window's own callback, as the
-- client's answer would), "hunts" (Drop), claim in the dialogue, the shop window (a locked offer, then a purchase
-- after the yes/no window), and window buttons refused away from Orion. Orion stands in the Adventurers' Guild.
-- Bot Tester 1's Moon Hunts rows, the bought backpack and the claimed experience are taken back. Needs 1 bot.
return function(t)
	local MH = MoonHunts
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local npc = Npc("Orion")
	if not t.check(npc ~= nil and npc:getPosition().x >= 32190 and npc:getPosition().x <= 32212 and npc:getPosition().z == 6, "Orion stands in the Adventurers' Guild hall") then
		return t.done()
	end
	local botId, aId = bot:getId(), bot:getGuid()
	local home, expBefore = bot:getPosition(), bot:getExperience()
	local function wipe()
		db.query("DELETE FROM `lunaris_hunts_progress` WHERE `player_id` = " .. aId)
		db.query("DELETE FROM `lunaris_hunts_players` WHERE `player_id` = " .. aId)
		db.query("DELETE FROM `lunaris_hunts_log` WHERE `player_id` = " .. aId)
		MH.players[aId] = nil
	end
	wipe()
	MH.load(bot)
	local packsBefore = 0
	for _, item in ipairs(bot:getStoreInbox():getItems()) do
		if item:getId() == 9604 then
			packsBefore = packsBefore + 1
		end
	end

	-- beside Orion
	local p = npc:getPosition()
	local placed = false
	for _, d in ipairs({ { 0, 1 }, { 1, 0 }, { -1, 0 }, { 0, -1 }, { 1, 1 }, { -1, 1 } }) do
		local pos = Position(p.x + d[1], p.y + d[2], p.z)
		local tile = Tile(pos)
		if not placed and tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:getTopCreature() then
			placed = bot:teleportTo(pos)
		end
	end
	t.check(placed, "the bot stands beside Orion")

	local heard = {}
	local realSay = NpcHandler.say
	NpcHandler.say = function(self, message, n, player, ...)
		if player and Player(player) and Player(player):getId() == botId then
			heard[#heard + 1] = type(message) == "table" and table.concat(message, " ") or tostring(message)
		end
		return realSay(self, message, n, player, ...)
	end
	local function all()
		return table.concat(heard, " | ")
	end
	-- the window the bot was sent last, and pressing one of its buttons on a choice (as the client answers)
	local function lastWindow()
		local best
		for id, window in pairs(ModalWindows[botId] or {}) do
			if not best or id > best.modalWindowId then
				best = window
			end
		end
		return best
	end
	local function press(window, buttonName, pick)
		local choice = {}
		for i = 1, #window.choices do
			if pick(window.choices[i]) then
				choice = window.choices[i]
				break
			end
		end
		window:callButton(buttonName, Player("Bot Tester 1"), window.buttons[buttonName], choice)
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

	say("hi", true)
	check(function()
		t.check(all():find("Welcome to the Moon Hunts") ~= nil, "greeting: " .. all())
	end)
	say("help")
	check(function()
		t.check(all():find("three hunts") ~= nil and all():find("20 hours") ~= nil, "help explains the hunts")
	end)
	say("rank")
	check(function()
		t.check(all():find("Rank: Wanderer") ~= nil, "rank: " .. all())
	end)
	say("hunt")
	check(function(b)
		local window = lastWindow()
		t.check(window and window.title == "Moon Hunts" and #window.choices > 0 and all():find("Choose well") ~= nil, string.format("hunt opens the pick list (%d hunts)", window and #window.choices or 0))
		heard = {}
		press(window, "Take", function(c)
			return c.huntId == "rotworms"
		end)
	end)
	check(function(b)
		local s = MH.state(b)
		t.check(s.slots[1] == "rotworms" and all():find("Rotworms hunt is yours") ~= nil, "Take: " .. all())
	end)
	say("hunts")
	check(function(b)
		local window = lastWindow()
		t.check(window and window.title == "Your Hunts" and window.choices[1] and window.choices[1].text == "Rotworms 0/250", "hunts lists yours: " .. (window and window.choices[1] and window.choices[1].text or "none"))
		heard = {}
		press(window, "Drop", function(c)
			return c.huntId == "rotworms"
		end)
	end)
	check(function(b)
		t.check(MH.state(b).slots[1] == nil and all():find("dropped") ~= nil, "Drop: " .. all())
		MH.take(b, "rotworms")
		MH.state(b).hunts["rotworms"].kills = 250
		MH.state(b).hunts["rotworms"].exp = 10000
	end)
	say("claim")
	check(function(b)
		t.check(MH.state(b).marks == 2 and all():find("Rotworms hunt is done") ~= nil, "claim in the dialogue: " .. all())
	end)
	say("shop")
	check(function(b)
		local window = lastWindow()
		local locked = false
		for i = 1, #window.choices do
			locked = locked or window.choices[i].text == "Moon Backpack: 50 (Tracker)"
		end
		t.check(window.title == "Orion's Shop" and #window.choices == #MH.offers and locked and all():find("never with coins") ~= nil, "shop opens with every offer, rank locks shown")
		heard = {}
		press(window, "Buy", function(c)
			return c.offerId == "moon-backpack"
		end)
	end)
	check(function(b)
		t.check(all():find("rank of Tracker") ~= nil, "a locked offer: " .. all())
		local s = MH.state(b)
		s.earned, s.marks = 50, 100
		heard = {}
		b:say("shop", TALKTYPE_PRIVATE_PN)
	end)
	check(function(b)
		heard = {}
		press(lastWindow(), "Buy", function(c)
			return c.offerId == "moon-backpack"
		end)
	end)
	check(function(b)
		local confirm = lastWindow()
		t.check(confirm and confirm.message:find("Price: 50 Moon Marks") ~= nil and confirm.message:find("You have: 100") ~= nil, "a yes/no window before buying")
		heard = {}
		press(confirm, "Buy", function()
			return false
		end)
	end)
	check(function(b)
		local packs = 0
		for _, item in ipairs(b:getStoreInbox():getItems()) do
			if item:getId() == 9604 then
				packs = packs + 1
			end
		end
		t.check(packs == packsBefore + 1 and MH.state(b).marks == 50 and all():find("Here is your Moon Backpack") ~= nil, "bought: " .. all())
		-- away from Orion, window buttons do nothing
		b:say("hunt", TALKTYPE_PRIVATE_PN)
	end)
	check(function(b)
		local window = lastWindow()
		b:teleportTo(home)
		heard = {}
		press(window, "Take", function(c)
			return c.huntId == "trolls"
		end)
		t.check(MH.state(b).hunts["trolls"] == nil and #heard == 0, "a window button pressed away from Orion does nothing")
	end)

	local function run(i)
		local b = Player("Bot Tester 1")
		if not b then
			NpcHandler.say = realSay
			t.check(false, "the bot logged out")
			return t.done()
		end
		local ok, err = pcall(steps[i], b)
		if not ok then
			t.check(false, "step " .. i .. ": " .. tostring(err))
		end
		if i < #steps then
			t.after(1500, function()
				run(i + 1)
			end)
		else
			NpcHandler.say = realSay
			t.after(1500, function(t)
				local b = Player("Bot Tester 1")
				local list = {}
				for _, item in ipairs(b:getStoreInbox():getItems()) do
					if item:getId() == 9604 then
						list[#list + 1] = item
					end
				end
				for i = packsBefore + 1, #list do
					list[i]:remove()
				end
				if b.syncStoreInboxCapacity then
					b:syncStoreInboxCapacity()
				end
				local extra = b:getExperience() - expBefore
				if extra > 0 then
					b:removeExperience(extra, false)
				end
				wipe()
				for _, key in ipairs({ MH.STORAGE_STARTED, MH.STORAGE_SLOTS[1], MH.STORAGE_SLOTS[2], MH.STORAGE_SLOTS[3] }) do
					b:setStorageValue(key, -1)
				end
				MH.load(b)
				b:teleportTo(home)
				t.check(b:getExperience() == expBefore, "the bot is back as it was (experience, Moon Hunts, backpack)")
				t.done()
			end)
		end
	end
	run(1)
end
