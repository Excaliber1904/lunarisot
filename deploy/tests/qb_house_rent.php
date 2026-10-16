<?php
// The quality backlog chat (2026-10-15, part A; engine chat J's finding (45), lesson L05): house rent's logic, outside the
// server. deploy/tests/qb_house_rent.lua runs tibiaot_house_upkeep.lua with LuaJIT, a stand-in database and a key-value
// store that keeps only what it last saved; this runs it on the file as it is (every check passes) and on the file
// before the fix (c6b69bfd: the checks of the faults fail there, every other check passes: the behaviour kept), and
// checks that server/ and deploy/server-overrides/ hold the same file. No server or database needed.
//   tools\php\php.exe deploy\tests\qb_house_rent.php
$root = str_replace('\\', '/', dirname(__DIR__, 2));
$luajit = "$root/tools/vcpkg/packages/luajit_x64-windows-static-release/tools/luajit/luajit.exe";
$git = "$root/tools/git/cmd/git.exe";
$before = 'c6b69bfd';
$file = 'data/scripts/globalevents/tibiaot_house_upkeep.lua';
// the checks that prove the faults: each fails on the file before the fix
$faults = ['[failed read]', 'a failed charge changes nothing', '[crash]', '[race]', '[carry-over]', '[houses not loaded]', '[save]', '[save guard]', '[warn once a day]', '[carry-over checked]', '[only houses]'];
$passed = $failed = 0;
function check(bool $ok, string $what): void
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
}
function run(string $luajit, string $path): array
{
	exec('"' . $luajit . '" "' . __DIR__ . '/qb_house_rent.lua" "' . $path . '" 2>&1', $out);
	$results = [];
	foreach ($out as $line) {
		if (preg_match('/^(PASS|FAIL) (.*)$/', $line, $m)) {
			$results[] = [$m[1] === 'PASS', $m[2]];
		}
	}
	return [$results, in_array('DONE', $out, true), $out];
}
function isFault(string $what, array $faults): bool
{
	foreach ($faults as $f) {
		if (str_starts_with($what, $f)) {
			return true;
		}
	}
	return false;
}

$a = str_replace("\r\n", "\n", (string)@file_get_contents("$root/server/$file"));
$b = str_replace("\r\n", "\n", (string)@file_get_contents("$root/deploy/server-overrides/$file"));
check($a !== '' && $a === $b, "server/ and deploy/server-overrides/ hold the same $file");

// the file as it is: every check passes
[$now, $done, $out] = run($luajit, "$root/server/$file");
check($done && count($now) >= 20, 'the standalone check ran to its end on the file as it is (' . count($now) . ' checks)' . ($done ? '' : ': ' . implode(' | ', array_slice($out, -3))));
foreach ($now as [$ok, $what]) {
	check($ok, "now: $what");
}

// the file before the fix: the faults' checks fail, the others pass
$tmp = sys_get_temp_dir() . '/qb_house_rent_before_' . getmypid() . '.lua';
exec('"' . $git . '" -C "' . $root . '" show ' . $before . ':server/' . $file, $lines, $code);
file_put_contents($tmp, implode("\n", $lines) . "\n");
[$then, $doneThen, $outThen] = run($luajit, $tmp);
@unlink($tmp);
check($code === 0 && $doneThen && count($then) === count($now), "the check ran to its end on the file before the fix ($before, " . count($then) . ' checks)' . ($doneThen ? '' : ': ' . implode(' | ', array_slice($outThen, -3))));
$faultsSeen = [];
foreach ($then as [$ok, $what]) {
	if (isFault($what, $faults)) {
		check(!$ok, "before the fix this fails: $what");
		foreach ($faults as $f) {
			if (str_starts_with($what, $f)) {
				$faultsSeen[$f] = true;
			}
		}
	} elseif (!str_starts_with($what, 'the stand-in database knew')) {
		check($ok, "before the fix this passes too (behaviour kept): $what");
	}
}
check(count($faultsSeen) === count($faults), 'every fault has a check that ran on the file before the fix (' . count($faultsSeen) . ' of ' . count($faults) . ')');

echo PHP_EOL . "$passed passed, $failed failed" . PHP_EOL;
echo $failed === 0 ? 'VERDICT PASS' . PHP_EOL : 'VERDICT FAIL' . PHP_EOL;
exit($failed === 0 ? 0 : 1);
