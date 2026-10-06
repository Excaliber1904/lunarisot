-- The Almanac of the Dark Orders, the inner hall (design 3.7, 3.10; test al5c_inner_hall of section 11): the lectern
-- before the kill (stage 5: the frost and Antirra's echo by the lectern, "So the reader has come to read.", stage 6;
-- gone after five seconds; stage 6: the frost, no second echo), after the kill (stage 10: the almanac of the Dark Orders
-- once, again only when lost) and after the quest (the frost). The Door of Phases (Seal 2 and invited while the beta
-- runs: it opens, "The moon's road remembers you." the first time only, and closes behind the bot; Seal 1: sealed;
-- someone not allowed stepping into it when open is pushed back). The inner hall's way to the gate hall. Domizian on
-- stage 6: his warning (four messages), stage 7. Needs 1 bot (run.ps1 -Bots 1 -Seconds 70 al5c_inner_hall).
local AL = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/al_lib.lua")
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local A = Almanac
local S = A.STAGE

local record, messages, home
local handlers
local echoSaid = {}

local function act(label, fn, gap)
	return { act = fn, label = label, gap = gap or 700 }
end

local function lectern()
	local items = A.itemsOn(A.POS.lectern, { 3522, 11440 })
	return items[#items]
end

local function has(text)
	for _, m in ipairs(messages.messages) do
		if m == text then
			return true
		end
	end
	return false
end

local function door()
	return A.itemsOn(A.POS.door, { 9567, 9568 })[1]
end

local function echo()
	for _, c in ipairs(Game.getSpectators(A.POS.lectern, false, false, 2, 2, 2, 2)) do
		if c:isMonster() and c:getName() == "Antirra Grayhound" then
			return c
		end
	end
	return nil
end

return function(t)
	QW.run(t, {
		npcs = { Domizian = A.POS.domizian },
		setup = function(t, bot)
			record = AL.begin(bot)
			home = bot:getPosition()
			messages = AL.captureMessages(bot)
			handlers = AL.handlers(t, "data-otservbr-global/scripts/quests/almanac/almanac_items.lua")
			-- what Antirra's echo says (Creature.say for her name)
			local realSay = rawget(Creature, "say")
			rawset(Creature, "say", function(self, text, ...)
				if self:getName() == "Antirra Grayhound" then
					echoSaid[#echoSaid + 1] = text
				end
				return realSay(self, text, ...)
			end)
			record.undo[#record.undo + 1] = function()
				rawset(Creature, "say", realSay)
			end
		end,
		finish = function(t, bot)
			messages.stop()
			local d = door()
			if d and d:getId() == 9568 then
				d:transform(9567)
				d:setActionId(A.AID.DOOR)
			end
			bot:teleportTo(home)
			local fixed = AL.finish(bot, record)
			t.log("put back: " .. (fixed == "" and "nothing to fix" or fixed))
		end,
		steps = {
			act("the lectern on stage 5", function(t, bot)
				A.setStage(bot, S.ROAD)
				bot:setStorageValue(A.STORAGE.Seal, 2)
				bot:teleportTo(Position(33081, 33102, 12)) -- before the lectern (the inner hall has no monsters)
				messages.clear()
				local item = lectern()
				handlers[A.AID.LECTERN].onUse(bot, item, item:getPosition(), nil, item:getPosition(), false)
				local e = echo()
				t.check(messages.messages[1] == A.MSG.LECTERN_FROST and A.stage(bot) == S.ECHO and e ~= nil and echoSaid[1] == A.VOICE.echo[1],
					string.format("stage 5: the frost, Antirra's echo by the lectern (%s) says \"%s\", stage %d", e and e:getPosition():toString() or "none", tostring(echoSaid[1]), A.stage(bot)))
				local o = e and e:getOutfit()
				t.check(o and o.lookType == 99, "the echo wears Antirra's stand-in look (the lich, until her own sprite)")
			end),
			act("again on stage 6", function(t, bot)
				messages.clear()
				local item = lectern()
				local before = echo()
				handlers[A.AID.LECTERN].onUse(bot, item, item:getPosition(), nil, item:getPosition(), false)
				t.check(messages.messages[1] == A.MSG.LECTERN_FROST and A.stage(bot) == S.ECHO and echo() == before, "stage 6: the frost again, no second echo")
			end, 2000),
			act("five seconds", function(t, bot)
				t.check(echoSaid[2] == A.VOICE.echo[2], "the echo's second line: \"Read on, little reader...\"")
			end, 3000),
			act("the echo has faded", function(t, bot)
				t.check(echo() == nil, "after five seconds the echo has faded")
			end),
			-- Domizian's warning
			{ npc = "Domizian", say = "hi", expect = "Greetings, traveller!" },
			{ npc = "Domizian", say = "lich", expect = function(answers, bot)
				return #answers == 1 and answers[1]:sub(1, 60) == A.LINES.domizian.warning[1]:sub(1, 60) and A.stage(bot) == S.HELIODOR, string.format("the warning (four messages), stage %d: %s", A.stage(bot), table.concat(answers, " | "):sub(1, 100))
			end },
			{ npc = "Domizian", say = "mission", expect = A.LINES.domizian.toKing },
			{ npc = "Domizian", say = "bye" },
			-- after the kill
			act("the lectern on stage 10", function(t, bot)
				A.setStage(bot, S.DESTROYED)
				bot:teleportTo(Position(33081, 33102, 12))
				messages.clear()
				local item = lectern()
				handlers[A.AID.LECTERN].onUse(bot, item, item:getPosition(), nil, item:getPosition(), false)
				local book = A.carried(bot, A.ITEMS.darkAlmanac.aid)
				t.check(messages.messages[1] == A.MSG.LECTERN_TAKE and book ~= nil and book:getName() == "almanac of the Dark Orders", "stage 10: \"The frost is gone. You take the almanac of the Dark Orders.\"")
				messages.clear()
				handlers[A.AID.LECTERN].onUse(bot, item, item:getPosition(), nil, item:getPosition(), false)
				t.check(#messages.messages == 0 and A.countCarried(bot, A.ITEMS.darkAlmanac.aid) == 1, "again while it is held: nothing")
				A.takeItem(bot, A.ITEMS.darkAlmanac.aid)
				handlers[A.AID.LECTERN].onUse(bot, item, item:getPosition(), nil, item:getPosition(), false)
				t.check(A.countCarried(bot, A.ITEMS.darkAlmanac.aid) == 1, "lost: the lectern gives it again")
				A.setStage(bot, S.COPY)
				messages.clear()
				handlers[A.AID.LECTERN].onUse(bot, item, item:getPosition(), nil, item:getPosition(), false)
				t.check(messages.messages[1] == A.MSG.LECTERN_FROST, "after the quest: the frost (she binds again every night)")
			end),
			-- the Door of Phases, from the gate hall's side
			act("the Door of Phases with Seal 1", function(t, bot)
				bot:setStorageValue(A.STORAGE.Seal, 1)
				bot:setStorageValue(A.STORAGE.BetaInvite, 1)
				bot:teleportTo(Position(33090, 33105, 12))
				messages.clear()
				local d = door()
				handlers[A.AID.DOOR].onUse(bot, d, d:getPosition(), nil, d:getPosition(), false)
				t.check(messages.messages[1] == A.MSG.DOOR_SEALED and door():getId() == 9567, "Seal 1: \"The door seems to be sealed against unwanted intruders.\"")
				bot:setStorageValue(A.STORAGE.Seal, 2)
				bot:setStorageValue(A.STORAGE.BetaInvite, -1)
				messages.clear()
				handlers[A.AID.DOOR].onUse(bot, d, d:getPosition(), nil, d:getPosition(), false)
				t.check(messages.messages[1] == A.MSG.BETA_CLOSED and door():getId() == 9567, "Seal 2 but not invited while the beta runs: the beta line, closed")
				bot:setStorageValue(A.STORAGE.BetaInvite, 1)
				A.kv(bot):remove("door-remembered")
				messages.clear()
				handlers[A.AID.DOOR].onUse(bot, d, d:getPosition(), nil, A.POS.door, false)
				t.check(door():getId() == 9568 and bot:getPosition() == A.POS.door and has(A.MSG.DOOR_REMEMBERS), "Seal 2, invited: it opens, the bot steps in, \"The moon's road remembers you.\"")
			end),
			act("through to the inner hall", function(t, bot)
				bot:teleportTo(Position(33088, 33105, 12))
			end),
			act("the door closed behind", function(t, bot)
				t.check(door():getId() == 9567, "the door closes behind the bot")
				bot:teleportTo(Position(33090, 33105, 12))
				messages.clear()
				local d = door()
				handlers[A.AID.DOOR].onUse(bot, d, d:getPosition(), nil, A.POS.door, false)
				t.check(door():getId() == 9568 and not has(A.MSG.DOOR_REMEMBERS), "the second time: no line")
				bot:teleportTo(Position(33090, 33105, 12))
			end),
			act("someone not allowed steps in", function(t, bot)
				-- the door is open (it closed? the bot stepped out east: open it again for the check)
				local d = door()
				if d:getId() == 9567 then
					d:transform(9568)
					d:setActionId(A.AID.DOOR)
				end
				bot:setStorageValue(A.STORAGE.Seal, 1)
				messages.clear()
				-- walked, not teleported (a teleport onto a step-in that teleports back is refused as recursive)
				bot:move(DIRECTION_WEST)
			end),
			act("pushed back", function(t, bot)
				t.check(bot:getPosition() ~= A.POS.door and has(A.MSG.DOOR_SEALED), string.format("Seal 1 walking into the open door: pushed back (%s)", bot:getPosition():toString()))
			end),
			act("the inner hall's way out", function(t, bot)
				bot:teleportTo(A.POS.hallExit)
			end),
			act("in the gate hall", function(t, bot)
				t.check(bot:getPosition() == A.POS.gateHallBack, string.format("the inner hall's way: to the gate hall (%s)", bot:getPosition():toString()))
				bot:teleportTo(home)
			end),
		},
	})
end
