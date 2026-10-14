<?php
// The /i edge cases without a server (playtest chat C, part C2, 2026-10-14): runs deploy/tests/gi_create_item_logic.lua
// with LuaJIT (the Lua Canary is built with) against the real create_item.lua, and checks that the datapack's two copies
// are the same. The common cases run on a real server with GOD's own client: deploy/tests/gi_create_item.ps1.
//   tools\php\php.exe deploy\tests\gi_create_item_logic.php [--script=<create_item.lua>]   (in deploy\tests\tools-suite.ps1)
//   --script: run the cases against another copy (an old one, to see them fail)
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

$copies = ["$R/deploy/server-overrides/data/scripts/talkactions/god/create_item.lua", "$R/server/data/scripts/talkactions/god/create_item.lua"];
$script = $copies[0];
foreach ($argv as $a) {
	if (str_starts_with($a, '--script=')) {
		$script = substr($a, 9);
	}
}
check(is_file($copies[0]) && is_file($copies[1]) && file_get_contents($copies[0]) === file_get_contents($copies[1]), 'server/ and deploy/server-overrides/ hold the same create_item.lua');

$luajit = "$R/tools/vcpkg/packages/luajit_x64-windows-static-release/tools/luajit/luajit.exe";
exec(escapeshellarg($luajit) . ' -bl ' . escapeshellarg($script) . ' 2>&1', $lj, $ljCode);
check($ljCode === 0, 'LuaJIT compiles ' . basename($script));
$out = [];
exec(escapeshellarg($luajit) . ' ' . escapeshellarg(__DIR__ . '/gi_create_item_logic.lua') . ' ' . escapeshellarg($script) . ' 2>&1', $out, $code);
foreach ($out as $line) {
	echo "  $line\n";
}
check($code === 0 && $out && str_ends_with(end($out), ' 0 failed'), 'the edge cases pass (gi_create_item_logic.lua)');

echo $failed ? "gi_create_item_logic: $failed failed\n" : "gi_create_item_logic: all passed\n";
exit($failed ? 1 : 0);
