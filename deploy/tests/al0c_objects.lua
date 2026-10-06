-- The Almanac of the Dark Orders, step 2 (design 5.8, 6, 7.4, 10.4; map notes 5): after startup every object has its
-- action id, name and look text (the real map's shrine, scroll, bookcase, the 16 basins, Suhayla's telescope; the
-- crypt's statues, reliefs, slits, mirrors in their start settings, seals, lectern, gate, door, the circle); the two
-- names in items.xml; the quest items (name, article, look text, action id, the text when used); the guards (nothing
-- of the quest is moved, picked up or turned; carried quest items are); the telescope's three lines.
-- Needs 1 bot (run.ps1 -Bots 1 -Seconds 40 al0c_objects).
local AL = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/al_lib.lua")
local A = Almanac

local function firstOn(pos, ids)
	return A.itemsOn(pos, ids)[1]
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local realDialog = rawget(Player, "showTextDialog")
	local realShow = realDialog or Player.showTextDialog
	local before = AL.questItems(bot)
	local ok, err = pcall(function()
		t.check(#A.missing == 0, "startup found every object (" .. (#A.missing == 0 and "none missing" or table.concat(A.missing, "; ")) .. ")")
		t.check(ItemType(43495):getName() == "moon phase statue" and ItemType(43496):getName() == "moon phase statue" and ItemType(34001):getName() == "mosaic" and ItemType(34003):getArticle() == "a",
			"items.xml: 43495/43496 \"moon phase statue\", 34000-34003 \"a mosaic\" (TibiaWiki)")

		-- the real map
		local shrine = 0
		for x = AncientFeud.SHRINE.from.x, AncientFeud.SHRINE.to.x do
			for y = AncientFeud.SHRINE.from.y, AncientFeud.SHRINE.to.y do
				for _, item in ipairs(A.itemsOn(Position(x, y, AncientFeud.SHRINE.from.z), AncientFeud.SHRINE.items)) do
					shrine = shrine + (item:getActionId() == A.AID.SHRINE and 1 or 0)
				end
			end
		end
		t.check(shrine == 5, string.format("the bone shrine's five items carry aid 41100 (%d)", shrine))
		local scroll, bookcase = firstOn(A.POS.scroll, { 639 }), firstOn(A.POS.bookcase, { 6367 })
		t.check(scroll and scroll:getActionId() == A.AID.SCROLL and bookcase and bookcase:getActionId() == A.AID.BOOKCASE, "Antaly's scroll aid 41101, Antirra's bookcase aid 41102")
		local basins, described = 0, 0
		for _, fire in ipairs(A.POS.fires) do
			for x = fire.from.x, fire.to.x do
				for y = fire.from.y, fire.to.y do
					for _, item in ipairs(A.itemsOn(Position(x, y, fire.from.z), A.ITEM.BASINS)) do
						basins = basins + (item:getActionId() == A.AID.FIRES and 1 or 0)
						described = described + (item:getAttribute(ITEM_ATTRIBUTE_DESCRIPTION) == A.LOOK.basin and 1 or 0)
					end
				end
			end
		end
		t.check(basins == 16 and described == 16, string.format("the four fires: 16 basin items with aid 41104 and the look text (%d, %d)", basins, described))
		local telescope = firstOn(A.POS.telescope, { 750 })
		t.check(telescope and telescope:getActionId() == A.AID.TELESCOPE, "Suhayla's telescope stands on her gallery with aid 41129")

		-- the crypt
		for wing = 1, 3 do
			local problems = {}
			local statue = firstOn(A.wingPos(wing, A.WING.statue), { 43496 })
			if not (statue and statue:getActionId() == A.AID.STATUE and statue:getAttribute(ITEM_ATTRIBUTE_DESCRIPTION) == A.LOOK.statue) then
				problems[#problems + 1] = "statue"
			end
			for phase, square in pairs(A.WING.reliefs) do
				local relief = firstOn(A.wingPos(wing, square), { 543 })
				if not (relief and relief:getActionId() == A.AID.RELIEF and relief:getName() == "relief of the " .. phase .. " moon" and relief:getAttribute(ITEM_ATTRIBUTE_DESCRIPTION) == A.LOOK.relief[phase]) then
					problems[#problems + 1] = "relief " .. phase
				end
			end
			for _, square in ipairs(A.WING.slits) do
				local slit = firstOn(A.wingPos(wing, square), { 9569, 9570 })
				if not (slit and slit:getActionId() == A.AID.SLIT and slit:getName() == "light slit") then
					problems[#problems + 1] = "slit " .. square[1] .. "," .. square[2]
				end
			end
			for letter, square in pairs(A.WING.mirrors) do
				local mirror = firstOn(A.wingPos(wing, square), { 2453, 2454 })
				if not (mirror and mirror:getActionId() == A.AID.MIRROR and A.MIRROR_SETTING[mirror:getId()] == A.WING.start[letter] and mirror:getAttribute(ITEM_ATTRIBUTE_DESCRIPTION) == A.LOOK.mirror) then
					problems[#problems + 1] = "mirror " .. letter
				end
			end
			local seal = firstOn(A.wingPos(wing, A.WING.seal), { 9567 })
			if not (seal and seal:getActionId() == A.AID.SEAL and seal:getName() == "seal of the inner hall" and seal:getArticle() == "the") then
				problems[#problems + 1] = "seal"
			end
			t.check(#problems == 0, string.format("wing %d: statue, four reliefs by phase, five slits, 13 mirrors in the design's start settings, the closed seal%s", wing, #problems > 0 and (" (" .. table.concat(problems, ", ") .. ")") or ""))
		end
		local lectern = A.itemsOn(A.POS.lectern, { 3522, 11440 })
		t.check(#lectern == 2 and lectern[1]:getName() == "lectern" and lectern[2]:getName() == "lectern" and lectern[2]:getActionId() == A.AID.LECTERN, "the lectern (stone and book) is named and carries aid 41110")
		local gate, door = firstOn(A.POS.gate, { 12191 }), firstOn(A.POS.door, { 9567 })
		t.check(gate and gate:getName() == "Gate of Phases" and gate:getActionId() == A.AID.GATE and door and door:getName() == "Door of Phases" and door:getActionId() == A.AID.DOOR,
			"the Gate of Phases (aid 41105) and the closed Door of Phases (aid 41113) are named")
		local mirrors = 0
		for i, pos in ipairs(A.POS.circleMirrors) do
			local m = firstOn(pos, { 8667, 8689 })
			mirrors = mirrors + ((m and m:getActionId() == A.AID.CIRCLE_MIRROR_FIRST + i - 1 and m:getAttribute(ITEM_ATTRIBUTE_DESCRIPTION) == A.LOOK.circleMirror) and 1 or 0)
		end
		t.check(mirrors == 4, string.format("the binding circle's four lit mirrors carry 41115-41118 and their look text (%d)", mirrors))
		local centre = firstOn(A.POS.circleCentre[1], A.ITEM.MOSAIC_MOON)
		t.check(centre and centre:getName() == "binding circle" and centre:getAttribute(ITEM_ATTRIBUTE_DESCRIPTION) == A.LOOK.circle, "the moon at the circle's centre: \"the binding circle\" and its look text")

		-- the quest items
		local shown = {}
		rawset(Player, "showTextDialog", function(self, id, text, ...)
			if self:getId() == bot:getId() then
				shown[#shown + 1] = { id = id, text = text }
				return true
			end
			return realShow(self, id, text, ...)
		end)
		local captured = AL.handlers(t, "data-otservbr-global/scripts/quests/almanac/almanac_items.lua")
		local use = captured[A.AID.PAGE]
		local good = {}
		for key, def in pairs(A.ITEMS) do
			local item = A.giveItem(bot, key, key == "piece" and "north" or nil)
			local right = item and item:getId() == def.id and item:getName() == def.name and item:getArticle() == def.article
				and item:getAttribute(ITEM_ATTRIBUTE_DESCRIPTION) == def.description and item:getActionId() == def.aid
			-- the look as players read it: "<article> <name>" and the look text
			local look = item and item:getDescription(1) or ""
			right = right and look:find(def.article .. " " .. def.name, 1, true) ~= nil and look:find(def.description, 1, true) ~= nil
			good[#good + 1] = (right and "" or "WRONG ") .. key .. (right and "" or (" [" .. look .. "]"))
		end
		t.check(not table.concat(good, ","):find("WRONG", 1, true), "every quest item: base id, name, article, look text, action id (" .. table.concat(good, ", ") .. ")")
		t.check(A.hasPiece(bot, "north") and not A.hasPiece(bot, "south"), "a torn piece remembers its hill")
		local function read(key)
			shown = {}
			local item = A.carried(bot, A.ITEMS[key].aid)
			local result = use and item and use.onUse(bot, item, item:getPosition(), nil, item:getPosition(), false)
			return result, shown[1] and shown[1].text or nil
		end
		local r, text = read("page")
		t.check(r == true and text == A.TEXT.page, "the scorched page shows its text (5.1)")
		r, text = read("slip")
		t.check(r == true and text == A.TEXT.slip, "the slip reads while the star key is carried (5.4)")
		A.takeItem(bot, A.ITEMS.key.aid)
		r, text = read("slip")
		t.check(r == true and text == A.TEXT.slipUnread, "without the star key the slip cannot be read")
		r, text = read("piece")
		t.check(r == false and text == nil, "a torn piece has no text (the use falls through)")
		local realFull = A.isFullMoon
		A.isFullMoon = function()
			return true
		end
		r, text = read("moonAlmanac")
		t.check(r == true and text == A.TEXT.moonAlmanac .. "\n\n" .. A.TEXT.moonFull, "the almanac of the moon under the full moon: \"...full now, until the fifteenth\" (5.7)")
		A.isFullMoon = function()
			return false
		end
		r, text = read("moonAlmanac")
		A.isFullMoon = realFull
		t.check(r == true and text == A.TEXT.moonAlmanac .. "\n\n" .. A.TEXT.moonNext, "and otherwise: \"the next full moon begins on the twelfth\"")
		r, text = read("chart")
		t.check(text == A.TEXT.chart, "Antaly's chart shows its text (5.5)")
		r, text = read("darkAlmanac")
		t.check(text == A.TEXT.darkAlmanac, "the almanac of the Dark Orders shows its text (5.6)")

		-- the guards (the registered EventCallbacks, called as the engine calls them)
		local guards = {}
		for _, object in ipairs(t.capture("data-otservbr-global/scripts/quests/almanac/almanac_places.lua")) do
			if object.kind == "EventCallback" then
				guards[#guards + 1] = object
			end
		end
		local move = guards[1] and guards[1].playerOnMoveItem
		local turn = guards[2] and guards[2].playerOnRotateItem
		t.check(move ~= nil and turn ~= nil, "two guards: playerOnMoveItem and playerOnRotateItem")
		if move and turn then
			local mirror = firstOn(A.wingPos(1, A.WING.mirrors.a), { 2453, 2454 })
			local carriedKey = A.giveItem(bot, "key")
			local plain = bot:addItem(2820, 1)
			t.check(move(bot, scroll, 1, scroll:getPosition(), bot:getPosition()) == false and move(bot, bookcase, 1, bookcase:getPosition(), bot:getPosition()) == false
				and move(bot, mirror, 1, mirror:getPosition(), bot:getPosition()) == false and move(bot, lectern[2], 1, lectern[2]:getPosition(), bot:getPosition()) == false,
				"nobody moves or picks up Antaly's scroll, Antirra's bookcase, a wing's mirror or the lectern's book")
			t.check(move(bot, carriedKey, 1, carriedKey:getPosition(), bot:getPosition()) == true and move(bot, plain, 1, plain:getPosition(), bot:getPosition()) == true,
				"a carried quest item and any other item move as always")
			local turned = false
			local realMirror = A.onMirror
			A.onMirror = function(player, item)
				turned = item == mirror
				return true
			end
			local mirrorResult = turn(bot, mirror, mirror:getPosition())
			A.onMirror = realMirror
			t.check(mirrorResult == false and turned, "the client's Rotate on a wing's mirror turns it the quest's way (and not the engine's)")
			t.check(turn(bot, bookcase, bookcase:getPosition()) == false and turn(bot, plain, bot:getPosition()) == true, "Antirra's bookcase cannot be turned; other things turn as always")
			plain:remove()
		end

		-- the telescope
		local messages = AL.captureMessages(bot)
		local realNight, realMoon = A.isNight, A.isFullMoon
		local said = {}
		for _, case in ipairs({ { false, false }, { true, false }, { true, true }, { false, true } }) do
			A.isNight = function()
				return case[1]
			end
			A.isFullMoon = function()
				return case[2]
			end
			messages.clear()
			A.onTelescope(bot)
			said[#said + 1] = messages.messages[1]
		end
		A.isNight, A.isFullMoon = realNight, realMoon
		messages.stop()
		t.check(said[1] == A.TELESCOPE.day and said[2] == A.TELESCOPE.night and said[3] == A.TELESCOPE.fullMoon and said[4] == A.TELESCOPE.day,
			"the telescope: day, night, full moon at night, and by day under the full moon the day's line")
	end)
	rawset(Player, "showTextDialog", realDialog)
	t.check(ok, "no Lua error" .. (ok and "" or (": " .. tostring(err))))
	local removed = AL.removeQuestItems(bot)
	local after = AL.questItems(bot)
	local same = true
	for aid, n in pairs(before) do
		same = same and after[aid] == 0 and n == 0
	end
	t.check(same, string.format("the bot carries no quest item afterwards (%d removed)", removed))
	t.done()
end
