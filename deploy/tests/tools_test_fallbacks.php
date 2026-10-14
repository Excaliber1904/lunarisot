<?php
// The shared test helpers' fallback timers outlast the tests that use them (quest lane 2, 2026-10-08, lesson L62):
// km_lib.lua's KM.listen stopped listening 120 s after it started, and km2_fafnar's statue check, about 120 s in, lost
// its message when a run was a little slower; qw_lib.lua's walkthrough fallback counted the default gap for every step,
// so longer gaps could end a walkthrough before its last steps. Loads both helpers in LuaJIT with stand-ins (no server)
// and measures the delays they give addEvent. Then reads every test's own literal addEvent delay against its run line.
//   tools\php\php.exe deploy\tests\tools_test_fallbacks.php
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
local delays = {}
addEvent = function(fn, delay) delays[#delays + 1] = delay return #delays end
local bot = {
	getId = function() return 7 end,
	getPosition = function() return { x = 1, y = 1, z = 7 } end,
	addHealth = function() end,
	getMaxHealth = function() return 1 end,
}
Player = setmetatable({ sendTextMessage = function() end }, { __call = function() return bot end })
NpcHandler = { say = function() end }

local KM = dofile("$dir/km_lib.lua")
KM.listen(bot)
print("LISTEN " .. tostring(delays[#delays]))
KM.stopListening()

local QW = dofile("$dir/qw_lib.lua")
local t = { check = function(ok) return ok end, done = function() end, after = function() end, log = function() end }
local steps, sum = {}, 0
for i = 1, 40 do
	local gap = (i % 4 == 0) and 9000 or nil -- every fourth step waits 9 s (P0-E's "gap" field)
	steps[i] = { act = function() end, gap = gap }
	sum = sum + (gap or QW.GAP)
end
local before = #delays
QW.run(t, { steps = steps })
print("QW " .. tostring(delays[before + 1]) .. " " .. sum)
LUA;
$tmp = tempnam(sys_get_temp_dir(), 'fb') . '.lua';
file_put_contents($tmp, $lua);
exec('"' . $luajit . '" "' . $tmp . '" 2>&1', $out, $code);
@unlink($tmp);
$text = implode("\n", $out);
$check($code === 0, "the helpers load under LuaJIT with stand-ins" . ($code === 0 ? '' : ': ' . substr($text, 0, 300)));

$listen = preg_match('/^LISTEN (\d+)$/m', $text, $m) ? (int)$m[1] : -1;
$check($listen >= 15 * 60 * 1000, "KM.listen's fallback outlasts any test: {$listen} ms (at least 15 minutes)");

if (preg_match('/^QW (\d+) (\d+)$/m', $text, $m)) {
	[$delay, $sum] = [(int)$m[1], (int)$m[2]];
	$check($delay > $sum, "QW.run's fallback outlasts its steps' own gaps: {$delay} ms for {$sum} ms of steps");
} else {
	$check(false, 'QW.run gave addEvent a fallback: ' . substr($text, 0, 300));
}

// A test's own fallback fires while its clients are still in (lesson L62 seen again, quest lane 2 K14, 2026-10-14): the
// GOD-client steps km3b_carried_setup, km6b_wine_setup and km9b_boats_setup put GOD back 60 s after the setup while
// run.ps1 -Seconds 30/40 logs him out before: the timer found no GOD and threw the saved state away. Every test whose
// header names its run line (-Seconds N) gives addEvent a literal delay below N seconds. The tests listed in $known were
// found by this check's first run and are recorded in L62 (other chats' tests, the last two of the custom content D102
// scratched): they stay as they are until their owners fix them.
$known = ['ciq_full.lua', 'al3n_npcs.lua', 'pr8b_suhayla.lua'];
// the last argument of each addEvent(...) call (parentheses counted), as written
$lastArgs = function (string $src): array {
	$args = [];
	for ($at = strpos($src, 'addEvent('); $at !== false; $at = strpos($src, 'addEvent(', $at + 1)) {
		$depth = 0;
		$lastComma = null;
		for ($i = $at + 8, $n = strlen($src); $i < $n; $i++) {
			$c = $src[$i];
			if ($c === '(') {
				$depth++;
			} elseif ($c === ')') {
				$depth--;
				if ($depth === 0) {
					if ($lastComma !== null) {
						$args[] = trim(substr($src, $lastComma + 1, $i - $lastComma - 1));
					}
					break;
				}
			} elseif ($c === ',' && $depth === 1) {
				$lastComma = $i;
			}
		}
	}
	return $args;
};
$scanned = $over = 0;
foreach (glob("$dir/*.lua") as $file) {
	$src = (string)file_get_contents($file);
	$head = implode("\n", array_slice(explode("\n", $src), 0, 25));
	if (!preg_match('/run\.ps1[^\n]*-Seconds\s+(\d+)/', $head, $sm)) {
		continue;
	}
	$session = (int)$sm[1] * 1000;
	foreach ($lastArgs($src) as $arg) {
		if (!preg_match('/^\d+(\s*\*\s*\d+)*$/', $arg)) {
			continue; // a delay computed at run time: not judged here
		}
		$ms = array_product(array_map('intval', preg_split('/\s*\*\s*/', $arg)));
		$scanned++;
		$name = basename($file);
		if ($ms >= $session && !in_array($name, $known, true)) {
			$over++;
			$check(false, "$name: addEvent($arg) = {$ms} ms fires after its run's -Seconds " . ($session / 1000) . ': the clients are gone by then');
		}
	}
}
$check($scanned > 0 && $over === 0, "every test's own literal addEvent delay fires within its run's -Seconds ({$scanned} delays in tests with a run line; known: " . implode(', ', $known) . ')');

exit($fail ? 1 : 0);
