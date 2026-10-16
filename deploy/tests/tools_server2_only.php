<?php
// Tests that write the server's own shared state run on server 2 only, and stop before any write elsewhere (R1, the
// beta readiness chat, 2026-10-15; RUNNER-GROUPING.md section 15): p3_daily_boosts (it writes the day's boosted pair
// and resets every character's cooldown for the boosted boss) and p3_daily_boosts_missed (it re-dates both boosted
// rows, no WHERE). Each runs in LuaJIT with stand-ins that record every database call and every engine name it looks
// up, once with server 1's database ("canary": nothing at all before its FAIL line naming server 2, then t.done) and
// once with server 2's ("lunaris_test2": it goes on, so the guard is what stopped it).
//   tools\php\php.exe deploy\tests\tools_server2_only.php        (in deploy/tests/tools-suite.ps1; a second)
// QG_DAILY_BOOSTS=<file>, QG_DAILY_BOOSTS_MISSED=<file>: test those copies instead (earlier versions).
declare(strict_types=1);

$R = str_replace('\\', '/', dirname(__DIR__, 2));
$luajit = "$R/tools/vcpkg/packages/luajit_x64-windows-static-release/tools/luajit/luajit.exe";
$driver = rtrim(str_replace('\\', '/', sys_get_temp_dir()), '/') . '/tools_server2_only_' . getmypid() . '.lua';
register_shutdown_function(fn() => @unlink($driver));

// arg[1] the test file, arg[2] the database name; prints "writes <n>" (database writes), "touches <n>" (database calls and
// engine names the test looked up), "fail lines <n>", "done <true|false>"
file_put_contents($driver, <<<'LUA'
local writes, touches, fails, done = 0, 0, 0, false
configKeys = setmetatable({}, { __index = function(_, k) return k end })
configManager = {
	getString = function(key) if key == "MYSQL_DB" then return arg[2] end return "" end,
	getNumber = function() return 0 end,
}
db = {
	query = function(q) touches = touches + 1 if q:match("^%s*[IUD]") then writes = writes + 1 end return true end,
	storeQuery = function() touches = touches + 1 return false end,
	escapeString = function(s) return "'" .. s .. "'" end,
}
Result = { getNumber = function() return 0 end, getString = function() return "" end, free = function() end }
-- anything else the tests reach: a table that answers every call with another such table (and counts as a number 1)
local any
any = setmetatable({}, {
	__index = function() return any end,
	__call = function() return any end,
	__concat = function(a, b) return tostring(a) .. tostring(b) end,
	__tostring = function() return "1" end,
	__len = function() return 0 end,
})
setmetatable(_G, { __index = function() touches = touches + 1 return any end })
local t = {
	check = function(cond, text) if not cond then fails = fails + 1 end return cond end,
	log = function() end,
	done = function() done = true end,
}
pcall(dofile(arg[1]), t)
print("writes " .. writes)
print("touches " .. touches)
print("fail lines " .. fails)
print("done " .. tostring(done))
LUA);

$fail = 0;
function check(bool $ok, string $what): void
{
	global $fail;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
	if (!$ok) $fail++;
}
function run(string $luajit, string $driver, string $test, string $database): array
{
	$p = proc_open([$luajit, $driver, $test, $database], [0 => ['pipe', 'r'], 1 => ['pipe', 'w'], 2 => ['redirect', 1]], $pipes);
	fclose($pipes[0]);
	$out = stream_get_contents($pipes[1]);
	fclose($pipes[1]);
	proc_close($p);
	preg_match('/writes (\d+)/', $out, $w);
	preg_match('/touches (\d+)/', $out, $u);
	preg_match('/fail lines (\d+)/', $out, $f);
	return ['writes' => (int)($w[1] ?? -1), 'touches' => (int)($u[1] ?? -1), 'fails' => (int)($f[1] ?? -1), 'done' => str_contains($out, 'done true'), 'out' => trim($out)];
}

foreach (['p3_daily_boosts' => getenv('QG_DAILY_BOOSTS') ?: "$R/deploy/tests/p3_daily_boosts.lua",
	'p3_daily_boosts_missed' => getenv('QG_DAILY_BOOSTS_MISSED') ?: "$R/deploy/tests/p3_daily_boosts_missed.lua"] as $name => $file) {
	$one = run($luajit, $driver, $file, 'canary');
	check($one['touches'] === 0 && $one['writes'] === 0 && $one['fails'] === 1 && $one['done'], "$name on server 1's database: stops before it reads or writes anything, one FAIL line, it ends ({$one['touches']} reads and writes, {$one['fails']} FAIL lines)");
	$two = run($luajit, $driver, $file, 'lunaris_test2');
	check($two['touches'] > 0, "$name on server 2's database: it goes on ({$two['touches']} reads and writes, {$two['writes']} writes), so the guard is what stopped it on server 1");
}
echo $fail ? "tools_server2_only: $fail failed\n" : "tools_server2_only: all passed\n";
exit($fail ? 1 : 0);
