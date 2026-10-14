<?php
// tools/mapaudit/reach.php on a made-up dump (quest lane 2, 2026-10-14): a wall with a door between two rooms, a square
// with no tile, another floor's squares and a dump that starts with a BOM (PowerShell's Out-File writes one).
//   tools\php\php.exe deploy\tests\tools_mapaudit_reach.php
declare(strict_types=1);

$R = dirname(__DIR__, 2);
$fail = 0;
$check = function (bool $ok, string $what) use (&$fail): void {
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
	if (!$ok) {
		$fail++;
	}
};

// z 7, x 0-4, y 0-2:   F F W F F   (W: a wall, D: a door, both "unpass"; F: floor; (4,2): no tile)
//                      F F D F F
//                      F F W F .
$rows = [];
for ($y = 0; $y <= 2; $y++) {
	for ($x = 0; $x <= 4; $x++) {
		if ($x === 4 && $y === 2) {
			continue;
		}
		$rows[] = "TILE $x,$y,7 item 101 unpass=false";
		if ($x === 2) {
			$rows[] = "TILE $x,$y,7 item " . ($y === 1 ? '5736' : '9259') . ' unpass=true';
		}
	}
}
$rows[] = 'TILE 2,1,8 item 101 unpass=false'; // another floor: a free square under the door
$dir = sys_get_temp_dir() . DIRECTORY_SEPARATOR . 'reach-' . bin2hex(random_bytes(4));
mkdir($dir);
$run = "$dir/run.txt";
file_put_contents($run, "\xEF\xBB\xBF" . implode("\n", $rows) . "\n");

$reach = function (array $opts) use ($R, $run): string {
	$cmd = escapeshellarg(PHP_BINARY) . ' ' . escapeshellarg("$R/tools/mapaudit/reach.php") . ' ' . escapeshellarg($run) . ' 0,1 7';
	foreach ($opts as $k => $v) {
		$cmd .= ' ' . $k . ' ' . escapeshellarg($v);
	}
	return (string)shell_exec($cmd . ' --show "3,1;4,2;0,0"');
};

$out = $reach([]);
$check(str_contains($out, 'reached 6 squares') && str_contains($out, '3,1: not reached'), 'the closed door keeps the walk in the west room (6 squares)');
$check(str_contains($out, '0,0: reached'), 'the first line, after the BOM, is read');
$out = $reach(['--open' => '2,1']);
$check(str_contains($out, 'reached 12 squares') && str_contains($out, '3,1: reached'), 'the door open: both rooms (12 squares)');
$check(str_contains($out, '4,2: not reached'), 'a square with no tile is never reached');
$out = $reach(['--open' => '2,1', '--closed' => '2,1']);
$check(str_contains($out, '3,1: not reached'), 'a square both closed and open stays closed');
$out = $reach(['--open' => '2,1', '--closed' => '1,1']);
$check(str_contains($out, '3,1: reached'), 'one closed square in front of the door: the walk goes round it diagonally');

unlink($run);
rmdir($dir);
echo $fail === 0 ? "OK\n" : "$fail failed\n";
exit($fail === 0 ? 0 : 1);
