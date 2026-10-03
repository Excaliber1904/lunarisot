<?php
/**
 * moonart/login.php - the Lunaris Client's login background, Option A (wheel and login art chat, D52): our own painting
 * as one SVG (2560 x 1440), meant to be drawn by headless Edge into deploy/ltc/client/data/images/background.png.
 * DROPPED by the owner after its first figures (D58, 2026-10-03): the login screen uses an AI painting instead
 * (deploy/ltc/client/data/images/SOURCES.txt). Kept for the record and as a base for later scripted art; not in
 * render.ps1. With login_land.php (castle, road, ledges) and login_figures.php (the figures, unfinished).
 * The owner's brief: "a sorcerer, knight, druid and paladin getting ready
 * to fiercely face off against a werewolf creature with a big moon in the background and detailed castle nearby.
 * environment should be dark but not too dark, should be some mist, i want a lot of detail here".
 *
 * The website's style (land.php: concave mountains lit toward the moon, mist broken into wisps, moonlit rims, the castle
 * with our banner, pines, fireflies), with the layout of deploy/LOGIN-ART-RESEARCH.md sections 2-4: the client covers
 * the window with the picture and crops it evenly, the logo and the login box sit in the middle, the bottom panels
 * along the foot. So the heroes stand in x 170-680 and the werewolf in x 1880-2400 (y 230-1040), the big moon behind
 * the werewolf at (2100, 470), and the middle (x 700-1860, y 150-960) stays calm: mist, the valley, the castle road.
 *
 *   tools\php\php.exe tools\moonart\login.php <output svg> [--seed N] [--moon <moon png>] [--guides] [--only <part>]
 *     --moon     our moon picture (moon.php --master 2048 --sizes 1024), put in as data so Edge needs no file access
 *     --guides   draws the UI's rectangles at the smallest window over the picture (for checking the layout)
 *     --only     a figure alone on a plain ground, large (knight, paladin, sorcerer, druid, werewolf): for drawing them
 */

if (PHP_SAPI !== 'cli') {
	exit;
}
$outFile = $argv[1] ?? '';
if ($outFile === '') {
	fwrite(STDERR, "usage: login.php <output svg> [--seed N] [--moon <png>] [--guides] [--only <part>]\n");
	exit(2);
}
$seed = 1212;
$moonFile = '';
$guides = false;
$only = '';
foreach ($argv as $i => $a) {
	if ($a === '--seed' && isset($argv[$i + 1])) {
		$seed = (int)$argv[$i + 1];
	} elseif ($a === '--moon' && isset($argv[$i + 1])) {
		$moonFile = $argv[$i + 1];
	} elseif ($a === '--guides') {
		$guides = true;
	} elseif ($a === '--only' && isset($argv[$i + 1])) {
		$only = $argv[$i + 1];
	}
}
mt_srand($seed);

const W = 2560;
const H = 1440;
const MX = 2100;    // the moon's centre, behind the werewolf
const MY = 470;
const MR = 285;     // its disc's radius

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
function wobble(float $x, array $waves): float
{
	$v = 0.0;
	foreach ($waves as [$freq, $phase, $amp]) {
		$v += sin($x * $freq + $phase) * $amp;
	}
	return $v;
}
/** A soft fog bank: a gradient ellipse broken into wisps by noise. */
function fog(float $cx, float $cy, float $rx, float $ry, float $opacity, string $fill = 'url(#fogfill)'): string
{
	return '<ellipse cx="' . f($cx) . '" cy="' . f($cy) . '" rx="' . f($rx) . '" ry="' . f($ry) . '" fill="' . $fill . '" opacity="' . $opacity . '" filter="url(#wisp)"/>';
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
/** Trees with moonlit edges: a light copy shifted toward the moon (to the right here) behind the dark ones. */
function litForest(string $d, string $dark, string $light, float $shift, float $lightOpacity): string
{
	return '<g><path d="' . $d . '" fill="' . $light . '" opacity="' . $lightOpacity . '" transform="translate(' . f($shift) . ' ' . f(-abs($shift) * 0.5) . ')"/><path d="' . $d . '" fill="' . $dark . '"/></g>';
}

/**
 * One mountain in the website's manner (land.php): concave slopes, a shoulder, a main ridge with its face away from the
 * moon in shade and fine strokes down it, snow above the snow line, moonlight along the edge that faces the moon.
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
		$ff = static fn(float $u): float => 0.55 * pow($u, 0.78) + 0.45 * pow($u, 1.15);
		$y = $sy + $h * ($t < 0.06 ? $ff(0.06) * pow($t / 0.06, 1.7) : $ff($t));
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
	$away = $sx < MX ? -1 : 1;
	$hwAway = $away < 0 ? $hwL : $hwR;
	$hwLit = $away < 0 ? $hwR : $hwL;
	$spine = [];
	$footX = $sx + $away * $hwAway * rnd(0.10, 0.22);
	for ($i = 0; $i <= 24; $i++) {
		$t = $i / 24;
		$spine[] = [$sx + ($footX - $sx) * pow($t, 1.25) + wobble($sy + $t * 300, $waves) * 0.6, $sy + $h * $t];
	}
	$awaySlope = $away < 0 ? $left : $right;
	$shadow = array_merge($awaySlope, [[$sx + $away * $hwAway, $base + 40], [$footX, $base + 40]], array_reverse($spine));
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
	$svg .= '<g clip-path="url(#m-' . $id . ')">'
		. '<path d="' . pts($shadow, true) . '" fill="' . $c['shade'] . '" opacity="' . $c['shadeOpacity'] . '"/>'
		. '<path d="' . $strokes . '" stroke="' . $c['hatch'] . '" stroke-width="1.3" fill="none" opacity=".45" stroke-linecap="round"/>'
		. '<path d="' . $spurs . '" stroke="' . $c['rim'] . '" stroke-width="1.5" fill="none" opacity=".28" stroke-linecap="round"/>'
		. '</g>';
	$litSlope = $away < 0 ? $right : $left;
	$svg .= '<path d="' . pts(array_slice($litSlope, 0, 16)) . '" fill="none" stroke="' . $c['rim'] . '" stroke-width="1.8" stroke-linecap="round" opacity=".42" filter="url(#softglow)"/>';
	return [$svg, $sil];
}

require __DIR__ . '/login_land.php';
require __DIR__ . '/login_figures.php';

$defs = [];
$body = [];

// ---- paints and filters -------------------------------------------------------------------------------------------
$defs[] = '<filter id="softglow" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="1.6" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>';
$defs[] = '<filter id="lightglow" x="-400%" y="-400%" width="900%" height="900%"><feGaussianBlur stdDeviation="5" result="b"/><feGaussianBlur in="SourceGraphic" stdDeviation="1.2" result="c"/><feMerge><feMergeNode in="b"/><feMergeNode in="b"/><feMergeNode in="c"/></feMerge></filter>';
$defs[] = '<filter id="blur2" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="2"/></filter>';
$defs[] = '<filter id="blur6" x="-40%" y="-40%" width="180%" height="180%"><feGaussianBlur stdDeviation="6"/></filter>';
$defs[] = '<filter id="blur14" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="14"/></filter>';
$defs[] = '<filter id="blur40" x="-80%" y="-80%" width="260%" height="260%"><feGaussianBlur stdDeviation="40"/></filter>';
$defs[] = '<filter id="wisp" x="-15%" y="-60%" width="130%" height="220%"><feTurbulence type="fractalNoise" baseFrequency=".005 .028" numOctaves="4" seed="' . ($seed % 97) . '" result="n"/><feDisplacementMap in="SourceGraphic" in2="n" scale="90" xChannelSelector="R" yChannelSelector="G" result="d"/><feGaussianBlur in="d" stdDeviation="7"/></filter>';
$defs[] = '<filter id="snowsoft" x="-5%" y="-5%" width="110%" height="110%"><feGaussianBlur stdDeviation="1.2"/></filter>';
$defs[] = '<filter id="grain" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency=".9" numOctaves="2" seed="7" result="n"/><feColorMatrix in="n" type="saturate" values="0"/><feComponentTransfer><feFuncA type="linear" slope=".05"/></feComponentTransfer><feComposite in2="SourceGraphic" operator="in"/></filter>';
$defs[] = '<radialGradient id="fogfill"><stop offset="0" stop-color="#b9c0ff" stop-opacity=".9"/><stop offset=".55" stop-color="#9aa2ee" stop-opacity=".45"/><stop offset="1" stop-color="#8a92e0" stop-opacity="0"/></radialGradient>';
$defs[] = '<radialGradient id="fogwarm"><stop offset="0" stop-color="#ffcf9a" stop-opacity=".7"/><stop offset=".6" stop-color="#e09a6a" stop-opacity=".25"/><stop offset="1" stop-color="#c07a50" stop-opacity="0"/></radialGradient>';
$defs[] = '<radialGradient id="warm"><stop offset="0" stop-color="#ffe7a8"/><stop offset=".35" stop-color="#ffc062" stop-opacity=".7"/><stop offset="1" stop-color="#ff9a3c" stop-opacity="0"/></radialGradient>';
$defs[] = '<radialGradient id="fly"><stop offset="0" stop-color="#f4ffc2"/><stop offset=".3" stop-color="#d8ff7a" stop-opacity=".65"/><stop offset="1" stop-color="#9aff5a" stop-opacity="0"/></radialGradient>';
$defs[] = '<linearGradient id="g-sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#05081a"/><stop offset=".22" stop-color="#0a0f2c"/><stop offset=".45" stop-color="#131a46"/><stop offset=".62" stop-color="#1d2158"/><stop offset=".78" stop-color="#2a2566"/><stop offset="1" stop-color="#1b1a48"/></linearGradient>';
$defs[] = '<radialGradient id="g-halo" cx="' . MX . '" cy="' . MY . '" r="980" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#c9d2ff" stop-opacity=".46"/><stop offset=".18" stop-color="#9aa6f2" stop-opacity=".26"/><stop offset=".45" stop-color="#6b6fd0" stop-opacity=".11"/><stop offset="1" stop-color="#3a3a9a" stop-opacity="0"/></radialGradient>';
$defs[] = '<radialGradient id="g-moonair" cx="' . MX . '" cy="' . (MY + 420) . '" r="1100" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#8d98f0" stop-opacity=".22"/><stop offset=".5" stop-color="#6a70d4" stop-opacity=".09"/><stop offset="1" stop-color="#4a4fb0" stop-opacity="0"/></radialGradient>';
$defs[] = '<linearGradient id="g-far3" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#5157a6"/><stop offset="1" stop-color="#3a3f88"/></linearGradient>';
$defs[] = '<linearGradient id="g-far2" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3b428c"/><stop offset="1" stop-color="#2a2f6e"/></linearGradient>';
$defs[] = '<linearGradient id="g-far1" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#293071"/><stop offset="1" stop-color="#1d215a"/></linearGradient>';
$defs[] = '<linearGradient id="g-hill" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1e245a"/><stop offset="1" stop-color="#131843"/></linearGradient>';
$defs[] = '<linearGradient id="g-near" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#141a42"/><stop offset="1" stop-color="#0c102f"/></linearGradient>';
$defs[] = '<linearGradient id="g-ground" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#151a40"/><stop offset=".5" stop-color="#0e1231"/><stop offset="1" stop-color="#080a22"/></linearGradient>';
$defs[] = '<linearGradient id="g-rockface" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#0f1336"/><stop offset=".6" stop-color="#181d4a"/><stop offset="1" stop-color="#2a3170"/></linearGradient>';
$defs[] = '<linearGradient id="g-roof" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#141945"/><stop offset=".6" stop-color="#1c2358"/><stop offset="1" stop-color="#3a4590"/></linearGradient>';
$defs[] = '<linearGradient id="g-castle" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="1150" y2="0"><stop offset="0" stop-color="#10143a"/><stop offset=".72" stop-color="#181d4c"/><stop offset="1" stop-color="#2c3478"/></linearGradient>';
$defs[] = '<linearGradient id="g-round" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#05071c" stop-opacity=".55"/><stop offset=".45" stop-color="#05071c" stop-opacity="0"/><stop offset=".84" stop-color="#a3adf2" stop-opacity=".18"/><stop offset="1" stop-color="#05071c" stop-opacity=".1"/></linearGradient>';
$defs[] = '<linearGradient id="g-vignette-l" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#03040f" stop-opacity=".55"/><stop offset="1" stop-color="#03040f" stop-opacity="0"/></linearGradient>';
$defs[] = '<linearGradient id="g-vignette-b" x1="0" y1="1" x2="0" y2="0"><stop offset="0" stop-color="#03040f" stop-opacity=".6"/><stop offset="1" stop-color="#03040f" stop-opacity="0"/></linearGradient>';
$defs[] = '<linearGradient id="g-vignette-t" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#03040f" stop-opacity=".45"/><stop offset="1" stop-color="#03040f" stop-opacity="0"/></linearGradient>';

if ($only !== '') {
	// a figure alone, large, on a plain night ground with the moon's light from the right (for drawing them)
	$body[] = '<rect width="' . W . '" height="' . H . '" fill="url(#g-sky)"/>';
	$body[] = '<rect y="1320" width="' . W . '" height="120" fill="#0d1030"/>';
	$body[] = figure($only, 1280, 1320, 0.85, $defs);
	writeSvg($outFile, $defs, $body);
	exit;
}

// ---- 1. the sky: the night's gradient, the Milky Way, stars ---------------------------------------------------------
$body[] = '<rect width="' . W . '" height="' . H . '" fill="url(#g-sky)"/>';
$milky = '';
for ($i = 0; $i < 46; $i++) {
	$t = $i / 45;
	$x = -100 + $t * 1900;
	$y = 80 + $t * 520 + sin($t * 7.0) * 30;
	$milky .= '<ellipse cx="' . f($x + rnd(-40, 40)) . '" cy="' . f($y + rnd(-50, 50)) . '" rx="' . f(rnd(90, 190)) . '" ry="' . f(rnd(30, 70)) . '" transform="rotate(16 ' . f($x) . ' ' . f($y) . ')"/>';
}
$body[] = '<g fill="#8d93e6" opacity=".07" filter="url(#blur40)">' . $milky . '</g>';
$stars = '';
$bright = '';
for ($i = 0; $i < 1100; $i++) {
	$x = rnd(0, W);
	$y = rnd(0, 820) * rnd(0.35, 1.0);
	if (hypot($x - MX, $y - MY) < MR * 1.55) {
		continue;
	}
	$r = rnd() < 0.92 ? rnd(0.5, 1.2) : rnd(1.3, 2.0);
	$o = rnd(0.25, 0.9) * (1 - $y / 1000);
	$stars .= '<circle cx="' . f($x) . '" cy="' . f($y) . '" r="' . f($r) . '" opacity="' . f($o) . '"/>';
	if ($r > 1.6 && rnd() < 0.5) {
		$bright .= '<path d="M' . f($x - 7) . ' ' . f($y) . 'H' . f($x + 7) . 'M' . f($x) . ' ' . f($y - 7) . 'V' . f($y + 7) . '" opacity="' . f($o * 0.6) . '"/>';
	}
}
$body[] = '<g fill="#e8ecff">' . $stars . '</g><g stroke="#dfe5ff" stroke-width=".8" filter="url(#softglow)">' . $bright . '</g>';

// ---- 2. the moon: its halo, our moon picture, thin clouds across its top ------------------------------------------
$body[] = '<rect width="' . W . '" height="' . H . '" fill="url(#g-halo)"/>';
$body[] = '<circle cx="' . MX . '" cy="' . MY . '" r="' . (MR + 34) . '" fill="#dfe4ff" opacity=".16" filter="url(#blur14)"/>';
if ($moonFile !== '' && is_file($moonFile)) {
	// moon.php draws the disc at 330 of 768 px (radius over size 0.4297): the picture's size for our radius
	$size = MR / 0.4297;
	$body[] = '<image href="data:image/png;base64,' . base64_encode((string)file_get_contents($moonFile)) . '" x="' . f(MX - $size / 2) . '" y="' . f(MY - $size / 2) . '" width="' . f($size) . '" height="' . f($size) . '"/>';
} else {
	$body[] = '<circle cx="' . MX . '" cy="' . MY . '" r="' . MR . '" fill="#e9ecf8"/>';
}
// clouds: long thin bands, lit on the side toward the moon (a silver lining) and dark below
$clouds = '';
$linings = '';
foreach ([[1500, 300, 560, 22], [2380, 250, 420, 18], [1700, 610, 700, 26], [2250, 700, 520, 20], [900, 180, 520, 16], [600, 420, 460, 18]] as [$cx, $cy, $len, $th]) {
	for ($k = 0; $k < 7; $k++) {
		$x = $cx + rnd(-$len * 0.45, $len * 0.45);
		$y = $cy + rnd(-$th * 0.8, $th * 0.8);
		$rx = rnd($len * 0.18, $len * 0.34);
		$ry = rnd($th * 0.5, $th);
		$clouds .= '<ellipse cx="' . f($x) . '" cy="' . f($y) . '" rx="' . f($rx) . '" ry="' . f($ry) . '"/>';
		$toward = $y < MY ? 1 : -1;
		$linings .= '<ellipse cx="' . f($x + ($x < MX ? 6 : -6)) . '" cy="' . f($y + $toward * -4) . '" rx="' . f($rx * 0.9) . '" ry="' . f($ry * 0.6) . '"/>';
	}
}
$body[] = '<g fill="#0d1130" opacity=".55" filter="url(#wisp)">' . $clouds . '</g>';
$body[] = '<g fill="#aeb8f6" opacity=".2" filter="url(#wisp)">' . $linings . '</g>';

// ---- 3. three mountain ranges, farthest first, under the moon's air ------------------------------------------------
$body[] = '<rect width="' . W . '" height="' . H . '" fill="url(#g-moonair)"/>';
$ranges = [
	['far3', 840, [[820, 300, 260, 240], [1180, 360, 300, 280], [1560, 330, 280, 300], [1980, 280, 300, 260], [2380, 320, 280, 300]], ['body' => 'url(#g-far3)', 'shade' => '#2f3477', 'shadeOpacity' => .5, 'snow' => '#b5bdf0', 'snowLine' => .26, 'rim' => '#d4daff', 'hatch' => '#2a2f6c']],
	['far2', 890, [[640, 250, 240, 230], [1040, 300, 300, 260], [1420, 270, 260, 280], [1860, 300, 300, 250], [2260, 260, 260, 260]], ['body' => 'url(#g-far2)', 'shade' => '#232861', 'shadeOpacity' => .55, 'snow' => '#9aa3e2', 'snowLine' => .24, 'rim' => '#c6ceff', 'hatch' => '#1f2458']],
	['far1', 950, [[880, 200, 260, 230], [1290, 230, 240, 260], [1700, 210, 260, 240], [2120, 190, 240, 220]], ['body' => 'url(#g-far1)', 'shade' => '#171b4c', 'shadeOpacity' => .6, 'snow' => '#7e87cc', 'snowLine' => .22, 'rim' => '#b8c1ff', 'hatch' => '#141846']],
];
foreach ($ranges as [$id, $base, $peaks, $c]) {
	foreach ($peaks as $n => [$x, $h, $hwL, $hwR]) {
		[$svg] = mountain($id . $n, $x + rnd(-20, 20), $base, $h * rnd(0.92, 1.08), $hwL, $hwR, $c);
		$body[] = $svg;
	}
	$body[] = fog(1500, $base - 10, 1300, 40, .32);
}

// ---- 4. the valley: mist, the river of fog, the hills with forest ---------------------------------------------------
$body[] = fog(1300, 930, 1100, 70, .5);
$body[] = fog(1750, 980, 900, 60, .45);
$hillL = jag([600, 990], [1500, 1010], 18, 6);
$hillR = jag([1450, 1000], [2600, 975], 20, 6);
$body[] = '<path d="M600 1100L' . substr(pts($hillL), 1) . 'L1500 1100Z" fill="url(#g-hill)"/>';
$body[] = '<path d="M1450 1100L' . substr(pts($hillR), 1) . 'L2600 1100Z" fill="url(#g-hill)"/>';
$body[] = litForest(forest($hillL, 18, 46, 120, [], 4), '#141a48', '#5d68b8', 1.6, .5);
$body[] = litForest(forest($hillR, 18, 50, 150, [], 4), '#141a48', '#6a75c4', -1.6, .55);
$body[] = fog(1200, 1040, 900, 50, .55);

// ---- 5. the castle on its crag, left, with the road down the crag from its gate (castle() draws it) ------------------
$body[] = castle($defs);

// ---- 6. the foreground: the heroes' ledge (left), the werewolf's outcrop (right), the dip between -----------------
$body[] = ground($defs);

// ---- 8. the figures ----------------------------------------------------------------------------------------------
$body[] = figures($defs);

// ---- 9. low mist over the ground, fireflies, framing pines, the vignette ------------------------------------------
$body[] = fog(1250, 1180, 900, 60, .38);
$body[] = fog(400, 1330, 520, 50, .28);
$body[] = fog(2150, 1340, 520, 50, .3);
$flies = '';
for ($i = 0; $i < 60; $i++) {
	$side = $i % 2;
	$x = $side ? rnd(2250, 2560) : rnd(0, 420);
	$y = rnd(1080, 1430);
	$r = rnd(5, 12);
	$flies .= '<circle cx="' . f($x) . '" cy="' . f($y) . '" r="' . f($r) . '" opacity="' . f(rnd(0.35, 0.9)) . '"/>';
}
$body[] = '<g fill="url(#fly)">' . $flies . '</g>';
$frameL = jag([-40, 1380], [150, 1440], 8, 4);
$body[] = litForest(pine(40, 1460, 760, 0.01) . pine(120, 1470, 520, -0.02), '#070a20', '#3a4590', 2.2, .5);
$body[] = litForest(pine(2530, 1460, 780, -0.01) . pine(2450, 1470, 480, 0.02), '#070a20', '#5d68b8', -2.6, .6);
$body[] = '<rect width="420" height="' . H . '" fill="url(#g-vignette-l)"/>';
$body[] = '<rect x="' . W . '" width="420" height="' . H . '" fill="url(#g-vignette-l)" transform="scale(-1 1) translate(-' . (2 * W) . ' 0)"/>';
$body[] = '<rect y="1160" width="' . W . '" height="280" fill="url(#g-vignette-b)"/>';
$body[] = '<rect width="' . W . '" height="160" fill="url(#g-vignette-t)"/>';
$body[] = '<rect width="' . W . '" height="' . H . '" fill="#ffffff" filter="url(#grain)"/>';

if ($guides) {
	// the UI at the smallest window (1020 x 644): the visible part, the logo, the login box, the bottom panels
	$g = '<g fill="none" stroke-width="4" stroke-dasharray="18 10" opacity=".9">'
		. '<rect x="140" y="0" width="2280" height="1440" stroke="#ff4d4d"/>'
		. '<rect x="699" y="148" width="1162" height="322" stroke="#ffd24d"/>'
		. '<rect x="855" y="479" width="850" height="482" stroke="#4dff88"/>'
		. '<rect x="162" y="1105" width="2236" height="286" stroke="#4dc3ff"/>'
		. '<rect x="170" y="230" width="510" height="810" stroke="#ff8af0"/>'
		. '<rect x="1880" y="230" width="520" height="810" stroke="#ff8af0"/>'
		. '</g>';
	$body[] = $g;
}

writeSvg($outFile, $defs, $body);

function writeSvg(string $file, array $defs, array $body): void
{
	$svg = '<svg xmlns="http://www.w3.org/2000/svg" width="' . W . '" height="' . H . '" viewBox="0 0 ' . W . ' ' . H . '">'
		. '<defs>' . implode('', $defs) . '</defs>' . implode("\n", $body) . '</svg>';
	file_put_contents($file, $svg);
	printf("%s: %.1f KB\n", basename($file), strlen($svg) / 1024);
}
