-- The Phase Regalia: the wearer list and Attunement (deploy/quests/phase-regalia.md 4.7, 8; test pr2_wearers of 13).
-- Stand-ins: Bot Tester 1's own helmet, armor, legs and weapon play the zenith helm, plate, greaves and hatchet. Proves:
-- not a wearer without a piece; the login event fills the list (perks, the health and death events registered only
-- then); the whole set attunes (the glow in the zenith colour, achievement 4004 "In Full Regalia", the Hall of Fame's
-- first, each only the first time); level below 300 and a wrong vocation wear nothing; a real unequip and equip (the
-- helmet moved to the backpack and back) update the list on the next tick, and a mere "may I wear it?" check does not;
-- logout and death empty it; a player without a piece costs one table lookup in each hook. Needs 1 bot
-- (run.ps1 -Bots 1 -Seconds 20 pr2_wearers).
local PRT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/pr_lib.lua")
local PR = PhaseRegalia

local function hasEvent(creature, eventType, name)
	for _, n in ipairs(creature:getEvents(eventType) or {}) do
		if n == name then
			return true
		end
	end
	return false
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local botId = bot:getId()
	local r = PRT.begin(bot)
	local hooks = t.capture("data/scripts/systems/phase_regalia.lua")
	local byName = {}
	-- a captured object's name is its first argument (any other field reads as a recording function)
	for _, h in ipairs(hooks) do
		byName[tostring(h.args[1])] = h
	end
	local helmet
	local ok, err = pcall(function()
		t.check(byName.PhaseRegaliaLogin and byName.PhaseRegaliaLogout and byName.PhaseRegaliaAdvance and byName.PhaseRegaliaDeath and byName.PhaseRegaliaHealth and byName.PhaseRegaliaCombat and byName.PhaseRegaliaInventory and byName.PhaseRegaliaWalk and byName.PhaseRegaliaGlow, "the hooks file registers login, logout, advance, death, health, combat, inventory, walk and the glow refresh")
		-- no piece: not a wearer
		PR.refresh(bot)
		t.check(PR.wearers[botId] == nil and not hasEvent(bot, CREATURE_EVENT_HEALTHCHANGE, "PhaseRegaliaHealth"), "without a piece: not on the wearer list, no health event")
		-- the bot's own gear plays the zenith set
		helmet = PRT.standIn(r, bot, CONST_SLOT_HEAD, "zenith helm", 3351)
		local armor = PRT.standIn(r, bot, CONST_SLOT_ARMOR, "zenith plate", 3357)
		local legs = PRT.standIn(r, bot, CONST_SLOT_LEGS, "zenith greaves", 3557)
		local weapon = bot:getSlotItem(CONST_SLOT_LEFT) and PRT.standIn(r, bot, CONST_SLOT_LEFT, "zenith hatchet") or PRT.standIn(r, bot, CONST_SLOT_RIGHT, "zenith hatchet", 3274)
		t.check(helmet and armor and legs and weapon, string.format("stand-ins: helmet %s, armor %s, legs %s, weapon %s", tostring(helmet and helmet:getId()), tostring(armor and armor:getId()), tostring(legs and legs:getId()), tostring(weapon and weapon:getId())))
		-- the login event (quiet: an attuned player gets the glow, not the message, at every login)
		local realSend, sent = Player.sendTextMessage, {}
		Player.sendTextMessage = function(self, messageType, msg, ...)
			if self:getId() == botId then
				sent[#sent + 1] = tostring(msg)
			end
			return realSend(self, messageType, msg, ...)
		end
		local loginOk, loginErr = pcall(byName.PhaseRegaliaLogin.onLogin, bot)
		Player.sendTextMessage = realSend
		t.check(loginOk and #sent == 0, "the login is quiet (no attunement message): " .. (loginOk and table.concat(sent, " | ") or tostring(loginErr)))
		local st = PR.wearers[botId]
		t.check(st ~= nil and st.perks.moonfall and st.perks.lastLight and st.perks.moonward and st.perks.moonsRhythm, "login: on the list with Moonfall, Last Light, Moonward and Moon's Rhythm")
		t.check(hasEvent(bot, CREATURE_EVENT_HEALTHCHANGE, "PhaseRegaliaHealth") and hasEvent(bot, CREATURE_EVENT_DEATH, "PhaseRegaliaDeath"), "the health and death events are registered on the wearer")
		local level, color = bot:getLight()
		t.check(st and st.attuned == "zenith" and level == PR.ATTUNED_LIGHT and color == PR.SETS.zenith.color, string.format("the whole zenith set: attuned, light %s in colour %s", tostring(level), tostring(color)))
		t.check(bot:hasAchievement(PR.ACHIEVEMENT), "achievement \"In Full Regalia\"")
		local info = Game.getAchievementInfoById(4004)
		t.check(info ~= nil and info.name == PR.ACHIEVEMENT and (info.secret == true or info.secret == 1), "achievement 4004 is \"In Full Regalia\" and secret (the Standard Client shows it)")
		t.check(#r.reached == 1 and r.reached[1] == "regalia:attuned-zenith", "the Hall of Fame asked once: regalia:attuned-zenith (" .. table.concat(r.reached, ", ") .. ")")
		-- again: nothing new
		PR.refresh(bot)
		t.check(#r.reached == 1, "a second refresh: no second Hall of Fame call")
		-- level below 300
		r.undo[1]()
		r.undo[1] = PRT.fake(bot, "getLevel", PR.LEVEL - 1)
		PR.refresh(bot)
		level = bot:getLight()
		t.check(PR.wearers[botId] == nil and not hasEvent(bot, CREATURE_EVENT_HEALTHCHANGE, "PhaseRegaliaHealth") and level ~= PR.ATTUNED_LIGHT, "level 299: nothing worn, the events and the glow off")
		r.undo[1]()
		r.undo[1] = PRT.fake(bot, "getLevel", PR.LEVEL)
		-- a wrong vocation
		PRT.vocation(r, 3)
		PR.refresh(bot)
		t.check(PR.wearers[botId] == nil, "a paladin wearing the knight's pieces: nothing worn")
		PR.baseVocation = r.real.baseVocation
		PR.refresh(bot)
		t.check(PR.wearers[botId] ~= nil and PR.wearers[botId].attuned == "zenith", "a knight again: worn and attuned")
		-- reaching level 300 with the pieces on: the advance event refreshes (the login registered it on the bot)
		t.check(hasEvent(bot, CREATURE_EVENT_ADVANCE, "PhaseRegaliaAdvance"), "every player carries the advance event (registered at login)")
		r.undo[1]()
		r.undo[1] = PRT.fake(bot, "getLevel", PR.LEVEL - 1)
		PR.refresh(bot)
		t.check(PR.wearers[botId] == nil, "level 299 with the pieces on: nothing worn")
		r.undo[1]()
		r.undo[1] = PRT.fake(bot, "getLevel", PR.LEVEL)
		byName.PhaseRegaliaAdvance.onAdvance(bot, SKILL_LEVEL, PR.LEVEL - 1, PR.LEVEL)
		t.check(PR.wearers[botId] ~= nil and PR.wearers[botId].attuned == "zenith", "level 300 reached: the advance refreshes, worn and attuned")
		byName.PhaseRegaliaAdvance.onAdvance(bot, SKILL_MAGLEVEL, 10, 11)
		t.check(PR.wearers[botId] ~= nil, "another skill's advance: nothing changes")
		-- a "may I wear it?" check of something else: no refresh queued
		PR.onInventoryUpdate(bot, bot:getSlotItem(CONST_SLOT_BACKPACK))
		t.check(not PR.pendingRefresh[botId], "an update of an item that is no piece: nothing queued")
	end)
	if not ok then
		t.check(false, "no Lua error: " .. tostring(err))
	end
	-- a real unequip: the helmet into the backpack, then back (the refresh comes on the next tick)
	local backpack = bot:getSlotItem(CONST_SLOT_BACKPACK)
	local moved = ok and helmet and backpack and backpack:isContainer() and helmet:moveTo(backpack)
	t.check(moved == true, "the helmet moved into the backpack")
	if not moved then
		local fixed = PRT.finish(bot, r)
		t.log("put back: " .. (fixed == "" and "nothing to fix" or fixed))
		return t.done()
	end
	t.after(300, function(t)
		local bot = Player("Bot Tester 1")
		local ok2, err2 = pcall(function()
			local st = PR.wearers[botId]
			t.check(st ~= nil and not st.perks.moonfall and st.attuned == nil, "unequipped: on the list without Moonfall, not attuned")
			local level = bot:getLight()
			t.check(level ~= PR.ATTUNED_LIGHT or select(2, bot:getLight()) ~= PR.SETS.zenith.color, "the glow is off")
			-- the messages the bot gets until the next step (completing the set by equipping it: the message, once)
			r.sent = {}
			r.realSend = Player.sendTextMessage
			Player.sendTextMessage = function(self, messageType, msg, ...)
				if self:getId() == botId then
					r.sent[#r.sent + 1] = tostring(msg)
				end
				return r.realSend(self, messageType, msg, ...)
			end
			t.check(helmet:moveTo(bot) == true and bot:getSlotItem(CONST_SLOT_HEAD) ~= nil and bot:getSlotItem(CONST_SLOT_HEAD):getId() == helmet:getId(), "the helmet back on the head")
		end)
		if not ok2 then
			t.check(false, "no Lua error: " .. tostring(err2))
		end
		t.after(300, function(t)
			local bot = Player("Bot Tester 1")
			local ok3, err3 = pcall(function()
				if r.realSend then
					Player.sendTextMessage = r.realSend
					r.realSend = nil
				end
				local st = PR.wearers[botId]
				t.check(st ~= nil and st.perks.moonfall and st.attuned == "zenith", "equipped again: Moonfall and attuned")
				local want, count = string.format(PR.MSG.ATTUNED, PR.SETS.zenith.phase), 0
				for _, m in ipairs(r.sent or {}) do
					if m == want then
						count = count + 1
					end
				end
				t.check(count == 1, "completing the set by equipping it: the message once (\"" .. want .. "\")")
				t.check(#r.reached == 1, "no second Hall of Fame call (the first time only)")
				-- logout and death
				local hooks2 = t.capture("data/scripts/systems/phase_regalia.lua")
				local logout, death
				for _, h in ipairs(hooks2) do
					if h.args[1] == "PhaseRegaliaLogout" then
						logout = h
					elseif h.args[1] == "PhaseRegaliaDeath" then
						death = h
					end
				end
				logout.onLogout(bot)
				t.check(PR.wearers[botId] == nil, "logout: off the list")
				PR.refresh(bot)
				death.onDeath(bot)
				t.check(PR.wearers[botId] == nil, "death: off the list")
				-- the cost for everyone else: one lookup (a player who wears nothing)
				local god = t.player
				local started = os.clock()
				local combat
				for _, h in ipairs(hooks2) do
					if h.args[1] == "PhaseRegaliaCombat" then
						combat = h
					end
				end
				local dmg = PRT.damage(-100)
				for _ = 1, 100000 do
					combat.playerOnCombat(god, god, nil, dmg)
				end
				local ms = (os.clock() - started) * 1000
				t.check(ms < 200, string.format("100,000 hits by a player without a piece: %.1f ms (one table lookup each)", ms))
			end)
			if not ok3 then
				t.check(false, "no Lua error: " .. tostring(err3))
			end
			if r.realSend then
				Player.sendTextMessage = r.realSend
				r.realSend = nil
			end
			local fixed = PRT.finish(bot, r)
			t.log("put back: " .. (fixed == "" and "nothing to fix" or fixed))
			t.check(PR.wearers[botId] == nil and next(PR.standIns or {}) == nil, "after the test: the bot off the list, no stand-in left")
			t.done()
		end)
	end)
end
