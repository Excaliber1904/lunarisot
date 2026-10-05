<?php
// The moon's road (design deploy/quests/almanac-of-the-dark-orders.md section 3.8): traces the beam for all 8,192
// settings of the 13 wing mirrors and prints (1) the checks the design states (exactly one setting reaches the seal,
// with the reliefs in the moon's order; 256 enter NEW and 1,024 enter WAXING out of order; no beam crosses a door
// square) and (2) every floor square any beam can cross, so the map keeps light paths free of decoration.
// C2 map chat, 2026-10-05. Wing coordinates: x east 0-20, y south 0-20.
//   tools\php\php.exe deploy\maps\hall-of-phases\beam-squares.php [--json]
$grid = [
	'#####################',
	'#.........#.........#',
	'#.SS......#..l...m..#',
	'#.SS..F.a.#.........#',
	'#.........#.........#',
	'#....c..b.>..d......#',
	'#.........#.........#',
	'#.........#..W......#',
	'#.........#..e.f....#',
	'#.........#.........#',
	'#####v#########v#v###',
	'#.........#.........#',
	'#.........#.........#',
	'#.........#....g.h..#',
	'#.........#.........#',
	'#.....j...<...N..i..#',
	'#.........#.........#',
	'@..X..k...#.........#',
	'#.........#.........#',
	'#.........#.........#',
	'#####################',
];
$mirrors = [];
foreach ($grid as $y => $row) {
	for ($x = 0; $x < 21; $x++) {
		$c = $row[$x];
		if ($c >= 'a' && $c <= 'm') {
			$mirrors[$c] = [$x, $y];
		}
	}
}
ksort($mirrors);
$letters = array_keys($mirrors); // a..m, 13 mirrors
$reliefs = ['F' => 'full', 'W' => 'waning', 'N' => 'new', 'X' => 'waxing'];
$doors = [[10, 9], [18, 10], [10, 12], [8, 10]];
$chamber = function (int $x, int $y): string {
	if ($y < 10) {
		return $x < 10 ? 'FULL' : 'WANING';
	}
	return $x < 10 ? 'WAXING' : 'NEW';
};
// "/" turns east->north, north->east, west->south, south->west; "\" east->south, south->east, west->north, north->west
$turn = function (string $m, array $d): array {
	[$dx, $dy] = $d;
	return $m === '/' ? [-$dy, -$dx] : [$dy, $dx];
};
$squares = [];
$toSeal = [];
$outOfOrder = ['NEW' => 0, 'WAXING' => 0];
$doorHit = 0;
$total = 1 << count($letters);
for ($s = 0; $s < $total; $s++) {
	$set = [];
	foreach ($letters as $i => $l) {
		$set[$l] = ($s >> $i) & 1 ? '\\' : '/';
	}
	$x = 4;
	$y = 3;
	$d = [1, 0]; // starts at (4,3) going east
	$seen = [];
	$order = [];
	$litBefore = [];
	$chambers = ['FULL'];
	$result = 'wall';
	for ($step = 0; $step < 400; $step++) {
		$c = $grid[$y][$x];
		if ($c === '#') {
			break;
		}
		if ($c === '@') {
			$result = 'seal';
			break;
		}
		$key = "$x,$y";
		$squares[$key] = true;
		foreach ($doors as $dd) {
			if ($dd[0] === $x && $dd[1] === $y) {
				$doorHit++;
			}
		}
		$ch = $chamber($x, $y);
		if (end($chambers) !== $ch && !in_array($c, ['>', 'v', '<'], true)) {
			$chambers[] = $ch;
			if (!isset($litBefore[$ch])) {
				$litBefore[$ch] = $order; // the reliefs lit before the beam first entered this chamber
			}
		}
		if (isset($reliefs[$c])) {
			$order[] = $reliefs[$c];
		}
		if (isset($set[$c])) {
			$d = $turn($set[$c], $d);
		}
		$x += $d[0];
		$y += $d[1];
		if (isset($seen["$x,$y," . implode(',', $d)])) {
			$result = 'loop';
			break;
		}
		$seen["$x,$y," . implode(',', $d)] = true;
	}
	if ($result === 'seal') {
		$toSeal[] = ['setting' => implode('', array_map(fn($l) => $set[$l] === '/' ? '/' : '\\', $letters)), 'reliefs' => $order];
	}
	// out of order (the design's sense): the beam enters NEW before it has lit the waning relief, or WAXING before
	// it has lit the new relief
	if (in_array('NEW', $chambers, true) && !in_array('waning', $litBefore['NEW'] ?? [], true)) {
		$outOfOrder['NEW']++;
	}
	if (in_array('WAXING', $chambers, true) && !in_array('new', $litBefore['WAXING'] ?? [], true)) {
		$outOfOrder['WAXING']++;
	}
}
ksort($squares, SORT_NATURAL);
if (in_array('--json', $argv, true)) {
	echo json_encode(['squares' => array_keys($squares), 'toSeal' => $toSeal, 'outOfOrder' => $outOfOrder, 'doorHits' => $doorHit], JSON_PRETTY_PRINT), "\n";
	exit(0);
}
printf("settings: %d; reaching the seal: %d\n", $total, count($toSeal));
foreach ($toSeal as $t) {
	printf("  mirrors a..m = %s, reliefs on the way: %s\n", $t['setting'], implode(' -> ', $t['reliefs']));
}
printf("entering NEW out of order: %d; entering WAXING out of order: %d; beam steps on door squares: %d\n",
	$outOfOrder['NEW'], $outOfOrder['WAXING'], $doorHit);
printf("floor squares any beam can cross: %d\n", count($squares));
for ($y = 0; $y < 21; $y++) {
	$line = '';
	for ($x = 0; $x < 21; $x++) {
		$line .= isset($squares["$x,$y"]) && $grid[$y][$x] === '.' ? '*' : $grid[$y][$x];
	}
	echo "  $line\n";
}
