<?php
/**
 * moonart/moon.php - draws LunarisOT's moon (owner, 2026-10-02: "an anime style cool looking moon ... detailed"):
 * a full moon with the near side's real seas (maria) where they are on the Moon, craters with soft rims (few in the
 * seas, as on the real Moon), Tycho's long bright rays and Copernicus' shorter ones, a fine surface grain, a cool
 * cast in the seas, a soft bright rim and a thin glow. Everything is computed here (a sphere, noise, crater
 * profiles): nothing is copied or downloaded.
 *
 *   tools\php\php.exe tools\moonart\moon.php <output dir> [--seed N] [--master 2048 --sizes 1024,2048]
 *
 * Writes moon-<size>.webp and moon-<size>.png (transparent outside the glow) for 512, 256, 128, 96 and 64 px, and
 * moon-32.png for the favicon. The picture is drawn once at 768 px and scaled down with GD's resampling, so every
 * size shows the same face; the small ones are softened so the seas still read as a face.
 * --master draws the same face at a bigger size (sharper detail) and --sizes picks the sizes written (then no
 * favicon): for sharp screens and the banners (launch kit chat, 2026-10-03, owner: "as high quality as possible ...
 * the moon in particular since it is our brand"). Measures in pixels scale with the master, so at 768 every number
 * is the same as before and the default pictures stay byte for byte as they were.
 */

if (PHP_SAPI !== 'cli') {
	exit;
}
$out = $argv[1] ?? '';
if ($out === '' || (!is_dir($out) && !mkdir($out, 0775, true))) {
	fwrite(STDERR, "usage: moon.php <output dir> [--seed N]\n");
	exit(2);
}
$seed = 1212; // the launch day (12/12): another number gives another, equally valid crater field
$master = 768;
$sizes = null;
foreach ($argv as $i => $a) {
	if ($a === '--seed' && isset($argv[$i + 1])) {
		$seed = (int)$argv[$i + 1];
	} elseif ($a === '--master' && isset($argv[$i + 1])) {
		$master = max(256, (int)$argv[$i + 1]);
	} elseif ($a === '--sizes' && isset($argv[$i + 1])) {
		$sizes = array_values(array_filter(array_map('intval', explode(',', $argv[$i + 1])), static fn($s) => $s >= 16 && $s <= $master));
	}
}
mt_srand($seed);
$started = microtime(true);

define('N', $master);           // master size (px)
define('R', 330.0 * N / 768);   // moon radius in the master (the rest is room for the glow)
define('C', N / 2);             // centre
define('K', R / 330.0);         // pixel measures scale with the master (1 at the default 768)

function smooth(float $t): float
{
	$t = min(1.0, max(0.0, $t));
	return $t * $t * (3 - 2 * $t);
}
function rnd(): float
{
	return mt_rand() / mt_getrandmax();
}

// ---- value noise on the sphere (3-D, so it has no seams) ---------------------------------------------------------
$perm = range(0, 255);
shuffle($perm);
$perm = array_merge($perm, $perm);
$rv = [];
for ($i = 0; $i < 256; $i++) {
	$rv[$i] = rnd();
}
function vnoise(float $x, float $y, float $z): float
{
	global $perm, $rv;
	$xi = (int)floor($x);
	$yi = (int)floor($y);
	$zi = (int)floor($z);
	$xf = $x - $xi;
	$yf = $y - $yi;
	$zf = $z - $zi;
	$u = $xf * $xf * (3 - 2 * $xf);
	$v = $yf * $yf * (3 - 2 * $yf);
	$w = $zf * $zf * (3 - 2 * $zf);
	$xi &= 255;
	$yi &= 255;
	$zi &= 255;
	$a = $perm[$xi] + $yi;
	$b = $perm[$xi + 1] + $yi;
	$aa = $perm[$a] + $zi;
	$ab = $perm[$a + 1] + $zi;
	$ba = $perm[$b] + $zi;
	$bb = $perm[$b + 1] + $zi;
	$x1 = $rv[$perm[$aa]] + ($rv[$perm[$ba]] - $rv[$perm[$aa]]) * $u;
	$x2 = $rv[$perm[$ab]] + ($rv[$perm[$bb]] - $rv[$perm[$ab]]) * $u;
	$y1 = $x1 + ($x2 - $x1) * $v;
	$x1 = $rv[$perm[$aa + 1]] + ($rv[$perm[$ba + 1]] - $rv[$perm[$aa + 1]]) * $u;
	$x2 = $rv[$perm[$ab + 1]] + ($rv[$perm[$bb + 1]] - $rv[$perm[$ab + 1]]) * $u;
	$y2 = $x1 + ($x2 - $x1) * $v;
	return $y1 + ($y2 - $y1) * $w;
}
function fbm(float $x, float $y, float $z, int $octaves, float $scale): float
{
	$sum = 0.0;
	$amp = 0.5;
	$norm = 0.0;
	for ($o = 0; $o < $octaves; $o++) {
		$sum += $amp * vnoise($x * $scale + 17.3 * $o, $y * $scale - 9.1 * $o, $z * $scale + 3.7 * $o);
		$norm += $amp;
		$amp *= 0.5;
		$scale *= 2.03;
	}
	return $sum / $norm;
}

// ---- the near side's seas (IAU positions; east = right): lat, lon, radius (deg), darkness, x stretch -------------
$maria = [
	[18, -57, 23, 0.85, 1.0],    // Oceanus Procellarum (three overlapping parts)
	[-2, -50, 17, 0.80, 1.0],
	[38, -48, 13, 0.78, 1.2],
	[33, -17, 16, 1.00, 1.15],   // Mare Imbrium
	[28, 17, 10, 0.88, 1.0],     // Serenitatis (a lighter rim, darker middle: see below)
	[8, 30, 11.5, 1.00, 1.15],   // Tranquillitatis
	[14, 40, 6, 0.90, 1.0],
	[17, 59, 7.5, 1.00, 1.25],   // Crisium
	[-7, 51, 8.5, 0.80, 0.85],   // Fecunditatis
	[-15, 35, 5.5, 0.82, 1.0],   // Nectaris
	[-20, -17, 10.5, 0.75, 1.15],// Nubium
	[-9, -23, 6, 0.70, 1.0],     // Cognitum
	[-24, -39, 6.5, 0.85, 1.0],  // Humorum
	[8, -31, 8, 0.66, 1.3],      // Insularum
	[13, 4, 4.5, 0.78, 1.2],     // Vaporum
	[2, 1, 3, 0.55, 1.4],        // Sinus Medii
	[56, -25, 6, 0.68, 3.2],     // Frigoris
	[57, 12, 5, 0.62, 3.0],
	[-2, 86, 5, 0.50, 0.5],      // Smythii
	[13, 86, 4, 0.50, 0.5],      // Marginis
	[-46, 80, 6, 0.45, 0.6],     // Australe
];
function sphere(float $lat, float $lon): array
{
	$la = deg2rad($lat);
	$lo = deg2rad($lon);
	return [cos($la) * sin($lo), -sin($la), cos($la) * cos($lo)];
}
foreach ($maria as &$m) {
	$m[] = sphere($m[0], $m[1]);
}
unset($m);

$size = N * N;
$sea = array_fill(0, $size, 0.0);
$inside = array_fill(0, $size, false);

// ---- 1. the sea mask (domain-warped, so the coasts are ragged and the seas run into each other) -------------------
/** How much sea there is at a point of the disc (dx, dy from -1 to 1); 0 outside. */
function seaAt(float $dx, float $dy): float
{
	global $maria;
	$r2 = $dx * $dx + $dy * $dy;
	if ($r2 > 1.0) {
		return 0.0;
	}
	$nz = sqrt(1 - $r2);
	// warp the point a little before measuring the distance to each sea
	$wx = $dx + 0.17 * (fbm($dx * 1.3, $dy * 1.3, $nz * 1.3, 5, 2.0) - 0.5) + 0.07 * (fbm($dx * 4.0, $dy * 4.0, $nz * 4.0, 4, 2.1) - 0.5);
	$wy = $dy + 0.17 * (fbm($dx * 1.3 + 31, $dy * 1.3, $nz * 1.3, 5, 2.0) - 0.5) + 0.07 * (fbm($dx * 4.0 + 7, $dy * 4.0, $nz * 4.0, 4, 2.1) - 0.5);
	$wz = $nz;
	$best = 0.0;
	foreach ($maria as $m) {
		$p = $m[5];
		$ddx = ($wx - $p[0]) / $m[4];
		$ddy = $wy - $p[1];
		$ddz = $wz - $p[2];
		$dist = sqrt($ddx * $ddx + $ddy * $ddy + $ddz * $ddz);
		$rad = deg2rad($m[2]);
		if ($dist < $rad * 1.7) {
			$t = 1 - smooth(($dist - $rad * 0.62) / ($rad * 0.60));
			$best = max($best, $t * $m[3]);
		}
	}
	// patchy inside: lighter and darker lava flows
	$patch = fbm($dx * 5.0, $dy * 5.0, $nz * 5.0, 3, 2.0);
	return min(1.0, $best * (0.78 + 0.45 * $patch));
}
for ($y = 0; $y < N; $y++) {
	for ($x = 0; $x < N; $x++) {
		$dx = ($x + 0.5 - C) / R;
		$dy = ($y + 0.5 - C) / R;
		if ($dx * $dx + $dy * $dy > 1.0) {
			continue;
		}
		$i = $y * N + $x;
		$inside[$i] = true;
		$sea[$i] = seaAt($dx, $dy);
	}
}

// ---- 2. craters: a field of many small ones and a few large ones (few in the seas), plus the famous bright ones ---
$craters = [];
foreach ([
	// lat, lon, radius (deg), freshness 0..1 (bright floor and blanket), rays, ray length (radii of the moon)
	[-43.3, -11.2, 2.4, 1.00, 70, 1.15],  // Tycho
	[9.6, -20.1, 2.6, 0.80, 40, 0.42],    // Copernicus
	[8.1, -38.0, 0.9, 0.70, 22, 0.25],    // Kepler
	[23.7, -47.4, 0.9, 0.95, 10, 0.12],   // Aristarchus (the brightest spot)
	[-8.9, 61.1, 1.4, 0.45, 10, 0.18],    // Langrenus
	[-12.9, -9.3, 1.8, 0.10, 0, 0],       // Alphonsus
	[-25.0, 60.4, 1.6, 0.30, 0, 0],       // Petavius
	[51.6, -9.4, 1.9, -0.6, 0, 0],        // Plato (dark floor)
	[-58.0, -14.0, 2.4, 0.05, 0, 0],      // Clavius
	[-28.0, 26.0, 1.5, 0.10, 0, 0],       // Piccolomini area
	[-1.0, 31.0, 0.5, 0.60, 8, 0.10],     // a small bright one in Tranquillitatis
] as [$lat, $lon, $rad, $fresh, $rays, $rayLen]) {
	$craters[] = ['p' => sphere($lat, $lon), 'r' => $rad, 'fresh' => $fresh, 'rays' => $rays, 'rayLen' => $rayLen];
}
for ($i = 0; $i < 3200; $i++) {
	$z = 0.06 + 0.94 * rnd();
	$phi = 2 * M_PI * rnd();
	$s = sqrt(max(0.0, 1 - $z * $z));
	$p = [$s * cos($phi), $s * sin($phi), $z];
	// the seas are young: most craters there never formed. The sea is looked up where the 768-px master's pixel was,
	// so every master size makes the same choices and draws the same craters (the same face)
	$sx = (int)(384 + $p[0] * 330.0);
	$sy = (int)(384 + $p[1] * 330.0);
	$seaHere = ($sx >= 0 && $sy >= 0 && $sx < 768 && $sy < 768) ? seaAt(($sx + 0.5 - 384) / 330.0, ($sy + 0.5 - 384) / 330.0) : 0.0;
	if (rnd() < $seaHere * 0.85) {
		continue;
	}
	$u = rnd();
	$rad = 0.22 / sqrt(1 - $u * (1 - pow(0.22 / 4.0, 2))); // N(>r) ~ r^-2, 0.22 to 4 degrees
	$craters[] = ['p' => $p, 'r' => $rad, 'fresh' => (rnd() < 0.09) ? 0.25 + 0.45 * rnd() : 0.0, 'rays' => 0, 'rayLen' => 0];
}

$height = array_fill(0, $size, 0.0);
$bright = array_fill(0, $size, 0.0);
foreach ($craters as $cr) {
	$cx = C + $cr['p'][0] * R;
	$cy = C + $cr['p'][1] * R;
	$z = $cr['p'][2];
	$rpx = deg2rad($cr['r']) * R;
	if ($rpx < 0.7) {
		continue;
	}
	$len = sqrt($cr['p'][0] ** 2 + $cr['p'][1] ** 2);
	[$ax, $ay] = $len > 1e-6 ? [$cr['p'][0] / $len, $cr['p'][1] / $len] : [1.0, 0.0];
	$squash = max(0.10, $z);
	$depth = 0.55 + 0.35 * min(1.0, $rpx / K / 25);
	$reach = (int)ceil($rpx * 2.2) + 2;
	for ($y = max(0, (int)floor($cy - $reach)); $y <= min(N - 1, (int)ceil($cy + $reach)); $y++) {
		for ($x = max(0, (int)floor($cx - $reach)); $x <= min(N - 1, (int)ceil($cx + $reach)); $x++) {
			$ex = $x - $cx;
			$ey = $y - $cy;
			$along = ($ex * $ax + $ey * $ay) / $squash;
			$across = -$ex * $ay + $ey * $ax;
			$d = sqrt($along * $along + $across * $across) / $rpx;
			if ($d > 2.2) {
				continue;
			}
			$i = $y * N + $x;
			$h = $d < 1.0 ? -$depth * (1 - $d * $d) : 0.0;
			$h += 0.40 * $depth * exp(-pow(($d - 1.0) / 0.20, 2));
			$height[$i] += $h * $rpx * 0.05;
			if ($cr['fresh'] != 0.0) {
				$bright[$i] += $cr['fresh'] * (0.20 * exp(-pow($d / 0.95, 2)) + 0.10 * exp(-pow(($d - 1.2) / 0.55, 2)));
			}
		}
	}
	// rays: many long, thin, faint streaks that start outside the crater and fade out (Tycho's cross the south)
	for ($k = 0; $k < $cr['rays']; $k++) {
		$ang = 2 * M_PI * rnd();
		$rayLen = $cr['rayLen'] * R * (0.25 + 0.75 * rnd() * rnd());
		$width = (1.4 + 2.4 * rnd()) * K;
		$str = 0.07 + 0.08 * rnd();
		$dxr = cos($ang);
		$dyr = sin($ang);
		$start = $rpx * 1.6;
		for ($t = $start; $t < $rayLen; $t += 0.8) {
			$fx = $cx + $dxr * $t;
			$fy = $cy + $dyr * $t;
			$f = ($t - $start) / max(1.0, $rayLen - $start);
			$fade = $str * min(1.0, ($t - $start) / ($rpx * 3 + 1)) * (1 - $f) * (1 - $f) * (0.35 + 1.3 * vnoise($fx / K * 0.06, $fy / K * 0.06, $k * 1.7));
			$w = $width * (1 + 1.4 * $f);
			$span = (int)ceil($w * 2.2);
			for ($o = -$span; $o <= $span; $o++) {
				$xx = (int)round($fx - $dyr * $o);
				$yy = (int)round($fy + $dxr * $o);
				if ($xx < 0 || $yy < 0 || $xx >= N || $yy >= N) {
					continue;
				}
				$bright[$yy * N + $xx] += $fade * exp(-pow($o / $w, 2)) * 0.35;
			}
		}
	}
}

// ---- 3. shade every pixel ----------------------------------------------------------------------------------------
$img = imagecreatetruecolor(N, N);
imagealphablending($img, false);
imagesavealpha($img, true);
imagefill($img, 0, 0, imagecolorallocatealpha($img, 0, 0, 0, 127));
$glow = [216, 228, 255];
for ($y = 0; $y < N; $y++) {
	for ($x = 0; $x < N; $x++) {
		$dx = ($x + 0.5 - C) / R;
		$dy = ($y + 0.5 - C) / R;
		$rr = sqrt($dx * $dx + $dy * $dy);
		if ($rr > 1.0 + 0.5 / R) {
			// outside: a thin soft glow that the page's bigger halo continues
			$distPx = ($rr - 1.0) * R;
			$g = 0.50 * exp(-pow($distPx / (0.03 * R), 1.5)) + 0.14 * exp(-$distPx / (0.08 * R));
			if ($g >= 0.004) {
				imagesetpixel($img, $x, $y, imagecolorallocatealpha($img, $glow[0], $glow[1], $glow[2], (int)round(127 - min(1.0, $g) * 127)));
			}
			continue;
		}
		$i = $y * N + $x;
		$nz = sqrt(max(0.0, 1 - min(1.0, $rr * $rr)));
		$s = $sea[$i];
		$big = fbm($dx * 2.6, $dy * 2.6, $nz * 2.6, 5, 2.0);
		$mid = fbm($dx * 7.5, $dy * 7.5, $nz * 7.5, 3, 2.0);
		$fine = fbm($dx * 26.0, $dy * 26.0, $nz * 26.0, 2, 2.5);
		// highlands: bright and slightly varied (the south brighter); seas: about 60% as bright, mottled
		$high = 0.88 + 0.12 * ($big - 0.5) + 0.07 * ($mid - 0.5) + 0.06 * ($fine - 0.5) + 0.03 * max(0.0, $dy);
		$mare = 0.47 + 0.09 * ($big - 0.5) + 0.07 * ($mid - 0.5) + 0.04 * ($fine - 0.5);
		$alb = $high + ($mare - $high) * $s + $bright[$i] * (1 - 0.3 * $s);
		// relief: soft light from the upper left; more of it toward the edge, less in the smooth seas
		$hx = ($x > 0 && $x < N - 1) ? ($height[$i + 1] - $height[$i - 1]) * 0.5 : 0.0;
		$hy = ($y > 0 && $y < N - 1) ? ($height[$i + N] - $height[$i - N]) * 0.5 : 0.0;
		$relief = 1 + (0.60 + 0.70 * (1 - $nz)) * (0.55 * $hx + 0.35 * $hy) * -1 * (1 - 0.45 * $s);
		$lit = (0.88 + 0.12 * pow($nz, 0.5)) * $relief * (0.93 + 0.07 * max(-1.0, min(1.0, -($dx * 0.65 + $dy * 0.55))));
		// the soft bright rim, strongest at the upper left (where the light comes from)
		$rim = 0.09 * smooth(($rr - 0.90) / 0.10) * (0.7 + 0.3 * max(0.0, -($dx + $dy) * 0.7));
		$v = max(0.0, $alb * $lit + $rim);
		// colour: warm ivory highlands, cool blue-grey seas
		$r = $v * (1.000 - 0.08 * $s);
		$g = $v * (0.980 - 0.05 * $s);
		$b = $v * (0.945 + 0.05 * $s);
		$col = [];
		foreach ([$r, $g, $b] as $c) {
			$c = min(1.0, max(0.0, $c));
			$sc = $c < 0.5 ? 2 * $c * $c : 1 - 2 * (1 - $c) * (1 - $c);
			$c = 0.6 * $c + 0.4 * $sc;
			$col[] = (int)round(min(255, 255 * min(1.0, $c * 1.05)));
		}
		$cover = min(1.0, max(0.0, (1.0 - $rr) * R + 0.5));
		imagesetpixel($img, $x, $y, imagecolorallocatealpha($img, $col[0], $col[1], $col[2], (int)round(127 - $cover * 127)));
	}
}

// ---- 4. the sizes ------------------------------------------------------------------------------------------------
$list = $sizes === null ? [512 => 84, 256 => 86, 128 => 90, 96 => 92, 64 => 92] : array_fill_keys($sizes, 94);
foreach ($list as $px => $quality) {
	$small = imagecreatetruecolor($px, $px);
	imagealphablending($small, false);
	imagesavealpha($small, true);
	imagefill($small, 0, 0, imagecolorallocatealpha($small, 0, 0, 0, 127));
	imagecopyresampled($small, $img, 0, 0, 0, 0, $px, $px, N, N);
	imagewebp($small, "$out/moon-$px.webp", $quality);
	imagepng($small, "$out/moon-$px.png", 9);
	imagedestroy($small);
}
if ($sizes === null) {
	$fav = imagecreatetruecolor(32, 32);
	imagealphablending($fav, false);
	imagesavealpha($fav, true);
	imagefill($fav, 0, 0, imagecolorallocatealpha($fav, 0, 0, 0, 127));
	imagecopyresampled($fav, $img, 0, 0, 0, 0, 32, 32, N, N);
	imagepng($fav, "$out/moon-32.png", 9);
}
printf("moon drawn: %d craters, %d seas, seed %d, %.1f s\n", count($craters), count($maria), $seed, microtime(true) - $started);
