<?php
// Tests that replace a global put it back on every path (R1, the beta readiness chat, 2026-10-15; RUNNER-GROUPING.md
// section 15; lesson L06): q1027_captured_dwarf (addEvent, math.random, two storages, the god's square) and
// q3022_masters_voice (Tile, Game.createMonster, Creature, addEvent) run in LuaJIT with stand-ins where the quest's own
// code stops on a Lua error inside the test's window; afterwards every global is the one before, the state is put back
// and the test still ends (t.done). The quest code's normal path runs on a server (their rows in quest-regression.ps1).
//   tools\php\php.exe deploy\tests\tools_test_putback.php        (in deploy/tests/tools-suite.ps1; a second)
// QG_Q1027=<file>, QG_Q3022=<file>: test those copies instead (to run this test on earlier versions).
declare(strict_types=1);

$R = str_replace('\\', '/', dirname(__DIR__, 2));
$luajit = "$R/tools/vcpkg/packages/luajit_x64-windows-static-release/tools/luajit/luajit.exe";
$T = rtrim(str_replace('\\', '/', sys_get_temp_dir()), '/') . '/tools_test_putback_' . getmypid();
@mkdir("$T/lib/quests", 0777, true);
register_shutdown_function(function () use ($T) {
	foreach (['lib/quests/their_masters_voice.lua', 'q1027.lua', 'q3022.lua'] as $f) @unlink("$T/$f");
	@rmdir("$T/lib/quests");
	@rmdir("$T/lib");
	@rmdir($T);
});
$fail = 0;

// a fake t: check() prints PASS/FAIL lines of the test itself (indented), done() marks the end
$common = <<<'LUA'
local passed, failed = 0, 0
local function check(cond, text)
	print((cond and "PASS " or "FAIL ") .. text)
	if cond then passed = passed + 1 else failed = failed + 1 end
end
local function fakeT(player)
	local t = { player = player, finished = false }
	t.check = function(cond, text) print("    (test) " .. (cond and "PASS " or "FAIL ") .. tostring(text)) return cond end
	t.done = function() t.finished = true end
	return t
end
Position = function(x, y, z) return { x = x, y = y, z = z } end
local function finish(name)
	print(("%s: %d passed, %d failed"):format(name, passed, failed))
	os.exit(failed == 0 and 0 or 1)
end
LUA;

file_put_contents("$T/q1027.lua", $common . <<<'LUA'

local realAddEvent = function() return 1 end
addEvent = realAddEvent
local realRandom = math.random
Storage = { Quest = { U11_50 = { DangerousDepths = { Dwarves = { Home = 101, Prisoners = 102 } } } } }
Game = { createMonster = function(_, pos) return { getPosition = function() return pos end, remove = function() end } end }
Monster = function() return nil end
local store = { [101] = 5, [102] = 7 }
local square = Position(100, 100, 7)
local player = {
	getStorageValue = function(_, key) return store[key] end,
	setStorageValue = function(_, key, value) store[key] = value end,
	getPosition = function() return square end,
	teleportTo = function(_, pos) square = pos end,
}
local t = fakeT(player)
-- the quest's script: its onUse stops on a Lua error while the test's stand-ins are in place
t.capture = function() return { { onUse = function() error("the quest script stopped") end } } end
local ok, err = pcall(dofile(arg[1]), t)
print("    (the test's function " .. (ok and "returned" or "stopped: " .. tostring(err)) .. ")")
check(addEvent == realAddEvent, "q1027: addEvent is the one before")
check(math.random == realRandom, "q1027: math.random is the one before")
check(store[101] == 5 and store[102] == 7, "q1027: both storages put back")
check(square.x == 100 and square.y == 100, "q1027: the god back on his square")
check(t.finished, "q1027: the test still ends (t.done)")
finish("q1027")
LUA);

file_put_contents("$T/lib/quests/their_masters_voice.lua", "function Gobbler_onUse() error(\"the lib stopped\") end\nfunction startServantWave() end\n");
file_put_contents("$T/q3022.lua", $common . <<<'LUA'

DATA_DIRECTORY = arg[2]
local realAddEvent = function() return 1 end
addEvent = realAddEvent
local realTile, realCreature = function() return "tile" end, function() return "creature" end
Tile, Creature = realTile, realCreature
local realCreate = function() return "monster" end
Game = { createMonster = realCreate }
local t = fakeT({})
local ok, err = pcall(dofile(arg[1]), t)
print("    (the test's function " .. (ok and "returned" or "stopped: " .. tostring(err)) .. ")")
check(addEvent == realAddEvent, "q3022: addEvent is the one before")
check(Tile == realTile and Creature == realCreature, "q3022: Tile and Creature are the ones before")
check(Game.createMonster == realCreate, "q3022: Game.createMonster is the one before")
check(t.finished, "q3022: the test still ends (t.done)")
finish("q3022")
LUA);

foreach ([['q1027.lua', getenv('QG_Q1027') ?: "$R/deploy/tests/q1027_captured_dwarf.lua", null], ['q3022.lua', getenv('QG_Q3022') ?: "$R/deploy/tests/q3022_masters_voice.lua", $T]] as [$driver, $test, $extra]) {
	$cmd = [$luajit, "$T/$driver", $test];
	if ($extra !== null) $cmd[] = $extra;
	$p = proc_open($cmd, [0 => ['pipe', 'r'], 1 => ['pipe', 'w'], 2 => ['redirect', 1]], $pipes, $T);
	fclose($pipes[0]);
	echo stream_get_contents($pipes[1]);
	fclose($pipes[1]);
	if (proc_close($p) !== 0) $fail++;
}
echo $fail ? "tools_test_putback: $fail failed\n" : "tools_test_putback: all passed\n";
exit($fail ? 1 : 0);
