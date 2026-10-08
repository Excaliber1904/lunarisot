<?php
// The boss rooms behind OTServBR's step-in portals ("portal minis": the Kilmaresh Quest's three outlaws, Grimvale's five
// beasts, An Ancient Feud's four, Feaster of Souls' three; quest lane 2, P0-F, 2026-10-08; lesson L54 seen again). Each
// lets one player at a time into a boss's room and sends them out after ten minutes by a timer. The timer had no token:
// a player who went in after an earlier visit ended early was sent out by that earlier visit's timer, minutes into their
// own fight (their cooldown already spent). Each script's own text runs outside the server with LuaJIT (the Lua Canary
// is built with), with Canary's own Spectators library and stand-ins for the map, the players and the timers (addEvent
// queues); its room table is read from the script itself (the step-in's upvalue `config`). For every room: two visits
// one after the other (the first visit's timer run while the second player fights), a player turned back while
// someone fights, and a player on each corner of the room's box seen and sent out (Spectators halved an odd-sized box
// downwards and lost its last row or column; Game.getSpectators is stood in for as the engine reads its numbers: whole
// squares); for the first two rooms of each script: both at once, each timer for its own room. Also: both copies of each
// script are the same, and Neferi's name is written as the game writes it.
//   tools\php\php.exe deploy\tests\boss_portal_rooms.php [<one script to test instead, e.g. an old version>]
$root = dirname(__DIR__, 2);
$scripts = [
	'kilmaresh' => 'data-otservbr-global/scripts/quests/kilmaresh_quest/actions_portal_minis_kilmaresh.lua',
	'grimvale' => 'data-otservbr-global/scripts/quests/grimvale/actions_portal_minis_grimvale.lua',
	'ancient_feud' => 'data-otservbr-global/scripts/quests/grimvale/actions_portal_minis_ancient_feud.lua',
	'feaster' => 'data-otservbr-global/scripts/quests/feaster_of_souls/actions_portal_minis_feaster.lua',
];
$failed = 0;
$passed = 0;
function check(bool $ok, string $what): bool
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
	return $ok;
}

$files = [];
if (isset($argv[1])) {
	$files['given'] = $argv[1];
} else {
	foreach ($scripts as $name => $rel) {
		$a = str_replace("\r\n", "\n", (string)@file_get_contents("$root/server/$rel"));
		$b = str_replace("\r\n", "\n", (string)@file_get_contents("$root/deploy/server-overrides/$rel"));
		check($a !== '' && $a === $b, "server/ and deploy/server-overrides/ hold the same $rel");
		$files[$name] = "$root/server/$rel";
	}
}
$spectators = str_replace("\r\n", "\n", (string)@file_get_contents("$root/server/data/libs/functions/spectators.lua"));
check($spectators !== '', 'data/libs/functions/spectators.lua found');

// the stand-ins: positions, tiles (one object per square, as the scripts compare tiles), the map's creatures, Game.
// getSpectators as the engine reads its numbers (whole squares), the timers queued and run by the cases, the
// MoveEvent's step-in kept
$harness = <<<'LUA'
CONST_ME_TELEPORT, TALKTYPE_MONSTER_SAY, MESSAGE_EVENT_ADVANCE = 11, 36, 19
local creatures, timers, stepIn = {}, {}, nil
local P = {}
P.__index = P
function P:sendMagicEffect() end
P.__eq = function(a, b) return a.x == b.x and a.y == b.y and a.z == b.z end
function Position(x, y, z)
	if type(x) == "table" then x, y, z = x.x, x.y, x.z end
	return setmetatable({ x = x, y = y, z = z }, P)
end
local tiles = {}
function Tile(pos)
	local key = string.format("%d,%d,%d", pos.x, pos.y, pos.z)
	tiles[key] = tiles[key] or { key = key }
	return tiles[key]
end
function MoveEvent()
	local event = {}
	function event:position() end
	function event:type() end
	function event:register() stepIn = self.onStepIn end
	return event
end
function addEvent(fn, ms, ...)
	timers[#timers + 1] = { fn = fn, ms = ms, args = { ... } }
	return #timers
end
Game = {}
function Game.getSpectators(center, multiFloor, onlyPlayers, minRangeX, maxRangeX, minRangeY, maxRangeY)
	local cx, cy = math.floor(center.x), math.floor(center.y)
	local rx, ry = math.floor(minRangeX), math.floor(minRangeY)
	local list = {}
	for _, c in ipairs(creatures) do
		local p = c.pos
		if not c.removed and p.z == center.z and p.x >= cx - rx and p.x <= cx + rx and p.y >= cy - ry and p.y <= cy + ry then
			if not onlyPlayers or c.player then
				list[#list + 1] = c
			end
		end
	end
	return list
end
function Game.createMonster(name, pos)
	local m = { name = name, pos = Position(pos), player = false }
	function m:isPlayer() return false end
	function m:isMonster() return true end
	function m:getPosition() return self.pos end
	function m:remove() self.removed = true end
	creatures[#creatures + 1] = m
	return m
end
local function player(name, pos)
	local p = { name = name, pos = Position(pos), player = true, said = {} }
	function p:isPlayer() return true end
	function p:isMonster() return false end
	function p:getLevel() return 300 end
	function p:getPosition() return self.pos end
	function p:teleportTo(to) self.pos = Position(to) return true end
	function p:say(text) self.said[#self.said + 1] = text end
	function p:sendTextMessage() end
	function p:canFightBoss() return true end
	function p:setBossCooldown() end
	function p:sendBosstiaryCooldownTimer() end
	creatures[#creatures + 1] = p
	return p
end
%SPECTATORS%
do
%SCRIPT%
end
local function upvalue(fn, wanted)
	for i = 1, 200 do
		local name, value = debug.getupvalue(fn, i)
		if not name then return nil end
		if name == wanted then return value end
	end
end
local config = stepIn and upvalue(stepIn, "config")
print("config|" .. tostring(config ~= nil))
if not config then return end
local outside = Position(100, 100, 7)
local function walk(p, room)
	stepIn(p, nil, Position(room.teleportPosition), Position(room.exitPosition))
end
local function fire(i)
	timers[i].fn(unpack(timers[i].args))
end
local function out(room, what, value) print(room .. "|" .. what .. "|" .. tostring(value)) end
local rooms = {}
for index, room in pairs(config) do
	if room.specPos then rooms[#rooms + 1] = { index = index, room = room } end
end
table.sort(rooms, function(a, b) return a.index < b.index end)
print("rooms|" .. #rooms)
for _, r in ipairs(rooms) do
	local room, name = r.room, r.room.bossName
	creatures, timers = {}, {}
	local a = player("A", outside)
	walk(a, room)
	out(name, "the first player goes in", a.pos == room.destination)
	out(name, "one timer, the room's minutes", #timers == 1 and timers[1].ms == room.timeToDefeat * 60 * 1000)
	a:teleportTo(outside) -- (the boss slain, out through the room's exit portal)
	local b = player("B", outside)
	walk(b, room)
	out(name, "the second player goes in", b.pos == room.destination)
	local d = player("D", outside)
	walk(d, room)
	out(name, "a player while someone fights is turned back", d.pos == room.exitPosition)
	out(name, "their words", d.said[1])
	fire(1)
	out(name, "the first visit's timer leaves the second player in the room", b.pos == room.destination)
	fire(2)
	out(name, "the second visit's timer sends the second player out", b.pos == room.exitPosition)
	-- every square of the box counts: a player on each of its four corners is seen by a newcomer and sent out by the timer
	local seen, sentOut = true, true
	local box = room.specPos
	for _, corner in ipairs({ Position(box.from.x, box.from.y, box.from.z), Position(box.to.x, box.from.y, box.from.z), Position(box.from.x, box.to.y, box.from.z), Position(box.to.x, box.to.y, box.from.z) }) do
		creatures, timers = {}, {}
		local x = player("X", outside)
		walk(x, room)
		x:teleportTo(corner)
		local y = player("Y", outside)
		walk(y, room)
		seen = seen and y.pos == room.exitPosition
		fire(1)
		sentOut = sentOut and x.pos == room.exitPosition
	end
	out(name, "a player on any corner of the room's box is seen: a newcomer is turned back", seen)
	out(name, "a player on any corner of the room's box is sent out by the timer", sentOut)
end
if #rooms >= 2 then
	local r1, r2 = rooms[1].room, rooms[2].room
	creatures, timers = {}, {}
	local e, f = player("E", outside), player("F", outside)
	walk(e, r1)
	walk(f, r2)
	out("two rooms", "a player in each", e.pos == r1.destination and f.pos == r2.destination)
	fire(1)
	out("two rooms", "the first room's timer sends its player out", e.pos == r1.exitPosition)
	out("two rooms", "the other room's player stays", f.pos == r2.destination)
	fire(2)
	out("two rooms", "the other room's own timer sends its player out", f.pos == r2.exitPosition)
end
LUA;

$luajit = "$root/tools/vcpkg/packages/luajit_x64-windows-static-release/tools/luajit/luajit.exe";
foreach ($files as $label => $file) {
	$script = str_replace("\r\n", "\n", (string)@file_get_contents($file));
	if (!check($script !== '', "$label: the script found")) {
		continue;
	}
	$lua = str_replace(['%SPECTATORS%', '%SCRIPT%'], [$spectators, $script], $harness);
	$tmp = tempnam(sys_get_temp_dir(), 'bpr') . '.lua';
	file_put_contents($tmp, $lua);
	$out = [];
	exec('"' . $luajit . '" "' . $tmp . '" 2>&1', $out, $code);
	@unlink($tmp);
	if (!check($code === 0, "$label: the script runs under LuaJIT with stand-ins" . ($code === 0 ? '' : ': ' . implode(' ', $out)))) {
		continue;
	}
	$rooms = 0;
	$results = [];
	foreach ($out as $line) {
		$parts = explode('|', $line, 3);
		if ($parts[0] === 'config') {
			check($parts[1] === 'true', "$label: the room table read from the script");
		} elseif ($parts[0] === 'rooms') {
			$rooms = (int)$parts[1];
		} elseif (count($parts) === 3) {
			$results[] = $parts;
		}
	}
	check($rooms >= 1, "$label: $rooms rooms");
	foreach ($results as [$room, $what, $value]) {
		if ($what === 'their words') {
			check($value === "There's someone fighting with $room.", "$label, $room: their words: $value");
			if ($label === 'kilmaresh' || $label === 'given') {
				if (stripos($room, 'neferi') === 0) {
					check($room === 'Neferi the Spy', "$label: the outlaw's name as the game writes it: $room");
				}
			}
			continue;
		}
		check($value === 'true', "$label, $room: $what" . ($value === 'true' ? '' : ": $value"));
	}
}
echo 'boss_portal_rooms: ' . ($failed ? "$failed FAILED" : 'all passed') . PHP_EOL;
exit($failed ? 1 : 0);
