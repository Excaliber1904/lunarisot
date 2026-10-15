<?php
// tools/records-check.php reads a struck finding in every form the tracker uses (lesson L25, seen again 2026-10-07 and
// 2026-10-15: a strike written "(N) ~~**head**~~" hid its number, so a row whose (1) was struck that way joined its
// section's shared series and the check reported clashes that were not there, and a struck number could be taken again
// unseen). Small trackers in a scratch folder, through the check's --plan and --lessons.
//   tools\php\php.exe deploy\tests\tools_records_check.php
declare(strict_types=1);

$R = dirname(__DIR__, 2);
$php = "$R\\tools\\php\\php.exe";
$tool = "$R\\tools\\records-check.php";
$dir = sys_get_temp_dir() . '\\records-check-test-' . getmypid();
@mkdir($dir);
register_shutdown_function(function () use ($dir): void {
	foreach (glob("$dir\\*") ?: [] as $f) {
		@unlink($f);
	}
	@rmdir($dir);
});
$fail = 0;
$check = function (bool $ok, string $what) use (&$fail): void {
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
	if (!$ok) {
		$fail++;
	}
};
file_put_contents("$dir\\lessons.md", "| L01 | 2026-10-06 | Records | a lesson |\n\n### L01: a lesson\n");

// runs the check on a tracker made of $rows (section heading first); returns [exit code, output]
$run = function (string $name, string $plan) use ($php, $tool, $dir): array {
	file_put_contents("$dir\\$name.md", $plan);
	exec('"' . $php . '" "' . $tool . '" --plan="' . "$dir\\$name.md" . '" --lessons="' . "$dir\\lessons.md" . '"', $out, $code);
	return [$code, implode("\n", $out)];
};
$shared = "## Phase 6\n\n| Findings (review) | 2026-10-06 | (2) **a** (3) **b** |\n";

// 1. a row whose (1) is struck "(N) ~~**...**~~" counts from (1): its own list, no clash with the shared series
[$code, $out] = $run('own_list', $shared . "| Findings (chat K) | 2026-10-07 | (1) ~~**struck**~~ Fixed by x. (2) **c** (3) **d** |\n");
$check($code === 0, "a row that starts with a struck \"(1) ~~**\" is its own list (exit $code)" . ($code === 0 ? '' : ': ' . $out));

// 2. a struck "(N) ~~**" number taken again in the shared series is a clash
[$code, $out] = $run('taken_again', $shared . "| Findings (chat J) | 2026-10-07 | (4) ~~**struck**~~ Fixed by x. (5) **e** |\n| Findings (chat L) | 2026-10-08 | (4) **f** |\n");
$check($code === 1 && str_contains($out, 'finding (4) is used by 2 rows'), "a struck \"(4) ~~**\" taken again by another row is reported (exit $code)");

// 3. the same within one row: a struck number started again
[$code, $out] = $run('same_row', $shared . "| Findings (chat J) | 2026-10-07 | (4) ~~**struck**~~ Fixed. (4) **g** |\n");
$check($code === 1 && str_contains($out, '(4) starts 2 findings'), "a row that starts (4) twice, once struck, is reported (exit $code)");

// 4. the other two forms the tracker uses are still read: "(N) **~~...~~**" (L25's) and "~~(N) **...**~~"
[$code, $out] = $run('l25_form', $shared . "| Findings (chat J) | 2026-10-07 | (4) **~~struck~~** Fixed. (5) **e** |\n| Findings (chat L) | 2026-10-08 | (4) **f** |\n");
$check($code === 1 && str_contains($out, 'finding (4) is used by 2 rows'), "a struck \"(4) **~~\" taken again is reported (exit $code)");
[$code, $out] = $run('outer_form', $shared . "| Findings (chat J) | 2026-10-07 | ~~(4) **struck**~~ Fixed. (5) **e** |\n| Findings (chat L) | 2026-10-08 | (4) **f** |\n");
$check($code === 1 && str_contains($out, 'finding (4) is used by 2 rows'), "a struck \"~~(4) **\" taken again is reported (exit $code)");

// 5. a number mentioned in a sentence is not a finding
[$code, $out] = $run('mention', $shared . "| Findings (chat J) | 2026-10-07 | (4) **h**, see the review's (2) and (3) ~~the old idea~~ |\n");
$check($code === 0, "a number in a sentence, even before a strike, is not a finding (exit $code)" . ($code === 0 ? '' : ': ' . $out));

exit($fail ? 1 : 0);
