-- LunarisOT (P0-E, 2026-10-05): The Ancient Tombs' three lever rooms, shared by the levers
-- (scripts/quests/the_ancient_tombs/actions_active_teleport_switches.lua) and the teleports they open, as TibiaWiki's
-- spoiler (revision of 2024-12-28) describes them:
-- - Thalas (aid 12121, eight levers): all eight on at the same time open the teleport (uid 50135) for everyone; "about
--   4 minutes to enter the teleport after activating the first switch", then they fall back.
-- - Dipthrah (aid 12122, eleven levers): the teleport (uid 50137) opens while the levers face right, "in any order and
--   without a time limit" (seven of the eleven, as OTServBR counted; the spoiler's map marks which, we lack it); a
--   lever falls back 20 minutes after it was turned.
-- - Ashmunrah (aid 12123, six levers): "all the switches must be switched to the right ... This must be done for each
--   member of your team once": each player pulls all six once (a bit per lever); the levers flip for the next one.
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
	needed = 7,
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

-- Ashmunrah: the levers this player has pulled, one bit each (the storage starts at -1)
function T.ashmunrahPulled(player)
	return math.max(player:getStorageValue(S.AshmunrahSwitchesGlobalStorage), 0)
end

function T.ashmunrahDone(player)
	return T.ashmunrahPulled(player) == 2 ^ #T.ASHMUNRAH.levers - 1
end

local function setLevers(room, id)
	for _, pos in ipairs(room.levers) do
		local lever = leverAt(pos)
		if lever and lever:getId() ~= id then
			lever:transform(id)
		end
	end
end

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
		local turnedOn = item:getId() == OFF
		item:transform(turnedOn and ON or OFF)
		if turnedOn then
			addEvent(function(p)
				local lever = Tile(p) and Tile(p):getItemById(ON)
				if lever then
					lever:transform(OFF)
				end
			end, T.DIPTHRAH.fallBack * 1000, pos)
		end
		return true
	elseif item:getActionId() == T.ASHMUNRAH.aid then
		local index = T.leverIndex(T.ASHMUNRAH, pos)
		if not index then
			return false
		end
		item:transform(item:getId() == OFF and ON or OFF)
		local pulled = T.ashmunrahPulled(player)
		local bit = 2 ^ (index - 1)
		if math.floor(pulled / bit) % 2 == 0 then
			player:setStorageValue(S.AshmunrahSwitchesGlobalStorage, pulled + bit)
		end
		return true
	end
	return false
end
