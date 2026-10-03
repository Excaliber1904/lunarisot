<?php
/**
 * wheelart/wheel.php - the Lunaris Client's Wheel of Destiny art (wheel chat, D52), drawn here as SVG and rendered by
 * headless Edge (render.ps1), the same way the website's art is made (tools/moonart). Nothing is copied or downloaded:
 * the shapes are computed from the wheel's layout (36 slices in five rings, the outer two rings only in the middle 60
 * degrees of each quarter, as the Standard Client lays them out, deploy/WHEEL-RESEARCH.md 7.1) and the colours are ours.
 *
 *   tools\php\php.exe deploy\ltc\wheelart\wheel.php <work dir> [--look a|b|c] [--sizes 523,431,361]
 *
 * For each size S and look it writes, into the work dir:
 *   base-<look>-<S>.svg     the plate: every slice in its empty look, the hub and the corner sockets
 *   lines-<look>-<S>.svg    the lines between slices and the rim (drawn over the fills, so their edges stay crisp)
 *   sheet-<look>-<S>.svg    one sprite sheet: per ring, the fill at 16 levels (filled from the inner edge outward, by
 *                           area), the outline and a soft glow, all white (the client tints them by domain and state)
 * and once per size wheel_geometry_<S>.lua for the client: the rings, every slice's ring, angles, sprite rect, rotation
 * and icon point, and the sheet's clips. Angles are degrees clockwise from north; a slice's sprite points north in the
 * sheet and the client turns it into place (OTClient turns clockwise for positive degrees and pivots on the corner of
 * the centre pixel: the rects below already allow for that, WHEEL-RESEARCH 7.3).
 */

if (PHP_SAPI !== 'cli') {
	exit;
}
$work = $argv[1] ?? '';
if ($work === '' || (!is_dir($work) && !mkdir($work, 0775, true))) {
	fwrite(STDERR, "usage: wheel.php <work dir> [--look a|b|c] [--sizes 523,431,361]\n");
	exit(2);
}
$looks = ['a', 'b', 'c'];
$sizes = [523, 431, 361];
foreach ($argv as $i => $a) {
	if ($a === '--look' && isset($argv[$i + 1])) {
		$looks = explode(',', $argv[$i + 1]);
	}
	if ($a === '--sizes' && isset($argv[$i + 1])) {
		$sizes = array_map('intval', explode(',', $argv[$i + 1]));
	}
}

const LEVELS = 16;

// ---- the layout ---------------------------------------------------------------------------------------------------
// slot id => [ring, centre angle, span] (Canary's slot ids, WheelSlots_t; Green top left 270-360, Red top right 0-90,
// Purple bottom right 90-180, Blue bottom left 180-270; checked against the server's neighbour lists)
const SLOTS = [
	15 => [0, 315, 90], 16 => [0, 45, 90], 22 => [0, 135, 90], 21 => [0, 225, 90],
	14 => [1, 292.5, 45], 9 => [1, 337.5, 45], 10 => [1, 22.5, 45], 17 => [1, 67.5, 45],
	23 => [1, 112.5, 45], 28 => [1, 157.5, 45], 27 => [1, 202.5, 45], 20 => [1, 247.5, 45],
	13 => [2, 285, 30], 8 => [2, 315, 30], 3 => [2, 345, 30], 4 => [2, 15, 30], 11 => [2, 45, 30], 18 => [2, 75, 30],
	24 => [2, 105, 30], 29 => [2, 135, 30], 34 => [2, 165, 30], 33 => [2, 195, 30], 26 => [2, 225, 30], 19 => [2, 255, 30],
	7 => [3, 300, 30], 2 => [3, 330, 30], 5 => [3, 30, 30], 12 => [3, 60, 30],
	30 => [3, 120, 30], 35 => [3, 150, 30], 32 => [3, 210, 30], 25 => [3, 240, 30],
	1 => [4, 315, 60], 6 => [4, 45, 60], 36 => [4, 135, 60], 31 => [4, 225, 60],
];
const RING_SPAN = [90, 45, 30, 30, 60];
// domain of a slot by its angle: 0 Green (top left), 1 Red (top right), 2 Blue (bottom left), 3 Purple (bottom right)
function domainOf(float $angle): int
{
	if ($angle >= 270) {
		return 0;
	}
	if ($angle < 90) {
		return 1;
	}
	return $angle < 180 ? 3 : 2;
}

// the wheel at size S: ring width w, the hub's radius = w, ring i from w(i+1) to w(i+2)
function geometry(int $S): array
{
	$w = round($S * 38 / 523, 3);
	$rings = [];
	for ($i = 0; $i < 5; $i++) {
		$rings[$i] = [$w * ($i + 1), $w * ($i + 2)];
	}
	return ['S' => $S, 'C' => $S / 2, 'w' => $w, 'hub' => $w, 'rings' => $rings];
}

function pt(float $cx, float $cy, float $r, float $deg): array
{
	$a = deg2rad($deg);
	return [$cx + $r * sin($a), $cy - $r * cos($a)];
}

function f(float $v): string
{
	return rtrim(rtrim(sprintf('%.3f', $v), '0'), '.');
}

// an annular sector as an SVG path (angles clockwise from north)
function sectorPath(float $cx, float $cy, float $r0, float $r1, float $a0, float $a1): string
{
	$large = ($a1 - $a0) > 180 ? 1 : 0;
	[$x1, $y1] = pt($cx, $cy, $r1, $a0);
	[$x2, $y2] = pt($cx, $cy, $r1, $a1);
	[$x3, $y3] = pt($cx, $cy, $r0, $a1);
	[$x4, $y4] = pt($cx, $cy, $r0, $a0);
	if ($r0 <= 0.01) {
		return sprintf('M%s %s L%s %s A%s %s 0 %d 1 %s %s Z', f($cx), f($cy), f($x1), f($y1), f($r1), f($r1), $large, f($x2), f($y2));
	}
	return sprintf('M%s %s A%s %s 0 %d 1 %s %s L%s %s A%s %s 0 %d 0 %s %s Z', f($x1), f($y1), f($r1), f($r1), $large, f($x2), f($y2),
		f($x3), f($y3), f($r0), f($r0), $large, f($x4), f($y4));
}

// a canonical sprite (pointing north) of ring i: its size (odd), and where the wheel's centre sits in it
function spriteBox(array $g, int $ring): array
{
	[$r0, $r1] = $g['rings'][$ring];
	$s = RING_SPAN[$ring] / 2;
	$pad = 3;
	$w = (int)ceil(2 * $r1 * sin(deg2rad($s))) + 2 * $pad;
	$h = (int)ceil($r1 - $r0 * cos(deg2rad($s))) + 2 * $pad;
	if ($w % 2 === 0) {
		$w++;
	}
	if ($h % 2 === 0) {
		$h++;
	}
	return ['w' => $w, 'h' => $h, 'cx' => $w / 2, 'cy' => $pad + $r1, 'd' => $pad + $r1 - $h / 2];
}

// ---- the looks ----------------------------------------------------------------------------------------------------
// colours per domain (Green, Red, Blue, Purple): neighbours differ in lightness, so the domains read apart without
// colour too; the client also has a colour-blind palette of its own. Every look has the engraved maze on its plate,
// gold filigree in the gaps and the corners, and the round icon inlays.
const LOOKS = [
	'a' => [ // Classic Stone: grey stone with an engraved maze and gold, colours of the real wheel's family (the closest)
		'name' => 'Classic Stone',
		'plate' => ['#3b3c42', '#202126'], 'rim' => '#d6b25c', 'rimDark' => '#6e5322', 'notch' => '#1b1c20',
		'line' => '#08080a', 'lineWidth' => 2.2, 'ringLine' => 'rgba(230,200,120,0.24)',
		'slate' => '#27282d', 'empty' => 0.10, 'stone' => 0.08, 'domains' => ['#7cbf3a', '#c8365f', '#2a9fb8', '#9c45cf'],
		'fill' => 'soft', 'hubRing' => '#d6b25c', 'maze' => ['rgba(0,0,0,0.42)', 'rgba(255,255,255,0.07)'],
	],
	'b' => [ // Gold Moon: our navy plate, gold rim and lines, jewel colours with a soft light
		'name' => 'Gold Moon',
		'plate' => ['#141c45', '#0a0f29'], 'rim' => '#d9b45a', 'rimDark' => '#7a5d22', 'notch' => '#0c1230',
		'line' => '#060914', 'lineWidth' => 2.2, 'ringLine' => 'rgba(217,180,90,0.30)',
		'slate' => '#141a36', 'empty' => 0.22, 'stone' => 0.06, 'domains' => ['#45b873', '#b52a40', '#2a5cb4', '#b07ee6'],
		'fill' => 'soft', 'hubRing' => '#d9b45a', 'maze' => ['rgba(0,0,0,0.40)', 'rgba(150,170,255,0.06)'],
	],
	'c' => [ // Stained Glass: dark lead between the panes, deep glass colours with a mottled light
		'name' => 'Stained Glass',
		'plate' => ['#191b26', '#0b0c12'], 'rim' => '#d9b45a', 'rimDark' => '#5a4518', 'notch' => '#101118',
		'line' => '#07080c', 'lineWidth' => 4.0, 'ringLine' => 'rgba(217,180,90,0.20)',
		'slate' => '#18191f', 'empty' => 0.28, 'stone' => 0.07, 'domains' => ['#22a35c', '#c4262f', '#2150d6', '#8a35d6'],
		'fill' => 'glass', 'hubRing' => '#a8822e', 'maze' => ['rgba(0,0,0,0.45)', 'rgba(255,255,255,0.05)'],
	],
];

// the colour-blind palette (Okabe-Ito: bluish green, vermilion, sky blue, reddish purple), the client's option; only
// the plate's empty slices carry colour in the art, so each look gets a second plate (the fills are tinted in the client)
const COLOUR_BLIND = ['#009e73', '#d55e00', '#56b4e9', '#cc79a7'];

function mix(string $hexA, string $hexB, float $t): string
{
	$a = sscanf($hexA, '#%02x%02x%02x');
	$b = sscanf($hexB, '#%02x%02x%02x');
	return sprintf('#%02x%02x%02x', (int)round($a[0] + ($b[0] - $a[0]) * $t), (int)round($a[1] + ($b[1] - $a[1]) * $t), (int)round($a[2] + ($b[2] - $a[2]) * $t));
}

function svgOpen(int $w, int $h): string
{
	return sprintf('<?xml version="1.0" encoding="UTF-8"?>' . "\n" .
		'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="%d" height="%d" viewBox="0 0 %d %d">' . "\n" .
		'<style>html,body{margin:0;background:transparent}</style>' . "\n", $w, $h, $w, $h);
}

// the outer shape's outline: ring 2's edge between the quarters, and out round rings 3-4 in the middle 60 degrees of
// each quarter (grow: moved outward, for a rim drawn just outside the slices)
function silhouette(array $g, float $grow): string
{
	$c = $g['C'];
	$r2 = $g['rings'][2][1] + $grow;
	$r4 = $g['rings'][4][1] + $grow;
	$da = rad2deg($grow / $g['rings'][3][0]); // the lobes' sides moved out by about $grow
	$d = '';
	foreach ([0, 90, 180, 270] as $q) {
		[$x0, $y0] = pt($c, $c, $r2, $q);
		[$x1, $y1] = pt($c, $c, $r2, $q + 15 - $da);
		[$x2, $y2] = pt($c, $c, $r4, $q + 15 - $da);
		[$x3, $y3] = pt($c, $c, $r4, $q + 75 + $da);
		[$x4, $y4] = pt($c, $c, $r2, $q + 75 + $da);
		[$x5, $y5] = pt($c, $c, $r2, $q + 90);
		$d .= ($q === 0 ? sprintf('M%s %s ', f($x0), f($y0)) : '');
		$d .= sprintf('A%s %s 0 0 1 %s %s L%s %s A%s %s 0 0 1 %s %s L%s %s A%s %s 0 0 1 %s %s ',
			f($r2), f($r2), f($x1), f($y1), f($x2), f($y2), f($r4), f($r4), f($x3), f($y3), f($x4), f($y4), f($r2), f($r2), f($x5), f($y5));
	}
	return $d . 'Z';
}

// ---- ornaments: an engraved maze (a Greek key tiled across the plate) and gold filigree scrolls ------------------
// the maze as an SVG pattern of square spirals, u = one step; drawn as a groove (dark) with a lit edge
function mazePattern(string $id, float $u, string $groove, string $light): string
{
	$t = 6 * $u;
	$p = function (array $pts) use ($u) {
		$d = '';
		foreach ($pts as $i => [$x, $y]) {
			$d .= ($i === 0 ? 'M' : 'L') . f($x * $u) . ' ' . f($y * $u) . ' ';
		}
		return trim($d);
	};
	// one square spiral per tile, entering from the left edge, with a bar closing the tile's right side
	$spiral = $p([[0, 0.5], [5.5, 0.5], [5.5, 5.5], [1.5, 5.5], [1.5, 2.5], [3.5, 2.5], [3.5, 3.5]]);
	$bar = $p([[0, 2.5], [0, 6]]);
	$out = sprintf('<pattern id="%s" patternUnits="userSpaceOnUse" width="%s" height="%s">', $id, f($t), f($t));
	foreach ([[$light, 0.6], [$groove, 0]] as [$colour, $off]) {
		$out .= sprintf('<g transform="translate(%s %s)" fill="none" stroke="%s" stroke-width="%s" stroke-linecap="square" stroke-linejoin="miter"><path d="%s"/><path d="%s"/></g>', f($off), f($off), $colour, f($u * 0.42), $spiral, $bar);
	}
	return $out . '</pattern>';
}

// a filigree scroll: a curved stem ending in a spiral, from (x, y) along a direction (degrees, clockwise from north),
// mirrored when $flip; drawn as a dark outline, the gold, and a light line on top
function scrollPath(float $x, float $y, float $size, float $dir, bool $flip): string
{
	$pts = [];
	// the stem: a gentle curve out to the spiral's start
	$n = 26;
	for ($i = 0; $i <= $n; $i++) {
		$t = $i / $n;
		$pts[] = [$t * 0.62, 0.16 * sin($t * M_PI)];
	}
	// the spiral: shrinking turns round a centre near the stem's end
	$cx = 0.72;
	$cy = -0.02;
	for ($i = 0; $i <= 40; $i++) {
		$a = -M_PI / 2 + $i / 40 * 2.3 * M_PI;
		$r = 0.17 * (1 - $i / 40 * 0.82);
		$pts[] = [$cx + $r * cos($a) - 0.0, $cy + $r * sin($a) + 0.17 * (1 - $i / 40) * 0];
	}
	$rad = deg2rad($dir - 90);
	$d = '';
	foreach ($pts as $i => [$px, $py]) {
		if ($flip) {
			$py = -$py;
		}
		$X = $x + $size * ($px * cos($rad) - $py * sin($rad));
		$Y = $y + $size * ($px * sin($rad) + $py * cos($rad));
		$d .= ($i === 0 ? 'M' : 'L') . f($X) . ' ' . f($Y) . ' ';
	}
	return trim($d);
}

function scrollSvg(float $x, float $y, float $size, float $dir, bool $flip, array $L, float $k): string
{
	$d = scrollPath($x, $y, $size, $dir, $flip);
	$w = max(1.4, 2.2 * $k);
	return sprintf('<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round"/>', $d, mix($L['rimDark'], '#000000', 0.45), f($w + 1.6)) .
		sprintf('<path d="%s" fill="none" stroke="url(#goldV)" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round"/>', $d, f($w)) .
		sprintf('<path d="%s" fill="none" stroke="%s" stroke-opacity="0.55" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round"/>', $d, mix($L['rim'], '#ffffff', 0.55), f(max(0.5, $w * 0.3)));
}

// gold filigree in each corner of the plate: two scrolls from beside the corner's medallion, along the two edges
function cornerFiligree(array $g, array $L): string
{
	$S = $g['S'];
	$k = $S / 523;
	$out = '';
	$edge = 13 * $k;
	$from = 78 * $k;
	$size = 64 * $k;
	// [corner x, corner y, direction along the top/bottom edge, direction along the left/right edge, flips]
	foreach ([[0, 0, 90, 180, false, true], [$S, 0, 270, 180, true, false], [0, $S, 90, 0, true, false], [$S, $S, 270, 0, false, true]] as [$cx, $cy, $dirH, $dirV, $flipH, $flipV]) {
		$sx = $cx === 0 ? $from : $S - $from;
		$sy = $cy === 0 ? $edge : $S - $edge;
		$out .= scrollSvg($sx, $sy, $size, $dirH, $flipH, $L, $k);
		$vx = $cx === 0 ? $edge : $S - $edge;
		$vy = $cy === 0 ? $from : $S - $from;
		$out .= scrollSvg($vx, $vy, $size, $dirV, $flipV, $L, $k);
	}
	return $out;
}

// ---- base: the plate with every slice empty --------------------------------------------------------------------
// gradients shared by the gold parts
function goldDefs(array $L): string
{
	return sprintf('<linearGradient id="bronze" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="%s"/><stop offset="0.45" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>', mix($L['rim'], '#ffffff', 0.25), $L['rim'], mix($L['rimDark'], '#000000', 0.25)) .
		sprintf('<linearGradient id="goldV" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="%s"/><stop offset="0.5" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>', mix($L['rim'], '#ffffff', 0.35), $L['rim'], $L['rimDark']) .
		'<radialGradient id="moonFace" cx="40%" cy="35%" r="70%"><stop offset="0" stop-color="#fbf7ea"/><stop offset="0.7" stop-color="#d9d2bd"/><stop offset="1" stop-color="#a59d86"/></radialGradient>';
}

// a four-pointed star
function star4(float $x, float $y, float $r, string $fill): string
{
	$q = $r * 0.28;
	return sprintf('<path d="M%s %s L%s %s L%s %s L%s %s L%s %s L%s %s L%s %s L%s %s Z" fill="%s"/>', f($x), f($y - $r), f($x + $q), f($y - $q), f($x + $r), f($y), f($x + $q), f($y + $q), f($x), f($y + $r), f($x - $q), f($y + $q), f($x - $r), f($y), f($x - $q), f($y - $q), $fill);
}

// a moon in one of its phases (full, first quarter, new, last quarter), upright
function moonPhase(float $x, float $y, float $r, string $phase): string
{
	$out = '';
	if ($phase === 'new') {
		return sprintf('<circle cx="%s" cy="%s" r="%s" fill="#10142a" stroke="#c9c2ad" stroke-opacity="0.75" stroke-width="%s"/>', f($x), f($y), f($r), f(max(0.8, $r * 0.08)));
	}
	$out .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="url(#moonFace)"/>', f($x), f($y), f($r));
	foreach ([[-0.32, -0.18, 0.2], [0.28, 0.12, 0.15], [-0.05, 0.38, 0.12]] as [$dx, $dy, $dr]) {
		$out .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="#a59d86" opacity="0.5"/>', f($x + $dx * $r), f($y + $dy * $r), f($dr * $r));
	}
	if ($phase === 'first' || $phase === 'last') {
		// the dark half: left for the first quarter, right for the last
		$sweep = $phase === 'first' ? 0 : 1;
		$out .= sprintf('<path d="M%s %s A%s %s 0 0 %d %s %s Z" fill="#0b0e1f" opacity="0.9"/>', f($x), f($y - $r), f($r), f($r), $sweep, f($x), f($y + $r));
	}
	return $out . sprintf('<circle cx="%s" cy="%s" r="%s" fill="none" stroke="#0b0e1f" stroke-opacity="0.6" stroke-width="%s"/>', f($x), f($y), f($r), f(max(0.7, $r * 0.06)));
}

// the gold plaque in a gap between two quarters (where the outer rings leave room), with a moon phase and two stars
function notchEmblem(array $g, array $L, float $q, string $phase): string
{
	$c = $g['C'];
	$k = $g['S'] / 523;
	$r0 = $g['rings'][2][1] + 2.5 * $k;
	$r1 = $g['rings'][4][1] - 2.5 * $k;
	$a0 = $q - 15 + 1.4;
	$a1 = $q + 15 - 1.4;
	// a dark recess in a gold frame (the gold relief is the moon and its scrolls, as the real wheel's statues in theirs)
	$recess = sectorPath($c, $c, $r0, $r1, $a0, $a1);
	$out = sprintf('<path d="%s" fill="%s"/>', $recess, mix($L['slate'], '#000000', 0.5));
	$out .= sprintf('<path d="%s" fill="none" stroke="#000000" stroke-opacity="0.5" stroke-width="%s" stroke-linejoin="round"/>', sectorPath($c, $c, $r0 + 3 * $k, $r1 - 3 * $k, $a0 + 1.2, $a1 - 1.2), f(4 * $k));
	$out .= sprintf('<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linejoin="round"/>', $recess, mix($L['rimDark'], '#000000', 0.35), f(3.4 * $k));
	$out .= sprintf('<path d="%s" fill="none" stroke="url(#goldV)" stroke-width="%s" stroke-linejoin="round"/>', $recess, f(1.9 * $k));
	$out .= sprintf('<path d="%s" fill="none" stroke="%s" stroke-opacity="0.4" stroke-width="%s" stroke-linejoin="round"/>', sectorPath($c, $c, $r0 + 4.4 * $k, $r1 - 4.4 * $k, $a0 + 1.9, $a1 - 1.9), $L['rim'], f(max(0.7, 0.9 * $k)));
	$mr = ($r0 + $r1) / 2;
	[$mx, $my] = pt($c, $c, $mr, $q);
	$well = min(($r1 - $r0) * 0.34, 21 * $k);
	$out .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="#06080f"/>', f($mx), f($my), f($well));
	$out .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="none" stroke="%s" stroke-width="%s"/>', f($mx), f($my), f($well), mix($L['rimDark'], '#000000', 0.35), f(4 * $k));
	$out .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="none" stroke="url(#goldV)" stroke-width="%s"/>', f($mx), f($my), f($well), f(2.4 * $k));
	for ($b = 0; $b < 360; $b += 45) {
		[$bx, $by] = pt($mx, $my, $well, $b + 22.5);
		$out .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="%s"/>', f($bx), f($by), f(1.1 * $k), mix($L['rim'], '#ffffff', 0.45));
	}
	$out .= moonPhase($mx, $my, $well - 3.4 * $k, $phase);
	// filigree: a scroll on each side of the moon, along the arc, curling outward; a small star above and below
	$ta = deg2rad($q);
	foreach ([-1, 1] as $s) {
		$sx = $mx + $s * cos($ta) * ($well + 2.5 * $k);
		$sy = $my + $s * sin($ta) * ($well + 2.5 * $k);
		$out .= scrollSvg($sx, $sy, 27 * $k, $q + $s * 90, $s > 0, $L, $k);
		[$tx, $ty] = pt($c, $c, $mr + $s * ($well + 6.5 * $k), $q);
		$out .= star4($tx, $ty, 3.6 * $k, mix($L['rim'], '#ffffff', 0.45));
	}
	return $out;
}

// a square plate filling the picture (a dark stone with a fine grain, an engraved pattern and a gold frame; the corner
// pieces sit on it), the wheel's disc, a gold moon-phase plaque in each gap between the quarters, every slice in its
// empty look (a neutral dark stone with a hint of its domain's colour) and the moon at the hub
function baseSvg(array $g, array $L, string $moonUri): string
{
	$S = $g['S'];
	$c = $g['C'];
	$k = $S / 523;
	$R = $g['rings'][4][1];
	$plateR = $R + $g['w'] * 0.35;
	$out = svgOpen($S, $S);
	$out .= '<defs>';
	$out .= sprintf('<radialGradient id="plate" cx="50%%" cy="50%%" r="72%%"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></radialGradient>', $L['plate'][0], $L['plate'][1]);
	$out .= sprintf('<radialGradient id="disc" cx="50%%" cy="50%%" r="50%%"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></radialGradient>', mix($L['plate'][0], '#000000', 0.25), mix($L['plate'][1], '#000000', 0.35));
	$out .= '<radialGradient id="shade" cx="50%" cy="50%" r="50%"><stop offset="0.25" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity="0.35"/></radialGradient>';
	$out .= goldDefs($L);
	$out .= mazePattern('maze', 5.2 * $k, $L['maze'][0], $L['maze'][1]);
	// grain: white specks from noise; stone: slow white clouds (both laid on at a low opacity)
	$out .= '<filter id="grain" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency="0.85" numOctaves="2" seed="7" result="n"/><feColorMatrix in="n" type="matrix" values="0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  1.6 0 0 0 -0.62"/></filter>';
	$out .= '<filter id="stone" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency="0.03" numOctaves="4" seed="11" result="n"/><feColorMatrix in="n" type="matrix" values="0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  2.2 0 0 0 -0.9"/></filter>';
	$clip = '';
	foreach (SLOTS as $id => [$ring, $mid, $span]) {
		[$r0, $r1] = $g['rings'][$ring];
		$clip .= sprintf('<path d="%s"/>', sectorPath($c, $c, $r0, $r1, $mid - $span / 2, $mid + $span / 2));
	}
	$out .= '<clipPath id="slices">' . $clip . '</clipPath>';
	$out .= sprintf('<clipPath id="square"><rect x="1.5" y="1.5" width="%s" height="%s" rx="%s"/></clipPath>', f($S - 3), f($S - 3), f(14 * $k));
	$out .= '</defs>';
	// the square plate, its grain and its engraving: two rings round the wheel with fine ticks, rays to the corners
	$out .= sprintf('<rect x="1.5" y="1.5" width="%s" height="%s" rx="%s" fill="url(#plate)"/>', f($S - 3), f($S - 3), f(14 * $k));
	$out .= sprintf('<g clip-path="url(#square)"><rect width="%d" height="%d" filter="url(#grain)" opacity="0.07"/><rect width="%d" height="%d" fill="url(#maze)"/></g>', $S, $S, $S, $S);
	$e1 = $plateR + 9 * $k;
	$e2 = $plateR + 21 * $k;
	foreach ([$e1, $e2] as $rr) {
		$out .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="none" stroke="%s" stroke-opacity="0.22" stroke-width="1"/>', f($c), f($c), f($rr), $L['rim']);
	}
	for ($a = 0; $a < 360; $a += 6) {
		[$x1, $y1] = pt($c, $c, $e1, $a);
		[$x2, $y2] = pt($c, $c, $e2, $a);
		$out .= sprintf('<line x1="%s" y1="%s" x2="%s" y2="%s" stroke="%s" stroke-opacity="%s" stroke-width="1"/>', f($x1), f($y1), f($x2), f($y2), $L['rim'], ($a % 30 === 0) ? '0.32' : '0.12');
	}
	if ($L['fill'] === 'glow') {
		mt_srand(1212 + $S);
		for ($i = 0; $i < (int)($S * 0.6); $i++) {
			$x = mt_rand(0, $S * 10) / 10;
			$y = mt_rand(0, $S * 10) / 10;
			$out .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="#dfe8ff" opacity="%s"/>', f($x), f($y), f(mt_rand(3, 9) / 10), f(mt_rand(15, 70) / 100));
		}
	}
	// the frame: a dark edge, a gold band, a thin gold line inside
	$out .= sprintf('<rect x="1.5" y="1.5" width="%s" height="%s" rx="%s" fill="none" stroke="%s" stroke-width="%s"/>', f($S - 3), f($S - 3), f(14 * $k), mix($L['rimDark'], '#000000', 0.35), f(3 * $k));
	$out .= sprintf('<rect x="%s" y="%s" width="%s" height="%s" rx="%s" fill="none" stroke="url(#goldV)" stroke-width="%s"/>', f(2.4 * $k), f(2.4 * $k), f($S - 4.8 * $k), f($S - 4.8 * $k), f(13 * $k), f(1.8 * $k));
	$out .= sprintf('<rect x="%s" y="%s" width="%s" height="%s" rx="%s" fill="none" stroke="%s" stroke-opacity="0.4" stroke-width="1"/>', f(7 * $k), f(7 * $k), f($S - 14 * $k), f($S - 14 * $k), f(9 * $k), $L['rim']);
	$out .= cornerFiligree($g, $L);
	// the wheel's disc and the gaps' plaques
	$out .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="url(#disc)"/>', f($c), f($c), f($plateR));
	foreach ([0 => 'full', 90 => 'first', 180 => 'new', 270 => 'last'] as $q => $phase) {
		$out .= notchEmblem($g, $L, $q, $phase);
	}
	// every slice empty: a dark stone with a hint of the domain, lighter at its inner edge, darker at its outer edge
	foreach (SLOTS as $id => [$ring, $mid, $span]) {
		[$r0, $r1] = $g['rings'][$ring];
		$col = mix($L['slate'], $L['domains'][domainOf($mid)], $L['empty']);
		$out .= sprintf('<path d="%s" fill="%s"/>', sectorPath($c, $c, $r0, $r1, $mid - $span / 2, $mid + $span / 2), $col);
		$out .= sprintf('<path d="%s" fill="#ffffff" opacity="0.05"/>', sectorPath($c, $c, $r0, $r0 + ($r1 - $r0) * 0.4, $mid - $span / 2, $mid + $span / 2));
		$out .= sprintf('<path d="%s" fill="#000000" opacity="0.14"/>', sectorPath($c, $c, $r1 - ($r1 - $r0) * 0.22, $r1, $mid - $span / 2, $mid + $span / 2));
	}
	$out .= sprintf('<g clip-path="url(#slices)"><rect width="%d" height="%d" filter="url(#stone)" opacity="%s"/></g>', $S, $S, f($L['stone']));
	// depth: darker towards the rim
	$out .= sprintf('<path d="%s" fill="url(#shade)" opacity="0.8"/>', silhouette($g, 0));
	// the hub: our moon in a ring
	$hub = $g['hub'];
	$out .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="#05070f"/>', f($c), f($c), f($hub - 1));
	$m = ($hub - 4) * 2;
	$out .= sprintf('<image xlink:href="%s" href="%s" x="%s" y="%s" width="%s" height="%s" opacity="0.92"/>', $moonUri, $moonUri, f($c - $m / 2), f($c - $m / 2), f($m), f($m));
	$out .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="#05070f" opacity="0.38"/>', f($c), f($c), f($hub - 2));
	$out .= '</svg>';
	return $out;
}
// ---- lines: between the slices, the rings, the rim (over the fills) -----------------------------------------------
// the seams are engraved: a dark line with a faint gold hairline on it; the rim is a gold band with a dark edge and a
// light line, with gold beads round the disc and round the hub
function linesSvg(array $g, array $L): string
{
	$S = $g['S'];
	$c = $g['C'];
	$k = $S / 523;
	$out = svgOpen($S, $S);
	$out .= '<defs>' . goldDefs($L) . '<linearGradient id="rim" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="' . mix($L['rim'], '#ffffff', 0.25) . '"/><stop offset="0.5" stop-color="' . $L['rim'] . '"/><stop offset="1" stop-color="' . $L['rimDark'] . '"/></linearGradient></defs>';
	$lw = $L['lineWidth'] * $k;
	foreach (SLOTS as $id => [$ring, $mid, $span]) {
		[$r0, $r1] = $g['rings'][$ring];
		$out .= sprintf('<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linejoin="round"/>', sectorPath($c, $c, $r0, $r1, $mid - $span / 2, $mid + $span / 2), $L['line'], f($lw));
	}
	foreach (SLOTS as $id => [$ring, $mid, $span]) {
		[$r0, $r1] = $g['rings'][$ring];
		$out .= sprintf('<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linejoin="round"/>', sectorPath($c, $c, $r0, $r1, $mid - $span / 2, $mid + $span / 2), $L['ringLine'], f(max(0.7, $lw * 0.32)));
	}
	// the disc's edge, with beads
	$plateR = $g['rings'][4][1] + $g['w'] * 0.35;
	$out .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="none" stroke="%s" stroke-width="%s"/>', f($c), f($c), f($plateR - 1.4), mix($L['rimDark'], '#000000', 0.3), f(3 * $k));
	$out .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="none" stroke="url(#rim)" stroke-width="%s" opacity="0.95"/>', f($c), f($c), f($plateR - 1.4), f(1.6 * $k));
	for ($a = 3.75; $a < 360; $a += 7.5) {
		[$bx, $by] = pt($c, $c, $plateR - 1.4, $a);
		$out .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="%s"/>', f($bx), f($by), f(1.3 * $k), mix($L['rim'], '#ffffff', 0.3));
	}
	// the rim round the slices' outline
	$rimW = max(2.4, 3.6 * $k);
	$out .= sprintf('<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linejoin="round"/>', silhouette($g, $rimW * 0.5), mix($L['rimDark'], '#000000', 0.3), f($rimW + 2));
	$out .= sprintf('<path d="%s" fill="none" stroke="url(#rim)" stroke-width="%s" stroke-linejoin="round"/>', silhouette($g, $rimW * 0.5), f($rimW));
	$out .= sprintf('<path d="%s" fill="none" stroke="%s" stroke-opacity="0.55" stroke-width="%s" stroke-linejoin="round"/>', silhouette($g, $rimW * 0.5), mix($L['rim'], '#ffffff', 0.5), f(max(0.6, 0.8 * $k)));
	// the hub's ring and beads
	$hub = $g['hub'];
	$out .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="none" stroke="%s" stroke-width="%s"/>', f($c), f($c), f($hub - 0.8), mix($L['rimDark'], '#000000', 0.3), f(max(2.4, 3.4 * $k)));
	$out .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="none" stroke="%s" stroke-width="%s"/>', f($c), f($c), f($hub - 0.8), $L['hubRing'], f(max(1.4, 2 * $k)));
	for ($a = 0; $a < 360; $a += 30) {
		[$bx, $by] = pt($c, $c, $hub - 0.8, $a);
		$out .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="%s"/>', f($bx), f($by), f(1.5 * $k), mix($L['rim'], '#ffffff', 0.35));
	}
	$out .= '</svg>';
	return $out;
}
// ---- the sprite sheet ---------------------------------------------------------------------------------------------
// per ring: LEVELS fills (level k covers k/LEVELS of the slice's area, from the inner edge out), the outline, the glow.
// Each sprite is drawn in its own coordinates (a translated group), so a texture is the same at every level and does
// not jump when a slice gains points.
function sheet(array $g, array $L): array
{
	$gap = 2;
	$maxW = 2048;
	$x = $gap;
	$y = $gap;
	$rowH = 0;
	$clips = [];
	$body = '';
	$defs = '';
	for ($ring = 0; $ring < 5; $ring++) {
		$box = spriteBox($g, $ring);
		[$r0, $r1] = $g['rings'][$ring];
		$s = RING_SPAN[$ring] / 2;
		$kinds = [];
		for ($k = 1; $k <= LEVELS; $k++) {
			$kinds[] = ['fill', $k];
		}
		$kinds[] = ['edge', 0];
		$kinds[] = ['glow', 0];
		// one texture per ring (the same at every level)
		if ($L['fill'] === 'soft') {
			$defs .= sprintf('<filter id="e%d" x="0%%" y="0%%" width="100%%" height="100%%" color-interpolation-filters="sRGB">' .
				'<feTurbulence type="fractalNoise" baseFrequency="0.045" numOctaves="3" seed="%d" result="n"/>' .
				'<feColorMatrix in="n" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  1.5 0 0 0 -0.62" result="v"/>' .
				'<feComposite in="v" in2="SourceGraphic" operator="in"/></filter>', $ring, 17 + $ring * 5);
		} elseif ($L['fill'] === 'glass') {
			$defs .= sprintf('<filter id="t%d" x="0%%" y="0%%" width="100%%" height="100%%" color-interpolation-filters="sRGB">' .
				'<feTurbulence type="fractalNoise" baseFrequency="0.085" numOctaves="2" seed="%d" result="n"/>' .
				'<feColorMatrix in="n" type="matrix" values="0.33 0.33 0.33 0 0  0.33 0.33 0.33 0 0  0.33 0.33 0.33 0 0  0 0 0 0 1" result="g"/>' .
				'<feComponentTransfer in="g" result="l"><feFuncR type="linear" slope="0.75" intercept="0.40"/><feFuncG type="linear" slope="0.75" intercept="0.40"/><feFuncB type="linear" slope="0.75" intercept="0.40"/></feComponentTransfer>' .
				'<feComposite in="l" in2="SourceGraphic" operator="in"/></filter>', $ring, $ring * 7 + 3);
		}
		foreach ($kinds as [$kind, $k]) {
			if ($x + $box['w'] + $gap > $maxW) {
				$x = $gap;
				$y += $rowH + $gap;
				$rowH = 0;
			}
			$cx = $box['cx'];
			$cy = $box['cy'];
			$id = sprintf('r%d%s%d', $ring, $kind[0], $k);
			$part = '';
			if ($kind === 'fill') {
				// area-true: rk^2 = r0^2 + k/LEVELS (r1^2 - r0^2)
				$rk = sqrt($r0 * $r0 + ($k / LEVELS) * ($r1 * $r1 - $r0 * $r0));
				$path = sectorPath($cx, $cy, $r0, $rk, -$s, $s);
				if ($L['fill'] === 'soft') {
					// enamel: a soft light from the inner edge, faint darker veins, a lit bevel along the inner edge
					$defs .= sprintf('<radialGradient id="g%s" gradientUnits="userSpaceOnUse" cx="%s" cy="%s" r="%s"><stop offset="%s" stop-color="#ffffff"/><stop offset="0.82" stop-color="#ececec"/><stop offset="1" stop-color="#bdbdbd"/></radialGradient>', $id, f($cx), f($cy), f($r1), f($r0 / $r1));
					$part .= sprintf('<path d="%s" fill="url(#g%s)"/>', $path, $id);
					$part .= sprintf('<path d="%s" fill="#000000" filter="url(#e%d)" opacity="0.28"/>', $path, $ring);
					$part .= sprintf('<path d="%s" fill="#ffffff" opacity="0.22"/>', sectorPath($cx, $cy, $r0, min($rk, $r0 + ($r1 - $r0) * 0.16), -$s, $s));
				} elseif ($L['fill'] === 'glow') {
					$defs .= sprintf('<radialGradient id="g%s" gradientUnits="userSpaceOnUse" cx="%s" cy="%s" r="%s"><stop offset="%s" stop-color="#ffffff"/><stop offset="0.75" stop-color="#e8e8e8"/><stop offset="1" stop-color="#9a9a9a"/></radialGradient>', $id, f($cx), f($cy), f($r1), f($r0 / $r1));
					$part .= sprintf('<path d="%s" fill="url(#g%s)"/>', $path, $id);
				} else {
					// mottled glass: noise turned grey and lifted to 55-98 % white, inside the pane
					$part .= sprintf('<path d="%s" fill="#ffffff" filter="url(#t%d)"/>', $path, $ring);
				}
			} elseif ($kind === 'edge') {
				$inset = 1.6;
				$part .= sprintf('<path d="%s" fill="none" stroke="#ffffff" stroke-width="2.4" stroke-linejoin="round"/>', sectorPath($cx, $cy, $r0 + $inset, $r1 - $inset, -$s + 0.9, $s - 0.9));
			} else {
				$defs .= sprintf('<filter id="b%s" x="-10%%" y="-10%%" width="120%%" height="120%%"><feGaussianBlur stdDeviation="2.4"/></filter>', $id);
				$part .= sprintf('<path d="%s" fill="none" stroke="#ffffff" stroke-width="5" opacity="0.9" filter="url(#b%s)" stroke-linejoin="round"/>', sectorPath($cx, $cy, $r0 + 3, $r1 - 3, -$s + 1.5, $s - 1.5), $id);
			}
			$body .= sprintf('<g transform="translate(%d %d)">%s</g>', $x, $y, $part);
			$clips[$ring][$kind . ($kind === 'fill' ? $k : '')] = [$x, $y, $box['w'], $box['h']];
			$x += $box['w'] + $gap;
			$rowH = max($rowH, $box['h']);
		}
	}
	$H = $y + $rowH + $gap;
	$W = $maxW;
	$svg = svgOpen($W, $H) . '<defs>' . $defs . '</defs>' . $body . '</svg>';
	return [$svg, $clips, $W, $H];
}

// ---- the corner pieces and the icon inlays: a medallion for each quarter's revelation perk (a gold ring with beads),
// its progress ring (25 steps, 0-100 %), the vessel socket (a gem setting with six prongs), and the round inlay every
// slice's icon sits in (as the real wheel's round icons): a navy ring with a gold rim over the icon, whose window shows
// a 20 px spell icon without its square corners; "closed" inlays have a dark window for our glyphs, "on" inlays a
// bright rim for a perk that works. Sizes and places follow the wheel's size.
function decoSizes(array $g): array
{
	$k = $g['S'] / 523;
	$plate = $g['rings'][4][1] + $g['w'] * 0.35;
	$dv = (int)round(40 * $k) | 1;
	$dm = (int)round(58 * $k) | 1;
	$rv = $plate + $dv / 2 + 4 * $k;
	$medallionAt = $rv + $dv / 2 + 6 * $k + $dm / 2;
	// the inlay: spell icons at 20 px (OTClient's own 20 px sheet, crisp) on the largest wheel, 18 and 15 on the others;
	// the ring covers the icon's corners (radius >= 0.72 of the icon), the window shows a circle of 0.88 of it
	$spell = $g['S'] >= 500 ? 20 : ($g['S'] >= 400 ? 18 : 15);
	$inlay = (int)ceil(2 * 0.72 * $spell) | 1;
	$glyph = $g['S'] >= 500 ? 16 : ($g['S'] >= 400 ? 15 : 12);
	// the medallion's icon (32 px on the largest wheel: the spell sheet's own size) and the frame's window over it
	$micon = $g['S'] >= 500 ? 32 : ($g['S'] >= 400 ? 26 : 22);
	return ['micon' => $micon, 'mwindow' => 0.46 * $micon, 'dv' => $dv, 'dm' => $dm, 'rv' => $rv, 'rm' => $medallionAt, 'ring' => $dm + (int)round(10 * $k) * 2 + 1,
		'inlay' => $inlay, 'spell' => $spell, 'glyph' => $glyph, 'window' => 0.44 * $spell];
}

function inlaySvg(float $x, float $y, array $d, array $L, bool $closed, bool $on, float $k): string
{
	$D = $d['inlay'];
	$c = $D / 2;
	$R = $c - 0.6;
	$rw = $d['window'];
	$cx = $x + $c;
	$cy = $y + $c;
	$ring = sprintf('M%s %s a%s %s 0 1 0 %s 0 a%s %s 0 1 0 %s 0 Z M%s %s a%s %s 0 1 1 %s 0 a%s %s 0 1 1 %s 0 Z',
		f($cx - $R), f($cy), f($R), f($R), f(2 * $R), f($R), f($R), f(-2 * $R), f($cx - $rw), f($cy), f($rw), f($rw), f(2 * $rw), f($rw), f($rw), f(-2 * $rw));
	$out = sprintf('<path d="%s" fill="url(#inlayFace)" fill-rule="evenodd"/>', $ring);
	if ($closed) {
		$out .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="#070a18" opacity="0.62"/>', f($cx), f($cy), f($rw));
	}
	$out .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="none" stroke="#000000" stroke-opacity="0.55" stroke-width="%s"/>', f($cx), f($cy), f($rw), f(max(0.7, 0.8 * $k)));
	$rim = $on ? mix($L['rim'], '#ffffff', 0.35) : mix($L['rimDark'], '#9aa3c0', 0.25);
	$out .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="none" stroke="%s" stroke-width="%s"/>', f($cx), f($cy), f($R - 0.5), $rim, f(max(1.0, 1.3 * $k)));
	if ($on) {
		$out .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="none" stroke="#ffffff" stroke-opacity="0.35" stroke-width="0.8"/>', f($cx), f($cy), f($R - 1.6 * max(1, $k)));
	}
	return $out;
}

function decoSheet(array $g, array $L): array
{
	$d = decoSizes($g);
	$k = $g['S'] / 523;
	$gap = 2;
	$ringD = $d['ring'];
	$x = $gap;
	$clips = [];
	$body = '';
	$defs = '<defs><radialGradient id="well" cx="50%" cy="42%" r="58%"><stop offset="0" stop-color="#1b2552"/><stop offset="1" stop-color="#05070f"/></radialGradient>' .
		'<radialGradient id="inlayFace" cx="50%" cy="35%" r="60%"><stop offset="0" stop-color="#1c2550"/><stop offset="1" stop-color="#080b1c"/></radialGradient>' .
		'<linearGradient id="gold" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="' . mix($L['rim'], '#ffffff', 0.3) . '"/><stop offset="0.55" stop-color="' . $L['rim'] . '"/><stop offset="1" stop-color="' . $L['rimDark'] . '"/></linearGradient></defs>';
	// the medallion: a dark well in a gold ring with twelve beads and a fine inner line
	$c = $d['dm'] / 2;
	$body .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="url(#well)"/>', f($x + $c), f($gap + $c), f($c - 2.2));
	$body .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="none" stroke="%s" stroke-width="%s"/>', f($x + $c), f($gap + $c), f($c - 2.2), mix($L['rimDark'], '#000000', 0.3), f(max(3, 4.4 * $k)));
	$body .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="none" stroke="url(#gold)" stroke-width="%s"/>', f($x + $c), f($gap + $c), f($c - 2.2), f(max(2, 3 * $k)));
	for ($i = 0; $i < 12; $i++) {
		[$px, $py] = pt($x + $c, $gap + $c, $c - 2.2, $i * 30 + 15);
		$body .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="%s"/>', f($px), f($py), f(1.1 * $k + 0.3), mix($L['rim'], '#ffffff', 0.4));
	}
	$clips['medallion'] = [$x, $gap, $d['dm'], $d['dm']];
	$x += $d['dm'] + $gap;
	// the medallion's frame, drawn over its icon: a navy face with a round window (the icon's corners hidden), the gold
	// ring with its beads outside and a fine gold line round the window
	$c = $d['dm'] / 2;
	$R = $c - 2.2;
	$rw = $d['mwindow'];
	$cx = $x + $c;
	$cy = $gap + $c;
	$body .= sprintf('<path d="M%s %s a%s %s 0 1 0 %s 0 a%s %s 0 1 0 %s 0 Z M%s %s a%s %s 0 1 1 %s 0 a%s %s 0 1 1 %s 0 Z" fill="url(#inlayFace)" fill-rule="evenodd"/>', f($cx - $R), f($cy), f($R), f($R), f(2 * $R), f($R), f($R), f(-2 * $R), f($cx - $rw), f($cy), f($rw), f($rw), f(2 * $rw), f($rw), f($rw), f(-2 * $rw));
	$body .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="none" stroke="%s" stroke-width="%s"/>', f($cx), f($cy), f($R), mix($L['rimDark'], '#000000', 0.3), f(max(3, 4.4 * $k)));
	$body .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="none" stroke="url(#gold)" stroke-width="%s"/>', f($cx), f($cy), f($R), f(max(2, 3 * $k)));
	for ($i = 0; $i < 12; $i++) {
		[$px, $py] = pt($cx, $cy, $R, $i * 30 + 15);
		$body .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="%s"/>', f($px), f($py), f(1.1 * $k + 0.3), mix($L['rim'], '#ffffff', 0.4));
	}
	$body .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="none" stroke="#000000" stroke-opacity="0.6" stroke-width="%s"/>', f($cx), f($cy), f($rw), f(max(0.8, 1.2 * $k)));
	$body .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="none" stroke="url(#gold)" stroke-width="%s"/>', f($cx), f($cy), f($rw + 1.2 * $k), f(max(0.8, 1.1 * $k)));
	$clips['medallionFrame'] = [$x, $gap, $d['dm'], $d['dm']];
	$x += $d['dm'] + $gap;
	// the vessel socket: a gem setting, a gold ring with six prongs pointing in
	$c = $d['dv'] / 2;
	$body .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="url(#well)"/>', f($x + $c), f($gap + $c), f($c - 1.8));
	$body .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="none" stroke="%s" stroke-width="%s"/>', f($x + $c), f($gap + $c), f($c - 1.8), mix($L['rimDark'], '#000000', 0.3), f(max(2.6, 3.6 * $k)));
	$body .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="none" stroke="url(#gold)" stroke-width="%s"/>', f($x + $c), f($gap + $c), f($c - 1.8), f(max(1.8, 2.4 * $k)));
	for ($i = 0; $i < 6; $i++) {
		$a = $i * 60 + 30;
		[$p1x, $p1y] = pt($x + $c, $gap + $c, $c - 2.4, $a - 7);
		[$p2x, $p2y] = pt($x + $c, $gap + $c, $c - 2.4, $a + 7);
		[$p3x, $p3y] = pt($x + $c, $gap + $c, $c - 7.2 * $k, $a);
		$body .= sprintf('<path d="M%s %s L%s %s L%s %s Z" fill="url(#gold)" stroke="%s" stroke-width="0.6"/>', f($p1x), f($p1y), f($p2x), f($p2y), f($p3x), f($p3y), $L['rimDark']);
	}
	$clips['socket'] = [$x, $gap, $d['dv'], $d['dv']];
	$x += $d['dv'] + $gap;
	// the inlays: open / closed, off / on
	foreach ([['inlayOpen', false, false], ['inlayClosed', true, false], ['inlayOpenOn', false, true], ['inlayClosedOn', true, true]] as [$name, $closed, $on]) {
		$body .= inlaySvg($x, $gap, $d, $L, $closed, $on, $k);
		$clips[$name] = [$x, $gap, $d['inlay'], $d['inlay']];
		$x += $d['inlay'] + $gap;
	}
	// the progress ring: 25 frames, white (the client tints it by domain), clockwise from the top
	$y = $gap + max($d['dm'], $d['dv'], $d['inlay']) + $gap;
	$rx = $gap;
	$ringR = $ringD / 2 - 2.5;
	$ringW = max(2.6, 4.2 * $g['S'] / 523);
	for ($kk = 0; $kk <= 24; $kk++) {
		if ($rx + $ringD + $gap > 2048) {
			$rx = $gap;
			$y += $ringD + $gap;
		}
		$cx = $rx + $ringD / 2;
		$cy = $y + $ringD / 2;
		$body .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="none" stroke="#ffffff" stroke-opacity="0.18" stroke-width="%s"/>', f($cx), f($cy), f($ringR), f($ringW));
		if ($kk > 0) {
			$a = 360 * $kk / 24;
			if ($kk === 24) {
				$body .= sprintf('<circle cx="%s" cy="%s" r="%s" fill="none" stroke="#ffffff" stroke-width="%s"/>', f($cx), f($cy), f($ringR), f($ringW));
			} else {
				[$x1, $y1] = pt($cx, $cy, $ringR, 0);
				[$x2, $y2] = pt($cx, $cy, $ringR, $a);
				$body .= sprintf('<path d="M%s %s A%s %s 0 %d 1 %s %s" fill="none" stroke="#ffffff" stroke-width="%s" stroke-linecap="round"/>', f($x1), f($y1), f($ringR), f($ringR), $a > 180 ? 1 : 0, f($x2), f($y2), f($ringW));
			}
		}
		$clips['ring' . $kk] = [$rx, $y, $ringD, $ringD];
		$rx += $ringD + $gap;
	}
	$W = 2048;
	$H = $y + $ringD + $gap;
	return [svgOpen($W, $H) . $defs . $body . '</svg>', $clips, $W, $H];
}

// ---- the geometry for the client ----------------------------------------------------------------------------------
function geometryLua(array $g, array $clips, int $W, int $H, array $deco): string
{
	$S = $g['S'];
	$c = $g['C'];
	$lua = sprintf("-- written by deploy/ltc/wheelart/wheel.php (do not edit): the wheel's layout at %d px\n", $S);
	$lua .= sprintf("return {\n  size = %d, centre = %s, hub = %s, ringWidth = %s, levels = %d, sheet = { w = %d, h = %d },\n", $S, f($c), f($g['hub']), f($g['w']), LEVELS, $W, $H);
	$lua .= "  rings = {\n";
	for ($i = 0; $i < 5; $i++) {
		$box = spriteBox($g, $i);
		$lua .= sprintf("    [%d] = { inner = %s, outer = %s, span = %d, w = %d, h = %d, clips = {", $i, f($g['rings'][$i][0]), f($g['rings'][$i][1]), RING_SPAN[$i], $box['w'], $box['h']);
		$parts = [];
		foreach ($clips[$i] as $k => $r) {
			$parts[] = sprintf('%s = { %d, %d, %d, %d }', preg_match('/^\d/', $k) ? "[\"$k\"]" : $k, $r[0], $r[1], $r[2], $r[3]);
		}
		$lua .= implode(', ', $parts) . " } },\n";
	}
	$lua .= "  },\n  slots = {\n";
	$ids = array_keys(SLOTS);
	sort($ids);
	foreach ($ids as $id) {
		[$ring, $mid, $span] = SLOTS[$id];
		$box = spriteBox($g, $ring);
		[$r0, $r1] = $g['rings'][$ring];
		// where the sprite's centre must land, and the rect that puts it there after OTClient's turn about the corner
		// of its centre pixel (odd sizes): P = C - R(a)(0.5, 0.5)
		$a = deg2rad($mid);
		$scx = $c + $box['d'] * sin($a);
		$scy = $c - $box['d'] * cos($a);
		$px = $scx - (0.5 * cos($a) - 0.5 * sin($a));
		$py = $scy - (0.5 * sin($a) + 0.5 * cos($a));
		$x = (int)round($px - ($box['w'] - 1) / 2);
		$y = (int)round($py - ($box['h'] - 1) / 2);
		[$ix, $iy] = pt($c, $c, ($r0 + $r1) / 2, $mid);
		$lua .= sprintf("    [%d] = { ring = %d, domain = %d, angle = %s, from = %s, to = %s, rect = { %d, %d, %d, %d }, icon = { %s, %s } },\n",
			$id, $ring, domainOf($mid), f($mid), f($mid - $span / 2), f($mid + $span / 2), $x, $y, $box['w'], $box['h'], f($ix), f($iy));
	}
	$lua .= "  },\n";
	// the corner pieces: their sheet, and each quarter's medallion and socket centre (on the quarter's diagonal)
	[$dsvg, $dclips, $dW, $dH, $d] = $deco;
	$lua .= sprintf("  deco = { sheet = { w = %d, h = %d }, medallion = %d, medallionIcon = %d, socket = %d, ring = %d, inlay = %d, inlaySpell = %d, inlayGlyph = %d, clips = {", $dW, $dH, $d['dm'], $d['micon'], $d['dv'], $d['ring'], $d['inlay'], $d['spell'], $d['glyph']);
	$parts = [];
	foreach ($dclips as $k => $r) {
		$parts[] = sprintf('%s = { %d, %d, %d, %d }', $k, $r[0], $r[1], $r[2], $r[3]);
	}
	$lua .= implode(', ', $parts) . " },\n    corners = {\n";
	foreach ([0 => 315, 1 => 45, 2 => 225, 3 => 135] as $domain => $diag) {
		[$mx, $my] = pt($c, $c, $d['rm'], $diag);
		[$vx, $vy] = pt($c, $c, $d['rv'], $diag);
		$lua .= sprintf("      [%d] = { medallion = { %s, %s }, socket = { %s, %s } },\n", $domain, f($mx), f($my), f($vx), f($vy));
	}
	$lua .= "    },\n  },\n}\n";
	return $lua;
}

$moon = realpath(__DIR__ . '/../../../website/images/lunaris/moon/moon-256.png');
if (!$moon) {
	fwrite(STDERR, "missing website/images/lunaris/moon/moon-256.png (tools/moonart)\n");
	exit(1);
}
$moonUri = 'file:///' . str_replace('\\', '/', $moon);
foreach ($sizes as $S) {
	$g = geometry($S);
	$geometryDone = false;
	foreach ($looks as $look) {
		$L = LOOKS[$look];
		file_put_contents("$work/base-$look-$S.svg", baseSvg($g, $L, $moonUri));
		file_put_contents("$work/basecb-$look-$S.svg", baseSvg($g, ['domains' => COLOUR_BLIND] + $L, $moonUri));
		file_put_contents("$work/lines-$look-$S.svg", linesSvg($g, $L));
		[$svg, $clips, $W, $H] = sheet($g, $L);
		file_put_contents("$work/sheet-$look-$S.svg", $svg);
		file_put_contents("$work/sheet-$look-$S.size", "$W $H");
		$deco = decoSheet($g, $L);
		file_put_contents("$work/deco-$look-$S.svg", $deco[0]);
		file_put_contents("$work/deco-$look-$S.size", "$deco[2] $deco[3]");
		if (!$geometryDone) {
			file_put_contents("$work/wheel_geometry_$S.lua", geometryLua($g, $clips, $W, $H, [$deco[0], $deco[1], $deco[2], $deco[3], decoSizes($g)]));
			$geometryDone = true;
		}
		printf("%s %d: base, lines, sheet %d x %d\n", $L['name'], $S, $W, $H);
	}
}
