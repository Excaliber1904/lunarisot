<?php
// The shared test helpers' fallback timers outlast the tests that use them (quest lane 2, 2026-10-08, lesson L62):
// km_lib.lua's KM.listen stopped listening 120 s after it started, and km2_fafnar's statue check, about 120 s in, lost
// its message when a run was a little slower; qw_lib.lua's walkthrough fallback counted the default gap for every step,
// so longer gaps could end a walkthrough before its last steps. Loads both helpers in LuaJIT with stand-ins (no server)
// and measures the delays they give addEvent.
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

exit($fail ? 1 : 0);
