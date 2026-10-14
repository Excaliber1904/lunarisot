<?php
// Which squares of one floor can be walked to from a start square, over mapaudit's dump of a box of the map: does a
// scripted gate (a door, a burning wall, a teleport) really close its area, or can players walk around it? (quest lane
// 2, 2026-10-14, Grave Danger GD3: OTServBR's Gaffir door and the Custodian's flames were walked around, findings
// (143), (145); P0-H2's prompt asks every gate to be checked this way.)
//
// 1. Dump the box (every item on every square, with the client's "unpass" flag):
//      $env:DUMPBOX = 'x1,y1,x2,y2,z'
//      tools\mapaudit\mapaudit.exe server\data-otservbr-global\world server\data-otservbr-global server\data client\assets <outdir> > <outdir>\run.txt
//      (then clear $env:DUMPBOX)
// 2. Walk:
//      tools\php\php.exe tools\mapaudit\reach.php <run.txt> <x,y> <z> [--closed "x,y;x,y"] [--open "x,y;x,y"] [--show "x,y;x,y"]
//    A square is walkable when the dump lists it and none of its items is unpass. --closed: squares treated as blocked
//    (the gate itself, a door that is locked in the game); --open: blocking squares treated as walkable (plain doors that
//    open for anyone); --show: report whether these squares are reached. Steps go in all eight directions on the floor;
//    stairs, holes and teleports are not followed (look at them in the dump).
// Prints how many squares were reached, their box, and each --show square. Read only.
$args = $argv;
array_shift($args);
if (count($args) < 3) {
	fwrite(STDERR, "usage: reach.php <run.txt> <x,y> <z> [--closed \"x,y;...\"] [--open \"x,y;...\"] [--show \"x,y;...\"]\n");
	exit(2);
}
[$run, $start, $z] = [$args[0], $args[1], (int)$args[2]];
if (!preg_match('/^(\d+),(\d+)$/', $start, $sm)) {
	fwrite(STDERR, "the start square is x,y\n");
	exit(2);
}
$sets = ['--closed' => [], '--open' => [], '--show' => []];
for ($i = 3; $i < count($args); $i++) {
	if (!isset($sets[$args[$i]]) || !isset($args[$i + 1])) {
		fwrite(STDERR, "unknown option or missing value: {$args[$i]}\n");
		exit(2);
	}
	foreach (explode(';', $args[++$i]) as $p) {
		$p = trim($p);
		if ($p !== '') {
			$sets[$args[$i - 1]][$p] = true;
		}
	}
}
$lines = @file($run, FILE_IGNORE_NEW_LINES);
if ($lines === false) {
	fwrite(STDERR, "cannot read $run\n");
	exit(2);
}
$has = [];
$blocks = [];
foreach ($lines as $l) {
	$l = preg_replace('/^\xEF\xBB\xBF/', '', $l); // (a dump written by PowerShell's Out-File starts with a BOM)
	if (!preg_match('/^TILE (\d+),(\d+),(\d+) item (\d+) unpass=(\w+)/', $l, $m) || (int)$m[3] !== $z) {
		continue;
	}
	$k = $m[1] . ',' . $m[2];
	$has[$k] = true;
	if ($m[5] === 'true') {
		$blocks[$k] = true;
	}
}
$walkable = function (string $k) use ($has, $blocks, $sets): bool {
	return isset($has[$k]) && !isset($sets['--closed'][$k]) && (!isset($blocks[$k]) || isset($sets['--open'][$k]));
};
[$sx, $sy] = [(int)$sm[1], (int)$sm[2]];
$seen = ["$sx,$sy" => true];
$queue = [[$sx, $sy]];
for ($q = 0; $q < count($queue); $q++) {
	[$x, $y] = $queue[$q];
	for ($dx = -1; $dx <= 1; $dx++) {
		for ($dy = -1; $dy <= 1; $dy++) {
			$k = ($x + $dx) . ',' . ($y + $dy);
			if (($dx || $dy) && !isset($seen[$k]) && $walkable($k)) {
				$seen[$k] = true;
				$queue[] = [$x + $dx, $y + $dy];
			}
		}
	}
}
$xs = $ys = [];
foreach (array_keys($seen) as $k) {
	[$x, $y] = explode(',', $k);
	$xs[] = (int)$x;
	$ys[] = (int)$y;
}
printf("reached %d squares from %d,%d (z %d); their box: x %d-%d, y %d-%d\n", count($seen), $sx, $sy, $z, min($xs), max($xs), min($ys), max($ys));
foreach (array_keys($sets['--show']) as $p) {
	echo $p, ': ', isset($seen[$p]) ? 'reached' : 'not reached', "\n";
}
