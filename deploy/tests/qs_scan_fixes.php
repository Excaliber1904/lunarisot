<?php
// C3 (2026-10-06): proves the three fixes from the Astra 03 chat's quality scan (CLAUDE.md section 4: a test fails on
// the old code and passes on the new). deploy/tests/qs_scan_fixes.lua checks them outside the server with LuaJIT and
// stubs; this runs it on the files as they are (every check must pass) and on the files from commit dbddddc7, before
// the fixes (each fix's own check must fail there), and checks that server/ and deploy/server-overrides/ agree.
// No server or database needed.
//   tools\php\php.exe deploy\tests\qs_scan_fixes.php
$root = str_replace('\\', '/', dirname(__DIR__, 2));
$luajit = "$root/tools/vcpkg/packages/luajit_x64-windows-static-release/tools/luajit/luajit.exe";
$git = "$root/tools/git/cmd/git.exe";
$before = 'dbddddc7';
$files = ['data/libs/systems/moon_hunts.lua', 'data/libs/systems/hall_of_fame.lua', 'data/scripts/systems/reward_chest.lua'];
$passed = $failed = 0;
function check(bool $ok, string $what): void
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
}
function run(string $luajit, array $paths): array
{
	$cmd = '"' . $luajit . '" "' . __DIR__ . '/qs_scan_fixes.lua"';
	foreach ($paths as $p) {
		$cmd .= ' "' . $p . '"';
	}
	exec($cmd . ' 2>&1', $out);
	$results = [];
	foreach ($out as $line) {
		if (preg_match('/^(PASS|FAIL) (.*)$/', $line, $m)) {
			$results[] = [$m[1] === 'PASS', $m[2]];
		}
	}
	return [$results, $out];
}

foreach ($files as $f) {
	$a = str_replace("\r\n", "\n", (string)@file_get_contents("$root/server/$f"));
	$b = str_replace("\r\n", "\n", (string)@file_get_contents("$root/deploy/server-overrides/$f"));
	check($a !== '' && $a === $b, "server/ and deploy/server-overrides/ hold the same $f");
}

// the files as they are: every check passes
[$now, $out] = run($luajit, array_map(fn($f) => "$root/server/$f", $files));
check(count($now) === 14, 'the standalone check ran all 14 checks on the files as they are (' . count($now) . ')' . (count($now) === 14 ? '' : ': ' . implode(' | ', $out)));
foreach ($now as [$ok, $what]) {
	check($ok, "now: $what");
}

// the files from before the fixes: each fix's check fails there
$tmp = sys_get_temp_dir() . '/qs_scan_before_' . getmypid();
@mkdir($tmp);
$old = [];
foreach ($files as $f) {
	$path = "$tmp/" . basename($f);
	exec('"' . $git . '" -C "' . $root . '" show ' . $before . ':server/' . $f, $lines, $code);
	file_put_contents($path, implode("\n", $lines) . "\n");
	$lines = [];
	$old[] = $path;
}
[$then] = run($luajit, $old);
$byName = [];
foreach ($then as [$ok, $what]) {
	$byName[$what] = $ok;
}
$failsBefore = static function (string $start) use ($then): ?bool {
	foreach ($then as [$ok, $what]) {
		if (str_starts_with($what, $start)) {
			return !$ok;
		}
	}
	return null;
};
check($failsBefore("Moon Hunts writes a character's totals") === true, 'before the fix: the totals were written asynchronously (the check fails there)');
check($failsBefore('Moon Hunts writes hunt progress') === true, 'before the fix: the hunt progress was written asynchronously (the check fails there)');
check($failsBefore('a reload with an older MAX(id)') === true, 'before the fix: a reload handed out a used kill id (the check fails there)');
check($failsBefore('the chest gets through a fight') === true, 'before the fix: a participant who could not be loaded stopped the chest (the check fails there)');
check($failsBefore('a progress batch the database refused') === true, 'before the fix: a refused progress batch was forgotten (the check fails there)');
check($failsBefore('a Hall of Fame mark is written at once') === true, 'before the fix: a mark was written asynchronously (the check fails there)');
check($failsBefore('a boss kill and its team are written at once') === true, 'before the fix: a kill and its team were written asynchronously (the check fails there)');
check($failsBefore("the boss's unique items are rolled") === true, "before the fix: the unique items' roll did not reach the first rewarded participant (the check fails there)");
check($failsBefore('the other participant still gets the loot') === true, 'before the fix: the participants after the one who could not be loaded got nothing (the check fails there)');
foreach ($old as $p) {
	@unlink($p);
}
@rmdir($tmp);

echo "$passed passed, $failed failed" . PHP_EOL;
exit($failed > 0 ? 1 : 0);
