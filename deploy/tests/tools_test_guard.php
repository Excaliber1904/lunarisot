<?php
// The test harness's own safety without a server (quest lane 1, P0-H1, 2026-10-14; lesson L06 seen again: a test's
// put-back ran twice and took Player.getLevel off server 1, and every login failed until a restart):
// - /test's class guard (tibiaot_test.lua): a method a test took off fails the test and is put back at once; a stub left in
//   place is noted and put back 10 minutes later with an error in the log, unless a later test of the run puts it back
//   (a hand-over); a hot-loaded datapack script is kept (deploy/tests/tools_test_guard.lua, the tests written here);
//   the same for a global name a test rebinds itself (addEvent, Creature: R1, 2026-10-15), and a test that stops on a
//   Lua error hands nothing over (what it left goes back at once);
// - bb_lib's stub helper: an original put back once, safely (deploy/tests/bb_lib_stubs.lua).
// Both with LuaJIT (the Lua Canary is built with) and stand-ins; the datapack's two copies of tibiaot_test.lua must match.
//   tools\php\php.exe deploy\tests\tools_test_guard.php [--runner=<tibiaot_test.lua>] [--bblib=<bb_lib.lua>]
//   (in deploy\tests\tools-suite.ps1; --runner / --bblib: run the cases against another copy, an old one to see them fail)
declare(strict_types=1);

$R = dirname(__DIR__, 2);
$failed = 0;
function check(bool $ok, string $what): void
{
	global $failed;
	if (!$ok) {
		$failed++;
	}
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
}

$copies = ["$R/deploy/server-overrides/data/scripts/talkactions/god/tibiaot_test.lua", "$R/server/data/scripts/talkactions/god/tibiaot_test.lua"];
$runner = $copies[0];
$bblib = "$R/deploy/tests/bb_lib.lua";
foreach ($argv as $a) {
	if (str_starts_with($a, '--runner=')) {
		$runner = substr($a, 9);
	} elseif (str_starts_with($a, '--bblib=')) {
		$bblib = substr($a, 8);
	}
}
check(is_file($copies[0]) && is_file($copies[1]) && file_get_contents($copies[0]) === file_get_contents($copies[1]), 'server/ and deploy/server-overrides/ hold the same tibiaot_test.lua');

$luajit = "$R/tools/vcpkg/packages/luajit_x64-windows-static-release/tools/luajit/luajit.exe";

// the four tests and the "datapack" script, in a folder of their own (removed at the end)
$tmp = sys_get_temp_dir() . '/tools_test_guard_' . getmypid();
$tests = "$tmp/tests";
$pack = "$tmp/pack";
@mkdir($tests, 0777, true);
@mkdir($pack, 0777, true);
$files = [
	"$tests/g_leftstub.lua" => "-- leaves a stub of Player.getLevel in place and adds a method of its own\nreturn function(t)\n\trawset(Player, \"getLevel\", function(self) return 80 end)\n\trawset(Player, \"testOnlyHelper\", function() return 1 end)\n\tt.check(true, \"ran\")\n\tt.done()\nend\n",
	"$tests/g_removed.lua" => "-- takes a method off (what bb1's second put-back did)\nreturn function(t)\n\trawset(Player, \"getLevel\", nil)\n\tt.check(true, \"ran\")\n\tt.done()\nend\n",
	"$tests/g_hotload.lua" => "-- hot-loads a fixed datapack script (its functions replace and add methods: kept)\nreturn function(t)\n\tdofile(GUARD_PACK .. \"/fixed.lua\")\n\tt.check(Player.getVocationName ~= nil, \"hot-loaded\")\n\tt.done()\nend\n",
	"$tests/g_clean.lua" => "-- stubs and puts back, as a good test does\nreturn function(t)\n\tlocal raw = rawget(Player, \"getLevel\")\n\trawset(Player, \"getLevel\", function() return 80 end)\n\trawset(Player, \"getLevel\", raw)\n\tt.check(true, \"ran\")\n\tt.done()\nend\n",
	"$tests/g_handover_a.lua" => "-- a hand-over's first test: hooks a raw method and an inherited one, keeps them over its t.done\nreturn function(t)\n\tGUARD_KEEP = { cancel = rawget(Player, \"sendCancelMessage\"), say = rawget(Player, \"say\") }\n\trawset(Player, \"sendCancelMessage\", function() return \"hooked\" end)\n\trawset(Player, \"say\", function() return \"hooked\" end)\n\tt.check(true, \"ran\")\n\tt.done()\nend\n",
	"$tests/g_handover_b.lua" => "-- the hand-over's second test: puts both back\nreturn function(t)\n\trawset(Player, \"sendCancelMessage\", GUARD_KEEP.cancel)\n\trawset(Player, \"say\", GUARD_KEEP.say)\n\tt.check(true, \"ran\")\n\tt.done()\nend\n",
	// (R1, 2026-10-15: tests that rebind a global name themselves, finding (2) of the quality gate chat)
	"$tests/g_global_left.lua" => "-- rebinds two globals itself (q1027's addEvent, q3022's Creature) and leaves them\nreturn function(t)\n\taddEvent = function() return 0 end\n\tCreature = function() return nil end\n\tt.check(true, \"ran\")\n\tt.done()\nend\n",
	"$tests/g_global_removed.lua" => "-- takes a global function off\nreturn function(t)\n\tdoTargetCombatHealth = nil\n\tt.check(true, \"ran\")\n\tt.done()\nend\n",
	"$tests/g_global_crash.lua" => "-- rebinds addEvent, then stops on a Lua error before its put-back (q1027 without its pcall)\nreturn function(t)\n\tlocal real = addEvent\n\taddEvent = function() return 0 end\n\terror(\"boom\")\n\taddEvent = real\nend\n",
	"$tests/g_global_helper.lua" => "-- defines a global helper of its own while it runs, as a test lib loaded by dofile may at every load\nreturn function(t)\n\tGUARD_TEST_HELPER = function() return 1 end\n\tt.check(GUARD_TEST_HELPER() == 1, \"ran\")\n\tt.done()\nend\n",
	"$pack/fixed.lua" =>"-- a datapack script outside the tests folder\nfunction Player.getVocationName(self)\n\treturn \"Knight\"\nend\nfunction Player.sendCancelMessage(self)\n\treturn \"fixed\"\nend\n",
];
foreach ($files as $path => $text) {
	file_put_contents($path, $text);
}

function runLua(string $luajit, array $args, array $env = []): array
{
	$cmd = escapeshellarg($luajit);
	foreach ($args as $a) {
		$cmd .= ' ' . escapeshellarg($a);
	}
	$spec = [1 => ['pipe', 'w'], 2 => ['pipe', 'w']];
	$p = proc_open($cmd, $spec, $pipes, null, $env ? array_merge(getenv(), $env) : null);
	$out = stream_get_contents($pipes[1]) . stream_get_contents($pipes[2]);
	fclose($pipes[1]);
	fclose($pipes[2]);
	$code = proc_close($p);
	return [$code, array_values(array_filter(explode("\n", str_replace("\r", '', $out)), 'strlen'))];
}

exec(escapeshellarg($luajit) . ' -bl ' . escapeshellarg($runner) . ' 2>&1', $lj, $ljCode);
check($ljCode === 0, 'LuaJIT compiles ' . basename($runner));
[$code, $out] = runLua($luajit, [__DIR__ . '/tools_test_guard.lua', $runner, $pack], ['TIBIAOT_TEST_DIR' => $tests]);
foreach ($out as $line) {
	echo "  $line\n";
}
check($code === 0 && $out && str_ends_with(end($out), ' 0 failed'), "/test's class guard (tools_test_guard.lua)");

[$code, $out] = runLua($luajit, [__DIR__ . '/bb_lib_stubs.lua', $bblib]);
foreach ($out as $line) {
	echo "  $line\n";
}
check($code === 0 && $out && str_ends_with(end($out), ' 0 failed'), "bb_lib's stub helper (bb_lib_stubs.lua)");

foreach (array_keys($files) as $path) {
	@unlink($path);
}
@rmdir($tests);
@rmdir($pack);
@rmdir($tmp);

echo $failed ? "tools_test_guard: $failed failed\n" : "tools_test_guard: all passed\n";
exit($failed ? 1 : 0);
