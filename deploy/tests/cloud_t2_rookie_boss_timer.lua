-- Cloud T2 (2026-10-17; finding T2-07 of deploy/reviews/cloud/t2/FINDINGS.md): The Rookie Guard's Kraknaknork fight
-- (data-otservbr-global/scripts/quests/the_rookie_guard/mission12_into_fortress.lua) ends after 5 minutes with
-- finishBossFight, which pushed the player to the fortress square outside the throne room wherever the player was: only
-- the boss's death and the exit teleport stop the timer, so a rookie who died to Kraknaknork was taken from the temple
-- back into the orc fortress (and anyone who left the room another way). Now it moves only a player still in the room
-- (the box the entry checks for spectators). The block from "-- Kraknaknork room" to the entry teleport runs alone with
-- stand-ins. Checks whose text starts with "[fault]" fail on the file before the fix; the others pass on both:
--   luajit cloud_t2_rookie_boss_timer.lua <mission12_into_fortress.lua>
local path = assert(arg[1])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

local handle = assert(io.open(path, "r"))
local src = handle:read("*a")
handle:close()
local block = src:match("\n(%-%- Kraknaknork room\n.-)\n%-%- Kraknaknork room enter teleport")
if not check(block ~= nil, "the Kraknaknork room block is in the file") then
	print("DONE")
	return
end

CONST_ME_TELEPORT, CONST_ME_POFF, MESSAGE_EVENT_ADVANCE, COMBAT_HEALING = 1, 2, 3, 4
function Position(x, y, z)
	return { x = x, y = y, z = z, sendMagicEffect = function() end }
end
local players, monsters = {}, {}
function Player(uid) return players[uid] end
function Creature(uid) return monsters[uid] end
local function newPlayer(uid, pos)
	local p = { uid = uid, pos = pos, health = 50, teleports = 0 }
	function p:getPosition() return Position(self.pos.x, self.pos.y, self.pos.z) end
	function p:teleportTo(to) self.pos = { x = to.x, y = to.y, z = to.z } self.teleports = self.teleports + 1 return true end
	function p:sendTextMessage() end
	function p:getHealth() return self.health end
	function p:getBaseMaxHealth() return 100 end
	function p:addHealth(n) self.health = self.health + n end
	players[uid] = p
	return p
end
local function newBoss(uid)
	local b = { removed = false }
	function b:getPosition() return Position(31930, 32170, 10) end
	function b:remove() self.removed = true end
	monsters[uid] = b
	return b
end

local finish = assert(loadstring(block .. "\nreturn finishBossFight"))()

-- a rookie still in the throne room when the 5 minutes are up: pushed out and healed, the boss gone (as before)
do
	local p, b = newPlayer(1, { x = 31944, y = 32174, z = 10 }), newBoss(101)
	finish(1, 101)
	check(p.pos.x == 31980 and p.pos.y == 32173 and p.pos.z == 10 and p.health == 100 and b.removed, "a player still in the room is pushed out and healed, the boss is gone (as before)")
end
-- a rookie who died to Kraknaknork and stands in the Rookgaard temple
do
	local p, b = newPlayer(2, { x = 32097, y = 32219, z = 7 }), newBoss(102)
	finish(2, 102)
	check(p.teleports == 0 and p.pos.z == 7, "[fault] a player who died and stands in the temple is not taken back into the fortress (" .. p.pos.x .. "," .. p.pos.y .. "," .. p.pos.z .. ")")
	check(b.removed, "the boss is still removed")
end
-- the player logged out: nobody to move, the boss removed (as before)
do
	local b = newBoss(103)
	finish(3, 103)
	check(b.removed, "a player who is gone: the boss is removed (as before)")
end
print("DONE")
