-- run.ps1 -Bots 1 -Seconds 120 p0e2_isoy
-- P0-E2 (2026-10-05), Part A6: In Service of Yalahar as the sources tell it (the truth sheet
-- deploy/quests/truth/in-service-of-yalahar.md). Bot Tester 1:
-- 1. Mr. West's men: a smuggler, bandit, gang member or gladiator killed in the Trade Quarter while mission 4 is open
--    (Questline 24) makes the killer a murderer (MrWestDoor 2): not another creature there (an amazon), not a smuggler
--    elsewhere (Thais), not before the mission; the four creatures carry the death event (one of each spawned and
--    looked at). Kills: the death handler gets the live creature with the bot in its damage map, then it is removed.
-- 2. Mr. West greets by the quest's state: his normal greeting (CipSoft's) off the mission, "Wh .. What? ..." on it,
--    "Murderer! ... ..." after a kill; the normal greeting again after a murderer (OTServBR kept the last one); his
--    plain topics (crime, friend). The door no longer decides anything.
-- 3. The Yalahari: Azerus' name and a normal goodbye before the end; at Questline 52 on Azerus' side no reward any more
--    (Palimuth gives it on both sides) and he is Tirak ("name", "farewell").
-- Puts back every quest storage of In Service of Yalahar, the outfits, its place.
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local S = Storage.Quest.U8_4.InServiceOfYalahar
local ISOY = InServiceOfYalahar
local KEYS = {}
for _, v in pairs(S) do
	if type(v) == "number" then
		KEYS[#KEYS + 1] = v
	end
end
local saved

local function kill(t, bot, name, pos)
	local handlers = t.capture("data-otservbr-global/scripts/quests/in_service_of_yalahar/mr_west_men_kills.lua")
	local monster = Game.createMonster(name, pos, true, true)
	if not t.check(monster ~= nil, name .. " for the test at " .. pos:toString()) then
		return nil
	end
	local at = monster:getPosition()
	doTargetCombatHealth(bot:getId(), monster, COMBAT_ENERGYDAMAGE, -5, -5, CONST_ME_NONE)
	monster:setTarget(nil)
	handlers[1].onDeath(monster)
	monster:remove()
	return at
end

local function set(bot, values)
	for key, value in pairs(values) do
		bot:setStorageValue(S[key], value)
	end
end

local function act(label, fn)
	return { act = fn, label = label }
end

local IN_QUARTER = Position(32774, 31347, 5) -- his tower, beside a smuggler's spawn
local THAIS = Position(32312, 32122, 7)

local steps = {
	act("Mr. West's men", function(t, bot)
		local home = bot:getPosition()
		bot:teleportTo(Position(THAIS.x + 1, THAIS.y, THAIS.z)) -- out of the temple: no attack from a protection zone
		for name in pairs(ISOY.MR_WEST.men) do
			local m = Game.createMonster(name, THAIS, true, true)
			if t.check(m ~= nil, name .. " can be created") then
				t.check(table.contains(m:getEvents(CREATURE_EVENT_DEATH), "InServiceOfYalaharMrWestMenDeath"), name .. " carries the death event")
				m:remove()
			end
		end
		set(bot, { Questline = 24, MrWestDoor = -1 })
		local at = kill(t, bot, "Amazon", IN_QUARTER)
		t.check(at and ISOY.inTradeQuarter(at) and bot:getStorageValue(S.MrWestDoor) == -1, "an amazon in the Trade Quarter is not one of his men")
		at = kill(t, bot, "Smuggler", THAIS)
		t.check(at and not ISOY.inTradeQuarter(at) and bot:getStorageValue(S.MrWestDoor) == -1, "a smuggler in Thais is not one of his men")
		set(bot, { Questline = 23 })
		at = kill(t, bot, "Smuggler", IN_QUARTER)
		t.check(at and ISOY.inTradeQuarter(at) and bot:getStorageValue(S.MrWestDoor) == -1, "before mission 4 a kill there counts nothing")
		set(bot, { Questline = 24 })
		at = kill(t, bot, "Gang Member", IN_QUARTER)
		t.check(at and bot:getStorageValue(S.MrWestDoor) == 2 and ISOY.mrWestMurderer(bot), "a gang member killed there on mission 4: a murderer (MrWestDoor 2)")
		set(bot, { MrWestDoor = -1 })
		at = kill(t, bot, "Gladiator", IN_QUARTER)
		t.check(at and ISOY.mrWestMurderer(bot), "a gladiator: the same")
		set(bot, { MrWestDoor = -1 })
		at = kill(t, bot, "Bandit", IN_QUARTER)
		t.check(at and ISOY.mrWestMurderer(bot), "a bandit: the same")
		-- the doors decide nothing
		local door = Tile(Position(32771, 31355, 5)):getItemById(6260)
		if t.check(door ~= nil and door:getUniqueId() == 3082, "Mr. West's front door (uid 3082)") then
			set(bot, { MrWestDoor = -1 })
			local handlers = t.capture("data-otservbr-global/scripts/quests/in_service_of_yalahar/actions_mr_west_door.lua")
			local real = rawget(Player, "teleportTo")
			rawset(Player, "teleportTo", function(self, pos, ...)
				if self:getId() == bot:getId() then
					return true
				end
				return (real or Creature.teleportTo)(self, pos, ...)
			end)
			pcall(handlers[1].onUse, bot, door, bot:getPosition(), nil, door:getPosition(), false)
			rawset(Player, "teleportTo", real)
			local opened = Tile(Position(32771, 31355, 5)):getItemById(6261)
			if opened then
				opened:transform(6260)
			end
			t.check(bot:getStorageValue(S.MrWestDoor) == -1, "the front door opens and decides nothing")
		end
		set(bot, { Questline = 30, MrWestDoor = -1 })
		bot:teleportTo(home)
	end),
	{ npc = "Mr. West", say = "hi", expect = "Hello. What brings you {here}?" },
	{ npc = "Mr. West", say = "crime", expect = "The city offers great possibilities as long as order is maintained in some way. ... It's easy" },
	{ npc = "Mr. West", say = "bye", expect = "Good bye." },
	act("mission 4, a murderer", function(t, bot)
		set(bot, { Questline = 24, MrWestDoor = 2 })
	end),
	{ npc = "Mr. West", say = "hi", expect = "Murderer! But .. I give in, you won! ... Dictate me your conditions" },
	{ npc = "Mr. West", say = "bye", expect = "Good bye." },
	act("off the mission again", function(t, bot)
		set(bot, { Questline = 30, MrWestDoor = -1 })
	end),
	{ npc = "Mr. West", say = "hi", expect = "Hello. What brings you {here}?" },
	{ npc = "Mr. West", say = "bye", expect = "Good bye." },
	act("mission 4, no man killed", function(t, bot)
		set(bot, { Questline = 24 })
	end),
	{ npc = "Mr. West", say = "hi", expect = "Wh .. What? How did you get here? Where are all the guards?" },
	{ npc = "Mr. West", say = "friend", expect = "I guess you are here on a {mission}." },
	{ npc = "Mr. West", say = "bye", expect = "Good bye." },
	act("the Yalahari before the end", function(t, bot)
		set(bot, { Questline = 51, SideDecision = 2 })
	end),
	{ npc = "Yalahari", say = "hi", expect = "Greetings." },
	{ npc = "Yalahari", say = "name", expect = "My Name is Azerus." },
	{ npc = "Yalahari", say = "farewell", expect = "Good bye, Bot Tester 1." },
	act("after the last fight, Azerus' side", function(t, bot)
		set(bot, { Questline = 52, SideDecision = 2, DoorToReward = -1 })
		saved.outfits = { bot:hasOutfit(324), bot:hasOutfit(325) }
	end),
	{ npc = "Yalahari", say = "hi", expect = "Greetings." },
	{ npc = "Yalahari", say = "mission", expect = false },
	{ npc = "Yalahari", say = "name", expect = "I'm Tirak, the replacement of the recently vanished Azerus" },
	{ npc = "Yalahari", say = "farewell", expect = "I'm quite busy getting accustomed to my new duties, so please excuse me." },
	{ npc = "Yalahari", say = "bye", expect = "Good bye, Bot Tester 1." },
	act("no reward from him", function(t, bot)
		t.check(bot:getStorageValue(S.Questline) == 52 and bot:getStorageValue(S.DoorToReward) == -1 and bot:hasOutfit(324) == saved.outfits[1] and bot:hasOutfit(325) == saved.outfits[2], "Azerus' side at Questline 52: no outfit and no treasure room from the Yalahari (Palimuth gives them)")
	end),
}

return function(t)
	QW.run(t, {
		npcs = { ["Mr. West"] = Position(32771, 31357, 6), Yalahari = Position(32801, 31188, 7) },
		steps = steps,
		setup = function(t, bot)
			saved = { storages = {} }
			for _, key in ipairs(KEYS) do
				saved.storages[key] = bot:getStorageValue(key)
			end
		end,
		finish = function(t, bot)
			for key, value in pairs(saved.storages) do
				bot:setStorageValue(key, value)
			end
			local wrong = {}
			for key, value in pairs(saved.storages) do
				if bot:getStorageValue(key) ~= value then
					wrong[#wrong + 1] = key
				end
			end
			t.check(#wrong == 0, "every In Service of Yalahar storage is back" .. (#wrong > 0 and (": " .. table.concat(wrong, ", ")) or ""))
		end,
	})
end
