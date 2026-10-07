<?php
// deploy/assets/drafts/phase-regalia/make_items.php (S2, 2026-10-07): the in-between tones and the detail pass's
// operations, on made-up pictures (no server, no client). The promises checked:
// - the in-between tones (MIDS) sit at half positions of their ramps; a half position without one is the darker step;
//   cells name them (m2 = between M3 and M2); step 1 never snaps a draft's pixel to one, so steps 1-5 give the same
//   pictures as before;
// - blendTone mixes only the two tones around a value, through the in-between tone where there is one;
// - ball, cyl, bend, folds and seam leave the emblem as drawn and never draw near-black; bend and folds never draw a
//   new near-white pixel (luma above 200); bend lights a span's left third and darkens its right end, and with a
//   lightest cell lights nothing past it; seam weaves meridian's halves across their line; shade's half step reaches an
//   in-between tone, or a whole step down where the material has none.
//   tools\php\php.exe deploy\tests\tools_make_items.php        (deploy\tests\tools-suite.ps1 runs it)
declare(strict_types=1);
$R = dirname(__DIR__, 2);
ob_start();
require "$R/deploy/assets/drafts/phase-regalia/make_items.php";
$printed = ob_get_clean();
$fail = 0;
$check = function (bool $ok, string $what) use (&$fail): void {
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
	$fail += $ok ? 0 : 1;
};
$tmp = sys_get_temp_dir() . '/make-items-test-' . getmypid();
@mkdir($tmp, 0o755, true);
register_shutdown_function(function () use ($tmp): void {
	foreach (glob("$tmp/*") ?: [] as $f) {
		@unlink($f);
	}
	@rmdir($tmp);
});
$check($printed === '' && function_exists('handFinish'), 'make_items.php loads without running');

// --- the palette and its in-between tones (zenith: M 070b1d .. 9fb2e6, in-between tones above steps 4 and 5)
$pal = new Palette('zenith');
$check($pal->tone('M', 4.5) === 0x455aa2 && $pal->tone('M', 5.5) === 0x7c91cf, 'a half position is its in-between tone');
$check($pal->tone('M', 3.5) === 0x24346f, 'a half position without an in-between tone is the darker step');
$check($pal->tone('M', 99) === 0x9fb2e6 && $pal->tone('M', -3) === 0x070b1d, 'positions stay within the ramp');
$check(($pal->of[0x455aa2] ?? null) === ['M', 4.5], 'an in-between tone knows its material and position');
$check(cell('m2', $pal, 't') === 0x455aa2 && cell('m1', $pal, 't') === 0x7c91cf && cell('M2', $pal, 't') === 0x5a70b8,
	'cells: m2 is between M3 and M2, m1 between M2 and M1, M2 as before');
$threw = function (callable $f): bool {
	try {
		$f();
	} catch (RuntimeException) {
		return true;
	}
	return false;
};
$check($threw(fn() => cell('m3', $pal, 't')) && $threw(fn() => cell('x1', $pal, 't')),
	'a cell for an in-between tone the set lacks, or an unknown material, is refused');
$snapped = true;
foreach ([0x455aa2, 0x7c91cf, 0x816222, 0xc09b44] as $mid) {
	$snapped = $snapped && $pal->snap($mid) !== $mid;
}
$check($snapped, 'step 1 never snaps a pixel to an in-between tone');

// --- blendTone: only the two tones around the value
$seen = [];
for ($y = 0; $y < 4; $y++) {
	for ($x = 0; $x < 4; $x++) {
		$seen[blendTone($pal, 'M', 1.25, 1, 3, $x, $y, 1.0)] = true;
	}
}
ksort($seen);
$check(array_keys($seen) === [0x7c91cf, 0x9fb2e6], 'a value between M1 and m1 mixes only those two');
$seen = [];
for ($y = 0; $y < 4; $y++) {
	for ($x = 0; $x < 4; $x++) {
		$seen[blendTone($pal, 'M', 2.0, 1, 3, $x, $y, 1.0)] = true;
	}
}
$check(array_keys($seen) === [0x5a70b8], 'a value on a step is that step everywhere');

// --- the operations on a made-up zenith piece: a 20 x 14 plate of M step 4 (31458c) with a gold band of d9b45a (luma
// 181: a step lighter is near-white f0d68a), a dark column of 0e1430 where a fold falls and bend darkens (a step darker
// is near-black 070b1d), an outline, the zenith emblem in its middle
$px = [];
for ($y = 8; $y <= 21; $y++) {
	for ($x = 6; $x <= 25; $x++) {
		$edge = $y === 8 || $y === 21 || $x === 6 || $x === 25;
		$px[$y][$x] = $edge ? OUTLINE : ($y >= 18 ? 0xd9b45a : ($x === 22 ? 0x0e1430 : 0x31458c));
	}
}
$run = function (string $ops) use ($px, $pal, $tmp): array {
	file_put_contents("$tmp/hand.txt", $ops);
	$em = null;
	return [handFinish($px, "$tmp/hand.txt", $pal, 'zenith', $em), $em];
};
[$base, $em] = $run("emblem 12 10\n");
$check($em === [12, 10, 7, 7], 'the emblem op records its 7 x 7 box');
$inBox = fn($x, $y) => $x >= 12 && $y >= 10 && $x < 19 && $y < 17;
$cmp = function (array $a, array $b, callable $what): bool {
	foreach ($a as $y => $row) {
		foreach ($row as $x => $c) {
			if (!$what($x, $y, $c, $b[$y][$x] ?? null)) {
				return false;
			}
		}
	}
	return true;
};
foreach (['ball 16 15 9 M 1 6 1', 'cyl 0 0 31 31 M 1 6 1', 'bend 0 0 31 31 M 1 1', 'bend 0 0 31 31 G 1 1',
		'folds 6 9 25 20 M 3', 'folds 6 9 25 20 G 2'] as $op) {
	[$after] = $run("emblem 12 10\n$op\n");
	$check($cmp($base, $after, fn($x, $y, $c, $n) => !$inBox($x, $y) || $n === $c), "$op leaves the emblem as drawn");
	// without the emblem: its edge would split the plate's rows into short spans, where the dark column is lit
	[$after] = $run("$op\n");
	$check($cmp($px, $after, fn($x, $y, $c, $n) => nearBlack($c) || !nearBlack($n)), "$op draws no near-black");
	if (!str_starts_with($op, 'ball') && !str_starts_with($op, 'cyl')) {
		$check($cmp($px, $after, fn($x, $y, $c, $n) => luma($c) > 200 || luma($n) <= 200), "$op draws no new near-white");
	}
}
// folds' lit side in meridian's lit gold: d9b45a (its in-between tone, luma 181) half a step up is near-white f0d68a
$mpal = new Palette('meridian');
$lit = [];
for ($y = 2; $y <= 12; $y++) {
	for ($x = 2; $x <= 13; $x++) {
		$lit[$y][$x] = ($y === 2 || $y === 12 || $x === 2 || $x === 13) ? OUTLINE : 0xd9b45a;
	}
}
file_put_contents("$tmp/hand.txt", "folds 2 3 13 11 L 2\n");
$e = null;
$folded = handFinish($lit, "$tmp/hand.txt", $mpal, 'meridian', $e);
$check($cmp($lit, $folded, fn($x, $y, $c, $n) => luma($c) > 200 || luma($n) <= 200) && $folded !== $lit,
	'folds in meridian\'s lit gold: the folds drawn, no new near-white on their lit side');
// bend: in a row of the plate, the left third lighter than drawn, the right end darker
[$after] = $run("bend 0 0 31 31 M 1 1\n");
$pos = fn(int $c) => $pal->of[$c][1];
$left = $right = [];
for ($x = 7; $x <= 24; $x++) {
	if ($x === 22) {
		continue; // the dark column
	}
	$d = $pos($after[9][$x]) - $pos($base[9][$x]);
	$x <= 11 ? $left[] = $d : ($x >= 21 ? $right[] = $d : null);
}
$check(array_sum($left) > 0 && array_sum($right) < 0, 'bend lights a span\'s left third and darkens its right end');
// meridian's split: a made-up plate, its left half lit gold (L f0d68a), its right half night blue (M 24346f), the
// meridian emblem across the middle. seam: on even rows the shadow takes the lit pixel at the line (a step lighter than
// its own), on odd rows the lit takes the shadow's (a step darker); the lit pixel before the line a step darker, the
// shadow one after it a step lighter; the emblem as drawn; no near-black
$split = [];
for ($y = 4; $y <= 26; $y++) {
	for ($x = 4; $x <= 27; $x++) {
		$split[$y][$x] = ($y === 4 || $y === 26 || $x === 4 || $x === 27) ? OUTLINE : ($x <= 15 ? 0xf0d68a : 0x24346f);
	}
}
$runM = function (string $ops) use ($split, $mpal, $tmp): array {
	file_put_contents("$tmp/hand.txt", $ops);
	$em = null;
	return handFinish($split, "$tmp/hand.txt", $mpal, 'meridian', $em);
};
$sBase = $runM("emblem 12 12\n");
$sAfter = $runM("emblem 12 12\nseam 0 0 31 31 L M\n");
$weave = $edges = true;
foreach ([6, 7, 8, 9, 22, 23, 24, 25] as $y) { // rows clear of the emblem (12-18)
	$even = $y % 2 === 0;
	$weave = $weave && ($even ? $mpal->mat($sAfter[$y][15]) === 'M' && $mpal->mat($sAfter[$y][16]) === 'M'
		: $mpal->mat($sAfter[$y][15]) === 'L' && $mpal->mat($sAfter[$y][16]) === 'L');
	$edges = $edges && $mpal->of[$sAfter[$y][14]][1] < $mpal->of[0xf0d68a][1]
		&& $mpal->of[$sAfter[$y][17]][1] > $mpal->of[0x24346f][1];
}
$check($weave, 'seam: the halves weave across the line, a pixel each way on alternate rows');
$check($edges, 'seam: the lit pixel before the line darker, the shadow pixel after it lighter');
$check($cmp($sBase, $sAfter, fn($x, $y, $c, $n) => !($x >= 12 && $y >= 12 && $x < 19 && $y < 19) || $n === $c)
	&& $cmp($split, $runM("seam 0 0 31 31 L M\n"), fn($x, $y, $c, $n) => nearBlack($c) || !nearBlack($n)),
	'seam leaves the emblem as drawn and draws no near-black');
// bend's lightest cell: L lit no further than L3 (pale gold), a pixel already lighter not lit further
$capped = [];
for ($y = 2; $y <= 12; $y++) {
	for ($x = 2; $x <= 13; $x++) {
		$capped[$y][$x] = ($y === 2 || $y === 12 || $x === 2 || $x === 13) ? OUTLINE : ($x === 5 ? 0xfff2c4 : 0xd9b45a);
	}
}
file_put_contents("$tmp/hand.txt", "bend 0 0 31 31 L 1 1 L3\n");
$e = null;
$bent = handFinish($capped, "$tmp/hand.txt", $mpal, 'meridian', $e);
$cap = $mpal->of[0xf0d68a][1];
$check($cmp($capped, $bent, fn($x, $y, $c, $n) => nearBlack($c) || $mpal->of[$n][1] <= max($cap, $mpal->of[$c][1]))
	&& $bent !== $capped, 'bend with a lightest cell: nothing lit past it, a lighter pixel not lit further');
// shade's half step
$one = [0 => [0 => 0x5a70b8, 1 => 0x31458c]];
file_put_contents("$tmp/hand.txt", "shade 0 0 1 0 0.5 M\n");
$e = null;
$sh = handFinish($one, "$tmp/hand.txt", $pal, 'zenith', $e);
$check($sh[0][0] === 0x455aa2 && $sh[0][1] === 0x24346f,
	'shade 0.5: M2 to its in-between tone m2; M3 (none below it) a whole step down');

echo $fail ? "tools_make_items: $fail failed\n" : "tools_make_items: all passed\n";
exit($fail ? 1 : 0);
