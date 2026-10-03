<?php
/**
 * moonart/scene.php - draws the website's night sky as SVG layers (owner, 2026-10-02: "the background updated ... an
 * anime style cool looking moon ... similar to how rubin ot has it just with our own style and detailed"). Our own
 * shapes from a fixed seed: nothing copied or downloaded. The moon is moon.php's picture and the landscape land.php's
 * painting; these layers go with them (templates/tibiacom/lunaris.css, .lx-scene):
 *
 *   stars.svg              a tile of small stars (repeats over the whole sky)
 *   stars-twinkle-a/b.svg  two tiles of bright stars with glints; the page fades them in turn (twinkling)
 *   milkyway.svg           a faint band of light and dust behind the stars
 *   clouds-back.svg        a few moonlit clouds scattered over the sky: silver edges towards the moon, soft bases
 *   moon-fog.svg           the moon's fog: haze and thin mist bands across its lower half, small clouds over its edge
 *
 *   tools\php\php.exe tools\moonart\scene.php <output dir> [--seed N]     (tools\moonart\render.ps1 runs all three)
 *
 * clouds-back.svg uses the landscape's frame (2560 x 1440) with the moon's centre at (MOON_X, MOON_Y); the page draws
 * it, the moon and the landscape in one box of that shape, so they stay together at every screen size. moon-fog.svg
 * is a box around the moon that the page moves with the moon.
 */

if (PHP_SAPI !== 'cli') {
	exit;
}
$out = $argv[1] ?? '';
if ($out === '' || (!is_dir($out) && !mkdir($out, 0775, true))) {
	fwrite(STDERR, "usage: scene.php <output dir> [--seed N]\n");
	exit(2);
}
$seed = 1212;
foreach ($argv as $i => $a) {
	if ($a === '--seed' && isset($argv[$i + 1])) {
		$seed = (int)$argv[$i + 1];
	}
}
mt_srand($seed);

const MOON_X = 2290;      // the moon's centre in the landscape's frame (2560 x 1440, land.php; lunaris.css places the
const MOON_Y = 200;       // moon there): right of the page's columns on a wide screen
const MOON_R = 170;       // its radius there (lunaris.css: 13.28% of the frame's width)
const FOG_W = 1400;       // moon-fog.svg: a box around the moon that moves with it, the moon's centre at (700, 360)
const FOG_H = 900;
const FOG_X = 700;
const FOG_Y = 360;

function rnd(float $a = 0.0, float $b = 1.0): float
{
	return $a + ($b - $a) * (mt_rand() / mt_getrandmax());
}
function f(float $v): string
{
	return rtrim(rtrim(number_format($v, 1, '.', ''), '0'), '.');
}
function svg(string $file, int $w, int $h, string $body, string $defs = ''): void
{
	global $out;
	$text = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ' . $w . ' ' . $h . '" width="' . $w . '" height="' . $h . '">'
		. ($defs !== '' ? '<defs>' . $defs . '</defs>' : '') . $body . '</svg>';
	file_put_contents("$out/$file", $text);
	printf("%-24s %6.1f KB\n", $file, strlen($text) / 1024);
}
function ell(float $cx, float $cy, float $rx, float $ry, string $extra = ''): string
{
	return '<ellipse cx="' . f($cx) . '" cy="' . f($cy) . '" rx="' . f($rx) . '" ry="' . f($ry) . '"' . $extra . '/>';
}

// ---- stars -------------------------------------------------------------------------------------------------------
$colors = ['#ffffff', '#ffffff', '#ffffff', '#dfe7ff', '#cfdcff', '#fff1d6'];
$body = '';
for ($i = 0; $i < 190; $i++) {
	$k = rnd();
	[$r, $o] = $k < 0.72 ? [rnd(0.45, 0.8), rnd(0.30, 0.65)] : ($k < 0.96 ? [rnd(0.8, 1.25), rnd(0.55, 0.9)] : [rnd(1.3, 1.7), 1.0]);
	$body .= '<circle cx="' . f(rnd(0, 1200)) . '" cy="' . f(rnd(0, 700)) . '" r="' . f($r) . '" fill="' . $colors[mt_rand(0, 5)] . '" opacity="' . number_format($o, 2) . '"/>';
}
svg('stars.svg', 1200, 700, $body);

/** A bright star with a soft core and a four-point glint (thin crossed rays), anime style. */
function glintStar(float $x, float $y, float $size, string $color): string
{
	$long = $size * rnd(5.5, 8.5);
	$short = $size * rnd(3.2, 4.8);
	return '<g transform="translate(' . f($x) . ' ' . f($y) . ')">'
		. '<circle r="' . f($size * 2.6) . '" fill="url(#halo)"/>'
		. ell(0, 0, $long, $size * 0.32, ' fill="url(#ray)"') . ell(0, 0, $size * 0.32, $long, ' fill="url(#ray)"')
		. ell(0, 0, $short, $size * 0.22, ' fill="url(#ray)" transform="rotate(45)" opacity=".55"')
		. ell(0, 0, $short, $size * 0.22, ' fill="url(#ray)" transform="rotate(-45)" opacity=".55"')
		. '<circle r="' . f($size * 0.75) . '" fill="' . $color . '"/></g>';
}
$starDefs = '<radialGradient id="halo"><stop offset="0" stop-color="#e8eeff" stop-opacity=".55"/><stop offset="1" stop-color="#e8eeff" stop-opacity="0"/></radialGradient>'
	. '<radialGradient id="ray"><stop offset="0" stop-color="#ffffff" stop-opacity=".95"/><stop offset=".55" stop-color="#dfe7ff" stop-opacity=".35"/><stop offset="1" stop-color="#dfe7ff" stop-opacity="0"/></radialGradient>';
foreach (['a', 'b'] as $tile) {
	$body = '';
	for ($i = 0; $i < 11; $i++) {
		$body .= glintStar(rnd(20, 980), rnd(20, 580), rnd(0.9, 1.6), $colors[mt_rand(0, 5)]);
	}
	for ($i = 0; $i < 16; $i++) {
		$body .= '<circle cx="' . f(rnd(0, 1000)) . '" cy="' . f(rnd(0, 600)) . '" r="' . f(rnd(0.9, 1.4)) . '" fill="#ffffff"/>';
	}
	svg("stars-twinkle-$tile.svg", 1000, 600, $body, $starDefs);
}

// ---- the Milky Way: a soft diagonal band of light with dust and a crowd of faint stars ----------------------------
$body = '<g transform="rotate(-24 800 450)">' . ell(800, 450, 900, 120, ' fill="url(#mw)" filter="url(#soft)"')
	. ell(760, 440, 760, 64, ' fill="url(#mwCore)" filter="url(#soft)"')
	. '<rect x="-200" y="300" width="2000" height="300" fill="#ffffff" opacity=".22" filter="url(#dust)" mask="url(#band)"/>';
for ($i = 0; $i < 420; $i++) {
	$body .= '<circle cx="' . f(rnd(-60, 1660)) . '" cy="' . f(450 + (rnd() + rnd() + rnd() - 1.5) * 110) . '" r="' . f(rnd(0.35, 0.8)) . '" fill="#e9eeff" opacity="' . number_format(rnd(0.25, 0.75), 2) . '"/>';
}
$body .= '<path d="M-100 452 C 200 430, 420 470, 700 446 S 1200 470, 1700 440" stroke="#0a0f2a" stroke-width="18" fill="none" opacity=".45" filter="url(#soft)"/></g>';
$defs = '<radialGradient id="mw"><stop offset="0" stop-color="#9aa6ff" stop-opacity=".28"/><stop offset=".6" stop-color="#7b6fd6" stop-opacity=".12"/><stop offset="1" stop-color="#7b6fd6" stop-opacity="0"/></radialGradient>'
	. '<radialGradient id="mwCore"><stop offset="0" stop-color="#e3e6ff" stop-opacity=".22"/><stop offset="1" stop-color="#c8c2ff" stop-opacity="0"/></radialGradient>'
	. '<filter id="soft" x="-20%" y="-50%" width="140%" height="200%"><feGaussianBlur stdDeviation="14"/></filter>'
	. '<filter id="dust" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency=".011 .03" numOctaves="4" seed="' . ($seed % 97) . '"/><feColorMatrix values="0 0 0 0 .78  0 0 0 0 .80  0 0 0 0 1  0 0 0 1.6 -.55"/></filter>'
	. '<linearGradient id="bandFade" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#000"/><stop offset=".5" stop-color="#fff"/><stop offset="1" stop-color="#000"/></linearGradient>'
	. '<mask id="band"><rect x="-200" y="300" width="2000" height="300" fill="url(#bandFade)"/></mask>';
svg('milkyway.svg', 1600, 900, $body, $defs);

// ---- clouds and the moon's fog -----------------------------------------------------------------------------------
// (owner, 2026-10-02: "Make sure the moon has that nice fog and detail as it did in the old one with a few scattered
// clouds that blend in well")
//
//   clouds-back.svg   a few clouds scattered over the sky, in the landscape's frame (2560 x 1440)
//   moon-fog.svg      the moon's own fog, in a box around the moon (FOG_W x FOG_H, the moon's centre at FOG_X, FOG_Y)
//                     that the page lays over the moon picture and moves with it (also on phones, where the moon moves):
//                     a soft haze over its lower half, thin bands of mist across it and two small clouds over its edge
//
// Each cloud is drawn twice: first in moonlight (bright near the moon), then its body a few pixels further from the
// moon in the shadow colours, so only the edge that faces the moon stays bright (a silver lining). A turbulence
// displacement makes the edges fluffy, and the base fades into the sky so no cloud ends in a hard line.
/**
 * The puffs of one cumulus, top ones first: wide ellipses rising to a dome, and a row of smaller ones along a flat
 * base. Each is [x, y, rx, ry].
 */
function cloudPuffs(float $x0, float $x1, float $base, float $height, int $n): array
{
	$p = [];
	for ($i = 0; $i < $n; $i++) {
		$t = $n > 1 ? $i / ($n - 1) : 0.5;
		$dome = pow(sin(M_PI * (0.08 + 0.84 * $t)), 0.8);
		$rx = rnd(0.42, 0.92) * $height * (0.55 + 0.6 * $dome);
		$ry = $rx * rnd(0.62, 0.82);
		$p[] = [$x0 + ($x1 - $x0) * $t + rnd(-14, 14), $base - $ry * 0.55 - $height * 0.45 * $dome * rnd(0.75, 1.1), $rx, $ry];
	}
	$m = max(2, (int)round(($x1 - $x0) / ($height * 0.95)));
	for ($i = 0; $i < $m; $i++) {
		$rx = $height * rnd(0.45, 0.6);
		$p[] = [$x0 + 10 + ($x1 - $x0 - 20) * ($i + 0.5) / $m + rnd(-10, 10), $base - $height * rnd(0.14, 0.24), $rx, $rx * rnd(0.45, 0.55)];
	}
	usort($p, static fn($a, $b) => $a[1] <=> $b[1]);
	return $p;
}
/**
 * One cloud from $x0 to $x1 on its $base line, lit by the moon at $mx, $my (in this picture). Every puff is drawn in
 * moonlight and then, a little smaller and moved away from the moon, in the shadow colours, so each keeps a silver
 * rim on the side facing the moon (the cauliflower look of a cumulus, not a flat shape). The lower part fades out
 * through a mask of its own (added to $defs), so the cloud dissolves into the sky.
 */
function cloud(float $x0, float $x1, float $base, float $height, int $n, float $shift, float $opacity, float $mx, float $my, string &$defs): string
{
	static $count = 0;
	$id = 'cl' . (++$count);
	$dx = ($x0 + $x1) / 2 - $mx;
	$dy = $base - $height * 0.4 - $my;
	$len = max(1.0, sqrt($dx * $dx + $dy * $dy));
	$ux = $dx / $len;
	$uy = $dy / $len * 0.8 + 0.35; // the underside is always a little darker
	$body = '';
	$crown = $base - $height * 0.62; // puffs reaching above this make the outline: full silver rims; the rest fainter
	foreach (cloudPuffs($x0, $x1, $base, $height, $n) as [$x, $y, $rx, $ry]) {
		$k = $shift * (0.6 + $rx / $height);
		$body .= ell($x, $y, $rx, $ry, ' fill="url(#lit)"' . ($y - $ry > $crown ? ' opacity=".32"' : ''))
			. ell($x + $ux * $k, $y + $uy * $k, $rx * 0.96, $ry * 0.94, ' fill="url(#shade)"');
	}
	$top = $base - $height * 1.7;
	[$rx, $ry, $rw, $rh] = [$x0 - 160, $top - 80, $x1 - $x0 + 320, $base - $top + 160];
	$defs .= '<linearGradient id="' . $id . 'g" gradientUnits="userSpaceOnUse" x1="0" y1="' . f($base - $height * 0.85) . '" x2="0" y2="' . f($base + $height * 0.12) . '">'
		. '<stop offset="0" stop-color="#fff"/><stop offset=".55" stop-color="#8a8a8a"/><stop offset="1" stop-color="#000"/></linearGradient>'
		. '<mask id="' . $id . '" maskUnits="userSpaceOnUse" x="' . f($rx) . '" y="' . f($ry) . '" width="' . f($rw) . '" height="' . f($rh) . '">'
		. '<rect x="' . f($rx) . '" y="' . f($ry) . '" width="' . f($rw) . '" height="' . f($rh) . '" fill="url(#' . $id . 'g)"/></mask>';
	return '<g mask="url(#' . $id . ')"' . ($opacity < 1 ? ' opacity="' . number_format($opacity, 2) . '"' : '') . '><g filter="url(#fluff)">' . $body . '</g></g>';
}
/** The lights and filters of a cloud picture whose moon stands at $mx, $my. */
function cloudDefs(float $mx, float $my): string
{
	return '<radialGradient id="lit" gradientUnits="userSpaceOnUse" cx="' . f($mx) . '" cy="' . f($my) . '" r="900">'
		. '<stop offset="0" stop-color="#ffffff"/><stop offset=".2" stop-color="#eef1ff"/><stop offset=".3" stop-color="#c3ccf4"/>'
		. '<stop offset=".48" stop-color="#8790cc"/><stop offset=".72" stop-color="#555d9a"/><stop offset="1" stop-color="#3b4279"/></radialGradient>'
		. '<radialGradient id="shade" gradientUnits="userSpaceOnUse" cx="' . f($mx) . '" cy="' . f($my) . '" r="900">'
		. '<stop offset="0" stop-color="#9aa3da"/><stop offset=".25" stop-color="#6670aa"/><stop offset=".5" stop-color="#3f4680"/>'
		. '<stop offset="1" stop-color="#252a5a"/></radialGradient>'
		// mist: a little darker and bluer than the moon, so a band veils it and still glows where it leaves the moon
		. '<radialGradient id="mist" gradientUnits="userSpaceOnUse" cx="' . f($mx) . '" cy="' . f($my) . '" r="' . (MOON_R * 4) . '">'
		. '<stop offset="0" stop-color="#c4cbef"/><stop offset=".25" stop-color="#c0c8f0"/><stop offset=".5" stop-color="#9ea7de"/>'
		. '<stop offset="1" stop-color="#5d649e"/></radialGradient>'
		. '<radialGradient id="glow" gradientUnits="userSpaceOnUse" cx="' . f($mx) . '" cy="' . f($my) . '" r="' . (MOON_R * 4) . '">'
		. '<stop offset="0" stop-color="#eef1ff"/><stop offset=".3" stop-color="#d9dffb"/><stop offset="1" stop-color="#7d85c4"/></radialGradient>'
		. '<filter id="fluff" x="-15%" y="-40%" width="130%" height="180%"><feTurbulence type="fractalNoise" baseFrequency=".022" numOctaves="3" seed="7" result="n"/>'
		. '<feDisplacementMap in="SourceGraphic" in2="n" scale="16" xChannelSelector="R" yChannelSelector="G" result="d"/><feGaussianBlur in="d" stdDeviation="2.6"/></filter>'
		. '<filter id="haze" x="-10%" y="-200%" width="120%" height="500%"><feTurbulence type="fractalNoise" baseFrequency=".006 .06" numOctaves="3" seed="11" result="n"/>'
		. '<feDisplacementMap in="SourceGraphic" in2="n" scale="12" xChannelSelector="R" yChannelSelector="G" result="d"/><feGaussianBlur in="d" stdDeviation="2.4"/></filter>'
		// wisps: bands bent by a slow noise and thinned out by a second one, so they come and go along their length
		. '<filter id="wisp" x="-10%" y="-300%" width="120%" height="700%"><feTurbulence type="fractalNoise" baseFrequency=".0045 .035" numOctaves="3" seed="5" result="n"/>'
		. '<feDisplacementMap in="SourceGraphic" in2="n" scale="30" xChannelSelector="G" yChannelSelector="R" result="d"/>'
		. '<feTurbulence type="fractalNoise" baseFrequency=".011 .09" numOctaves="2" seed="9" result="m"/>'
		. '<feColorMatrix in="m" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  2.6 0 0 0 -.75" result="a"/>'
		. '<feComposite in="d" in2="a" operator="in" result="w"/><feGaussianBlur in="w" stdDeviation="2"/></filter>'
		. '<filter id="veil" x="-20%" y="-100%" width="140%" height="300%"><feGaussianBlur stdDeviation="22"/></filter>';
}

// a few clouds scattered over the sky: lit near the moon, dimmer further away (the moon's light falls off)
$defs = cloudDefs(MOON_X, MOON_Y);
$back = '';
foreach ([
	// x0, x1, base, height, puffs, shadow shift, opacity
	[40, 430, 310, 74, 9, 5, 0.8],      // over the castle side, behind its towers
	[330, 580, 500, 42, 7, 4, 0.55],    // lower on the left
	[700, 1000, 190, 42, 7, 4, 0.5],    // above the page, left of the logo
	[1570, 1860, 150, 38, 6, 4, 0.55],  // above the page, right of the logo
	[1930, 2170, 430, 56, 8, 5, 0.85],  // below and left of the moon
	[2390, 2640, 400, 50, 7, 5, 0.85],  // below and right of the moon
] as [$x0, $x1, $base, $h, $n, $shift, $o]) {
	$back .= cloud($x0, $x1, $base, $h, $n, $shift, $o, MOON_X, MOON_Y, $defs);
}
// a few long thin streaks of high cloud
$streaks = '';
for ($i = 0; $i < 6; $i++) {
	$streaks .= ell(rnd(300, 2400), rnd(250, 340), rnd(150, 280), rnd(4, 8), ' opacity="' . number_format(rnd(0.25, 0.45), 2) . '"');
}
$back .= '<g fill="url(#lit)" filter="url(#haze)">' . $streaks . '</g>';
// the layer drifts a little (lunaris.css): its sides fade out, so a cloud at the edge never ends in a straight cut
$defs .= '<linearGradient id="sides" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#000"/><stop offset=".035" stop-color="#fff"/>'
	. '<stop offset=".965" stop-color="#fff"/><stop offset="1" stop-color="#000"/></linearGradient>'
	. '<mask id="fade" maskUnits="userSpaceOnUse" x="0" y="0" width="2560" height="1440"><rect width="2560" height="1440" fill="url(#sides)"/></mask>';
svg('clouds-back.svg', 2560, 1440, '<g mask="url(#fade)">' . $back . '</g>', $defs);

// the moon's fog: a soft haze over its lower half, thin bands of mist across it (they veil the dark seas and glow
// where they leave the moon) and two small clouds over its lower edge, as if it rose out of the mist
$defs = cloudDefs(FOG_X, FOG_Y);
$R = MOON_R;
$fog = ell(FOG_X, FOG_Y + 0.68 * $R, 3.3 * $R, 0.42 * $R, ' fill="url(#glow)" opacity=".26" filter="url(#veil)"');
$bands = '';
foreach ([
	// below the moon's centre, half length, half thickness, shift right (all in moon radii), opacity, tilt (degrees)
	[0.20, 1.5, 0.030, -0.70, 0.55, -1.5],
	[0.27, 1.2, 0.022, 0.85, 0.45, 1.0],
	[0.43, 2.6, 0.042, 0.10, 0.75, -0.8],
	[0.62, 2.0, 0.034, -0.45, 0.70, 0.6],
	[0.70, 1.4, 0.026, 0.95, 0.55, -1.2],
	[0.86, 3.2, 0.056, 0.20, 0.80, 0.4],
] as [$dy, $len, $th, $dx, $o, $tilt]) {
	$cx = FOG_X + $dx * $R;
	$cy = FOG_Y + $dy * $R;
	$bands .= ell($cx, $cy, $len * $R, $th * $R, ' opacity="' . number_format($o, 2) . '" transform="rotate(' . $tilt . ' ' . f($cx) . ' ' . f($cy) . ')"');
}
$fog .= '<g fill="url(#mist)" filter="url(#wisp)">' . $bands . '</g>';
// a cloud over the moon's lower edge (it seems to rise behind it), a smaller one lower right, one further left
$fog .= cloud(FOG_X - 1.25 * $R, FOG_X + 0.55 * $R, FOG_Y + 1.3 * $R, 0.44 * $R, 9, 5, 0.95, FOG_X, FOG_Y, $defs);
$fog .= cloud(FOG_X + 0.85 * $R, FOG_X + 1.95 * $R, FOG_Y + 1.5 * $R, 0.34 * $R, 7, 4, 0.85, FOG_X, FOG_Y, $defs);
$fog .= cloud(FOG_X - 2.5 * $R, FOG_X - 1.45 * $R, FOG_Y + 1.62 * $R, 0.3 * $R, 6, 4, 0.7, FOG_X, FOG_Y, $defs);
svg('moon-fog.svg', FOG_W, FOG_H, $fog, $defs);

