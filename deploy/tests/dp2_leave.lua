-- Dawnport: the vocation trial and leaving the island (P0-A2 Dawnport start, quest lane 1, 2026-10-05; truth sheet
-- deploy/quests/truth/dawnport-quest.md "The Island"). Bot Tester 1 (a level 48 knight) goes through Dawnport as a new
-- character would; what would really change it is faked for the bot only and recorded (level, vocation, the vocation
-- change, the items put in its hands, its outfit, its money and bank balance, a new town, the teleports off the
-- island), so nothing of it changes for good. Checked:
--   Oressa below level 8: CipSoft's greeting, vocation text and the knight's description (it said nothing), no vocation
--     from "bow"/"yes" (a level 3 character could choose one and leave), "monk" (a Lua error at level 8+), healing up
--     to 65 health; at level 8: the knight's log, "no", her advice step by step, a paladin chosen (the vocation change,
--     the door line and farewell of a player's log, no platinum coins), afterwards no question any more;
--   the pedestals (their real handler on the map's squares, stepped on from the arrow's side): the monk's first set
--     (no meat: TibiaWiki), the knight's extra items, the monk's weapons only, the paladin's arrows into the quiver,
--     nothing at level 20;
--   the vocation door, the vocation chest (bag, stone, parchment; once), the chest room's exit and entrance, the
--     temple stairs; the level-20 timer (armed, fires, armed again); Inigo's line for level 10+; both bankers' caps
--     (1,000 to level 8, then 2,000, the balance counted); the bridge lever (the bridge's own state);
--   Captain Dreadnought: her greeting, Venore recommended, the training gear taken, the gold limit, the voyage (town,
--     teleport, Storage.Dawnport.Mainland, the Quest Log's first mission done), "no" (the cities and Charos), Port
--     Hope's and Thais' endings.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 160 dp2_leave
local QW = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/qw_lib.lua")
local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
local DPT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/dp_lib.lua")
local exact, src, parts = DPT.exact, DPT.src, DPT.parts
local O, D, Q, I = "Oressa.txt", "Captain_Dreadnought.txt", "quest-steps.txt", "Inigo.txt"

local VENORE_PIER = Position(32954, 32022, 6)
local GEAR = DawnportTrainingGear
local ITEMS = { 3031, 3035, 3562 }
for _, id in ipairs(GEAR) do
	ITEMS[#ITEMS + 1] = id
end

-- the knight's description at level 8: CipSoft's first two parts, then the log's question
local knightParts = parts(O, "Oressa", "Knights are stalwart")
local L = {
	greetChild = src(O, "Oressa", "Welcome to the temple"),
	greetAdult = src(Q, "Oressa", "Welcome, young adventurer. Tell me"),
	vocation = src(O, "Oressa", "A vocation is your"),
	knight = table.concat(knightParts, " "),
	knightAsk = knightParts[1] .. " " .. knightParts[2] .. " " .. src(Q, "Oressa", "So tell me: DO YOU WISH TO BECOME A VALIANT KNIGHT"),
	doors = src(O, "Oressa", "Behind each of those doors"),
	paladinChosen = src(Q, "Oressa", "SO BE IT. CAST OFF YOUR TRAINING GEAR AND RISE, NOBLE PALADIN"),
	tooOld = src(I, "Inigo", "So you heard of it."),
	dGreet = src(Q, "Captain Dreadnought", "Well, well, a new knight!"),
	dGot = src(D, "Captain Dreadnought", "Good. Got all you want"),
	dVenore = src(D, "Captain Dreadnought", "Quick learner"),
	dGear = src(D, "Captain Dreadnought", "Hey! We need that equipment"),
	dCastOff = src(D, "Captain Dreadnought", "Cast off!"),
	dWhat = src(D, "Captain Dreadnought", "What? Then what DO you want?"),
	dKnowAll = src(D, "Captain Dreadnought", "So you know it all"),
	dCities = src(D, "Captain Dreadnought", "Do you want to know about"),
	dPortHope = src(D, "Captain Dreadnought", "Only for premium travellers! Port Hope"),
	dThais = src(D, "Captain Dreadnought", "Old-school city."),
}
-- OTServBR's lines (no source has them)
L.monk = "If you are interested in becoming a monk, please speak to Ambassador Manop."
L.hurt = "You are hurt, my child. I will heal your wounds."
L.notHurt = "You do not need any healing right now."
L.notKnight = "As you wish. If you wish to learn something about the paladin, sorcerer or druid vocation, tell me."
L.decide = "I'll help you decide. Tell me: Do you like to keep your distance, or do you like close combat?"
L.distance = "Tell me: Do you prefer to fight with bow and spear, or do you want to cast magic?"
L.paladinAsk = "Then you should join the ranks of the paladins, noble hunters and rangers of the wild, who rely on the swiftness of movement and ranged attacks. ... Paladins are jacks of all trades. They are tougher than the magically gifted and can carry more items than druids or sorcerers, but they can take not as much damage as a knight can. ... Paladins deal more damage than knights but less than druids or sorcerers, and have the longest range in their distance attacks. ... They can also use holy magic to slay the unholy and undead in particular. ... So tell me: DO YOU WISH TO BECOME A DARING PALADIN? Answer with a proud YES if that is your choice!"
L.tooMuchGold = "By tempest! What's all this gold weighing us down? Don't you think that's a little risky with all these pirates around? You can take 500 with you, but that's it. Drop the rest or donate it to the Adventurers' Orphans Fund, really."
L.depositAsk = "Would you really like to deposit 200 gold?"
L.depositNo = "Sorry, but you can't deposit that much."
L.depositYes = "Alright, we have added the amount of 200 gold to your balance. You can withdraw your money anytime you want to."

local saved, restoreStorages, capture
local vocation, changed, added, slots, outfits, towns = 0, {}, {}, {}, {}, {}
local went = {}

-- the bot's vocation as Dawnport would set it (for the bot only)
local function fakeVocation(bot)
	DPT.fake(bot, "getVocation", function()
		return Vocation(vocation)
	end)
	DPT.fake(bot, "changeVocation", function(real, self, id)
		changed[#changed + 1] = id
		vocation = id
		return true
	end)
end

-- what the trial and the chest give: recorded, not given (the bot's hands keep their own weapon and shield)
local function fakeHands(bot)
	DPT.fake(bot, "addItemEx", function(real, self, item, drop, slot)
		added[#added + 1] = { id = item:getId(), count = item:getCount(), slot = slot, item = item }
		if slot == CONST_SLOT_LEFT or slot == CONST_SLOT_RIGHT then
			local id = item:getId()
			slots[slot] = { itemid = id, moved = 0, arrows = 0 }
			slots[slot].moveTo = function(s)
				s.moved = s.moved + 1
				return true
			end
			slots[slot].addItem = function(s, _, count)
				s.arrows = s.arrows + count
				return true
			end
		end
		return RETURNVALUE_NOERROR
	end)
	DPT.fake(bot, "getSlotItem", function(real, self, slot)
		if slot == CONST_SLOT_LEFT or slot == CONST_SLOT_RIGHT then
			return slots[slot]
		end
		return real(self, slot)
	end)
	DPT.fake(bot, "setOutfit", function(real, self, outfit)
		outfits[#outfits + 1] = outfit
		return true
	end)
end

local function took(id)
	local n = 0
	for _, a in ipairs(added) do
		if a.id == id then
			n = n + a.count
		end
	end
	return n
end

local function step(t, bot, trial, pos, from)
	local item = Tile(pos):getItemById(({ [4] = 44638, [3] = 44639, [1] = 44640, [2] = 44641, [9] = 50308 })[trial])
	added = {}
	capture.clear()
	DPT.handler(t, "data-otservbr-global/scripts/movements/others/dawnport_vocation_trial.lua", "MoveEvent").onStepIn(bot, item, pos, from)
	return capture.messages[1]
end

local steps = {
	-- Oressa, below level 8
	{
		label = "a level 3 character",
		act = function(t, bot)
			DPT.value(bot, "getLevel", 3)
		end,
	},
	{ npc = "Oressa", say = "hi", expect = exact(L.greetChild) },
	{ npc = "Oressa", say = "vocation", expect = exact(L.vocation) },
	{ npc = "Oressa", say = "knight", expect = exact(L.knight) },
	{ npc = "Oressa", say = "bow", expect = false },
	{ npc = "Oressa", say = "yes", expect = false },
	{ npc = "Oressa", say = "monk", expect = exact(L.monk) },
	{ npc = "Oressa", say = "doors", expect = exact(L.doors) },
	{ npc = "Oressa", say = "healing", expect = exact(L.notHurt) },
	{
		label = "hurt",
		act = function(t, bot)
			t.check(bot:getStorageValue(Storage.Dawnport.DoorVocation) == -1, "no vocation was chosen below level 8")
			DPT.value(bot, "getHealth", 30)
		end,
	},
	{ npc = "Oressa", say = "heal", expect = exact(L.hurt) },
	-- Oressa at level 8
	{
		label = "level 8",
		act = function(t, bot)
			DPT.undoAll()
			DPT.value(bot, "getLevel", 8)
			fakeVocation(bot)
			saved.went = DPT.recordTeleports(bot, { Position(32059, 31884, 6), Position(32068, 31884, 6), Position(32073, 31884, 6), Position(32054, 31884, 6) })
		end,
	},
	{ npc = "Oressa", say = "hi", expect = exact(L.greetAdult) },
	{ npc = "Oressa", say = "knight", expect = exact(L.knightAsk) },
	{ npc = "Oressa", say = "no", expect = exact(L.notKnight) },
	{ npc = "Oressa", say = "choose", expect = exact(L.decide) },
	{ npc = "Oressa", say = "distance", expect = exact(L.distance) },
	{ npc = "Oressa", say = "bow", expect = exact(L.paladinAsk) },
	{ npc = "Oressa", say = "yes", expect = exact(L.paladinChosen) },
	{
		label = "a paladin",
		act = function(t, bot)
			local room = configManager.getBoolean(configKeys.TELEPORT_PLAYER_TO_VOCATION_ROOM)
			t.check(changed[1] == VOCATION.ID.PALADIN and bot:getStorageValue(Storage.Dawnport.DoorVocation) == VOCATION.ID.PALADIN, "Oressa makes the bot a paladin (vocation change " .. tostring(changed[1]) .. ")")
			t.check(not room or saved.went[1] == "32059,31884,6", "and (teleportPlayerToVocationRoom) sends it into the paladins' room: " .. tostring(saved.went[1]))
			t.check(bot:getItemCount(3035) == saved.items[3035], "no platinum coins with the choice")
		end,
	},
	{ npc = "Oressa", say = "knight", expect = exact(L.knight) },
	{ npc = "Oressa", say = "yes", expect = false },
	-- the pedestals
	{
		label = "the trial",
		act = function(t, bot)
			DPT.undoAll()
			DPT.value(bot, "getLevel", 5)
			vocation, changed = 0, {}
			fakeVocation(bot)
			fakeHands(bot)
			bot:setStorageValue(Storage.Dawnport.DoorVocation, -1)
			local msg = step(t, bot, 9, Position(32060, 31894, 4), Position(32060, 31895, 4))
			t.check(changed[1] == VOCATION.ID.MONK and msg == "As this is the first time you try out a vocation, the Guild has kitted you out. As a monk, you can use the following spells: Magic Patch, Swift Jab, Tiger Clash.", "the monk pedestal, first time: " .. tostring(msg))
			t.check(took(3355) == 1 and took(3562) == 1 and took(3559) == 1 and took(3552) == 1, "the first set: leather helmet, coat, leather legs, leather boots")
			t.check(took(50166) == 1 and took(268) == 5 and took(7876) == 7 and took(21351) == 2 and took(21352) == 2 and took(3577) == 0, string.format("the monk's: light jo staff, 5 mana and 7 small health potions, 2+2 runes, no meat (meat %d)", took(3577)))
			msg = step(t, bot, 4, Position(32074, 31889, 5), Position(32074, 31890, 5))
			t.check(changed[2] == VOCATION.ID.KNIGHT and msg == "As this is your first time as a knight, you received a few extra items. As a knight, you can use the following spells: Bruise Bane.", "the knight pedestal (from its arrow): " .. tostring(msg))
			t.check(took(3267) == 1 and took(3412) == 1 and took(7876) == 10 and took(268) == 2 and took(3577) == 1, "the knight's: dagger, wooden shield, 10 small health and 2 mana potions, 1 meat")
			t.check(outfits[#outfits] and outfits[#outfits].lookBody == 38, "the knight's training outfit")
			msg = step(t, bot, 9, Position(32060, 31894, 4), Position(32060, 31895, 4))
			t.check(msg == "You have received the weapons of a monk. As a monk, you can use the following spells: Magic Patch, Swift Jab, Tiger Clash." and took(50166) == 1 and took(268) == 0, "the monk again: the staff only: " .. tostring(msg))
			msg = step(t, bot, 3, Position(32055, 31889, 5), Position(32054, 31889, 5))
			t.check(changed[4] == VOCATION.ID.PALADIN and took(3350) == 1 and took(35562) == 1 and slots[CONST_SLOT_RIGHT].arrows == 100, "the paladin pedestal: bow, quiver and 100 simple arrows in it: " .. tostring(msg))
			DPT.value(bot, "getLevel", 20)
			local before = #changed
			step(t, bot, 1, Position(32063, 31900, 5), Position(32063, 31901, 5))
			t.check(#changed == before, "nothing at level 20")
		end,
	},
	{
		label = "the door, the chest, the room",
		act = function(t, bot)
			DPT.undoAll()
			vocation, changed, added = VOCATION.ID.KNIGHT, {}, {}
			fakeVocation(bot)
			fakeHands(bot)
			local tp = DPT.recordTeleports(bot, { Position(32068, 31883, 6), Position(32068, 31879, 6), Position(32063, 31891, 6) })
			local door = Tile(Position(32069, 31885, 6)):getItemById(8363)
			t.check(door and door:getUniqueId() == 22004, "the knights' door (32069,31885,6) carries uid 22004")
			local doors = DPT.handler(t, "data-otservbr-global/scripts/actions/dawnport/vocation_door.lua", "Action")
			bot:setStorageValue(Storage.Dawnport.DoorVocation, VOCATION.ID.PALADIN)
			capture.clear()
			doors.onUse(bot, door)
			t.check(#tp == 0 and capture.messages[1] == "The door seems to be sealed against unwanted intruders.", "sealed for a paladin: " .. tostring(capture.messages[1]))
			bot:setStorageValue(Storage.Dawnport.DoorVocation, VOCATION.ID.KNIGHT)
			capture.clear()
			doors.onUse(bot, door)
			t.check(tp[1] == "32068,31883,6" and capture.messages[1] == "Open the chest and take your gear, young knight!", "open for the knight: " .. tostring(capture.messages[1]))
			local chest = Tile(Position(32068, 31882, 6)):getItemById(2472)
			local rewards = DPT.handler(t, "data-otservbr-global/scripts/quests/dawnport/actions_vocation_reward.lua", "Action")
			capture.clear()
			rewards.onUse(bot, chest)
			local bag = added[1] and added[1].item
			local inside = {}
			for _, item in ipairs(bag and bag:getItems() or {}) do
				inside[item:getId()] = (inside[item:getId()] or 0) + item:getCount()
			end
			t.check(bag and bag:getId() == 2854 and inside[16277] == 1 and inside[2819] == 1 and inside[3375] == 1 and inside[3409] == 1 and inside[7774] == 1, "the knights' chest: a bag with the adventurer's stone, the parchment, soldier helmet, steel shield, jagged sword...")
			t.check(bot:getStorageValue(Storage.Quest.U10_55.Dawnport.VocationReward) == 1, "once: " .. tostring(capture.messages[1]))
			capture.clear()
			rewards.onUse(bot, chest)
			t.check(capture.messages[1] == "The chest is empty.", "then empty: " .. tostring(capture.messages[1]))
			local tiles = DPT.handler(t, "data-otservbr-global/scripts/movements/others/dawnport_tiles.lua", "MoveEvent", 1)
			capture.clear()
			tiles.onStepIn(bot, Tile(Position(32068, 31880, 6)):getItemById(409), Position(32068, 31880, 6), Position(32068, 31881, 6))
			t.check(tp[2] == "32068,31879,6" and capture.messages[1] == "You should leave for the Mainland now. Go left to reach the ship.", "the chest room's exit: " .. tostring(capture.messages[1]))
			capture.clear()
			tiles.onStepIn(bot, Tile(Position(32068, 31884, 6)):getItemById(409), Position(32068, 31884, 6), Position(32068, 31883, 6))
			t.check(capture.messages[1] == "You have chosen your vocation. You cannot go back.", "no way back: " .. tostring(capture.messages[1]))
			local stairs = DPT.handler(t, "data-otservbr-global/scripts/movements/others/dawnport_tiles.lua", "MoveEvent", 2)
			capture.clear()
			stairs.onStepIn(bot, Tile(Position(32064, 31889, 6)):getItemById(1947), Position(32064, 31889, 6), Position(32064, 31890, 6))
			t.check(tp[#tp] == "32063,31891,6", "nor up the temple's stairs: " .. tostring(capture.messages[1]))
		end,
	},
	{
		label = "the level-20 timer",
		act = function(t, bot)
			DPT.undoAll()
			bot:setStorageValue(Storage.Dawnport.DoorVocation, -1)
			local town = Town(TOWNS_LIST.DAWNPORT)
			DPT.fake(bot, "getTown", function()
				return town
			end)
			local temple = DPT.recordTeleports(bot, { town:getTemplePosition() })
			local advance = DPT.handler(t, "data-otservbr-global/scripts/creaturescripts/others/dawnport.lua", "CreatureEvent")
			local events = {}
			local realAddEvent = addEvent
			local function arm()
				addEvent = function(fn, delay, ...)
					events[#events + 1] = { fn = fn, delay = delay, args = { ... } }
					return 0
				end
				local ok, err = pcall(advance.onAdvance, bot, SKILL_LEVEL, 19, 20)
				addEvent = realAddEvent
				assert(ok, err)
			end
			capture.clear()
			arm()
			t.check(events[1] and events[1].delay == 300000 and capture.messages[1] == "You have reached the limit level and have to choose your vocation and leave Dawnport.", "level 20: the five-minute timer: " .. tostring(capture.messages[1]))
			events[1].fn(unpack(events[1].args))
			t.check(temple[1] ~= nil, "after five minutes, to Dawnport's temple")
			arm()
			t.check(#events == 2, "and the timer comes back the next time (it stayed blocked)")
		end,
	},
	-- Inigo, level 15
	{
		label = "level 15",
		act = function(t, bot)
			DPT.undoAll()
			DPT.value(bot, "getLevel", 15)
		end,
	},
	{ npc = "Inigo", say = "hi" },
	{ npc = "Inigo", say = "rookgaard", expect = exact(L.tooOld) },
	-- the bankers
	{
		label = "a level 8 player with 900 gold in the bank",
		act = function(t, bot)
			DPT.undoAll()
			DPT.value(bot, "getLevel", 8)
			DPT.value(bot, "getMoney", 5000)
			DPT.value(bot, "getBankBalance", 900)
			saved.deposits = {}
			DPT.fake(bot, "depositMoney", function(real, self, amount)
				saved.deposits[#saved.deposits + 1] = amount
				return true
			end)
		end,
	},
	{ npc = "Plunderpurse", say = "hi" },
	{ npc = "Plunderpurse", say = "deposit 200", expect = exact(L.depositAsk) },
	{ npc = "Plunderpurse", say = "yes", expect = exact(L.depositNo) },
	{
		label = "level 9, 1,900 gold in the bank",
		act = function(t, bot)
			DPT.value(bot, "getLevel", 9)
			DPT.value(bot, "getBankBalance", 1900)
		end,
	},
	{ npc = "Wentworth", say = "hi" },
	{ npc = "Wentworth", say = "deposit 200", expect = exact(L.depositAsk) },
	{ npc = "Wentworth", say = "yes", expect = exact(L.depositNo) },
	{
		label = "1,800 in the bank",
		act = function(t, bot)
			DPT.value(bot, "getBankBalance", 1800)
		end,
	},
	{ npc = "Wentworth", say = "deposit 200", expect = exact(L.depositAsk) },
	{ npc = "Wentworth", say = "yes", expect = exact(L.depositYes) },
	{
		label = "the bridge",
		act = function(t, bot)
			t.check(#saved.deposits == 1 and saved.deposits[1] == 200, "200 gold up to the 2,000 (deposits faked: " .. #saved.deposits .. ")")
			DPT.undoAll()
			local bridge = { Position(32106, 31903, 7), Position(32106, 31904, 7), Position(32105, 31903, 7), Position(32105, 31904, 7) }
			local function built()
				local n = 0
				for _, p in ipairs(bridge) do
					n = n + (Tile(p):getItemById(5769) and 1 or 0)
				end
				return n
			end
			local lever = DPT.handler(t, "data-otservbr-global/scripts/actions/dawnport/lever.lua", "Action")
			local a, b = Tile(Position(32107, 31901, 7)):getItemById(9125), Tile(Position(32104, 31906, 7)):getItemById(9125)
			t.check(a and b and built() == 0, "two levers, no bridge yet")
			bot:setStorageValue(Storage.Dawnport.Lever, 2) -- what an earlier pull wrote into the player
			lever.onUse(bot, a, a:getPosition(), nil, a:getPosition(), false)
			t.check(built() == 4, "the first lever builds the bridge whatever the player's storage says")
			lever.onUse(bot, b, b:getPosition(), nil, b:getPosition(), false)
			t.check(built() == 0, "the other lever takes it away again")
		end,
	},
	-- Captain Dreadnought
	{
		label = "a knight with a coat and 600 gold",
		act = function(t, bot)
			vocation = VOCATION.ID.KNIGHT
			fakeVocation(bot)
			DPT.value(bot, "getMoney", 600)
			went = DPT.recordTeleports(bot, { VENORE_PIER })
			DPT.fake(bot, "setTown", function(real, self, town)
				towns[#towns + 1] = town:getId()
				return true
			end)
			bot:addItem(3562, 1)
			bot:setStorageValue(Storage.Quest.U10_55.Dawnport.GoMain, 1)
		end,
	},
	{ npc = "Captain Dreadnought", say = "hi", expect = exact(L.dGreet) },
	{ npc = "Captain Dreadnought", say = "yes", expect = exact(L.dGot) },
	{ npc = "Captain Dreadnought", say = "yes", expect = exact(L.dVenore) },
	{ npc = "Captain Dreadnought", say = "yes", expect = exact(L.dGear) },
	{ npc = "Captain Dreadnought", say = "yes", expect = exact(L.tooMuchGold) },
	{
		label = "500 gold",
		act = function(t, bot)
			t.check(bot:getItemCount(3562) == 0 and #went == 0, "she took the coat and did not sail yet")
			DPT.value(bot, "getMoney", 500)
		end,
	},
	{ npc = "Captain Dreadnought", say = "hi", expect = exact(L.dGreet) },
	{ npc = "Captain Dreadnought", say = "yes", expect = exact(L.dGot) },
	{ npc = "Captain Dreadnought", say = "yes", expect = exact(L.dVenore) },
	{ npc = "Captain Dreadnought", say = "yes", expect = exact(L.dCastOff) },
	{
		label = "the voyage",
		act = function(t, bot)
			t.check(went[1] == "32954,32022,6" and towns[1] == TOWNS_LIST.VENORE, "to Venore's pier (" .. tostring(went[1]) .. "), Venore the new home")
			t.check(bot:getStorageValue(Storage.Dawnport.Mainland) == 1 and bot:getStorageValue(Storage.Quest.U10_55.Dawnport.GoMain) == 2, "Storage.Dawnport.Mainland set, the Quest Log's first mission done")
		end,
	},
	{ npc = "Captain Dreadnought", say = "hi", expect = exact(L.dGreet) },
	{ npc = "Captain Dreadnought", say = "no", expect = exact(L.dWhat) },
	{ npc = "Captain Dreadnought", say = "no", expect = exact(L.dKnowAll) },
	{ npc = "Captain Dreadnought", say = "cities", expect = exact(L.dCities) },
	{ npc = "Captain Dreadnought", say = "port hope", expect = exact(L.dPortHope) },
	{ npc = "Captain Dreadnought", say = "cities", expect = exact(L.dCities) },
	{ npc = "Captain Dreadnought", say = "thais", expect = exact(L.dThais) },
	{ npc = "Captain Dreadnought", say = "bye" },
}

return function(t)
	QW.run(t, {
		npcs = {
			Oressa = Position(32064, 31892, 6),
			["Captain Dreadnought"] = Position(32031, 31872, 6),
			Inigo = Position(32070, 31900, 5),
			Plunderpurse = Position(32071, 31882, 5),
			Wentworth = Position(32062, 31881, 6),
		},
		setup = function(t, bot)
			saved = { items = AFT.snapshot(bot, ITEMS), health = bot:getHealth() }
			for _, id in ipairs(ITEMS) do
				saved.items[id] = bot:getItemCount(id)
			end
			restoreStorages = DPT.saveStorages(bot)
			DPT.clearStorages(bot)
			capture = AFT.captureMessages(bot)
		end,
		steps = steps,
		finish = function(t, bot)
			DPT.undoAll()
			if capture then
				capture.stop()
			end
			local back = restoreStorages(bot)
			local items = AFT.restoreItems(bot, saved.items)
			local again = AFT.restoreItems(bot, saved.items)
			-- the bridge as the map has it, whatever happened
			for _, p in ipairs({ Position(32106, 31903, 7), Position(32106, 31904, 7), Position(32105, 31903, 7), Position(32105, 31904, 7) }) do
				local b = Tile(p):getItemById(5769)
				if b then
					b:transform(4598)
				end
			end
			t.check(back and again == "", "the bot's storages and items are as before (items put back: " .. (items == "" and "none" or items) .. ")")
		end,
	})
end
