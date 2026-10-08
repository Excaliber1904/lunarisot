<?php
// quest-regression.ps1 -List reads every test's header (Get-RunArgs) and stops at the first one it cannot parse, which
// blocks every -Only run too (quest lane 2, 2026-10-08: "run.ps1 -Server 2 ..." in km1_ogres's header stopped it from
// K1's 9c58a260 to its fix). Passes when -List runs through and names every test of every row.
//   tools\php\php.exe deploy\tests\tools_quest_regression_list.php
declare(strict_types=1);

$R = dirname(__DIR__, 2);
$runner = "$R\\deploy\\tests\\quest-regression.ps1";
$fail = 0;
$check = function (bool $ok, string $what) use (&$fail): void {
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
	if (!$ok) {
		$fail++;
	}
};

exec('powershell -NoProfile -ExecutionPolicy Bypass -File "' . $runner . '" -List 2>&1', $out, $code);
$text = implode("\n", $out);
$check($code === 0, "quest-regression.ps1 -List exits 0 (exit $code)" . ($code === 0 ? '' : ': ' . substr($text, 0, 300)));

// every test named in a row's Tests = @(...) is listed with its run.ps1 arguments
$source = (string)file_get_contents($runner);
preg_match_all("/Tests = @\\(([^)]*)\\)/", $source, $rows);
$names = [];
foreach ($rows[1] as $list) {
	preg_match_all("/'([a-z0-9_]+)'/", $list, $m);
	foreach ($m[1] as $name) {
		$names[$name] = true;
	}
}
$missing = [];
foreach (array_keys($names) as $name) {
	if (!preg_match('/\b' . preg_quote($name, '/') . '\s+run\.ps1 .*\b' . preg_quote($name, '/') . '\b/', $text)) {
		$missing[] = $name;
	}
}
$check(count($names) > 0 && !$missing, count($names) . ' tests of the rows listed with their arguments' . ($missing ? ' (missing: ' . implode(', ', array_slice($missing, 0, 10)) . ')' : ''));

exit($fail ? 1 : 0);
