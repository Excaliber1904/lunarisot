<?php
/**
 * moonart/land.php - the website's moonlit landscape as one detailed SVG painting (2560 x 1440, the sky left
 * transparent), rendered once to a WebP by render.ps1 (headless Edge, then GD): the page shows it fixed behind the
 * columns and scaled to cover the window, like the big OT sites' painted backgrounds (owner, 2026-10-02: the lower
 * half must not look "empty and barren"; the castle must belong to the land). Our own shapes from a fixed seed.
 *
 * Composition (the columns cover the middle; on a wide screen the outer thirds show beside them):
 *   left third   a faceted cliff with the castle built into its crown (walls on the edge, round towers, a keep with a
 *                spire, lit windows, moonlight on the edges facing the moon), a forested slope under it in bands of
 *                pines and mist, a gorge where a stream from a ravine runs under a stone bridge and falls into a pool
 *                at the lake, and the lantern path from the castle gate over the bridge and down a spur to a boathouse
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

/** A random number. While $GLOBALS['rng'] holds a generator, from that one: a part drawn with its own generator never
 * shifts the numbers of the parts drawn after it (website chat 2, 2026-10-03: the cliff, the waterfall and the path). */
function rnd(float $a = 0.0, float $b = 1.0): float
{
	$u = isset($GLOBALS['rng']) ? ($GLOBALS['rng'])() : mt_rand() / mt_getrandmax();
	return $a + ($b - $a) * $u;
}
function rint(int $a, int $b): int
{
	return isset($GLOBALS['rng']) ? min($b, $a + (int)floor(rnd(0, $b - $a + 1))) : mt_rand($a, $b);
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
	$tiers = max(4, (int)round($h / 24)) + rint(0, 2);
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
/** A rough, nearly vertical rock edge from top to bottom (a gorge wall): sideways nicks up to $amp, the ends exact. */
function rockEdge(float $x0, float $y0, float $x1, float $y1, float $amp, int $steps): array
{
	$p = [];
	for ($i = 0; $i <= $steps; $i++) {
		$t = $i / $steps;
		$p[] = [$x0 + ($x1 - $x0) * $t + ($i === 0 || $i === $steps ? 0.0 : rnd(-$amp, $amp)), $y0 + ($y1 - $y0) * $t];
	}
	return $p;
}
/** A broadleaf tree: a trunk and a crown of overlapping round clumps (for litForest, like the pines); path data. */
function broadleaf(float $x, float $y, float $h): string
{
	$r = $h * rnd(0.27, 0.33);
	$cy = $y - $h + $r;
	$d = 'M' . f($x - 1.6) . ' ' . f($y) . 'L' . f($x - 1) . ' ' . f($cy + $r * 0.4) . 'H' . f($x + 1) . 'L' . f($x + 1.6) . ' ' . f($y) . 'Z';
	for ($k = 0; $k < 8; $k++) {
		$a = rnd(0, 2 * M_PI);
		$dist = $k === 0 ? 0.0 : rnd(0.25, 0.62) * $r;
		$cr = $r * ($k === 0 ? 0.62 : rnd(0.34, 0.5));
		$cx = $x + cos($a) * $dist;
		$cyy = $cy + sin($a) * $dist * 0.75;
		$d .= 'M' . f($cx - $cr) . ' ' . f($cyy) . 'a' . f($cr) . ' ' . f($cr) . ' 0 1 0 ' . f(2 * $cr) . ' 0a' . f($cr) . ' ' . f($cr) . ' 0 1 0 ' . f(-2 * $cr) . ' 0Z';
	}
	return $d;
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
// Website chat 2, 2026-10-03 (owner: "there is a trail that leads straight through the waterfall and just doesnt make
// sense", "the waterfall should also look more detailed and properly placed and should show the effect of it hitting
// the water", "a bit more detail in the area around the trees leading up to the castle", "everything should be blended
// in properly and look like it belongs"; the fireflies stay as they are): the castle's cliff now ends at a gorge. A
// stream comes out of a wooded ravine, runs under a stone bridge and drops into a pool that opens to the lake; a rocky
// spur on the far side of the gorge carries the lantern path from the bridge down to the boathouse; bands of pines with
// mist between them, boulders and a few broadleaf trees climb the slope under the castle. The new parts draw from their
// own generator ($lr); the parts they replace still take their numbers from the painting's (and throw them away), so
// everything drawn after them (the near banks, the foreground, the fireflies) stays exactly where it was.
$crown = jag([-60, 600], [430, 560], 10, 4);
jag([430, 560], [520, 900], 26, 5);                // the old face and foot: their numbers only
jag([520, 900], [700, WATER + 4], 18, 4);
$ls = ($seed * 4111 + 29) % 2147483648;
$lr = static function () use (&$ls): float {
	$ls = ($ls * 1103515245 + 12345) % 2147483648;
	return $ls / 2147483648;
};
$lipY = 676;                                       // the stream goes over the edge here
$poolY = WATER + 2;                                // the falls meets the water
$GLOBALS['rng'] = $lr;
// the bluff: its edge from the castle's corner to the lip, its wall down the gorge, its shore along the pool
$bluffEdge = array_merge(jag([430, 560], [448, 632], 5, 3), array_slice(jag([448, 632], [466, $lipY], 4, 3), 1));
$gorgeL = rockEdge(466, $lipY, 470, $poolY, 3.5, 24);
$shoreL = [[470, $poolY], [465, WATER + 20], [457, WATER + 50], [448, WATER + 92], [441, WATER + 134]];
$GLOBALS['rng'] = null;
$cliff = array_merge([[-60, 1300]], $crown, array_slice($bluffEdge, 1), array_slice($gorgeL, 1), array_slice($shoreL, 1), [[441, 1300]]);
$cliffD = pts($cliff, true);
$defs[] = '<clipPath id="cliffclip"><path d="' . $cliffD . '"/></clipPath>';
// the rock's colours over the same span as before (x -60 to 700), so the cliff under the castle looks as it did and
// the spur across the gorge takes the moonlit end
$defs[] = '<linearGradient id="g-rock" gradientUnits="userSpaceOnUse" x1="-60" y1="0" x2="700" y2="0"><stop offset="0" stop-color="#0f1236"/><stop offset=".5" stop-color="#171b48"/><stop offset=".86" stop-color="#232a66"/><stop offset="1" stop-color="#2c3477"/></linearGradient>';
// the ravine behind the gorge (drawn before the bluff, which stands in front of it): its far slope fading into mist,
// small pines on its rim, and the stream: dim where it comes out of the mist, brighter and quicker as it nears the lip,
// stones along its banks
$defs[] = '<linearGradient id="g-ravine" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2a3272"/><stop offset=".4" stop-color="#1c2257"/><stop offset="1" stop-color="#0e1236"/></linearGradient>';
$defs[] = '<linearGradient id="g-stream" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#5b68b6" stop-opacity=".5"/><stop offset=".45" stop-color="#8794dc" stop-opacity=".75"/><stop offset=".8" stop-color="#b9c4f8" stop-opacity=".9"/><stop offset="1" stop-color="#dce3ff" stop-opacity=".95"/></linearGradient>';
$GLOBALS['rng'] = $lr;
$ravineRim = jag([434, 578], [566, 620], 5, 3);
$body[] = '<path d="' . pts(array_merge([[430, 700]], $ravineRim, [[566, 700]]), true) . '" fill="url(#g-ravine)"/>';
$body[] = litForest(forest($ravineRim, 6, 15, 20, [], 3), '#1b2155', '#5965b6', 1, .42);
$body[] = fog(504, 598, 56, 12, .55);
// the banks waver a little; the stream widens toward us, fills the channel between the bridge's piers and narrows
// again over the lip
$banks = [];
foreach ([[592, 501, 3], [602, 499, 5.5], [614, 496, 8.5], [627, 490, 13.5], [640, 482, 21], [651, 473, 28.5], [661, 467, 32.5], [669, 467, 30.5], [$lipY + 2, 471.5, 24.5]] as [$y, $cx, $half]) {
	$banks[] = [$y, $cx, $half, rnd(-1, 1)];
}
$left = [];
$right = [];
foreach ($banks as [$y, $cx, $half, $j]) {
	$left[] = [$cx + $j, $y];
	$right[] = [$cx + 2 * $half + $j * 0.6, $y];
}
$body[] = '<path d="' . pts(array_merge($left, array_reverse($right)), true) . '" fill="url(#g-stream)"/>';
// ripples across it, longer and brighter toward the lip; a glint down its middle
$ripples = '';
foreach ($banks as $i => [$y, $cx, $half]) {
	if ($i === 0 || $i === count($banks) - 1) {
		continue;
	}
	for ($k = 0; $k < 1 + (int)($i / 2); $k++) {
		$yy = $y + rnd(-4, 4);
		$x0 = $cx + rnd(0.1, 0.5) * 2 * $half;
		$ripples .= 'M' . f($x0) . ' ' . f($yy) . 'q' . f($half * 0.35) . ' ' . f(-rnd(1, 2.4)) . ' ' . f($half * rnd(0.5, 0.9)) . ' ' . f(rnd(-0.5, 0.8));
	}
}
$body[] = '<path d="' . $ripples . '" fill="none" stroke="#eef2ff" stroke-width="1" stroke-linecap="round" opacity=".42"/>';
$body[] = '<path d="M501 596Q497 622 489 646T474 ' . ($lipY + 1) . '" fill="none" stroke="#f2f5ff" stroke-width="1.4" opacity=".28" filter="url(#softglow)"/>';
// stones along the banks, seen under the bridge's arch
$stones = '';
$tops = '';
foreach ([[466, 662, 9, 6], [459, 668, 7, 5], [527, 660, 10, 6], [535, 667, 8, 5], [473, 650, 6, 4]] as [$x, $y, $w, $h]) {
	$stones .= 'M' . f($x - $w / 2) . ' ' . f($y) . 'C' . f($x - $w * 0.45) . ' ' . f($y - $h * 0.8) . ' ' . f($x + $w * 0.2) . ' ' . f($y - $h) . ' ' . f($x + $w / 2) . ' ' . f($y) . 'Z';
	$tops .= 'M' . f($x - $w * 0.1) . ' ' . f($y - $h * 0.9) . 'Q' . f($x + $w * 0.3) . ' ' . f($y - $h * 0.85) . ' ' . f($x + $w * 0.45) . ' ' . f($y - 0.5);
}
$body[] = '<path d="' . $stones . '" fill="#0b0e2e"/><path d="' . $tops . '" fill="none" stroke="#a3adf2" stroke-width="1" opacity=".45"/>';
$GLOBALS['rng'] = null;
$body[] = '<path d="' . $cliffD . '" fill="url(#g-rock)"/>';
// rock strata: long vertical cracks (dark) with a moonlit lip on their right, then the cliff darkens toward its foot
$cracks = '';
$lips = '';
for ($i = 0; $i < 48; $i++) {
	$x = rnd(-40, 690);
	$y0 = rnd(570, 990);
	$len = rnd(70, 230);
	$bend = rnd(-9, 9);
	$end = rnd(-6, 6);
	$lipEnd = rnd(-5, 5);
	// since the forest climbs the slope (website chat 2), only the bare rock under the castle shows its cracks; the
	// others still take their numbers
	if ($y0 > 630) {
		continue;
	}
	$len = min($len, 650 - $y0);
	$cracks .= 'M' . f($x) . ' ' . f($y0) . 'q' . f($bend) . ' ' . f($len / 2) . ' ' . f($end) . ' ' . f($len);
	$lips .= 'M' . f($x + 2.4) . ' ' . f($y0 + 6) . 'q' . f($bend) . ' ' . f($len * 0.4) . ' ' . f($lipEnd) . ' ' . f($len * 0.75);
}
$body[] = '<g clip-path="url(#cliffclip)"><path d="' . $cracks . '" stroke="#080a24" stroke-width="2.4" fill="none" opacity=".6" stroke-linecap="round"/>'
	. '<path d="' . $lips . '" stroke="#5560b4" stroke-width="1.2" fill="none" opacity=".3" stroke-linecap="round"/>'
	. '<rect x="-60" y="760" width="780" height="560" fill="url(#g-cliffshade)"/></g>';
// moonlight along the bluff's edge to the lip, and a wet sheen down the gorge wall beside the falls
$body[] = '<path d="' . pts(array_merge(array_slice($crown, -3), array_slice($bluffEdge, 1))) . '" fill="none" stroke="#c6ceff" stroke-width="2.4" opacity=".6" filter="url(#softglow)"/>';
$body[] = '<path d="' . pts(array_slice($gorgeL, 0, 18)) . '" fill="none" stroke="#b4bff5" stroke-width="1.3" opacity=".34" filter="url(#softglow)"/>';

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
// Owner, 2026-10-03 (website chat 2): "fix the flags to blend in a bit with the environment, they look too drawn in".
// So the cloth is lit like the rest of the night: shaded along its folds (the crests catch the moon, the troughs fall
// dark), darker toward its lower edge, a thin muted gold hem instead of a bright outline, moonlight only along the top
// edge, the moon on it dimmed to the night's colours and shaded by the fold it lies in
$defs[] = '<linearGradient id="g-banner" gradientUnits="userSpaceOnUse" x1="' . $fx . '" y1="0" x2="' . ($fx + 88) . '" y2="0">'
	. '<stop offset="0" stop-color="#111847"/><stop offset=".18" stop-color="#1d2a69"/><stop offset=".34" stop-color="#29387f"/><stop offset=".54" stop-color="#141d52"/>'
	. '<stop offset=".76" stop-color="#25347a"/><stop offset="1" stop-color="#1a255e"/></linearGradient>';
$defs[] = '<linearGradient id="g-bannershade" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#05071c" stop-opacity="0"/><stop offset=".55" stop-color="#05071c" stop-opacity=".1"/><stop offset="1" stop-color="#05071c" stop-opacity=".42"/></linearGradient>';
$defs[] = '<clipPath id="bannerclip"><path d="' . $flag . '"/></clipPath>';
$body[] = '<path d="' . $flag . '" fill="url(#g-banner)"/><path d="' . $flag . '" fill="url(#g-bannershade)"/>';
$body[] = '<circle cx="' . ($fx + 38) . '" cy="72" r="13" fill="none" stroke="#a3884b" stroke-width="1.1" opacity=".62"/>';
$body[] = '<circle cx="' . ($fx + 38) . '" cy="72" r="10.5" fill="#c4bfac" opacity=".86"/>';
$body[] = '<g fill="#8b8676" opacity=".6"><circle cx="' . ($fx + 34.5) . '" cy="68.5" r="3.2"/><circle cx="' . ($fx + 41) . '" cy="70" r="2.4"/><circle cx="' . ($fx + 36) . '" cy="76" r="2.6"/><circle cx="' . ($fx + 42) . '" cy="75.5" r="1.4"/></g>';
// the fold's shade over the emblem, and the cloth's lower part in shadow
$body[] = '<g clip-path="url(#bannerclip)"><rect x="' . ($fx + 42) . '" y="40" width="16" height="70" fill="#05071c" opacity=".26" filter="url(#blur2)"/></g>';
$body[] = '<path d="' . $flag . '" fill="none" stroke="#a3884b" stroke-width="1.1" stroke-linejoin="round" opacity=".68"/>';
$body[] = '<path d="M' . $fx . ' 50C' . ($fx + 24) . ' 40 ' . ($fx + 44) . ' 60 ' . ($fx + 70) . ' 50C' . ($fx + 78) . ' 47 ' . ($fx + 84) . ' 46 ' . ($fx + 88) . ' 47" fill="none" stroke="#c9d1ff" stroke-width="1.1" opacity=".36" filter="url(#softglow)"/>';
// pennants on two towers: dark iron poles lit on the moon's side, the cloth darker by the pole and lighter toward its
// tip, its edges curved a little like cloth, a thin muted gold hem
$defs[] = '<linearGradient id="g-pennant" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#121a4c"/><stop offset=".55" stop-color="#1f2c70"/><stop offset="1" stop-color="#2a3881"/></linearGradient>';
$body[] = '<path d="M19 328V294h2V328Z M371 292V258h2V292Z" fill="#0d1034"/><path d="M20.6 328V294M372.6 292V258" fill="none" stroke="#9aa5ee" stroke-width=".8" opacity=".5"/>';
foreach ([[21, 295], [373, 259]] as [$px, $py]) {
	$body[] = '<path d="M' . $px . ' ' . $py . 'Q' . ($px + 13) . ' ' . ($py + 1.6) . ' ' . ($px + 26) . ' ' . ($py + 7) . 'Q' . ($px + 13) . ' ' . ($py + 9.6) . ' ' . $px . ' ' . ($py + 14) . 'Z" fill="url(#g-pennant)" stroke="#a3884b" stroke-width=".8" stroke-opacity=".62" stroke-linejoin="round"/>';
}
$crownTrees = forest(array_map(static fn($q) => [$q[0], $q[1] + 10], $crown), 34, 80, 24, [[200, 300]], 4);
$body[] = litForest($crownTrees, '#0e1236', '#4c57a8', 1.6, .6);
$body[] = fog(300, 760, 420, 60, .55);
$body[] = fog(520, 930, 300, 46, .42);

// the parts the gorge replaces (the old waterfall's 34 strands, the pines on the old ledge and on the old foot): their
// numbers only, so everything after them stays where it was
for ($i = 0; $i < 204; $i++) {
	mt_rand();
}
forest(jag([-60, 840], [470, 800], 14, 5), 30, 70, 30);
forest(jag([-60, 990], [760, WATER - 4], 18, 6), 40, 120, 60, [[470, 560]]);

$GLOBALS['rng'] = $lr;
$lamps = [];        // [x, y]: every lantern of the new parts, lit together at the end
$posts = '';
$lantern = static function (float $x, float $y, float $h = 11) use (&$lamps, &$posts): void {
	$posts .= 'M' . f($x - 0.8) . ' ' . f($y) . 'h1.6v' . f(-$h) . 'h-1.6Z M' . f($x - 2.6) . ' ' . f($y - $h - 1) . 'h5.2v1.6h-5.2Z';
	$lamps[] = [$x, $y - $h - 3.4];
};
/** A cluster of moonlit boulders among the trees: two to four rounded rocks lit on top toward the moon, shade under them. */
$boulders = static function (float $x, float $y, float $size) use (&$body): void {
	$list = [];
	for ($k = 0, $n = rint(2, 4); $k < $n; $k++) {
		$w = $size * rnd(0.5, 1.0);
		$list[] = [$x + rnd(-0.8, 0.8) * $size, $y + rnd(-0.12, 0.22) * $size, $w, $w * rnd(0.5, 0.75)];
	}
	usort($list, static fn($a, $b) => $a[1] <=> $b[1]);   // the nearer (lower) ones in front
	$rocks = '';
	foreach ($list as [$cx, $cy, $w, $h]) {
		$rocks .= '<path d="M' . f($cx - $w / 2) . ' ' . f($cy) . 'C' . f($cx - $w * 0.5) . ' ' . f($cy - $h * 0.7) . ' ' . f($cx - $w * 0.12) . ' ' . f($cy - $h) . ' ' . f($cx + $w * 0.12) . ' ' . f($cy - $h)
			. 'S' . f($cx + $w * 0.52) . ' ' . f($cy - $h * 0.45) . ' ' . f($cx + $w / 2) . ' ' . f($cy) . 'Z" fill="#0c0f30"/>'
			. '<path d="M' . f($cx - $w * 0.05) . ' ' . f($cy - $h + 0.8) . 'Q' . f($cx + $w * 0.3) . ' ' . f($cy - $h * 0.95) . ' ' . f($cx + $w * 0.45) . ' ' . f($cy - $h * 0.4) . '" fill="none" stroke="#a3adf2" stroke-width="1.3" opacity=".4" filter="url(#softglow)"/>';
	}
	$body[] = '<ellipse cx="' . f($x) . '" cy="' . f($y + 2) . '" rx="' . f($size * 1.3) . '" ry="' . f($size * 0.22) . '" fill="#05071c" opacity=".45" filter="url(#blur2)"/>' . $rocks;
};

// ---- 4b. the slope under the castle: bands of pines climbing it, each with a hazy row behind it and mist drifting
// along it, boulders among the trees, a few broadleaf trees low down
$bands = [
	// ground line, pine heights and count, back row heights and count, broadleaf heights and count, boulders [x, size], colours (dark, light, opacity, shift)
	[jag([-60, 650], [446, 644], 16, 4), [12, 28], 18, [8, 14], 18, [0, 0], 0, [], ['#121640', '#4f5aac', .55, 1.2]],
	[jag([-60, 716], [450, 700], 26, 4), [16, 44], 60, [10, 20], 54, [0, 0], 0, [[60, 18], [300, 14]], ['#11153c', '#4d58aa', .55, 1.3]],
	[jag([-60, 812], [454, 798], 28, 4), [20, 54], 64, [12, 24], 56, [0, 0], 0, [[150, 22], [392, 16]], ['#0f1338', '#4a54a3', .55, 1.4]],
	[jag([-60, 910], [458, 894], 28, 4), [24, 66], 64, [14, 28], 56, [0, 0], 0, [[30, 26], [250, 20]], ['#0e1236', '#4852a1', .53, 1.5]],
	[jag([-60, 1006], [458, 996], 30, 4), [30, 80], 60, [18, 34], 50, [40, 58], 2, [[120, 24], [410, 18]], ['#0d1135', '#4650a0', .52, 1.5]],
	[jag([-60, 1104], [444, 1108], 30, 4), [40, 100], 48, [22, 40], 44, [50, 72], 3, [[300, 28]], ['#0c1033', '#434d9d', .5, 1.6]],
];
foreach ($bands as $n => [$ground, [$pMin, $pMax], $pCount, [$bMin, $bMax], $bCount, [$lMin, $lMax], $lCount, $rocks, [$dark, $light, $lop, $shift]]) {
	$mid = $ground[(int)(count($ground) / 2)][1];
	$back = array_map(static fn($q) => [$q[0], $q[1] - 10], $ground);
	$body[] = '<path d="' . forest($back, $bMin, $bMax, $bCount, [[446, 520]], 3) . '" fill="#1a1f55" opacity=".9"/>';
	$body[] = fog(rnd(120, 300), $mid - 14, rnd(200, 300), 10, rnd(0.18, 0.3));
	foreach ($rocks as [$x, $size]) {
		$boulders($x, at($ground, $x) + 4, $size);
	}
	$trees = forest($ground, $pMin, $pMax, $pCount, [[444, 520]], 7) . forest($ground, $pMax, $pMax * 1.45, 3, [[430, 520]], 7);
	for ($k = 0; $k < $lCount; $k++) {
		$x = rnd(-20, 410);
		$trees .= broadleaf($x, at($ground, $x) + 6, rnd($lMin, $lMax));
	}
	$body[] = litForest($trees, $dark, $light, $shift, $lop);
	$body[] = fog(rnd(150, 290), $mid + 8, rnd(220, 320), 14, rnd(0.16, 0.26));
}

// ---- 4c. the gorge: its far wall in deep shade behind the falling water, wet and glistening near the water ---------
$gorgeR = rockEdge(525, 668, 535, $poolY, 2.5, 24);
$defs[] = '<linearGradient id="g-gorge" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#05071c"/><stop offset=".65" stop-color="#080b27"/><stop offset="1" stop-color="#1a2052"/></linearGradient>';
$body[] = '<path d="' . pts(array_merge($gorgeL, array_reverse($gorgeR)), true) . '" fill="url(#g-gorge)"/>';
// the falls' own light on the wet rock beside it, stronger low down in the spray (soft gradients, not a blur filter:
// a blurred group here made headless Edge draw the whole lower painting slightly differently)
$defs[] = '<radialGradient id="g-sheen"><stop offset="0" stop-color="#7480d2" stop-opacity=".3"/><stop offset=".6" stop-color="#7480d2" stop-opacity=".12"/><stop offset="1" stop-color="#7480d2" stop-opacity="0"/></radialGradient>';
$body[] = '<ellipse cx="470" cy="940" rx="9" ry="190" fill="url(#g-sheen)"/><ellipse cx="531" cy="940" rx="10" ry="190" fill="url(#g-sheen)"/>';
// the arch's shade on the water under the bridge
$defs[] = '<linearGradient id="g-archshade" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#05071c" stop-opacity=".75"/><stop offset=".7" stop-color="#05071c" stop-opacity=".25"/><stop offset="1" stop-color="#05071c" stop-opacity="0"/></linearGradient>';
$body[] = '<path d="M463.5 668V666A36.5 22.3 0 0 1 536.5 666V668Z" fill="url(#g-archshade)"/>';
$wet = '';
for ($k = 0; $k < 16; $k++) {
	$x = rnd(469, 536);
	$y = rnd($lipY + 6, 1000);
	$wet .= 'M' . f($x) . ' ' . f($y) . 'q' . f(rnd(-2, 2)) . ' ' . f(rnd(20, 50)) . ' ' . f(rnd(-1.5, 1.5)) . ' ' . f(rnd(40, 110));
}
$body[] = '<path d="' . $wet . '" stroke="#3d4794" stroke-width="1.1" fill="none" opacity=".32" stroke-linecap="round"/>';

// ---- 4d. the waterfall: the stream bends smoothly over the lip and falls as one sheet that widens a little, its edges
// wavering. Across it, bands of lighter and darker water, fine strands, a few bright streaks on the moon's side and
// white water tumbling down; thin spray drifts off its edges near the bottom
$wave = [rnd(0, 6.28), rnd(0, 6.28), rnd(0, 6.28), rnd(0, 6.28)];
$tOf = static fn(float $y): float => max(0.0, min(1.0, ($y - $lipY) / ($poolY - $lipY)));
$xL = static fn(float $y): float => 472 - 1.5 * $tOf($y) + (1.1 * sin($y * 0.043 + $wave[0]) + 0.7 * sin($y * 0.11 + $wave[1])) * min(1.0, $tOf($y) * 5);
$xR = static fn(float $y): float => 520 + 11 * $tOf($y) + (1.3 * sin($y * 0.039 + $wave[2]) + 0.8 * sin($y * 0.13 + $wave[3])) * min(1.0, $tOf($y) * 5);
$across = static fn(float $u, float $y): float => $xL($y) + $u * ($xR($y) - $xL($y));
$sheet = [[471, $lipY + 2], [483, $lipY - 2.5], [496, $lipY - 3.8], [509, $lipY - 2.5], [521, $lipY + 2]];
for ($y = $lipY + 8; $y < $poolY; $y += 10) {
	$sheet[] = [$xR($y), $y];
}
$sheet[] = [$xR($poolY), $poolY];
$sheet[] = [$xL($poolY), $poolY];
for ($y = $poolY - 10; $y > $lipY + 4; $y -= 10) {
	$sheet[] = [$xL($y), $y];
}
$sheetD = pts($sheet, true);
$defs[] = '<linearGradient id="g-fall2" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#e2e8ff" stop-opacity=".9"/><stop offset=".07" stop-color="#c4cdf9" stop-opacity=".78"/><stop offset=".45" stop-color="#8a98de" stop-opacity=".58"/><stop offset=".82" stop-color="#a6b2ee" stop-opacity=".68"/><stop offset="1" stop-color="#dbe2ff" stop-opacity=".82"/></linearGradient>';
$defs[] = '<clipPath id="fallclip"><path d="' . $sheetD . '"/></clipPath>';
$body[] = '<path d="' . $sheetD . '" fill="#a9b5ec" opacity=".07" filter="url(#lightglow)"/>';
$body[] = '<path d="' . $sheetD . '" fill="url(#g-fall2)"/>';
// bands of lighter and darker water down the sheet
$bandsD = ['light' => '', 'dark' => ''];
$u = 0.0;
$k = 0;
while ($u < 0.98) {
	$w = rnd(0.06, 0.15);
	$u1 = min(1.0, $u + $w);
	$ph = rnd(0, 6.28);
	$fq = rnd(0.02, 0.05);
	$amp = rnd(0.4, 1.2);
	$l = [];
	$r = [];
	for ($y = $lipY + rnd(2, 26); $y <= $poolY - rnd(0, 40); $y += 14) {
		$s = $amp * sin($y * $fq + $ph);
		$l[] = [$across($u, $y) + $s, $y];
		$r[] = [$across($u1, $y) + $s * 0.8, $y];
	}
	if (count($l) > 2) {
		$bandsD[$k % 2 ? 'dark' : 'light'] .= pts(array_merge($l, array_reverse($r)), true);
	}
	$u = $u1 + rnd(0, 0.05);
	$k++;
}
$strand = static function (float $u, float $t0, float $t1, float $amp, float $phase, float $freq) use ($across, $lipY, $poolY): string {
	$p = [];
	for ($y = $lipY + ($poolY - $lipY) * $t0; $y <= $lipY + ($poolY - $lipY) * $t1 + 0.01; $y += 16) {
		$p[] = [$across($u, $y) + $amp * sin($freq * $y + $phase), $y];
	}
	return count($p) > 1 ? pts($p) : '';
};
$fine = '';
for ($i = 0; $i < 50; $i++) {
	$fu = rnd(0.04, 0.96);
	$d = $strand($fu, rnd() < 0.6 ? rnd(0, 0.06) : rnd(0.06, 0.55), rnd(0.6, 1.0), rnd(0.3, 1.2), rnd(0, 6.28), rnd(0.02, 0.05));
	if ($d !== '') {
		$fine .= '<path d="' . $d . '" stroke-width="' . f(rnd(0.5, 1.1)) . '" opacity="' . number_format(rnd(0.14, 0.36) + 0.12 * $fu, 2) . '"/>';
	}
}
$bright = '';
for ($i = 0; $i < 7; $i++) {
	$bright .= '<path d="' . $strand(rnd(0.5, 0.94), rnd(0, 0.15), rnd(0.55, 0.95), rnd(0.4, 1.0), rnd(0, 6.28), rnd(0.02, 0.04)) . '" stroke-width="' . f(rnd(1.1, 1.8)) . '" opacity="' . number_format(rnd(0.32, 0.5), 2) . '" stroke-dasharray="' . rint(40, 110) . ' ' . rint(6, 16) . '"/>';
}
$tumble = '';
for ($i = 0; $i < 34; $i++) {
	$y = $lipY + ($poolY - $lipY) * rnd(0.12, 0.92);
	$tumble .= '<ellipse cx="' . f($across(rnd(0.12, 0.88), $y)) . '" cy="' . f($y) . '" rx="' . f(rnd(2.5, 6) + 4 * $tOf($y)) . '" ry="' . f(rnd(1.2, 3.2)) . '" opacity="' . number_format(rnd(0.12, 0.3), 2) . '"/>';
}
$body[] = '<g clip-path="url(#fallclip)"><path d="' . $bandsD['light'] . '" fill="#eef2ff" opacity=".2" filter="url(#blur2)"/>'
	. '<path d="' . $bandsD['dark'] . '" fill="#4b57ab" opacity=".26" filter="url(#blur2)"/>'
	. '<g fill="none" stroke="#d3dbfb" stroke-linecap="round">' . $fine . '</g>'
	. '<g fill="none" stroke="#f6f8ff" stroke-linecap="round">' . $bright . '</g>'
	. '<g fill="#e8ecff" filter="url(#blur2)">' . $tumble . '</g></g>';
// the lip: a soft highlight where the water bends over it
$body[] = '<path d="M473 ' . ($lipY + 0.5) . 'C484 ' . ($lipY - 3.6) . ' 508 ' . ($lipY - 3.6) . ' 519 ' . ($lipY + 0.5) . '" fill="none" stroke="#ffffff" stroke-width="1.6" opacity=".5" filter="url(#softglow)"/>';
// spray drifting off its edges low down
$spray = '';
foreach ([-1, 1] as $side) {
	for ($i = 0; $i < 7; $i++) {
		$y0 = rnd(860, 1010);
		$x0 = $side < 0 ? $xL($y0) : $xR($y0);
		$spray .= 'M' . f($x0) . ' ' . f($y0) . 'q' . f($side * rnd(2, 5)) . ' ' . f(rnd(20, 40)) . ' ' . f($side * rnd(4, 9)) . ' ' . f(rnd(40, 80));
	}
}
$body[] = '<path d="' . $spray . '" fill="none" stroke="#dfe5ff" stroke-width="1.2" opacity=".2" stroke-linecap="round" filter="url(#blur2)"/>';
// rocks of the left wall jutting into the water's edge, wet and lit, the water breaking white below them
$teeth = '';
$wetTops = '';
$breaks = '';
foreach ([[764, 5, 16], [886, 4, 20], [1006, 6, 18]] as [$y, $out, $h]) {
	$x = at(array_map(static fn($q) => [$q[1], $q[0]], $gorgeL), $y);
	$teeth .= 'M' . f($x - 3) . ' ' . f($y - $h / 2) . 'L' . f($x + $out) . ' ' . f($y - $h * 0.15) . 'L' . f($x + $out - 1) . ' ' . f($y + $h * 0.35) . 'L' . f($x - 3) . ' ' . f($y + $h / 2) . 'Z';
	$wetTops .= 'M' . f($x - 1) . ' ' . f($y - $h / 2 + 1) . 'L' . f($x + $out) . ' ' . f($y - $h * 0.15);
	$breaks .= 'M' . f($x + $out - 1) . ' ' . f($y + $h * 0.4) . 'q3 4 7 3M' . f($x + $out) . ' ' . f($y + $h * 0.5) . 'q2 5 5 6';
}
$body[] = '<path d="' . $teeth . '" fill="url(#g-rock)"/><path d="' . $wetTops . '" fill="none" stroke="#c6ceff" stroke-width="1.3" opacity=".45" filter="url(#softglow)"/>'
	. '<path d="' . $breaks . '" fill="none" stroke="#e6ebff" stroke-width="1" stroke-linecap="round" opacity=".45"/>';

// ---- 4e. the spur across the gorge: a stepped ridge lit on the moon's side, its face in layers of rock, the lantern
// path cut into it in five legs down to the boathouse, pines and bushes on its ledges and its ridge
$ridgePts = [[562, 626], [586, 662], [600, 694], [618, 703], [634, 748], [648, 796], [668, 807], [684, 856], [698, 904], [716, 915], [732, 968], [744, 1024], [752, WATER + 4]];
$slope = [$ridgePts[0]];
for ($i = 1; $i < count($ridgePts); $i++) {
	$slope = array_merge($slope, array_slice(jag($ridgePts[$i - 1], $ridgePts[$i], 4, 2), 1));
}
$spur = array_merge($gorgeR, [[752, WATER + 4]], array_reverse($slope), [[548, 636], [541, 652], [534, 664]]);
$spurD = pts($spur, true);
$defs[] = '<clipPath id="spurclip"><path d="' . $spurD . '"/></clipPath>';
$body[] = '<path d="' . $spurD . '" fill="url(#g-rock)"/>';
// its rock: short fractures running down toward the ridge, each with a moonlit lip, a few cracks, lighter rock along
// the ridge
$strata = '';
$strataLips = '';
for ($k = 0; $k < 18; $k++) {
	$x = rnd(540, 730);
	$y = rnd(660, 1030);
	$len = rnd(16, 38);
	$dy = $len * rnd(0.35, 0.6);
	$strata .= 'M' . f($x) . ' ' . f($y) . 'q' . f($len * 0.5) . ' ' . f($dy * 0.3) . ' ' . f($len) . ' ' . f($dy);
	$strataLips .= 'M' . f($x + 1) . ' ' . f($y + 2.2) . 'q' . f($len * 0.5) . ' ' . f($dy * 0.3) . ' ' . f($len * 0.8) . ' ' . f($dy * 0.8);
}
$cracks2 = '';
for ($i = 0; $i < 14; $i++) {
	$x = rnd(538, 740);
	$y0 = rnd(650, 1010);
	$len = rnd(30, 90);
	$cracks2 .= 'M' . f($x) . ' ' . f($y0) . 'q' . f(rnd(-5, 5)) . ' ' . f($len / 2) . ' ' . f(rnd(-4, 4)) . ' ' . f($len);
}
$glow = array_merge($slope, array_reverse(array_map(static fn($q) => [$q[0] - 34, $q[1] + 14], $slope)));
$body[] = '<g clip-path="url(#spurclip)"><path d="' . pts($glow, true) . '" fill="#8f9be6" opacity=".07" filter="url(#blur8)"/>'
	. '<path d="' . $strata . '" stroke="#080a24" stroke-width="1.8" fill="none" opacity=".42"/>'
	. '<path d="' . $strataLips . '" stroke="#5a65b8" stroke-width="1" fill="none" opacity=".24"/>'
	. '<path d="' . $cracks2 . '" stroke="#080a24" stroke-width="2" fill="none" opacity=".5" stroke-linecap="round"/>'
	. '<rect x="520" y="800" width="240" height="300" fill="url(#g-cliffshade)"/>'
	. '<path d="' . pts($gorgeR) . '" fill="none" stroke="#8f9be6" stroke-width="5" opacity=".1" filter="url(#blur2)"/></g>';
$body[] = '<path d="' . pts($slope) . '" fill="none" stroke="#c6ceff" stroke-width="2.4" opacity=".6" filter="url(#softglow)"/>';
// pines along the ridge, black against the far mountains
$ridge = array_map(static fn($q) => [$q[0] - 7, $q[1] + 4], array_slice($slope, 1, count($slope) - 6));
$body[] = litForest(forest($ridge, 18, 40, 10, [], 3), '#0e1236', '#4c57a8', 1.4, .55);
// the path: from the bridge down the spur in five legs cut into the rock, lanterns at the turns, to the boathouse
$turns = [[549, 634], [590, 700], [553, 778], [652, 862], [566, 946], [706, 1048], [716, 1062]];
$trail = 'M' . f($turns[0][0]) . ' ' . f($turns[0][1]);
for ($i = 1; $i < count($turns) - 1; $i++) {
	$m = [($turns[$i][0] + $turns[$i + 1][0]) / 2, ($turns[$i][1] + $turns[$i + 1][1]) / 2];
	$trail .= 'Q' . f($turns[$i][0]) . ' ' . f($turns[$i][1]) . ' ' . f($m[0]) . ' ' . f($m[1]);
}
$trail .= 'L' . f(end($turns)[0]) . ' ' . f(end($turns)[1]);
// pines on the slope above each leg, so the path runs between trees
for ($i = 0; $i < count($turns) - 2; $i++) {
	$a = $turns[$i];
	$b = $turns[$i + 1];
	$above = [];
	foreach ([0.12, 0.36, 0.6, 0.84] as $t) {
		$above[] = [$a[0] + ($b[0] - $a[0]) * $t, $a[1] + ($b[1] - $a[1]) * $t - 3];
	}
	usort($above, static fn($p, $q) => $p[0] <=> $q[0]);
	$body[] = litForest(forest($above, 12 + $i * 2, 26 + $i * 4, 6, [], 2), '#10143a', '#4c57a8', 1.3, .5);
}
$path = static fn(string $d, float $w): string => '<path d="' . $d . '" fill="none" stroke="#05071c" stroke-width="' . f($w + 1) . '" opacity=".55" stroke-linecap="round" stroke-linejoin="round" transform="translate(0 3.2)"/>'
	. '<path d="' . $d . '" fill="none" stroke="#373f8b" stroke-width="' . f($w) . '" stroke-linecap="round" stroke-linejoin="round"/>'
	. '<path d="' . $d . '" fill="none" stroke="#8a95e5" stroke-width="1" opacity=".42" stroke-linecap="round" stroke-linejoin="round" transform="translate(0 -1.7)"/>';
$body[] = $path($trail, 4.2);
// a lantern at each turn
foreach ([1, 2, 3, 4] as $i) {
	$lantern($turns[$i][0] + ($i % 2 ? 2 : -2), $turns[$i][1] - 1);
}
// pines and bushes below each leg (some in front of the path), bigger pines at the spur's foot
for ($i = 0; $i < count($turns) - 2; $i++) {
	$a = $turns[$i];
	$b = $turns[$i + 1];
	$leg = [];
	foreach ([0.08, 0.3, 0.52, 0.74, 0.94] as $t) {
		$leg[] = [$a[0] + ($b[0] - $a[0]) * $t, $a[1] + ($b[1] - $a[1]) * $t + 11];
	}
	usort($leg, static fn($p, $q) => $p[0] <=> $q[0]);
	$d = forest($leg, 14 + $i * 3, 32 + $i * 6, 10, [], 3);
	for ($k = 0; $k < 3; $k++) {
		$t = rnd(0.2, 0.8);
		$d .= broadleaf($a[0] + ($b[0] - $a[0]) * $t, $a[1] + ($b[1] - $a[1]) * $t + 6, rnd(10, 16));
	}
	$body[] = litForest($d, '#0e1236', '#4a54a3', 1.4, .55);
}
$body[] = litForest(forest([[556, 1060], [600, 1064], [640, 1066], [672, 1068]], 40, 80, 7, [], 2), '#0c1033', '#434d9d', 1.6, .5);

// where the channel narrows to the lip: a stone at each corner, the water breaking white against them
$body[] = '<path d="M462 676L465 667L471 664L476 668L477 676ZM517 676L519 668L525 664L531 667L534 676Z" fill="#0b0e2e"/>'
	. '<path d="M465 667L471 664L476 668M519 668L525 664L531 667" fill="none" stroke="#a3adf2" stroke-width="1.1" opacity=".5" stroke-linejoin="round"/>'
	. '<g fill="#e8ecff" filter="url(#blur2)" opacity=".55"><ellipse cx="478" cy="671" rx="5" ry="2.4"/><ellipse cx="515" cy="670" rx="5" ry="2.4"/><ellipse cx="496" cy="664" rx="9" ry="1.6"/></g>';

// ---- 4f. the stone bridge just above the lip: an arch of cut stone with its ring and keystone, courses of stone, a
// parapet lit along its top, a lantern at each end; and the path from the castle gate down the bluff's edge to it ----
$defs[] = '<linearGradient id="g-bridge" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2d357b"/><stop offset=".45" stop-color="#20275d"/><stop offset="1" stop-color="#151a47"/></linearGradient>';
$body[] = '<path d="M444 622Q498 614 554 622V668H536.5V666A36 22 0 0 0 463.5 666V668H444Z" fill="url(#g-bridge)"/>';
$ring = 'M543 666A43 28 0 0 0 457 666';
$joints = '';
for ($k = 0; $k <= 10; $k++) {
	$a = M_PI * (0.05 + 0.9 * $k / 10);
	$joints .= 'M' . f(500 + 36.5 * cos($a)) . ' ' . f(666 - 22.3 * sin($a)) . 'L' . f(500 + 43 * cos($a)) . ' ' . f(666 - 28 * sin($a));
}
foreach ([[630, 0], [638, 9], [646, 4]] as [$y, $off]) {
	$joints .= 'M446 ' . $y . 'H' . ($y < 640 ? 552 : 472) . ($y >= 640 ? 'M528 ' . $y . 'H552' : '');
	for ($x = 452 + $off; $x < 552; $x += 15) {
		if ($y < 640 || $x < 470 || $x > 530) {
			$joints .= 'M' . $x . ' ' . ($y - 8) . 'V' . $y;
		}
	}
}
$body[] = '<path d="' . $joints . '" fill="none" stroke="#0a0d2c" stroke-width="1" opacity=".7"/>'
	. '<path d="' . $ring . '" fill="none" stroke="#2f3880" stroke-width="1.4" opacity=".8"/>'
	. '<path d="M495.5 641.5h9l-1.6 -6.4h-5.8Z" fill="#2c3478" stroke="#0a0d2c" stroke-width=".8"/>'
	. '<path d="M536.5 666A36 22 0 0 0 463.5 666" fill="none" stroke="#04061a" stroke-width="3.2"/>'
	. '<path d="M528 650A30 16 0 0 0 502 644.2" fill="none" stroke="#7d88d8" stroke-width=".9" opacity=".35"/>';
$body[] = '<path d="M443 622V614Q498 606 555 614V622Q498 614 443 622Z" fill="#252c6c"/>'
	. '<path d="M443 614Q498 606 555 614" fill="none" stroke="#c9d1ff" stroke-width="1.4" opacity=".62" filter="url(#softglow)"/>'
	. '<path d="M443 611h5v3h-5ZM550 611h5v3h-5Z" fill="#2a3274"/>'
	. '<path d="M554.5 614V668" fill="none" stroke="#b9c3ee" stroke-width="1.2" opacity=".45" filter="url(#softglow)"/>';
$lantern(446, 611, 8);
$lantern(552, 611, 8);
// from the gate along the bluff's edge to the bridge
$body[] = $path('M417 559Q426 568 430 580T440 604Q444 614 446 621', 3.8);
$lantern(433, 590, 9);

// ---- 4g. where the falls hits the pool: white water churning, a cloud of spray and mist rising from it, rings
// spreading over the pool and foam drifting off toward the lake, the falls and the gorge's walls mirrored in the
// water and broken by the rings, wet stones half under water
$pool = array_merge($shoreL, [[441, 1214], [780, 1214], [780, WATER + 4], [752, WATER + 4]], [[538, $poolY]]);
$defs[] = '<clipPath id="poolclip"><path d="' . pts($pool, true) . '"/></clipPath>';
$defs[] = '<linearGradient id="g-fade" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".9"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient>';
$defs[] = '<mask id="poolfade" maskUnits="userSpaceOnUse" x="420" y="' . $poolY . '" width="380" height="150"><rect x="420" y="' . $poolY . '" width="380" height="150" fill="url(#g-fade)"/></mask>';
$mirror = static fn(array $p): array => array_map(static fn($q) => [$q[0], 2 * $poolY - $q[1]], $p);
$walls = pts($mirror(array_merge($gorgeL, [[420, $poolY], [420, $lipY]])), true) . pts($mirror($spur), true);
$fallsMirror = '';
for ($y = $poolY + 5; $y < $poolY + 96; $y += rnd(3.5, 6.5)) {
	$t = ($y - $poolY) / 96;
	$w = (60 - 30 * $t) * rnd(0.55, 1.0);
	$fallsMirror .= '<rect x="' . f(502 - $w / 2 + rnd(-4, 4)) . '" y="' . f($y) . '" width="' . f($w) . '" height="' . f(rnd(1.2, 2.4)) . '" rx="1" opacity="' . number_format(0.3 * (1 - $t), 2) . '"/>';
}
$rings = '';
foreach ([[26, .5], [44, .4], [66, .3], [94, .21], [128, .14], [168, .08]] as [$rx, $o]) {
	$rings .= '<ellipse cx="502" cy="' . ($poolY + 3) . '" rx="' . $rx . '" ry="' . f($rx * 0.15) . '" opacity="' . $o . '" stroke-dasharray="' . f($rx * 0.55) . ' ' . f($rx * 0.16) . '"/>';
}
$drift = '';
for ($k = 0; $k < 10; $k++) {
	$sx = 506 + rnd(-8, 30);
	$sy = $poolY + rnd(5, 12);
	$ex = $sx + rnd(70, 200);
	$ey = $sy + rnd(8, 40);
	$drift .= 'M' . f($sx) . ' ' . f($sy) . 'Q' . f(($sx + $ex) / 2) . ' ' . f(($sy + $ey) / 2 - rnd(2, 8)) . ' ' . f($ex) . ' ' . f($ey);
}
$flats = '';
for ($k = 0; $k < 16; $k++) {   // foam spreading flat over the water
	$dx = rnd(-46, 70);
	$flats .= '<ellipse cx="' . f(502 + $dx) . '" cy="' . f($poolY + 4 + abs($dx) * 0.12 + rnd(0, 6)) . '" rx="' . f(rnd(6, 18)) . '" ry="' . f(rnd(1, 2.2)) . '" opacity="' . number_format(max(0.06, 0.34 - abs($dx) / 260), 2) . '"/>';
}
$body[] = '<g clip-path="url(#poolclip)"><g mask="url(#poolfade)"><path d="' . $walls . '" fill="#090c2c" opacity=".55" filter="url(#blur2)"/></g>'
	. '<ellipse cx="502" cy="' . ($poolY + 26) . '" rx="70" ry="20" fill="#b8c2ff" opacity=".11" filter="url(#blur8)"/>'
	. '<g fill="#c9d2ff" filter="url(#blur2)">' . $fallsMirror . '</g>'
	. '<g fill="none" stroke="#b9c3f6" stroke-width="1">' . $rings . '</g>'
	. '<path d="' . $drift . '" fill="none" stroke="#c9d2ff" stroke-width=".9" opacity=".28" stroke-dasharray="22 6 12 9" stroke-linecap="round"/>'
	. '<g fill="#dfe5ff" filter="url(#blur2)">' . $flats . '</g></g>';
// wet stones half under water, foam on the side facing the falls
$stones = '';
$wetRims = '';
$froth = '';
foreach ([[477, $poolY + 4, 18, 7], [532, $poolY + 7, 24, 8], [557, $poolY + 2, 13, 5], [459, $poolY + 16, 13, 5]] as [$x, $y, $w, $h]) {
	$stones .= 'M' . f($x - $w / 2) . ' ' . f($y) . 'L' . f($x - $w * 0.3) . ' ' . f($y - $h * 0.75) . 'L' . f($x + $w * 0.05) . ' ' . f($y - $h) . 'L' . f($x + $w * 0.36) . ' ' . f($y - $h * 0.6) . 'L' . f($x + $w / 2) . ' ' . f($y) . 'Z';
	$wetRims .= 'M' . f($x - $w * 0.3) . ' ' . f($y - $h * 0.75) . 'L' . f($x + $w * 0.05) . ' ' . f($y - $h) . 'L' . f($x + $w * 0.36) . ' ' . f($y - $h * 0.6);
	$toward = $x < 502 ? 1 : -1;
	$froth .= '<ellipse cx="' . f($x + $toward * $w * 0.42) . '" cy="' . f($y - 0.5) . '" rx="' . f($w * 0.3) . '" ry="1.8"/><ellipse cx="' . f($x) . '" cy="' . f($y + 0.8) . '" rx="' . f($w * 0.58) . '" ry="1.2" opacity=".6"/>';
}
// the churning white water, spray thrown up and out, droplets in the mist
$foam = '';
for ($k = 0; $k < 40; $k++) {
	$foam .= '<ellipse cx="' . f(502 + rnd(-32, 36)) . '" cy="' . f($poolY + rnd(-7, 8)) . '" rx="' . f(rnd(4, 14)) . '" ry="' . f(rnd(1.5, 4.5)) . '" opacity="' . number_format(rnd(0.22, 0.6), 2) . '"/>';
}
$spurts = '';
for ($k = 0; $k < 16; $k++) {
	$x = 502 + rnd(-30, 34);
	$dir = $x < 502 ? -1 : 1;
	$y = $poolY - rnd(0, 5);
	$spurts .= 'M' . f($x) . ' ' . f($y) . 'q' . f($dir * rnd(1, 4)) . ' ' . f(-rnd(8, 22)) . ' ' . f($dir * rnd(5, 12)) . ' ' . f(-rnd(12, 30));
}
$drops = '';
for ($k = 0; $k < 30; $k++) {
	$dx = rnd(-50, 54);
	$drops .= '<circle cx="' . f(502 + $dx) . '" cy="' . f($poolY - rnd(6, 50) * (1 - min(0.85, abs($dx) / 64))) . '" r="' . f(rnd(0.6, 1.4)) . '" opacity="' . number_format(rnd(0.25, 0.7), 2) . '"/>';
}
$body[] = '<ellipse cx="502" cy="' . ($poolY - 10) . '" rx="74" ry="30" fill="#c9d1ff" opacity=".2" filter="url(#blur8)"/>';
$body[] = '<path d="' . $stones . '" fill="#0a0c27"/><path d="' . $wetRims . '" fill="none" stroke="#a3adf2" stroke-width="1.1" opacity=".5" stroke-linejoin="round" filter="url(#softglow)"/>'
	. '<g fill="#e6ebff" filter="url(#blur2)" opacity=".7">' . $froth . '</g>';
$body[] = '<g fill="#e8ecff" filter="url(#blur2)">' . $foam . '</g>'
	. '<ellipse cx="502" cy="' . ($poolY - 1) . '" rx="34" ry="8" fill="#f2f5ff" opacity=".5" filter="url(#softglow)"/>';
$body[] = '<path d="' . $spurts . '" fill="none" stroke="#e6ebff" stroke-width="1.1" stroke-linecap="round" opacity=".3" filter="url(#blur2)"/>'
	. '<g fill="#eef2ff">' . $drops . '</g>';
$body[] = fog(502, $poolY - 22, 100, 40, .9) . fog(508, $poolY - 70, 66, 50, .45) . fog(566, $poolY + 2, 160, 22, .5)
	. fog(468, $poolY + 6, 80, 16, .34) . fog(506, 910, 66, 28, .18);

// ---- 5. the boathouse at the spur's foot, its dock, a boat; the lanterns' light -----------------------------------------
$body[] = '<path d="M650 ' . (WATER - 2) . 'h110v6h-110Z M696 ' . (WATER - 2) . 'V1040L717 1024L738 1040V' . (WATER - 2) . 'Z" fill="#12163e"/>'
	. '<path d="M717 1024L738 1040" fill="none" stroke="#b9c2ff" stroke-width="1.6" opacity=".5" filter="url(#softglow)"/>'
	. '<path d="M656 ' . (WATER + 4) . 'q18 7 38 0l-3 -5h-32Z" fill="#0d1034"/><path d="M657 ' . (WATER - 1) . 'h33" fill="none" stroke="#a3adf2" stroke-width="1" opacity=".45"/>';
$body[] = '<rect x="713" y="1042" width="6" height="9" rx="1" fill="#ffd27a" filter="url(#lightglow)"/>'
	. '<rect x="712" y="' . (WATER + 6) . '" width="8" height="26" rx="3" fill="#ffc062" opacity=".3" filter="url(#blur2)"/>';
$lantern(758, WATER - 2, 12);
$pools = '';
$lights = '';
foreach ($lamps as [$x, $y]) {
	$pools .= '<ellipse cx="' . f($x) . '" cy="' . f($y + 10) . '" rx="16" ry="6"/>';
	$lights .= '<circle cx="' . f($x) . '" cy="' . f($y) . '" r="2.4"/>';
}
$body[] = '<path d="' . $posts . '" fill="#0a0c2a"/>';
$body[] = '<g fill="url(#warm)" opacity=".26">' . $pools . '</g>';
$body[] = '<g fill="#ffd58a" filter="url(#lightglow)">' . $lights . '</g>';
$body[] = '<rect x="755" y="' . (WATER + 4) . '" width="6" height="20" rx="3" fill="#ffc062" opacity=".28" filter="url(#blur2)"/>';
$GLOBALS['rng'] = null;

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
