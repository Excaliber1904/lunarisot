-- LunarisOT (P0-E 2026-10-05; P0-E2 2026-10-05): The Ancient Tombs' lever rooms, Dipthrah's door riddle, the mark of the
-- cobra, Rahemos' hats and the poem, shared by the quest's scripts (scripts/quests/the_ancient_tombs/) as the sources
-- describe them (TibiaWiki's spoiler, revision 1086995 of 2024-12-28; TibiaWiki BR, revision 417247 of 2024-10-04;
-- the truth sheet deploy/quests/truth/the-ancient-tombs.md):
-- - Thalas (aid 12121, eight levers): all eight on at the same time open the teleport (uid 50135) for everyone; "about
--   4 minutes to enter the teleport after activating the first switch", then they fall back.
-- - Dipthrah (aid 12122, eleven levers): "hit the switches ... so that they are all facing right ... in any order and
--   without a time limit" (TibiaWiki; BR and five walkthrough videos: all eleven). The teleport (uid 50137) opens while
--   all eleven face right; they fall back together 20 minutes after the last pull (ours: no source says when, and a
--   slow player never loses a lever, as "without a time limit" asks). P0-E counted any seven.
-- - Ashmunrah (aid 12123, six levers): "all the switches must be switched to the right for the teleporter to work. This
--   must be done for each member of your team once" (TibiaWiki), "repeat this process until all members have passed
--   the teleport" (BR): the levers are shared; with all six right the teleport (uid 50138) lets one player through and
--   turns them back. P0-E kept each player's own pulls instead.
-- OTServBR counted every room's pulls per player and locked a pulled lever for 20 minutes, so a team's second player
-- could not pass Dipthrah's or Ashmunrah's, and one player alone pulled all eight of Thalas'.
TheAncientTombs = {}
local T = TheAncientTombs
local S = Storage.Quest.U7_4.TheAncientTombs
local OFF, ON = 2772, 2773

T.THALAS = {
	aid = 12121,
	levers = {
		Position(33320, 32682, 14), Position(33338, 32702, 14), Position(33349, 32680, 14), Position(33358, 32701, 14),
		Position(33305, 32734, 14), Position(33357, 32749, 14), Position(33368, 32763, 14), Position(33382, 32786, 14),
	},
	window = 4 * 60,
}
T.DIPTHRAH = {
	aid = 12122,
	levers = {
		Position(33055, 32487, 13), Position(33036, 32507, 13), Position(33077, 32507, 13), Position(33130, 32489, 13),
		Position(33006, 32563, 13), Position(33027, 32530, 13), Position(33089, 32514, 13), Position(33104, 32514, 13),
		Position(33147, 32524, 13), Position(33028, 32588, 13), Position(33123, 32599, 13),
	},
	needed = 11,
	fallBack = 20 * 60,
}
T.ASHMUNRAH = {
	aid = 12123,
	levers = {
		Position(33176, 32880, 11), Position(33182, 32880, 11), Position(33175, 32884, 11), Position(33183, 32884, 11),
		Position(33176, 32889, 11), Position(33181, 32889, 11),
	},
}

local function leverAt(pos)
	local tile = Tile(pos)
	return tile and (tile:getItemById(ON) or tile:getItemById(OFF))
end

-- how many of a room's levers are on (turned right)
function T.leversOn(room)
	local on = 0
	for _, pos in ipairs(room.levers) do
		local lever = leverAt(pos)
		if lever and lever:getId() == ON then
			on = on + 1
		end
	end
	return on
end

function T.leverIndex(room, pos)
	for i, p in ipairs(room.levers) do
		if p == pos then
			return i
		end
	end
	return nil
end

function T.thalasOpen()
	return T.leversOn(T.THALAS) == #T.THALAS.levers
end

function T.dipthrahOpen()
	return T.leversOn(T.DIPTHRAH) >= T.DIPTHRAH.needed
end

function T.ashmunrahOpen()
	return T.leversOn(T.ASHMUNRAH) == #T.ASHMUNRAH.levers
end

local function setLevers(room, id)
	for _, pos in ipairs(room.levers) do
		local lever = leverAt(pos)
		if lever and lever:getId() ~= id then
			lever:transform(id)
		end
	end
end

-- Ashmunrah's teleport took one player: the six levers go back for the next one
function T.ashmunrahPassed()
	setLevers(T.ASHMUNRAH, OFF)
end

local dipthrahFallBack -- the one event that turns Dipthrah's levers back, 20 minutes after the last pull

-- one use of a lever of these rooms; returns true when handled
function T.useLever(player, item, pos)
	if item:getActionId() == T.THALAS.aid then
		if item:getId() ~= OFF then
			return false
		end
		if T.leversOn(T.THALAS) == 0 then
			-- the round starts with the first lever: all of them fall back after the window
			addEvent(setLevers, T.THALAS.window * 1000, T.THALAS, OFF)
		end
		item:transform(ON)
		return true
	elseif item:getActionId() == T.DIPTHRAH.aid then
		item:transform(item:getId() == OFF and ON or OFF)
		if dipthrahFallBack then
			stopEvent(dipthrahFallBack)
		end
		dipthrahFallBack = addEvent(function()
			dipthrahFallBack = nil
			setLevers(T.DIPTHRAH, OFF)
		end, T.DIPTHRAH.fallBack * 1000)
		return true
	elseif item:getActionId() == T.ASHMUNRAH.aid then
		if not T.leverIndex(T.ASHMUNRAH, pos) then
			return false
		end
		item:transform(item:getId() == OFF and ON or OFF)
		return true
	end
	return false
end

-- Dipthrah's door riddle (floor 15, between his lever teleport and his room): eight walls of three doors (x 33070,
-- 33073, 33076); "Go through the doors listed below: endless, pale-faced, deceased, unholy, doomed, righteous,
-- sharpened, mortal" (TibiaWiki), the words of the poem "Ancient Tombs" on the signs beside the doors: left, middle,
-- left, right, right, left, right, left (tibiopedia.pl; our map's doors and signs agree). A wrong door can be walked
-- through, but then the teleport at the end does not take you to Dipthrah (two walkthrough videos). Walking through the
-- right door of the next wall counts (Diprath_sign1-8, the steps of OTServBR's sign version, which had the player use
-- the eight signs instead); any other door starts the riddle over. Our map locks the eight right doors (1653): they
-- open like the others at startup (tibiaot_map_fixes.lua).
-- "Each door has a sign next to it" (TibiaML 2009), "beside each door is its name on a small sign" (TibiaWiki BR), but
-- only the right doors' signs have words on our map (startup/tables/writeable.lua SignTable), which gives the answer
-- away. No source names the other sixteen words: `decoys` are ours (words of the same kind that are not in the poem,
-- owner to confirm), written at startup onto the wrong doors' signs that have no text.
T.DOORS = {
	z = 15,
	xs = { 33070, 33073, 33076 },
	walls = { -- south to north: the wall's y, the x of its right door, the words of the two wrong doors' signs (west first)
		{ y = 32637, x = 33070, decoys = { "boundless", "eternal" } },
		{ y = 32633, x = 33073, decoys = { "silvery", "crescent" } },
		{ y = 32629, x = 33070, decoys = { "departed", "forgotten" } },
		{ y = 32625, x = 33076, decoys = { "eerie", "mournful" } },
		{ y = 32621, x = 33076, decoys = { "anguished", "desperate" } },
		{ y = 32617, x = 33070, decoys = { "noble", "valiant" } },
		{ y = 32613, x = 33076, decoys = { "gleaming", "trusty" } },
		{ y = 32609, x = 33070, decoys = { "deepest", "nameless" } },
	},
	sign = 2023, -- each door's sign stands one square east of it
	lockedDoor = 1653, door = 1654,
}
T.DOOR_STEPS = { S.Diprath_sign1, S.Diprath_sign2, S.Diprath_sign3, S.Diprath_sign4, S.Diprath_sign5, S.Diprath_sign6, S.Diprath_sign7, S.Diprath_sign8 }

-- how many walls in a row the player has passed by their right door
function T.doorsPassed(player)
	local passed = 0
	for i, key in ipairs(T.DOOR_STEPS) do
		if player:getStorageValue(key) ~= 1 then
			break
		end
		passed = i
	end
	return passed
end

function T.resetDoors(player)
	for _, key in ipairs(T.DOOR_STEPS) do
		if player:getStorageValue(key) ~= -1 then
			player:setStorageValue(key, -1)
		end
	end
end

-- a step onto one of the 24 door squares (movements_dipthrah_riddle_doors.lua); returns the wall's number or nil
function T.walkDoor(player, pos)
	if pos.z ~= T.DOORS.z then
		return nil
	end
	for i, wall in ipairs(T.DOORS.walls) do
		if pos.y == wall.y then
			local passed = T.doorsPassed(player)
			if pos.x ~= wall.x then
				T.resetDoors(player) -- a wrong door: the riddle starts over
			elseif passed == i - 1 then
				player:setStorageValue(T.DOOR_STEPS[i], 1)
				if i == 1 then
					T.poetLaureate(player)
				end
			elseif passed < i - 1 then
				T.resetDoors(player)
			end -- back through a right door already passed: nothing changes
			return i
		end
	end
	return nil
end

-- Poet Laureate (achievement 27, secret): "finishing mission 3 of Kissing a Pig Quest, finding the poem about the
-- ancient tombs at the Great Pyramid in Ankrahmun, and then entering the first 'endless' door of Dipthrah's chambers"
-- (TibiaWiki "Poet Laureate"). The poem is the book in the Great Pyramid's first bookcase on its first floor (TibiaWiki
-- "Ankrahmun Libraries"; our map: book 2816 in bookcase 2438 at 33155,32840,6, as on Crystal Server's map). Reading it
-- (its action id POEM_AID, set at startup by tibiaot_map_fixes.lua; actions_poem_book.lua) marks the reader. Kissing a
-- Pig is not built yet (the register: MISSING, batch P2-B3), so kissingAPigPoemDone answers false until that batch makes
-- it read its mission 3 (the love poem for Elvith).
T.POEM_AID = 12126
T.POEM_BOOK = { bookcase = 2438, book = 2816, pos = Position(33155, 32840, 6), starts = "In ancient tombs beneath the burning endless sands" }
local function kv(player)
	return player:kv():scoped("the-ancient-tombs")
end

function T.poemRead(player)
	return kv(player):get("poem-read") == true
end

function T.markPoemRead(player)
	kv(player):set("poem-read", true)
end

function T.kissingAPigPoemDone(player)
	return false -- P2-B3: true once Kissing a Pig's mission 3 is done
end

function T.poetLaureate(player)
	if T.poemRead(player) and T.kissingAPigPoemDone(player) and not player:hasAchievement("Poet Laureate") then
		player:addAchievement("Poet Laureate")
	end
end

-- The mark of the cobra: Thalas' stone tile (uid 50136, movements_enter_thalas_poison_tile.lua) poisons the player and
-- marks them; the Cobra lets a marked player through while still poisoned ("after getting poisoned say hi to the
-- Cobra ... Begone! ... if you are not fast enough", TibiaWiki; "say hi to the statue, still poisoned", BR). OTServBR's
-- Cobra took any poison (a spider's too). The mark lasts as long as the tile's poison (50 ticks of 6 seconds, ours: no
-- source says how long) and the Cobra uses it up.
T.COBRA_TILE = Position(33362, 32811, 14)
T.COBRA_MARK = 5 * 60

function T.markCobra(player)
	kv(player):set("cobra-mark", os.time() + T.COBRA_MARK)
end

function T.cobraMarked(player)
	local untilTime = kv(player):get("cobra-mark")
	return untilTime ~= nil and untilTime >= os.time() and player:getCondition(CONDITION_POISON) ~= nil
end

function T.useCobraMark(player)
	kv(player):remove("cobra-mark")
end

-- The Helmet of the Ancients (3229): "When you use it on a Small Ruby, it will be enchanted and turn into a Helmet of the
-- Ancients (Enchanted)" (+3 armor for 30 minutes: items.xml 3230 decays back), and "Enchanting this helmet with a Small
-- Ruby will grant you the achievement Hidden Powers" (TibiaWiki). Both are "use with" objects in the 15.11 client: the
-- helmet used on a ruby (the_ancient_tombs/actions_helmet_enchant.lua) or a ruby on the helmet
-- (scripts/actions/other/gems.lua). OTServBR enchanted it with ANY gem used on it while a ruby was in the backpack (and
-- ate that gem), had no way to use the helmet on a ruby, and never gave the achievement.
function T.enchantHelmet(player, helmet, ruby, position)
	helmet:transform(3230)
	helmet:decay()
	ruby:remove(1)
	position:sendMagicEffect(CONST_ME_MAGIC_RED)
	if not player:hasAchievement("Hidden Powers") then
		player:addAchievement("Hidden Powers")
	end
	return true
end

-- Rahemos' hats: "Each member of your team must find the Carrot under one of the three hats in order to enter the door"
-- (TibiaWiki): the door past them (33122,32765,14) is a quest door (data/scripts/actions/doors/quest_door.lua) whose key,
-- its action id set at startup, is this storage; the carrot sets it for the player who found it. OTServBR opened the door
-- for everyone and then the closing-door script, reading an unset key, sent everyone back.
T.RAHEMOS_DOOR = { pos = Position(33122, 32765, 14), key = S.RahemosHatsDoor }
