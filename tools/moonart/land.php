<?php
/**
 * moonart/land.php - the website's moonlit landscape as one detailed SVG painting (2560 x 1440, the sky left
 * transparent), rendered once to a WebP by render.ps1 (headless Edge, then GD): the page shows it fixed behind the
 * columns and scaled to cover the window, like the big OT sites' painted backgrounds (owner, 2026-10-02: the lower
 * half must not look "empty and barren"; the castle must belong to the land). Our own shapes from a fixed seed.
 *
 * Composition (the columns cover the middle; on a wide screen the outer thirds show beside them):
 *   left third   a faceted cliff with the castle built into its crown (walls on the edge, round towers, a keep with a
 *                spire, lit windows, moonlight on the edges facing the moon), pines on its ledges and in front of its
 *                walls, a waterfall into the lake, a lantern path down to a boathouse
 *   middle       jagged mountain ranges in three hazy depths with snow lit by the moon, a valley in mist, the lake
 *   right third  the moon's glitter on the water (under the page's moon, MOON_X), a watchtower on the shore, a lantern
 *   corners      big framing pines with moonlit edges, rocks, ferns, fireflies
 *
 *   tools\php\php.exe tools\moonart\land.php <output svg> [--seed N]
 */

if (PHP_SAPI !== 'cli') {
	exit;
}
$outFile = $argv[1] ?? '';
if ($outFile === '') {
	fwrite(STDERR, "usage: land.php <output svg> [--seed N]\n");
	exit(2);
}
$seed = 1212;
foreach ($argv as $i => $a) {
	if ($a === '--seed' && isset($argv[$i + 1])) {
		$seed = (int)$argv[$i + 1];
	}
}
mt_srand($seed);

const W = 2560;
const H = 1440;
const MOON_X = 2290;   // the moon's centre in this frame (lunaris.css places the moon picture there): in the right
const MOON_Y = 200;    // third, right of the columns on a wide screen, so its reflection shows too (scene.php: same)
const WATER = 1070;    // the lake's surface line

function rnd(float $a = 0.0, float $b = 1.0): float
{
	return $a + ($b - $a) * (mt_rand() / mt_getrandmax());
}
function f(float $v): string
{
	return rtrim(rtrim(number_format($v, 1, '.', ''), '0'), '.');
}
function pts(array $p, bool $close = false): string
{
	$s = 'M' . f($p[0][0]) . ' ' . f($p[0][1]);
	for ($i = 1, $n = count($p); $i < $n; $i++) {
		$s .= 'L' . f($p[$i][0]) . ' ' . f($p[$i][1]);
	}
	return $s . ($close ? 'Z' : '');
}
function at(array $p, float $x): float
{
	for ($i = 0; $i < count($p) - 1; $i++) {
		if ($p[$i + 1][0] >= $x) {
			$t = ($x - $p[$i][0]) / max(0.001, $p[$i + 1][0] - $p[$i][0]);
			return $p[$i][1] + ($p[$i + 1][1] - $p[$i][1]) * $t;
		}
	}
	return end($p)[1];
}
/** Midpoint displacement between two points (rough edges). */
function jag(array $a, array $b, float $rough, int $depth): array
{
	$p = [$a, $b];
	$amp = $rough;
	for ($d = 0; $d < $depth; $d++) {
		$n = [];
		for ($i = 0; $i < count($p) - 1; $i++) {
			$n[] = $p[$i];
			$n[] = [($p[$i][0] + $p[$i + 1][0]) / 2 + rnd(-$amp, $amp) * 0.3, ($p[$i][1] + $p[$i + 1][1]) / 2 + rnd(-$amp, $amp)];
		}
		$n[] = end($p);
		$p = $n;
		$amp *= 0.55;
	}
	return $p;
}
/**
 * A mountain range from peaks [x, height above the base, half width]: each peak's two slopes are jagged lines from the
 * valley to the summit. Returns [silhouette points, summits].
 */
function range_(float $x0, float $x1, float $base, array $peaks, float $rough): array
{
	usort($peaks, static fn($a, $b) => $a[0] <=> $b[0]);
	$points = [[$x0, $base]];
	$summits = [];
	$prevX = $x0;
	$prevY = $base;
	foreach ($peaks as [$x, $h, $hw]) {
		$top = [$x + rnd(-8, 8), $base - $h];
		$summits[] = $top;
		$footL = [$x - $hw, $base - $h * rnd(0.15, 0.35)];
		if ($footL[0] > $prevX) {
			$points = array_merge($points, array_slice(jag([$prevX, $prevY], $footL, $rough * 0.6, 4), 1));
		}
		$points = array_merge($points, array_slice(jag(end($points), $top, $rough, 5), 1));
		$footR = [$x + $hw, $base - $h * rnd(0.15, 0.35)];
		$points = array_merge($points, array_slice(jag($top, $footR, $rough, 5), 1));
		[$prevX, $prevY] = $footR;
	}
	$points = array_merge($points, array_slice(jag([$prevX, $prevY], [$x1, $base], $rough * 0.6, 4), 1));
	$clean = [];
	$lastX = -INF;
	foreach ($points as $q) {
		if ($q[0] > $lastX) {
			$clean[] = $q;
			$lastX = $q[0];
		}
	}
	return [$clean, $summits];
}
function fill(array $p, float $bottom, string $paint, string $extra = ''): string
{
	return '<path d="M' . f($p[0][0]) . ' ' . f($bottom) . 'L' . substr(pts($p), 1) . 'L' . f(end($p)[0]) . ' ' . f($bottom) . 'Z" fill="' . $paint . '"' . $extra . '/>';
}
/** The shadow side of each peak: a jagged ridge from the summit down; the face away from the moon is darker. */
function faces(array $summits, float $base, string $color, float $opacity): string
{
	$d = '';
	foreach ($summits as [$x, $y]) {
		$h = $base - $y;
		$away = $x < MOON_X ? -1 : 1;
		$down = jag([$x, $y], [$x + $away * $h * 0.25, $base + 20], $h * 0.10, 4);
		$d .= pts(array_merge($down, [[$x + $away * $h * 2.2, $base + 20], [$x + $away * $h * 2.2, $y - 40], [$x, $y - 40]]), true);
	}
	return '<path d="' . $d . '" fill="' . $color . '" opacity="' . $opacity . '"/>';
}
/** Snow on the summits: everything of the range above a ragged snow line, lighter. */
function snow(array $silhouette, float $snowline, string $color, float $opacity, string $clipId): string
{
	$band = [];
	$x0 = $silhouette[0][0];
	$x1 = end($silhouette)[0];
	for ($x = $x0; $x <= $x1; $x += 14) {
		$band[] = [$x, $snowline + rnd(-26, 26)];
	}
	return '<g clip-path="url(#' . $clipId . ')"><path d="M' . f($x0) . ' -10L' . substr(pts($band), 1) . 'L' . f($x1) . ' -10Z" fill="' . $color . '" opacity="' . $opacity . '"/></g>';
}
/** Moonlight on edges that turn toward the moon: a thin glowing line. */
function rim(array $p, string $color, float $width, float $opacity, float $minSlope = 0.15): string
{
	$runs = '';
	$keep = [];
	for ($i = 1, $n = count($p); $i < $n; $i++) {
		$dx = $p[$i][0] - $p[$i - 1][0];
		$dy = $p[$i][1] - $p[$i - 1][1];
		$toward = $p[$i][0] < MOON_X ? -$dy / max(0.001, $dx) : $dy / max(0.001, $dx);
		if ($toward > $minSlope) {
			if (!$keep) {
				$keep[] = $p[$i - 1];
			}
			$keep[] = $p[$i];
		} elseif ($keep) {
			$runs .= '<path d="' . pts($keep) . '"/>';
			$keep = [];
		}
	}
	if ($keep) {
		$runs .= '<path d="' . pts($keep) . '"/>';
	}
	return '<g fill="none" stroke="' . $color . '" stroke-width="' . $width . '" stroke-linejoin="round" stroke-linecap="round" opacity="' . $opacity . '" filter="url(#softglow)">' . $runs . '</g>';
}
/** A pine: tiers of drooping, jagged branches; path data. */
function pine(float $x, float $y, float $h, float $lean = 0.0): string
{
	$w = $h * rnd(0.30, 0.40);
	$tiers = max(4, (int)round($h / 24)) + mt_rand(0, 2);
	$d = 'M' . f($x - $w * 0.05) . ' ' . f($y) . 'V' . f($y - $h * 0.14) . 'H' . f($x + $w * 0.05) . 'V' . f($y) . 'Z';
	for ($t = 0; $t < $tiers; $t++) {
		$k = $t / $tiers;
		$base = $y - $h * 0.08 - $h * 0.86 * $k;
		$top = $y - $h * 0.08 - $h * 0.92 * min(1.0, ($t + 1.7) / ($tiers + 0.7));
		$half = $w * 0.5 * (1 - $k * 0.92) * rnd(0.85, 1.12);
		$cx = $x + $lean * $h * $k;
		$tx = $x + $lean * $h * min(1.0, ($t + 1.7) / ($tiers + 0.7));
		$d .= 'M' . f($cx - $half) . ' ' . f($base + rnd(0, 3)) . 'L' . f($cx - $half * 0.42) . ' ' . f($base - ($base - $top) * 0.28)
			. 'L' . f($cx - $half * 0.6) . ' ' . f($base - ($base - $top) * 0.24) . 'L' . f($tx) . ' ' . f($top)
			. 'L' . f($cx + $half * 0.6) . ' ' . f($base - ($base - $top) * 0.24) . 'L' . f($cx + $half * 0.42) . ' ' . f($base - ($base - $top) * 0.28)
			. 'L' . f($cx + $half) . ' ' . f($base + rnd(0, 3)) . 'Z';
	}
	return $d;
}
/** Pines along a line of ground, tall ones first; one path's data. */
function forest(array $ground, float $minH, float $maxH, int $count, array $gaps = [], float $sink = 6): string
{
	$x0 = $ground[0][0];
	$x1 = end($ground)[0];
	$trees = [];
	for ($i = 0; $i < $count; $i++) {
		$x = rnd($x0, $x1);
		foreach ($gaps as [$g0, $g1]) {
			if ($x > $g0 && $x < $g1) {
				continue 2;
			}
		}
		$trees[] = [$x, at($ground, $x) + rnd(2, $sink), rnd($minH, $maxH)];
	}
	usort($trees, static fn($a, $b) => $b[2] <=> $a[2]);
	$d = '';
	foreach ($trees as [$x, $y, $h]) {
		$d .= pine($x, $y, $h, rnd(-0.03, 0.03));
	}
	return $d;
}
/** Trees with moonlit edges: a light copy shifted toward the moon behind the dark ones. */
function litForest(string $d, string $dark, string $light, float $shift, float $lightOpacity): string
{
	return '<g><path d="' . $d . '" fill="' . $light . '" opacity="' . $lightOpacity . '" transform="translate(' . f($shift) . ' ' . f(-abs($shift) * 0.4) . ')"/><path d="' . $d . '" fill="' . $dark . '"/></g>';
}
/** Smooth unevenness along x (a few slow sine waves): small bumps that never zigzag. */
function wobble(float $x, array $waves): float
{
	$v = 0.0;
	foreach ($waves as [$freq, $phase, $amp]) {
		$v += sin($x * $freq + $phase) * $amp;
	}
	return $v;
}
/**
 * One natural mountain, drawn the way an illustrator would (owner, 2026-10-02, with a pencil sketch as the model: no
 * crooked zigzags): concave slopes, steep under the summit and easing out at the foot, a shoulder on one side, a main
 * ridge from the summit with side ridges branching off it, the face away from the moon in shade with fine strokes
 * down the slope, snow above the snow line (bluish in the shade), moonlight along the edge that faces the moon.
 * $c: body, shade, shadeOpacity, snow, snowLine (share of the height from the top), rim, hatch.
 * @return array{0: string, 1: list<array{0: float, 1: float}>} the SVG and the silhouette
 */
function mountain(string $id, float $sx, float $base, float $h, float $hwL, float $hwR, array $c): array
{
	$sy = $base - $h;
	$waves = [[rnd(0.006, 0.012), rnd(0, 6.28), $h * 0.012], [rnd(0.02, 0.035), rnd(0, 6.28), $h * 0.006], [rnd(0.05, 0.08), rnd(0, 6.28), $h * 0.0025]];
	$shoulderSide = rnd() < 0.5 ? -1 : 1;
	$shoulderT = rnd(0.32, 0.55);
	$shoulderH = $h * rnd(0.06, 0.14);
	$slope = static function (int $side, float $t) use ($sx, $sy, $h, $hwL, $hwR, $waves, $shoulderSide, $shoulderT, $shoulderH): array {
		$hw = $side < 0 ? $hwL : $hwR;
		$x = $sx + $side * $hw * $t;
		$f = static fn(float $u): float => 0.55 * pow($u, 0.78) + 0.45 * pow($u, 1.15);
		$y = $sy + $h * ($t < 0.06 ? $f(0.06) * pow($t / 0.06, 1.7) : $f($t));
		if ($side === $shoulderSide) {
			$y -= $shoulderH * exp(-pow(($t - $shoulderT) / 0.11, 2));
		}
		$y += $t > 0.02 ? wobble($x, $waves) * min(1.0, $t * 4) : 0.0;
		return [$x, min($sy + $h, $y)];
	};
	$left = [];
	$right = [];
	for ($i = 0; $i <= 44; $i++) {
		$t = $i / 44;
		$left[] = $slope(-1, $t);
		$right[] = $slope(1, $t);
	}
	$sil = array_merge(array_reverse($left), array_slice($right, 1));
	$path = pts($sil) . 'L' . f($sx + $hwR) . ' ' . f($base + 40) . 'L' . f($sx - $hwL) . ' ' . f($base + 40) . 'Z';
	$svg = '<clipPath id="m-' . $id . '"><path d="' . $path . '"/></clipPath>';
	$svg .= '<path d="' . $path . '" fill="' . $c['body'] . '"/>';

	// which side is in shade: the side away from the moon
	$away = $sx < MOON_X ? -1 : 1;
	$hwAway = $away < 0 ? $hwL : $hwR;
	$hwLit = $away < 0 ? $hwR : $hwL;
	// the main ridge: from the summit down, a little toward the shaded side, gently curving
	$spine = [];
	$footX = $sx + $away * $hwAway * rnd(0.10, 0.22);
	for ($i = 0; $i <= 24; $i++) {
		$t = $i / 24;
		$spine[] = [$sx + ($footX - $sx) * pow($t, 1.25) + wobble($sy + $t * 300, $waves) * 0.6, $sy + $h * $t];
	}
	$awaySlope = $away < 0 ? $left : $right;
	$shadow = array_merge($awaySlope, [[$sx + $away * $hwAway, $base + 40], [$footX, $base + 40]], array_reverse($spine));

	// snow above the snow line, running further down along the main ridge
	if ($c['snowLine'] > 0) {
		$snowY = $sy + $h * $c['snowLine'];
		$band = [];
		for ($x = $sx - $hwL; $x <= $sx + $hwR; $x += 7) {
			$near = exp(-pow(($x - $sx) / ($h * 0.16), 2));
			$gully = max(0.0, sin($x * 0.045 + $sx) * sin($x * 0.013 + $h));
			$band[] = [$x, $snowY + $h * (0.12 * $near + 0.10 * $gully * $gully) + rnd(-$h * 0.03, $h * 0.02)];
		}
		$svg .= '<g clip-path="url(#m-' . $id . ')"><path d="M' . f($sx - $hwL) . ' ' . f($sy - 20) . 'L' . substr(pts($band), 1) . 'L' . f($sx + $hwR) . ' ' . f($sy - 20) . 'Z" fill="' . $c['snow'] . '" filter="url(#snowsoft)"/></g>';
	}
	// the shaded face, strokes down it, side ridges
	$strokes = '';
	for ($k = 0; $k < (int)($hwAway / 9); $k++) {
		$t = rnd(0.04, 0.95);
		$p = $spine[(int)round($t * 24)];
		$len = rnd(0.15, 0.55) * $hwAway;
		$ang = atan2($h, $hwAway) * rnd(0.85, 1.15);
		$strokes .= 'M' . f($p[0]) . ' ' . f($p[1]) . 'l' . f($away * cos($ang) * $len) . ' ' . f(sin($ang) * $len);
	}
	$spurs = '';
	foreach ([rnd(0.25, 0.42), rnd(0.5, 0.7)] as $t) {
		$p = $spine[(int)round($t * 24)];
		$end = [$sx + $away * $hwAway * rnd(0.45, 0.85), $p[1] + ($base - $p[1]) * rnd(0.55, 0.9)];
		$spurs .= 'M' . f($p[0]) . ' ' . f($p[1]) . 'Q' . f(($p[0] + $end[0]) / 2 + rnd(-10, 10)) . ' ' . f(($p[1] + $end[1]) / 2 - rnd(4, 16)) . ' ' . f($end[0]) . ' ' . f($end[1]);
	}
	$litStrokes = '';
	for ($k = 0; $k < (int)($hwLit / 28); $k++) {
		$t = rnd(0.08, 0.7);
		$p = $spine[(int)round($t * 24)];
		$len = rnd(0.12, 0.35) * $hwLit;
		$ang = atan2($h, $hwLit) * rnd(0.85, 1.1);
		$litStrokes .= 'M' . f($p[0] - $away * 6) . ' ' . f($p[1] + 4) . 'l' . f(-$away * cos($ang) * $len) . ' ' . f(sin($ang) * $len);
	}
	$svg .= '<g clip-path="url(#m-' . $id . ')">'
		. '<path d="' . pts($shadow, true) . '" fill="' . $c['shade'] . '" opacity="' . $c['shadeOpacity'] . '"/>'
		. '<path d="' . $strokes . '" stroke="' . $c['hatch'] . '" stroke-width="1.2" fill="none" opacity=".45" stroke-linecap="round"/>'
		. '<path d="' . $litStrokes . '" stroke="' . $c['rim'] . '" stroke-width="1" fill="none" opacity=".16" stroke-linecap="round"/>'
		. '<path d="' . $spurs . '" stroke="' . $c['rim'] . '" stroke-width="1.4" fill="none" opacity=".28" stroke-linecap="round"/>'
		. '</g>';
	// moonlight on the edge toward the moon, strongest under the summit
	$litSlope = $away < 0 ? $right : $left;
	$svg .= '<path d="' . pts(array_slice($litSlope, 0, 16)) . '" fill="none" stroke="' . $c['rim'] . '" stroke-width="1.5" stroke-linecap="round" opacity=".38" filter="url(#softglow)"/>';
	return [$svg, $sil];
}
/** A soft fog bank: a gradient ellipse broken into wisps by noise (no hard edges). */
function fog(float $cx, float $cy, float $rx, float $ry, float $opacity): string
{
	return '<ellipse cx="' . f($cx) . '" cy="' . f($cy) . '" rx="' . f($rx) . '" ry="' . f($ry) . '" fill="url(#fogfill)" opacity="' . $opacity . '" filter="url(#wisp)"/>';
}

$defs = [];
$body = [];

// ---- paints and filters -------------------------------------------------------------------------------------------
$defs[] = '<filter id="softglow" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="1.4" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>';
$defs[] = '<filter id="lightglow" x="-400%" y="-400%" width="900%" height="900%"><feGaussianBlur stdDeviation="4" result="b"/><feGaussianBlur in="SourceGraphic" stdDeviation="13" result="c"/><feMerge><feMergeNode in="c"/><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>';
$defs[] = '<filter id="blur2" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="2"/></filter>';
$defs[] = '<filter id="blur8" x="-30%" y="-80%" width="160%" height="260%"><feGaussianBlur stdDeviation="8"/></filter>';
$defs[] = '<filter id="wisp" x="-15%" y="-60%" width="130%" height="220%"><feTurbulence type="fractalNoise" baseFrequency=".006 .03" numOctaves="4" seed="' . ($seed % 89 + 3) . '" result="n"/>'
	. '<feDisplacementMap in="SourceGraphic" in2="n" scale="60" xChannelSelector="R" yChannelSelector="G" result="d"/>'
	. '<feColorMatrix in="n" type="matrix" values="0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  0 0 0 1.9 -.55" result="a"/>'
	. '<feComposite in="d" in2="a" operator="in" result="c"/><feGaussianBlur in="c" stdDeviation="4"/></filter>';
$defs[] = '<radialGradient id="fogfill"><stop offset="0" stop-color="#b9c0ff" stop-opacity=".9"/><stop offset=".55" stop-color="#9aa2ee" stop-opacity=".45"/><stop offset="1" stop-color="#9aa2ee" stop-opacity="0"/></radialGradient>';
$defs[] = '<linearGradient id="g-far3" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#4c529e"/><stop offset="1" stop-color="#363b82"/></linearGradient>';
$defs[] = '<linearGradient id="g-far2" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#383f88"/><stop offset="1" stop-color="#272c69"/></linearGradient>';
$defs[] = '<linearGradient id="g-far1" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#262d6c"/><stop offset="1" stop-color="#1b1f56"/></linearGradient>';
$defs[] = '<linearGradient id="g-hill" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1c2257"/><stop offset="1" stop-color="#121640"/></linearGradient>';
$defs[] = '<linearGradient id="g-near" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#101639"/><stop offset="1" stop-color="#0a0d29"/></linearGradient>';
$defs[] = '<linearGradient id="g-fg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#090b25"/><stop offset="1" stop-color="#04051a"/></linearGradient>';
$defs[] = '<linearGradient id="g-cliff" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#0f1236"/><stop offset=".5" stop-color="#171b48"/><stop offset=".86" stop-color="#232a66"/><stop offset="1" stop-color="#2c3477"/></linearGradient>';
$defs[] = '<linearGradient id="g-cliffshade" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#0a0c28" stop-opacity="0"/><stop offset="1" stop-color="#0a0c28" stop-opacity=".85"/></linearGradient>';
$defs[] = '<linearGradient id="g-water" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2b3176"/><stop offset=".3" stop-color="#1b2055"/><stop offset="1" stop-color="#0b0e2e"/></linearGradient>';
$defs[] = '<linearGradient id="g-mirror" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#232966" stop-opacity=".85"/><stop offset="1" stop-color="#232966" stop-opacity="0"/></linearGradient>';
$defs[] = '<linearGradient id="g-fall" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#d6deff" stop-opacity=".95"/><stop offset=".7" stop-color="#9fb0f2" stop-opacity=".7"/><stop offset="1" stop-color="#e6ecff" stop-opacity=".95"/></linearGradient>';
$defs[] = '<linearGradient id="g-roof" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#151a45"/><stop offset=".6" stop-color="#1c2357"/><stop offset="1" stop-color="#3a4590"/></linearGradient>';
$defs[] = '<linearGradient id="g-wall" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#11153b"/><stop offset=".7" stop-color="#181d4b"/><stop offset="1" stop-color="#2a3274"/></linearGradient>';
$defs[] = '<radialGradient id="warm"><stop offset="0" stop-color="#ffe7a8"/><stop offset=".35" stop-color="#ffc062" stop-opacity=".7"/><stop offset="1" stop-color="#ff8a2a" stop-opacity="0"/></radialGradient>';
$defs[] = '<radialGradient id="fly"><stop offset="0" stop-color="#f4ffc2"/><stop offset=".3" stop-color="#d8ff7a" stop-opacity=".65"/><stop offset="1" stop-color="#b6ff5a" stop-opacity="0"/></radialGradient>';
$defs[] = '<filter id="snowsoft" x="-5%" y="-5%" width="110%" height="110%"><feGaussianBlur stdDeviation="1.1"/></filter>';
$defs[] = '<linearGradient id="snow3" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#bcc3ec" stop-opacity=".88"/><stop offset=".6" stop-color="#9aa2db" stop-opacity=".7"/><stop offset="1" stop-color="#7c84c6" stop-opacity=".45"/></linearGradient>';
$defs[] = '<linearGradient id="snow2" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#a3abe2" stop-opacity=".85"/><stop offset=".6" stop-color="#838bcc" stop-opacity=".66"/><stop offset="1" stop-color="#6971b4" stop-opacity=".42"/></linearGradient>';
$defs[] = '<linearGradient id="snow1" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#8a92d0" stop-opacity=".8"/><stop offset="1" stop-color="#5c64a8" stop-opacity=".4"/></linearGradient>';
$defs[] = '<radialGradient id="moonair"><stop offset="0" stop-color="#9aa6ff" stop-opacity=".26"/><stop offset=".55" stop-color="#7f86e6" stop-opacity=".09"/><stop offset="1" stop-color="#7f86e6" stop-opacity="0"/></radialGradient>';

// ---- 1. three mountain ranges, farthest first -------------------------------------------------------------------------
$body[] = '<ellipse cx="' . (MOON_X - 300) . '" cy="' . (MOON_Y + 720) . '" rx="1500" ry="460" fill="url(#moonair)"/>';
// each range: separate mountains (taller ones behind), farther ranges paler and bluer, haze at each range's foot
$ranges = [];
foreach ([
	// id, base, mountains [x, height, left half width, right half width], colours (body, shade, snow, rim, strokes), snow line
	['far3', 910, [
		[1600, 440, 470, 560], [1400, 330, 300, 260], [1840, 320, 260, 380],
		[780, 380, 430, 400], [600, 290, 280, 220], [980, 270, 240, 300],
		[2420, 400, 420, 460], [2230, 300, 260, 240],
		[260, 310, 360, 340], [1180, 250, 330, 330]],
		['body' => 'url(#g-far3)', 'shade' => '#2b2f72', 'shadeOpacity' => .55, 'snow' => 'url(#snow3)', 'rim' => '#e6eaff', 'hatch' => '#24286a'], .30],
	['far2', 985, [
		[1360, 320, 380, 330], [1200, 240, 240, 220],
		[2160, 310, 340, 360], [2000, 230, 220, 240],
		[560, 280, 340, 300], [380, 210, 230, 220],
		[120, 230, 300, 280], [960, 220, 300, 300], [1760, 240, 300, 280], [2540, 230, 300, 280]],
		['body' => 'url(#g-far2)', 'shade' => '#1d215c', 'shadeOpacity' => .6, 'snow' => 'url(#snow2)', 'rim' => '#ccd3fa', 'hatch' => '#181c50'], .24],
	['far1', 1066, [[1260, 200, 320, 280], [2080, 190, 300, 320], [460, 180, 280, 260], [80, 150, 240, 230], [880, 140, 260, 250], [1660, 160, 270, 260], [2480, 160, 260, 270]],
		['body' => 'url(#g-far1)', 'shade' => '#131744', 'shadeOpacity' => .6, 'snow' => 'url(#snow1)', 'rim' => '#b1baf0', 'hatch' => '#10133d'], .16],] as [$id, $base, $list, $colors, $snowLine]) {
	foreach ($list as $n => [$x, $h, $hwL, $hwR]) {
		[$svg, $sil] = mountain($id . '-' . $n, $x, $base, $h, $hwL, $hwR, $colors + ['snowLine' => $h > 220 ? $snowLine : 0]);
		$body[] = $svg;
		$ranges[$id][] = $sil;
	}
	$body[] = fog(W / 2, $base - 14, W * 0.62, 70, .3);
}

// ---- 2. the far shore and the lake ------------------------------------------------------------------------------------
$shore = jag([-40, WATER - 30], [W + 40, WATER - 34], 16, 9);
$body[] = fill($shore, WATER + 4, 'url(#g-hill)');
$body[] = litForest(forest($shore, 14, 34, 560, [], 3), '#161b4c', '#5d68b8', 1.5, .5);
$body[] = '<rect x="0" y="' . WATER . '" width="' . W . '" height="' . (H - WATER) . '" fill="url(#g-water)"/>';
// the nearest range mirrored in the still water, fading toward us
$mirrors = '';
foreach ($ranges['far1'] as $sil) {
	$m = array_map(static fn($q) => [$q[0], 2 * WATER - $q[1] + 26], $sil);
	$mirrors .= 'M' . f($m[0][0]) . ' ' . WATER . 'L' . substr(pts($m), 1) . 'L' . f(end($m)[0]) . ' ' . WATER . 'Z';
}
$body[] = '<path d="' . $mirrors . '" fill="url(#g-mirror)" opacity=".5" filter="url(#blur2)"/>';
$mirror = array_map(static fn($q) => [$q[0], 2 * WATER - $q[1]], $shore);
$body[] = '<path d="M' . f($mirror[0][0]) . ' ' . WATER . 'L' . substr(pts($mirror), 1) . 'L' . f(end($mirror)[0]) . ' ' . WATER . 'Z" fill="url(#g-mirror)" filter="url(#blur2)"/>';
$glitter = '';
for ($y = WATER + 3; $y < 1330; $y += rnd(3.2, 6.5)) {
	$t = ($y - WATER) / 260;
	$n = mt_rand(1, 3);
	for ($k = 0; $k < $n; $k++) {
		$w = (8 + 70 * $t) * rnd(0.25, 1.0);
		$glitter .= '<rect x="' . f(MOON_X - $w / 2 + rnd(-46, 46) * $t) . '" y="' . f($y) . '" width="' . f($w) . '" height="' . f(1.1 + 1.2 * $t) . '" rx="1"/>';
	}
}
$body[] = '<ellipse cx="' . MOON_X . '" cy="' . (WATER + 90) . '" rx="170" ry="110" fill="#a9b6ff" opacity=".14" filter="url(#blur8)"/>';
$body[] = '<g fill="#f1f4ff" opacity=".85" filter="url(#softglow)">' . $glitter . '</g>';
$rip = '';
for ($i = 0; $i < 120; $i++) {
	$rip .= '<rect x="' . f(rnd(560, W)) . '" y="' . f(rnd(WATER + 10, 1300)) . '" width="' . f(rnd(18, 110)) . '" height="1" rx=".5"/>';
}
$body[] = '<g fill="#7480d2" opacity=".32">' . $rip . '</g>';
$body[] = fog(1500, WATER - 6, 1100, 34, .45);

// ---- 3. the watchtower on the right shore, beside the moon's reflection --------------------------------------------
$tx = 2420;
$ty = at($shore, $tx) + 6;
$tw = 'M' . f($tx - 24) . ' ' . f($ty) . 'L' . f($tx - 18) . ' ' . f($ty - 140) . 'H' . f($tx + 18) . 'L' . f($tx + 24) . ' ' . f($ty) . 'Z'
	. 'M' . f($tx - 28) . ' ' . f($ty - 140) . 'H' . f($tx + 28) . 'V' . f($ty - 152) . 'H' . f($tx - 28) . 'Z';
for ($x = $tx - 28; $x < $tx + 28; $x += 9) {
	$tw .= 'M' . f($x) . ' ' . f($ty - 152) . 'h5v-7h-5Z';
}
$tw .= 'M' . f($tx - 30) . ' ' . f($ty - 159) . 'L' . f($tx) . ' ' . f($ty - 214) . 'L' . f($tx + 30) . ' ' . f($ty - 159) . 'Z';
$body[] = '<path d="' . $tw . '" fill="url(#g-wall)"/>';
$body[] = '<path d="M' . f($tx - 18) . ' ' . f($ty - 140) . 'L' . f($tx - 24) . ' ' . f($ty) . 'M' . f($tx) . ' ' . f($ty - 214) . 'L' . f($tx - 30) . ' ' . f($ty - 159) . '" stroke="#b9c2ff" stroke-width="2" fill="none" opacity=".6" filter="url(#softglow)"/>';
$body[] = '<rect x="' . f($tx - 4) . '" y="' . f($ty - 118) . '" width="8" height="14" rx="3" fill="#ffd27a" filter="url(#lightglow)"/>';
$body[] = '<rect x="' . f($tx - 4) . '" y="' . f(2 * WATER - $ty + 104) . '" width="8" height="18" rx="3" fill="#ffc062" opacity=".3" filter="url(#blur2)"/>';

// ---- 3b. something in the lake (launch kit chat, 2026-10-03, owner: "a mysterious monster in the lake ... not fully
// visible ... in the tibia theme", "dangerous and ominous ... make the water slightly affected by its movement", then
// "its face should not be outside the water, it's supposed to keep the players guessing what it is"). Only three dark,
// spined humps of its back break the surface, smaller toward the tail, the last one half lost in mist; how they join
// stays under the water. Ahead of them the water swells over something broad that never surfaces. The water answers:
// rings around each hump, foam where they rise and sink, a V-wake from the swell. It swims toward the near shore. Fixed
// shapes, no random numbers, so nothing else in the painting moves.
$wl = 1170;                                                     // the surface where it swims
$bow = 1946;                                                    // the front of the swell, over its unseen head
$defs[] = '<filter id="deepwater" x="-10%" y="-80%" width="120%" height="260%"><feGaussianBlur stdDeviation="3.2"/></filter>';
$defs[] = '<linearGradient id="g-hump" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1e245c"/><stop offset=".55" stop-color="#121640"/><stop offset="1" stop-color="#0a0d2c"/></linearGradient>';
$defs[] = '<linearGradient id="g-wake" gradientUnits="userSpaceOnUse" x1="' . $bow . '" y1="0" x2="1690" y2="0"><stop offset="0" stop-color="#c8d0ff" stop-opacity=".55"/><stop offset=".5" stop-color="#aab4f0" stop-opacity=".25"/><stop offset="1" stop-color="#aab4f0" stop-opacity="0"/></linearGradient>';
// a hump: a cubic arch from where it rises (rear, $a) to where it sinks (front, $b); returns its point at $u (0..1)
$arch = static function (float $a, float $b, float $h, float $u) use ($wl): array {
	$c = [[$a, $wl + 1], [$a + 0.3 * ($b - $a), $wl - 1.3 * $h], [$b - 0.36 * ($b - $a), $wl - 1.38 * $h], [$b, $wl + 1]];
	$v = 1 - $u;
	return [$v ** 3 * $c[0][0] + 3 * $v * $v * $u * $c[1][0] + 3 * $v * $u * $u * $c[2][0] + $u ** 3 * $c[3][0],
		$v ** 3 * $c[0][1] + 3 * $v * $v * $u * $c[1][1] + 3 * $v * $u * $u * $c[2][1] + $u ** 3 * $c[3][1]];
};
$backs = '';
$blades = '';
$edges = '';
$ribs = '';
$rings = '';
$foam = '';
$trails = '';
foreach ([[1652, 1690, 5, [[.3, .5], [.55, 1], [.75, .5]]], [1724, 1790, 10, [[.3, 1], [.43, .45], [.56, 1], [.68, .45], [.8, .9]]],
	[1816, 1898, 15, [[.22, 1], [.33, .45], [.44, 1.15], [.54, .5], [.64, 1.1], [.73, .45], [.82, .85]]]] as [$a, $b, $h, $at]) {
	$w = $b - $a;
	$back = [];
	for ($u = 0; $u <= 1.0001; $u += 0.05) {
		$back[] = $arch($a, $b, $h, $u);
	}
	$backs .= pts($back, true);
	// its moonlit front slope
	$edges .= pts(array_slice($back, 9, 6));
	// thorns swept back, big ones with small ones between, the tallest near its middle
	foreach ($at as [$u, $size]) {
		[$px, $py] = $arch($a, $b, $h, $u);
		$hs = (0.5 + 0.5 * sin(M_PI * $u)) * $h * $size;
		$bw = 0.2 * $hs + 0.8;
		[$tx, $ty] = [$px - 0.45 * $hs, $py - $hs];
		$front = 'M' . f($px + $bw) . ' ' . f($py + 2) . 'Q' . f($px + 0.05 * $hs) . ' ' . f($py - 0.5 * $hs) . ' ' . f($tx) . ' ' . f($ty);
		$blades .= $front . 'Q' . f($px - $bw - 0.18 * $hs) . ' ' . f($py - 0.4 * $hs) . ' ' . f($px - $bw) . ' ' . f($py + 2) . 'Z';
		$edges .= $front;
	}
	// faint bands across the hump, like the segments of a coil
	foreach ([0.3, 0.5, 0.7] as $u) {
		[$px, $py] = $arch($a, $b, $h, $u);
		$ribs .= 'M' . f($px) . ' ' . f($py + 2) . 'Q' . f($px + 2.5) . ' ' . f(($py + $wl) / 2) . ' ' . f($px + 1) . ' ' . f($wl);
	}
	// rings spreading round it, foam where it sinks, trails where it rises
	$cx = ($a + $b) / 2;
	$rings .= '<path d="M' . f($b + 3) . ' ' . f($wl + 3) . 'q' . f(6 + $h * 0.4) . ' 1 ' . f(9 + $h * 0.6) . ' ' . f(3 + $h * 0.15) . '" opacity=".3"/>'
		. '<path d="M' . f($cx - 0.3 * $w) . ' ' . f($wl + 5 + $h * 0.2) . 'h' . f(0.5 * $w) . '" opacity=".16"/>';
	$foam .= 'M' . f($b - 4) . ' ' . f($wl + 1) . 'q4 -1.5 8 0.5q2 1 4 0.5';
	$trails .= 'M' . f($a + 2) . ' ' . f($wl + 1) . 'l' . f(-12 - $h) . ' -1.5M' . f($a + 2) . ' ' . f($wl + 3) . 'l' . f(-14 - $h) . ' ' . f(2 + 0.2 * $h);
}
// the V-wake from the swell: two long, broken crests, and a shorter pair inside them
$arm = static function (float $sx, float $sy, float $ex, float $ey, float $wave): string {
	$p = [];
	for ($s = 0; $s <= 1.0001; $s += 0.05) {
		$p[] = [$sx + ($ex - $sx) * $s, $sy + ($ey - $sy) * $s ** 0.85 + $wave * sin($s * 19)];
	}
	return pts($p);
};
// drawing, from the deep up: its body under the water, the swell and the wake, the rings, the reflection, the humps
// with moonlight on their edges, foam, then the mist
$body[] = '<ellipse cx="1800" cy="' . ($wl + 10) . '" rx="190" ry="11" fill="#070a26" opacity=".2" filter="url(#blur8)"/>'
	. '<path d="M1640 ' . ($wl + 5) . 'Q1760 ' . ($wl + 12) . ' 1900 ' . ($wl + 5) . 'Q1930 ' . ($wl + 2) . ' 1946 ' . ($wl + 6) . 'Q1930 ' . ($wl + 13) . ' 1900 ' . ($wl + 12) . 'Q1760 ' . ($wl + 18) . ' 1640 ' . ($wl + 6) . 'Z" fill="#070a26" opacity=".4" filter="url(#deepwater)"/>';
$body[] = '<ellipse cx="1926" cy="' . ($wl + 7) . '" rx="26" ry="6" fill="#070a26" opacity=".45" filter="url(#deepwater)"/>'
	. '<ellipse cx="1928" cy="' . $wl . '" rx="24" ry="3" fill="#3a4290" opacity=".45" filter="url(#blur2)"/>'
	. '<path d="M1912 ' . ($wl + 0.5) . 'C1920 ' . ($wl - 4) . ' 1938 ' . ($wl - 4) . ' ' . $bow . ' ' . ($wl + 1) . 'c2 1.5 1 3.5 -2 4.5" fill="none" stroke="#c3cbff" stroke-width="1.1" stroke-linecap="round" opacity=".3"/>';
$body[] = '<g fill="none" stroke="url(#g-wake)" stroke-width="1.15" stroke-linecap="round">'
	. '<path d="' . $arm(1930, $wl + 7, 1716, $wl + 44, 1.1) . '" stroke-dasharray="44 9 40 12 34 14 20 18"/>'
	. '<path d="' . $arm(1904, $wl + 8, 1780, $wl + 25, 0.8) . '" stroke-dasharray="30 10 26 14" opacity=".55"/></g>';
$body[] = '<g fill="none" stroke="#aab4f0" stroke-width="1">' . $rings . '</g>';
$body[] = '<g transform="translate(0 ' . (2 * $wl + 2) . ') scale(1 -1)" opacity=".28" filter="url(#blur2)" fill="#080b28"><path d="' . $backs . $blades . '"/></g>';
$body[] = '<path d="' . $backs . '" fill="url(#g-hump)"/><path d="' . $blades . '" fill="#0c0f31"/>'
	. '<path d="' . $ribs . '" fill="none" stroke="#070a26" stroke-width="1" opacity=".45"/>';
$body[] = '<path d="' . $edges . '" fill="none" stroke="#c3cbff" stroke-width="1" stroke-linecap="round" stroke-linejoin="round" opacity=".34" filter="url(#softglow)"/>';
$body[] = '<path d="' . $foam . '" fill="none" stroke="#dfe4ff" stroke-width="1.1" stroke-linecap="round" opacity=".36"/>'
	. '<path d="' . $trails . '" fill="none" stroke="#aab4f0" stroke-width="1" stroke-linecap="round" opacity=".3"/>'
	. '<g fill="none" stroke="#dfe4ff" stroke-width=".8" opacity=".4"><circle cx="1814" cy="' . ($wl + 4) . '" r="1"/><circle cx="1808" cy="' . ($wl + 2) . '" r=".7"/><circle cx="1956" cy="' . ($wl + 3) . '" r=".8"/></g>';
$body[] = '<ellipse cx="1670" cy="' . ($wl + 1) . '" rx="90" ry="14" fill="url(#fogfill)" opacity=".18" filter="url(#blur8)"/>'
	. fog(1672, $wl - 6, 130, 18, .5) . fog(1790, $wl + 2, 170, 8, .22);

// ---- 4. the cliff and its castle (left third) ----------------------------------------------------------------------
$crown = jag([-60, 600], [430, 560], 10, 4);
$face = jag([430, 560], [520, 900], 26, 5);
$foot = jag([520, 900], [700, WATER + 4], 18, 4);
$cliff = array_merge([[-60, 1300]], $crown, array_slice($face, 1), array_slice($foot, 1), [[700, 1300]]);
$cliffD = pts($cliff, true);
$defs[] = '<clipPath id="cliffclip"><path d="' . $cliffD . '"/></clipPath>';
$body[] = '<path d="' . $cliffD . '" fill="url(#g-cliff)"/>';
// rock strata: long vertical cracks (dark) with a moonlit lip on their right, then the cliff darkens toward its foot
$cracks = '';
$lips = '';
for ($i = 0; $i < 48; $i++) {
	$x = rnd(-40, 690);
	$y0 = rnd(570, 990);
	$len = rnd(70, 230);
	$bend = rnd(-9, 9);
	$cracks .= 'M' . f($x) . ' ' . f($y0) . 'q' . f($bend) . ' ' . f($len / 2) . ' ' . f(rnd(-6, 6)) . ' ' . f($len);
	$lips .= 'M' . f($x + 2.4) . ' ' . f($y0 + 6) . 'q' . f($bend) . ' ' . f($len * 0.4) . ' ' . f(rnd(-5, 5)) . ' ' . f($len * 0.75);
}
$body[] = '<g clip-path="url(#cliffclip)"><path d="' . $cracks . '" stroke="#080a24" stroke-width="2.4" fill="none" opacity=".6" stroke-linecap="round"/>'
	. '<path d="' . $lips . '" stroke="#5560b4" stroke-width="1.2" fill="none" opacity=".3" stroke-linecap="round"/>'
	. '<rect x="-60" y="760" width="780" height="560" fill="url(#g-cliffshade)"/></g>';
$body[] = '<path d="' . pts(array_merge(array_slice($crown, -3), array_slice($face, 1), array_slice($foot, 1))) . '" fill="none" stroke="#c6ceff" stroke-width="2.4" opacity=".6" filter="url(#softglow)"/>';

// the castle on the crown. Launch kit chat, 2026-10-03 (owner: the corner turret was "hanging off" past the wall's
// end over the cliff, and "a bit more detail"): the corner turret now stands on the wall's end, with the lit gate the
// lantern path starts from at its foot; stones and a plinth into the rock on the wall, arrow slits, round shading and
// corbels on the towers, courses and gilded finials on the roofs, braziers on the wall walk. The new details draw from
// their own small generator ($cr); the painting's generator still gives the tower windows the same 8 numbers as before,
// so every tree, star and firefly after the castle stays where it was.
$cs = ($seed * 7919 + 17) % 2147483648;
$cr = static function (float $a = 0.0, float $b = 1.0) use (&$cs): float {
	$cs = ($cs * 1103515245 + 12345) % 2147483648;
	return $a + ($b - $a) * ($cs / 2147483648);
};
// one horizontal gradient over the whole castle (it was one path's bounding box), so the wall and the towers match
$defs[] = '<linearGradient id="g-castle" gradientUnits="userSpaceOnUse" x1="-40" y1="0" x2="459" y2="0"><stop offset="0" stop-color="#11153b"/><stop offset=".7" stop-color="#181d4b"/><stop offset="1" stop-color="#2a3274"/></linearGradient>';
// a tower's roundness: shade on the side away from the moon, a soft light toward it
$defs[] = '<linearGradient id="g-round" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#05071c" stop-opacity=".55"/><stop offset=".45" stop-color="#05071c" stop-opacity="0"/><stop offset=".84" stop-color="#97a2ee" stop-opacity=".15"/><stop offset="1" stop-color="#05071c" stop-opacity=".1"/></linearGradient>';
$wallTop = 518;
$castle = '';
$roofs = '';
$win = '';
$rims = '';
$dark = '';     // arrow slits, corbels
$shade = '';    // the towers' round shading
$courses = '';  // lines across the roofs
$finials = '';
$wall = 'M-40 ' . f(at($crown, -40) + 6) . 'V' . $wallTop . 'H430V' . f(at($crown, 430) + 6);
foreach (array_reverse($crown) as [$x, $y]) {
	$wall .= 'L' . f($x) . ' ' . f($y + 6);
}
$wall .= 'Z';
$defs[] = '<clipPath id="wallclip"><path d="' . $wall . '"/></clipPath>';
for ($x = -40; $x < 430; $x += 15) {
	$castle .= 'M' . $x . ' ' . $wallTop . 'h9v-9h-9Z';
}
$rims .= '<path d="M430 ' . $wallTop . 'V' . f(at($crown, 430) + 6) . '"/>';
// the wall's stones: courses with staggered joints; and a darker plinth where it grows out of the rock
$stones = '';
for ($row = 0, $y = $wallTop + 10; $y < 600; $row++, $y += 11) {
	$stones .= 'M-40 ' . $y . 'H430';
	for ($x = -40 + ($row % 2) * 10; $x < 430; $x += 17 + (int)$cr(0, 7)) {
		$stones .= 'M' . $x . ' ' . ($y - 11) . 'V' . $y;
	}
}
$plinthTop = [];
$plinthFoot = [];
foreach ($crown as [$x, $y]) {
	if ($x >= -40 && $x <= 430) {
		$plinthTop[] = [$x, $y - 10];
		$plinthFoot[] = [$x, $y + 6];
	}
}
$plinth = pts(array_merge($plinthTop, [[430, at($crown, 430) - 10], [430, at($crown, 430) + 6]], array_reverse($plinthFoot)), true);
// the great hall
$castle .= 'M150 ' . $wallTop . 'V430H330V' . $wallTop . 'Z';
$roofs .= 'M140 432L240 352L340 432Z';
foreach ([0.45, 0.72] as $t) {
	$courses .= 'M' . f(240 - 100 * $t) . ' ' . f(352 + 80 * $t) . 'H' . f(240 + 100 * $t);
}
foreach ([[180, 470], [222, 470], [264, 470], [306, 470]] as [$x, $y]) {
	$win .= '<rect x="' . $x . '" y="' . $y . '" width="7" height="16" rx="3.5"/>';
}
// the towers [x, width, top, roof height]; the corner turret (last) stands on the wall's end, flush with its edge
foreach ([[20, 46, 400, 70], [110, 40, 430, 60], [372, 52, 372, 78], [417, 26, 476, 48]] as $n => [$x, $w, $top, $rh]) {
	$foot = $wallTop + 30;
	$apex = $top - 3 - $rh;
	$castle .= 'M' . f($x - $w / 2) . ' ' . f($foot) . 'V' . f($top) . 'H' . f($x + $w / 2) . 'V' . f($foot) . 'Z';
	$castle .= 'M' . f($x - $w / 2 - 3) . ' ' . f($top + 6) . 'V' . f($top - 4) . 'H' . f($x + $w / 2 + 3) . 'V' . f($top + 6) . 'Z';
	$roofs .= 'M' . f($x - $w / 2 - 6) . ' ' . f($top - 3) . 'L' . f($x) . ' ' . f($apex) . 'L' . f($x + $w / 2 + 6) . ' ' . f($top - 3) . 'Z';
	$rims .= '<path d="M' . f($x + $w / 2) . ' ' . f($wallTop + 20) . 'V' . f($top) . 'M' . f($x) . ' ' . f($apex) . 'L' . f($x + $w / 2 + 6) . ' ' . f($top - 3) . '"/>';
	$shade .= '<rect x="' . f($x - $w / 2) . '" y="' . f($top + 6) . '" width="' . f($w) . '" height="' . f($foot - $top - 6) . '"/>';
	for ($cx = $x - $w / 2 - 1; $cx < $x + $w / 2 - 1; $cx += 6) {
		$dark .= 'M' . f($cx) . ' ' . f($top + 6) . 'h3v5h-3Z';
	}
	foreach ([0.4, 0.66, 0.86] as $t) {
		$half = ($w / 2 + 6) * $t;
		$courses .= 'M' . f($x - $half) . ' ' . f($apex + $rh * $t) . 'H' . f($x + $half);
	}
	if ($n === 1 || $n === 3) { // the towers without a pennant: a gilded spike with a ball
		$finials .= '<path d="M' . f($x) . ' ' . f($apex) . 'V' . f($apex - 9) . '"/><circle cx="' . f($x) . '" cy="' . f($apex - 10.5) . '" r="1.8" stroke="none" fill="#e6c36a"/>';
	}
	for ($yy = $top + 26; $yy < $wallTop - 10; $yy += 46) {
		if (rnd() < 0.8) {
			$win .= '<rect x="' . f($x - 3) . '" y="' . f($yy) . '" width="6" height="12" rx="3"/>';
		}
	}
	if ($n < 3) { // an arrow slit low on the big towers
		$dark .= 'M' . f($x - 1) . ' ' . f($wallTop + 6) . 'h2v14h-2Z';
	}
}
// arrow slits in the curtain wall between the towers
foreach ([56, 74, 140, 339] as $x) {
	$dark .= 'M' . $x . ' ' . ($wallTop + 12) . 'h2v13h-2Z';
}
// the keep
$kx = 250;
$castle .= 'M' . ($kx - 34) . ' 440V280H' . ($kx + 34) . 'V440Z M' . ($kx - 40) . ' 286V272H' . ($kx + 40) . 'V286Z';
for ($x = $kx - 40; $x < $kx + 40; $x += 11) {
	$castle .= 'M' . $x . ' 272h6v-8h-6Z';
}
for ($x = $kx - 38; $x < $kx + 38; $x += 7) {
	$dark .= 'M' . $x . ' 286h3v5h-3Z';
}
$castle .= 'M' . ($kx - 18) . ' 264V200H' . ($kx + 18) . 'V264Z';
$roofs .= 'M' . ($kx - 24) . ' 202L' . $kx . ' 112L' . ($kx + 24) . ' 202Z';
foreach ([0.42, 0.7] as $t) {
	$courses .= 'M' . f($kx - 24 * $t) . ' ' . f(112 + 90 * $t) . 'H' . f($kx + 24 * $t);
}
$castle .= 'M' . ($kx - 1.5) . ' 114V46h3V114Z'; // the flag pole on the spire
$rims .= '<path d="M' . ($kx + 34) . ' 430V280M' . ($kx + 18) . ' 262V200M' . $kx . ' 112L' . ($kx + 24) . ' 202"/>';
$shade .= '<rect x="' . ($kx - 34) . '" y="292" width="68" height="138"/><rect x="' . ($kx - 18) . '" y="200" width="36" height="64"/>';
foreach ([[$kx - 4, 300], [$kx - 4, 352], [$kx - 4, 404], [$kx - 3, 222]] as [$x, $y]) {
	$win .= '<rect x="' . $x . '" y="' . $y . '" width="8" height="16" rx="4"/>';
}
$body[] = '<path d="' . $wall . '" fill="url(#g-castle)"/>';
$body[] = '<g clip-path="url(#wallclip)"><path d="' . $stones . '" stroke="#090c2a" stroke-width="1" fill="none" opacity=".55"/>'
	. '<path d="' . $plinth . '" fill="#070920" opacity=".45"/></g>';
$body[] = '<path d="' . $castle . '" fill="url(#g-castle)"/>';
$body[] = '<g fill="url(#g-round)">' . $shade . '</g>';
$body[] = '<path d="' . $roofs . '" fill="url(#g-roof)"/>';
$body[] = '<path d="' . $courses . '" stroke="#0b0f33" stroke-width="1.2" fill="none" opacity=".6"/>';
$body[] = '<path d="' . $dark . '" fill="#06081d"/>';
$body[] = '<g fill="none" stroke="#cfd5ff" stroke-width="2" opacity=".62" filter="url(#softglow)">' . $rims . '</g>';
$body[] = '<g stroke="#d9b45a" stroke-width="1.8" fill="none" stroke-linecap="round" filter="url(#softglow)">' . $finials . '</g>';
$body[] = '<ellipse cx="230" cy="420" rx="260" ry="110" fill="url(#warm)" opacity=".13"/>';
// the gate at the corner turret's foot, where the lantern path starts, and braziers on the wall walk
$win .= '<path d="M411 558V545a6 6 0 0 1 12 0V558Z"/>';
foreach ([64, 140, 338] as $x) {
	$win .= '<circle cx="' . $x . '" cy="' . ($wallTop - 12) . '" r="2.2"/>';
}
$body[] = '<ellipse cx="417" cy="560" rx="26" ry="9" fill="url(#warm)" opacity=".3"/>';
$body[] = '<g fill="#ffd27a" filter="url(#lightglow)">' . $win . '</g>';
$body[] = '<path d="M411 558V545a6 6 0 0 1 12 0V558" fill="none" stroke="#06081d" stroke-width="2"/>';
// LunarisOT's banner on the keep: navy, gold edged, waving toward the moon, our full moon on it (owner, 2026-10-02)
$fx = $kx + 1.5;
$flag = 'M' . $fx . ' 50C' . ($fx + 24) . ' 40 ' . ($fx + 44) . ' 60 ' . ($fx + 70) . ' 50C' . ($fx + 78) . ' 47 ' . ($fx + 84) . ' 46 ' . ($fx + 88) . ' 47'
	. 'L' . ($fx + 80) . ' 69L' . ($fx + 88) . ' 92C' . ($fx + 84) . ' 91 ' . ($fx + 78) . ' 92 ' . ($fx + 70) . ' 95C' . ($fx + 44) . ' 105 ' . ($fx + 24) . ' 85 ' . $fx . ' 95Z';
$body[] = '<path d="' . $flag . '" fill="#1d2c70" stroke="#d9b45a" stroke-width="2.4" stroke-linejoin="round"/>';
$body[] = '<path d="M' . ($fx + 8) . ' 56C' . ($fx + 26) . ' 49 ' . ($fx + 44) . ' 64 ' . ($fx + 64) . ' 57" stroke="#9fb0ff" stroke-width="1.4" fill="none" opacity=".45"/>';
$body[] = '<circle cx="' . ($fx + 38) . '" cy="72" r="13.5" fill="none" stroke="#d9b45a" stroke-width="1.6"/>';
$body[] = '<circle cx="' . ($fx + 38) . '" cy="72" r="10.5" fill="#f4ecd2" filter="url(#softglow)"/>';
$body[] = '<g fill="#b9b3a0" opacity=".75"><circle cx="' . ($fx + 34.5) . '" cy="68.5" r="3.2"/><circle cx="' . ($fx + 41) . '" cy="70" r="2.4"/><circle cx="' . ($fx + 36) . '" cy="76" r="2.6"/><circle cx="' . ($fx + 42) . '" cy="75.5" r="1.4"/></g>';
// pennants on two towers
$body[] = '<path d="M19 328V294h2V328Z M21 295l26 7l-26 7Z M371 292V258h2V292Z M373 259l26 7l-26 7Z" fill="#1d2c70" stroke="#d9b45a" stroke-width="1.2" stroke-linejoin="round"/>';
$crownTrees = forest(array_map(static fn($q) => [$q[0], $q[1] + 10], $crown), 34, 80, 24, [[200, 300]], 4);
$body[] = litForest($crownTrees, '#0e1236', '#4c57a8', 1.6, .6);
$body[] = fog(300, 760, 420, 60, .55);
$body[] = fog(520, 930, 300, 46, .42);

// the waterfall: a dark cleft, the falling water in many thin bright strands, a glow, foam and spray at its foot
$body[] = '<path d="M484 688C488 800 494 920 500 ' . WATER . 'H536C528 920 522 800 514 688Z" fill="#080a24" opacity=".75"/>';
$body[] = '<path d="M490 694C496 700 498 800 504 920S510 1020 512 ' . WATER . 'H526C522 1020 518 920 514 800S510 700 506 694Z" fill="url(#g-fall)" opacity=".3" filter="url(#blur2)"/>';
$strands = '';
for ($i = 0; $i < 34; $i++) {
	$x = rnd(494, 510);
	$y0 = rnd(694, 760);
	$strands .= '<path d="M' . f($x) . ' ' . f($y0) . 'C' . f($x + 2) . ' ' . f($y0 + 120) . ' ' . f($x + rnd(4, 10)) . ' ' . f(WATER - 140) . ' ' . f($x + rnd(6, 16)) . ' ' . f(WATER) . '" stroke-width="' . f(rnd(0.6, 1.6)) . '" opacity="' . number_format(rnd(0.25, 0.75), 2) . '"/>';
}
$body[] = '<g stroke="#b9c3ee" fill="none" stroke-linecap="round">' . $strands . '</g>';
$body[] = '<path d="M490 694C496 700 498 800 504 920S510 1020 512 ' . WATER . 'H526C522 1020 518 920 514 800S510 700 506 694Z" fill="#a9b5ec" opacity=".1" filter="url(#lightglow)"/>';
$body[] = fog(520, WATER - 10, 120, 44, .9);
$body[] = fog(540, WATER + 14, 170, 30, .6);

$ledge = jag([-60, 840], [470, 800], 14, 5);
$body[] = litForest(forest($ledge, 30, 70, 30), '#0f1338', '#4a54a3', 1.4, .55);
$footR = jag([-60, 990], [760, WATER - 4], 18, 6);
$body[] = litForest(forest($footR, 40, 120, 60, [[470, 560]]), '#0c1033', '#434d9d', 1.6, .5);

// ---- 5. the lantern path from the castle gate down to a boathouse ------------------------------------------------------
$body[] = '<path d="M410 560C452 610 380 660 444 724S412 830 470 900S560 1000 600 1060" fill="none" stroke="#252b68" stroke-width="5" opacity=".9"/>';
$lamps = '';
foreach ([[424, 590], [414, 664], [440, 726], [432, 806], [470, 902], [526, 980], [592, 1050]] as [$x, $y]) {
	$lamps .= '<circle cx="' . $x . '" cy="' . $y . '" r="3"/>';
}
$body[] = '<g fill="#ffd58a" filter="url(#lightglow)">' . $lamps . '</g>';
$body[] = '<path d="M590 ' . (WATER - 2) . 'h96v6h-96Z M650 ' . (WATER - 2) . 'V1040L672 1024L694 1040V' . (WATER - 2) . 'Z" fill="#12163e"/>';
$body[] = '<rect x="668" y="1042" width="6" height="9" rx="1" fill="#ffd27a" filter="url(#lightglow)"/>';
$body[] = '<rect x="667" y="' . (WATER + 6) . '" width="8" height="26" rx="3" fill="#ffc062" opacity=".3" filter="url(#blur2)"/>';

// ---- 6. near banks, reeds and the framing foreground ------------------------------------------------------------------
$nearL = array_merge(jag([-40, 1190], [900, 1236], 22, 7), array_slice(jag([900, 1236], [1080, H + 10], 14, 4), 1));
$nearR = array_merge(jag([1900, H + 10], [2080, 1236], 14, 4), array_slice(jag([2080, 1236], [W + 40, 1150], 22, 7), 1));
$body[] = fill($nearL, H, 'url(#g-near)') . fill($nearR, H, 'url(#g-near)');
$body[] = litForest(forest($nearL, 70, 160, 50), '#0b0e30', '#3e4896', 1.8, .5);
$body[] = litForest(forest($nearR, 70, 170, 46), '#0b0e30', '#3e4896', -1.8, .5);
$body[] = rim($nearL, '#8f9be6', 1.4, .35, .15) . rim($nearR, '#8f9be6', 1.4, .35, .15);
$reeds = '';
for ($i = 0; $i < 160; $i++) {
	$x = rnd() < 0.5 ? rnd(820, 1060) : rnd(1900, 2140);
	$y = $x < 1500 ? at($nearL, min($x, 980)) + rnd(-2, 10) : at($nearR, max($x, 1980)) + rnd(-2, 10);
	$h = rnd(16, 52);
	$reeds .= 'M' . f($x) . ' ' . f($y) . 'q' . f(rnd(-6, 6)) . ' ' . f(-$h * 0.5) . ' ' . f(rnd(-9, 9)) . ' ' . f(-$h);
}
$body[] = '<path d="' . $reeds . '" stroke="#090b29" stroke-width="2.2" fill="none" stroke-linecap="round"/>';
$fgL = array_merge(jag([-40, 1330], [640, 1396], 24, 6), array_slice(jag([640, 1396], [820, H + 10], 10, 3), 1));
$fgR = array_merge(jag([1980, H + 10], [2140, 1396], 10, 3), array_slice(jag([2140, 1396], [W + 40, 1310], 24, 6), 1));
$body[] = fill($fgL, H, 'url(#g-fg)') . fill($fgR, H, 'url(#g-fg)');
$big = '';
foreach ([[40, 1360, 640], [160, 1380, 520], [-20, 1420, 800], [300, 1410, 380], [430, 1430, 250]] as [$x, $y, $h]) {
	$big .= pine($x, $y, $h, rnd(-0.02, 0.02));
}
$body[] = litForest($big, '#05061a', '#3a4492', 2.2, .55);
$bigR = '';
foreach ([[2530, 1340, 700], [2420, 1372, 560], [2630, 1360, 820], [2320, 1420, 360], [2200, 1440, 220]] as [$x, $y, $h]) {
	$bigR .= pine($x, $y, $h, rnd(-0.02, 0.02));
}
$body[] = litForest($bigR, '#05061a', '#3a4492', -2.2, .55);
$rocks = '';
$rockRims = '';
foreach ([[540, 1410, 130, 62], [660, 1426, 80, 40], [2010, 1430, 120, 50], [2290, 1424, 120, 56], [300, 1430, 96, 42]] as [$x, $y, $w, $h]) {
	$rocks .= 'M' . f($x - $w / 2) . ' ' . f($y + 20) . 'C' . f($x - $w * 0.5) . ' ' . f($y - $h * 0.6) . ' ' . f($x - $w * 0.1) . ' ' . f($y - $h) . ' ' . f($x + $w * 0.15) . ' ' . f($y - $h * 0.95)
		. 'S' . f($x + $w * 0.55) . ' ' . f($y - $h * 0.3) . ' ' . f($x + $w / 2) . ' ' . f($y + 20) . 'Z';
	$rockRims .= '<path d="M' . f($x - $w * 0.1) . ' ' . f($y - $h + 2) . 'Q' . f($x + $w * 0.3) . ' ' . f($y - $h * 0.98) . ' ' . f($x + $w * 0.45) . ' ' . f($y - $h * 0.4) . '"/>';
}
$body[] = '<path d="' . $rocks . '" fill="#0a0c27"/>';
$body[] = '<g fill="none" stroke="#a3adf2" stroke-width="2" opacity=".5" filter="url(#softglow)">' . $rockRims . '</g>';
$ferns = '';
foreach ([[600, 1440], [720, 1440], [2240, 1440], [2380, 1440], [250, 1440]] as [$x, $y]) {
	for ($k = 0; $k < 7; $k++) {
		$a = -M_PI / 2 + rnd(-1.0, 1.0);
		$len = rnd(40, 90);
		$ex = $x + cos($a) * $len;
		$ey = $y + sin($a) * $len;
		$ferns .= 'M' . f($x) . ' ' . f($y) . 'Q' . f(($x + $ex) / 2 + rnd(-10, 10)) . ' ' . f(($y + $ey) / 2 - 12) . ' ' . f($ex) . ' ' . f($ey);
	}
}
$body[] = '<path d="' . $ferns . '" stroke="#060719" stroke-width="5" fill="none" stroke-linecap="round"/>';
$body[] = '<path d="M2165 1440V1290h6V1440Z M2155 1286h26l-4-10h-18Z M2158 1290h20v26h-20Z" fill="#05061a"/>';
$body[] = '<rect x="2162" y="1294" width="12" height="18" rx="2" fill="#ffd27a" filter="url(#lightglow)"/>';
$body[] = '<ellipse cx="2168" cy="1432" rx="100" ry="18" fill="url(#warm)" opacity=".35"/>';

// ---- 7. fireflies -------------------------------------------------------------------------------------------------
$flies = '';
for ($i = 0; $i < 54; $i++) {
	$x = rnd() < 0.5 ? rnd(40, 560) : rnd(2100, 2520);
	$y = rnd(1130, 1410);
	$r = rnd(2.2, 4.2);
	$flies .= '<circle cx="' . f($x) . '" cy="' . f($y) . '" r="' . f($r * 3.2) . '" fill="url(#fly)" opacity="' . number_format(rnd(0.4, 0.85), 2) . '"/><circle cx="' . f($x) . '" cy="' . f($y) . '" r="' . f($r * 0.4) . '" fill="#fbffe0"/>';
}
$body[] = $flies;
// a few more, farther away so smaller and dimmer: around the cliff's trees, the near banks' trees, and just over the
// lake's edge with a faint reflection in the water (owner, 2026-10-03: "a bit more lantern fly effect near the trees
// and near the lake, don't over do it"). Drawn last, so nothing before them moves.
$spots = [];
for ($i = 0; $i < 10; $i++) {
	$spots[] = [rnd(20, 470), rnd(600, 860), rnd(1.3, 2.4), false];
}
for ($i = 0; $i < 10; $i++) {
	$left = rnd() < 0.5;
	$spots[] = [$left ? rnd(80, 880) : rnd(1920, 2480), rnd(1110, 1225), rnd(1.7, 2.9), false];
}
for ($i = 0; $i < 12; $i++) {
	$left = rnd() < 0.5;
	$spots[] = [$left ? rnd(580, 1000) : rnd(1880, 2300), rnd(WATER - 36, WATER + 26), rnd(1.3, 2.3), true];
}
$far = '';
$glints = '';
foreach ($spots as [$x, $y, $r, $overWater]) {
	$o = rnd(0.35, 0.7);
	$far .= '<circle cx="' . f($x) . '" cy="' . f($y) . '" r="' . f($r * 3) . '" fill="url(#fly)" opacity="' . number_format($o, 2) . '"/><circle cx="' . f($x) . '" cy="' . f($y) . '" r="' . f($r * 0.4) . '" fill="#fbffe0" opacity=".9"/>';
	if ($overWater && $y < WATER - 2) {
		$glints .= '<circle cx="' . f($x) . '" cy="' . f(2 * WATER - $y) . '" r="' . f($r * 2.2) . '" fill="url(#fly)" opacity="' . number_format($o * 0.4, 2) . '"/>';
	}
}
$body[] = '<g filter="url(#blur2)">' . $glints . '</g>' . $far;

$svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ' . W . ' ' . H . '" width="' . W . '" height="' . H . '">'
	. '<defs>' . implode('', $defs) . '</defs>' . implode("\n", $body) . '</svg>';
file_put_contents($outFile, $svg);
printf("land.svg: %.1f KB\n", strlen($svg) / 1024);
