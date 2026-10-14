<?php
// km_lib.lua's square searches never take a house's square (quest lane 2, K14, 2026-10-14): the engine refuses a player
// who is not invited there even a forced teleport (HouseTile::queryAdd answers PLAYERISNOTINVITED before Tile::queryAdd
// looks at FLAG_NOLIMIT), and Creature:teleportTo answers false with no log line above debug. KM.quietSpot took Thais'
// "Farm Lane, 1st floor (Shop)" (32377,32233,7, a protection zone like every house) when the squares nearer the temple
// were taken, and km9_shortcuts' bot never reached its square. Loads km_lib.lua in LuaJIT with stand-ins (no server): a
// small map where the first square of the search is a house's and a later one is plain.
//   tools\php\php.exe deploy\tests\km_lib_squares.php
declare(strict_types=1);

$R = dirname(__DIR__, 2);
$luajit = "$R\\tools\\vcpkg\\packages\\luajit_x64-windows-static-release\\tools\\luajit\\luajit.exe";
$fail = 0;
$check = function (bool $ok, string $what) use (&$fail): void {
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
	if (!$ok) {
		$fail++;
	}
};

$dir = str_replace('\\', '/', "$R/deploy/tests");
$lua = <<<LUA
TILESTATE_PROTECTIONZONE, TILESTATE_BLOCKSOLID, TILESTATE_FLOORCHANGE, TILESTATE_TELEPORT = 1, 2, 4, 8
DIRECTION_NORTH, DIRECTION_EAST, DIRECTION_SOUTH, DIRECTION_WEST = 0, 1, 2, 3
local P = {}
P.__index = P
P.__eq = function(a, b) return a.x == b.x and a.y == b.y and a.z == b.z end
function Position(x, y, z) return setmetatable({ x = x, y = y, z = z }, P) end
function P:getDistance(o) return math.max(math.abs(self.x - o.x), math.abs(self.y - o.y)) end
-- the map: every square a plain one with no protection zone, but the centre (taken), a house's square first in the
-- search's order (-1,-1) and a plain protection-zone square last (+1,+1)
local squares = {}
local function key(x, y) return x .. "," .. y end
squares[key(100, 100)] = { pz = true, creature = true }
squares[key(99, 99)] = { pz = true, house = true }
squares[key(101, 101)] = { pz = true }
function Tile(pos)
	local s = squares[key(pos.x, pos.y)] or {}
	return {
		getGround = function() return true end,
		getHouse = function() return s.house and { getName = function() return "a house" end } or nil end,
		hasFlag = function(_, f) return (f == TILESTATE_PROTECTIONZONE and s.pz) or false end,
		getTopCreature = function() return s.creature and {} or nil end,
	}
end
Game = { getSpectators = function() return {} end }
addEvent = function() return 1 end
local KM = dofile("$dir/km_lib.lua")
local spot = KM.quietSpot(Position(100, 100, 7))
print("QUIET " .. (spot and (spot.x .. "," .. spot.y) or "nil"))
-- freeNear: (-1,-1) is the first free square of radius 1 in its order; it is a house's
local near = KM.freeNear(Position(100, 100, 7), 1)
print("NEAR " .. (near and (near.x .. "," .. near.y) or "nil"))
-- stepOnto: the target's north neighbour (the first it tries) is a house's square
squares[key(200, 201)] = { house = true }
local moved = {}
local bot = {
	teleportTo = function(self, pos) moved[#moved + 1] = pos self.pos = pos return true end,
	getPosition = function(self) return self.pos end,
	move = function() end,
}
local ok = KM.stepOnto(bot, Position(200, 200, 7))
print("STEP " .. tostring(ok) .. " " .. (moved[1] and (moved[1].x .. "," .. moved[1].y) or "nil"))
LUA;
$tmp = tempnam(sys_get_temp_dir(), 'kmsq') . '.lua';
file_put_contents($tmp, $lua);
exec('"' . $luajit . '" "' . $tmp . '" 2>&1', $out, $code);
@unlink($tmp);
$text = implode("\n", $out);
$check($code === 0, 'km_lib.lua loads under LuaJIT with stand-ins' . ($code === 0 ? '' : ': ' . substr($text, 0, 300)));
$quiet = preg_match('/^QUIET (\S+)$/m', $text, $m) ? $m[1] : '?';
$check($quiet === '101,101', "KM.quietSpot passes over a house's square for the plain one: $quiet (101,101)");
$near = preg_match('/^NEAR (\S+)$/m', $text, $m) ? $m[1] : '?';
$check($near !== '99,99' && $near !== '?', "KM.freeNear passes over a house's square: $near (not 99,99)");
$step = preg_match('/^STEP (\S+) (\S+)$/m', $text, $m) ? [$m[1], $m[2]] : ['?', '?'];
$check($step[0] === 'true' && $step[1] !== '200,201', "KM.stepOnto steps from a square that is not a house's: {$step[0]} from {$step[1]} (not 200,201)");
exit($fail ? 1 : 0);
