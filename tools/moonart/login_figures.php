<?php
/**
 * moonart/login_figures.php - the login painting's figures: the four heroes and the werewolf (login.php includes it).
 *
 * Each figure is drawn in its own units: feet at y 0, a standing hero about 1000 units tall, the heroes facing right
 * (towards the werewolf and the moon), the werewolf facing left. A figure is a stack of parts (a cape, a leg, a helm),
 * each an outline through hand-placed points: smooth, with sharp points where cloth or steel ends in a corner.
 *
 * Light (deploy/LOGIN-ART-RESEARCH.md section 3): the heroes are dark shapes in deep jewel colours, each part shaded
 * from dark on its left to lit on its right; a bright cool rim inside every edge that faces the moon (the right, a
 * little from above) and a faint warm rim on the edges that face the castle's torches (the left); each spell is a light
 * of its own whose glow falls on the figure that casts it. The werewolf stands in front of the moon: a dark backlit
 * silhouette with a thin silver rim all round (brightest against the moon), shaggy fur in clumps and red eyes.
 */

/** A tapered limb with round ends from a (radius r1) to b (radius r2): path data. */
function limb(array $a, float $r1, array $b, float $r2): string
{
	[$x1, $y1] = $a;
	[$x2, $y2] = $b;
	$len = max(0.001, hypot($x2 - $x1, $y2 - $y1));
	$nx = -($y2 - $y1) / $len;
	$ny = ($x2 - $x1) / $len;
	return 'M' . f($x1 + $nx * $r1) . ' ' . f($y1 + $ny * $r1) . 'L' . f($x2 + $nx * $r2) . ' ' . f($y2 + $ny * $r2)
		. 'A' . f($r2) . ' ' . f($r2) . ' 0 0 0 ' . f($x2 - $nx * $r2) . ' ' . f($y2 - $ny * $r2)
		. 'L' . f($x1 - $nx * $r1) . ' ' . f($y1 - $ny * $r1)
		. 'A' . f($r1) . ' ' . f($r1) . ' 0 0 0 ' . f($x1 + $nx * $r1) . ' ' . f($y1 + $ny * $r1) . 'Z';
}

/** An open smooth curve through points (Catmull-Rom as cubic Béziers): path data. */
function smooth(array $p, bool $closed = true, float $k = 1.0): string
{
	$n = count($p);
	$d = 'M' . f($p[0][0]) . ' ' . f($p[0][1]);
	$last = $closed ? $n : $n - 1;
	for ($i = 0; $i < $last; $i++) {
		$p0 = $p[($i - 1 + $n) % $n];
		$p1 = $p[$i];
		$p2 = $p[($i + 1) % $n];
		$p3 = $p[($i + 2) % $n];
		if (!$closed) {
			if ($i === 0) {
				$p0 = $p1;
			}
			if ($i + 2 >= $n) {
				$p3 = $p2;
			}
		}
		$d .= 'C' . f($p1[0] + ($p2[0] - $p0[0]) / 6 * $k) . ' ' . f($p1[1] + ($p2[1] - $p0[1]) / 6 * $k)
			. ' ' . f($p2[0] - ($p3[0] - $p1[0]) / 6 * $k) . ' ' . f($p2[1] - ($p3[1] - $p1[1]) / 6 * $k) . ' ' . f($p2[0]) . ' ' . f($p2[1]);
	}
	return $d . ($closed ? 'Z' : '');
}

/** A closed outline through points, smooth except at points marked sharp ([x, y, 0]): path data. */
function outline(array $p, float $k = 1.0): string
{
	$n = count($p);
	$tan = [];
	for ($i = 0; $i < $n; $i++) {
		if (isset($p[$i][2])) {
			$tan[$i] = [0.0, 0.0];
			continue;
		}
		$a = $p[($i - 1 + $n) % $n];
		$b = $p[($i + 1) % $n];
		$tan[$i] = [($b[0] - $a[0]) / 6 * $k, ($b[1] - $a[1]) / 6 * $k];
	}
	$d = 'M' . f($p[0][0]) . ' ' . f($p[0][1]);
	for ($i = 0; $i < $n; $i++) {
		$j = ($i + 1) % $n;
		$d .= 'C' . f($p[$i][0] + $tan[$i][0]) . ' ' . f($p[$i][1] + $tan[$i][1]) . ' ' . f($p[$j][0] - $tan[$j][0]) . ' ' . f($p[$j][1] - $tan[$j][1])
			. ' ' . f($p[$j][0]) . ' ' . f($p[$j][1]);
	}
	return $d . 'Z';
}

/**
 * A limb, a sleeve or a tail with a shaped outline: a centre line through points [x, y, a, b], a and b its half-widths
 * on either side (a: the right side of a limb that points down, the top of one that points right), round at both ends
 * (the caps reach out by $cap times the end's half-width): path data.
 */
function flesh(array $spine, float $cap = 0.7): string
{
	$n = count($spine);
	$sideA = [];
	$sideB = [];
	$dir = [];
	for ($i = 0; $i < $n; $i++) {
		$p = $spine[max(0, $i - 1)];
		$q = $spine[min($n - 1, $i + 1)];
		$len = max(0.001, hypot($q[0] - $p[0], $q[1] - $p[1]));
		$tx = ($q[0] - $p[0]) / $len;
		$ty = ($q[1] - $p[1]) / $len;
		$dir[$i] = [$tx, $ty];
		[$x, $y, $a, $b] = $spine[$i];
		$sideA[] = [$x + $ty * $a, $y - $tx * $a];
		$sideB[] = [$x - $ty * $b, $y + $tx * $b];
	}
	[$ex, $ey, $ea, $eb] = $spine[$n - 1];
	[$sx, $sy, $sa, $sb] = $spine[0];
	$end = [$ex + $dir[$n - 1][0] * ($ea + $eb) / 2 * $cap, $ey + $dir[$n - 1][1] * ($ea + $eb) / 2 * $cap];
	$start = [$sx - $dir[0][0] * ($sa + $sb) / 2 * $cap, $sy - $dir[0][1] * ($sa + $sb) / 2 * $cap];
	return outline(array_merge($sideA, [$end], array_reverse($sideB), [$start]));
}

/** An ellipse turned by $rot degrees: path data. */
function ell(float $cx, float $cy, float $rx, float $ry, float $rot = 0.0): string
{
	$p = [];
	$c = cos(deg2rad($rot));
	$s = sin(deg2rad($rot));
	for ($i = 0; $i < 12; $i++) {
		$a = $i / 12 * 2 * M_PI;
		$x = cos($a) * $rx;
		$y = sin($a) * $ry;
		$p[] = [$cx + $x * $c - $y * $s, $cy + $x * $s + $y * $c];
	}
	return smooth($p);
}

/**
 * Shaggy fur along a line: clumps of two to four curved locks pointing out from the line's left side (y down) and
 * swept by $sweep (a direction), lengths around $len, one clump every $every units: path data.
 */
function fur(array $line, float $len, float $every, array $sweep = [0.0, 0.0], float $spread = 0.5): string
{
	$d = '';
	for ($i = 0, $n = count($line); $i < $n - 1; $i++) {
		[$x0, $y0] = $line[$i];
		[$x1, $y1] = $line[$i + 1];
		$seg = hypot($x1 - $x0, $y1 - $y0);
		if ($seg < 0.001) {
			continue;
		}
		$tx = ($x1 - $x0) / $seg;
		$ty = ($y1 - $y0) / $seg;
		$nx = $ty;
		$ny = -$tx;
		for ($s = rnd(0, $every); $s < $seg; $s += $every * rnd(0.7, 1.3)) {
			$bx = $x0 + $tx * $s;
			$by = $y0 + $ty * $s;
			$locks = mt_rand(2, 4);
			for ($k = 0; $k < $locks; $k++) {
				$off = rnd(-$every * $spread, $every * $spread);
				$px = $bx + $tx * $off;
				$py = $by + $ty * $off;
				$l = $len * rnd(0.45, 1.25);
				$dx = $nx + $sweep[0] + rnd(-0.3, 0.3);
				$dy = $ny + $sweep[1] + rnd(-0.3, 0.3);
				$dl = max(0.001, hypot($dx, $dy));
				$dx /= $dl;
				$dy /= $dl;
				$w = $every * rnd(0.22, 0.38);
				$bend = rnd(-0.35, 0.35) * $l;
				$tipx = $px + $dx * $l;
				$tipy = $py + $dy * $l;
				$cx = $px + $dx * $l * 0.5 - $dy * $bend;
				$cy = $py + $dy * $l * 0.5 + $dx * $bend;
				$d .= 'M' . f($px - $tx * $w) . ' ' . f($py - $ty * $w) . 'Q' . f($cx) . ' ' . f($cy) . ' ' . f($tipx) . ' ' . f($tipy)
					. 'Q' . f($cx + $tx * $w * 0.6) . ' ' . f($cy + $ty * $w * 0.6) . ' ' . f($px + $tx * $w) . ' ' . f($py + $ty * $w) . 'Z';
			}
		}
	}
	return $d;
}

/** Path data as separate path elements, one per shape: shapes in one path cancel where their windings differ (holes). */
function paths(string $d, string $attrs = ''): string
{
	$out = '';
	foreach (preg_split('/(?=M)/', $d, -1, PREG_SPLIT_NO_EMPTY) as $one) {
		$out .= '<path d="' . $one . '"' . $attrs . '/>';
	}
	return $out;
}

/**
 * The figures' lights, once: the heroes' rims (a band inside each edge that faces the moon, found by taking the shape
 * away from itself moved left and down; a warm band on the edges facing the torches) and the werewolf's (a band inside
 * every edge, wider on the top edges, and a soft bloom outside where the moon shines past it).
 */
function figureDefs(array &$defs): void
{
	static $done = false;
	if ($done) {
		return;
	}
	$done = true;
	$band = static fn(string $in, float $dx, float $dy, float $blur, string $color, float $opacity, string $name): string =>
		'<feOffset in="SourceAlpha" dx="' . $dx . '" dy="' . $dy . '" result="' . $name . 'o"/>'
		. '<feComposite in="SourceAlpha" in2="' . $name . 'o" operator="out" result="' . $name . 'e"/>'
		. '<feGaussianBlur in="' . $name . 'e" stdDeviation="' . $blur . '" result="' . $name . 'b"/>'
		. '<feComposite in="' . $name . 'b" in2="SourceAlpha" operator="in" result="' . $name . 'c"/>'
		. '<feFlood flood-color="' . $color . '" flood-opacity="' . $opacity . '" result="' . $name . 'f"/>'
		. '<feComposite in="' . $name . 'f" in2="' . $name . 'c" operator="in" result="' . $name . '"/>';
	$defs[] = '<filter id="rim-hero" x="-8%" y="-8%" width="116%" height="116%" color-interpolation-filters="sRGB">'
		. $band('', -8, 4, 1.8, '#dbe3ff', 0.9, 'moon')
		. $band('', 6, 2, 2.4, '#ff9b58', 0.4, 'torch')
		. '<feMerge><feMergeNode in="SourceGraphic"/><feMergeNode in="torch"/><feMergeNode in="moon"/></feMerge></filter>';
	$defs[] = '<filter id="rim-wolf" x="-12%" y="-12%" width="124%" height="124%" color-interpolation-filters="sRGB">'
		. '<feMorphology in="SourceAlpha" operator="erode" radius="4" result="er"/>'
		. '<feComposite in="SourceAlpha" in2="er" operator="out" result="edge"/>'
		. '<feOffset in="SourceAlpha" dx="0" dy="10" result="dn"/>'
		. '<feComposite in="SourceAlpha" in2="dn" operator="out" result="top"/>'
		. '<feMerge result="edges"><feMergeNode in="edge"/><feMergeNode in="top"/></feMerge>'
		. '<feGaussianBlur in="edges" stdDeviation="1.6" result="eb"/>'
		. '<feComposite in="eb" in2="SourceAlpha" operator="in" result="ec"/>'
		. '<feFlood flood-color="#eef1ff" result="rf"/><feComposite in="rf" in2="ec" operator="in" result="rim"/>'
		. '<feGaussianBlur in="SourceAlpha" stdDeviation="18" result="bl"/>'
		. '<feComposite in="bl" in2="SourceAlpha" operator="out" result="blo"/>'
		. '<feFlood flood-color="#bcc6ff" flood-opacity=".6" result="bf"/><feComposite in="bf" in2="blo" operator="in" result="bloom"/>'
		. '<feMerge><feMergeNode in="bloom"/><feMergeNode in="SourceGraphic"/><feMergeNode in="rim"/></feMerge></filter>';
	// air in front of the heroes further back: their darks lifted toward the night's blue
	foreach ([1 => 0.12, 2 => 0.2] as $n => $h) {
		$k = f(1 - $h);
		$defs[] = '<filter id="haze' . $n . '" x="-5%" y="-5%" width="110%" height="110%" color-interpolation-filters="sRGB"><feColorMatrix type="matrix" values="'
			. $k . ' 0 0 0 ' . f3($h * 0.3) . ' 0 ' . $k . ' 0 0 ' . f3($h * 0.33) . ' 0 0 ' . $k . ' 0 ' . f3($h * 0.6) . ' 0 0 0 1 0"/></filter>';
	}
}

/** A number with three decimals (filter matrices). */
function f3(float $v): string
{
	return rtrim(rtrim(number_format($v, 3, '.', ''), '0'), '.');
}

/**
 * One part of a hero: its shapes filled from $dark on their left to $lit on their right, with the rims inside its edges
 * ($rim false for small bright bits such as a blade). Its shapes are added to the figure's outline $sil.
 */
function part(string $d, string $dark, string $lit, array &$defs, string &$sil, bool $rim = true): string
{
	static $n = 0;
	$gid = 'fg' . (++$n);
	$defs[] = '<linearGradient id="' . $gid . '" x1="0" y1="0" x2="1" y2="0"><stop offset=".2" stop-color="' . $dark . '"/><stop offset="1" stop-color="' . $lit . '"/></linearGradient>';
	$sil .= $d;
	return '<g fill="url(#' . $gid . ')"' . ($rim ? ' filter="url(#rim-hero)"' : '') . '>' . paths($d) . '</g>';
}

/** The figure's outline as a clip path (for its spell light). */
function clipOf(string $id, string $sil, array &$defs): string
{
	$defs[] = '<clipPath id="' . $id . '">' . paths($sil) . '</clipPath>';
	return $id;
}

/** A spell's light falling on a figure: a soft pool of colour, kept inside the figure's outline. */
function lightOn(string $clip, float $x, float $y, float $r, string $color, float $opacity): string
{
	return '<g clip-path="url(#' . $clip . ')" style="mix-blend-mode:screen"><circle cx="' . f($x) . '" cy="' . f($y) . '" r="' . f($r) . '" fill="' . $color . '" opacity="' . f($opacity) . '" filter="url(#blur40)"/></g>';
}

/** A soft round light (a spell, a torch): a wide faint glow and a bright core. */
function glow(float $x, float $y, float $r, string $color, float $opacity = 1.0): string
{
	return '<circle cx="' . f($x) . '" cy="' . f($y) . '" r="' . f($r * 3.4) . '" fill="' . $color . '" opacity="' . f(0.18 * $opacity) . '" filter="url(#blur40)"/>'
		. '<circle cx="' . f($x) . '" cy="' . f($y) . '" r="' . f($r * 1.6) . '" fill="' . $color . '" opacity="' . f(0.38 * $opacity) . '" filter="url(#blur14)"/>'
		. '<circle cx="' . f($x) . '" cy="' . f($y) . '" r="' . f($r) . '" fill="' . $color . '" opacity="' . f(0.9 * $opacity) . '" filter="url(#blur6)"/>'
		. '<circle cx="' . f($x) . '" cy="' . f($y) . '" r="' . f($r * 0.45) . '" fill="#ffffff" opacity="' . f(0.95 * $opacity) . '" filter="url(#blur2)"/>';
}

// ------------------------------------------------------------------------------------------------- the knight
// a lunge toward the werewolf, leaning in: the left leg forward and bent, the right straight behind; the kite shield
// forward on the left arm with its face to the moon; the sword raised high in the right hand, ready to strike; a great
// helm with a crimson plume; the cape blown back
function knight(array &$defs): string
{
	$steel = ['#07081a', '#161c3c'];
	$far = ['#050612', '#0f1330'];
	$sil = '';
	$o = '';
	// the cape, its hem in ragged points
	$o .= part(outline([[80, -858], [20, -866], [-50, -850], [-130, -805], [-212, -715], [-275, -590], [-322, -450], [-360, -305], [-402, -160, 0], [-350, -178], [-318, -120, 0], [-272, -166], [-226, -112, 0], [-182, -170], [-140, -140, 0], [-110, -250], [-82, -420], [-58, -600], [-30, -760]]), '#0d0308', '#270914', $defs, $sil);
	// the far (left) leg, forward and bent: cuisse, greave with the calf behind, a pointed sabaton, the knee cop
	$o .= part(flesh([[75, -505, 52, 52], [132, -400, 48, 46], [190, -300, 38, 38], [196, -200, 32, 40], [196, -72, 24, 24]])
		. outline([[160, -72], [220, -74], [270, -40], [314, -8, 0], [270, 0], [156, 0, 0], [146, -36]]), $far[0], $far[1], $defs, $sil);
	$o .= part(outline([[170, -330], [212, -340], [234, -300], [222, -262], [190, -254], [168, -280], [140, -318, 0]]), '#080a1c', '#1c2450', $defs, $sil);
	// the near (right) leg, straight behind, the foot flat
	$o .= part(flesh([[0, -505, 54, 54], [-60, -395, 48, 50], [-118, -290, 38, 40], [-170, -180, 32, 40], [-222, -78, 25, 25]])
		. outline([[-250, -78], [-200, -84], [-172, -42], [-128, -6, 0], [-200, 0], [-262, -4, 0], [-268, -40]]), $steel[0], $steel[1], $defs, $sil);
	$o .= part(outline([[-140, -318], [-100, -324], [-80, -290], [-92, -254], [-124, -250], [-146, -276], [-170, -304, 0]]), '#080a1c', '#202a5c', $defs, $sil);
	// the plated skirt, the breastplate, the tabard
	$o .= part(outline([[-50, -600], [135, -600], [150, -520], [160, -450], [100, -430], [40, -445], [-20, -430], [-70, -460], [-70, -540]]), $steel[0], $steel[1], $defs, $sil);
	$o .= part(outline([[-36, -575], [-55, -660], [-62, -750], [-48, -815], [0, -848], [60, -858], [118, -842], [158, -790], [170, -720], [158, -640], [130, -585]]), $steel[0], $steel[1], $defs, $sil);
	$o .= part(outline([[-14, -835], [110, -840], [150, -760], [150, -600], [168, -414, 0], [116, -396], [72, -410, 0], [62, -470, 0], [52, -410, 0], [8, -396], [-12, -404, 0], [-30, -600], [-34, -760]]), '#120409', '#340d19', $defs, $sil);
	// the far (left) arm forward under the shield, its pauldron
	$o .= part(flesh([[115, -815, 32, 32], [150, -760, 30, 30], [185, -700, 27, 27]]) . flesh([[185, -700, 26, 26], [220, -708, 24, 23], [255, -715, 22, 22]]), $far[0], $far[1], $defs, $sil);
	$o .= part(outline([[84, -818], [104, -850], [150, -856], [178, -826], [172, -800, 0], [140, -792], [98, -798, 0]]), '#07081a', '#181f46', $defs, $sil);
	// the plume, the gorget, the great helm
	$o .= part(outline([[30, -986], [-40, -994], [-120, -980], [-196, -940], [-250, -870, 0], [-180, -918], [-110, -956], [-40, -976]])
		. outline([[40, -994], [-30, -1020], [-120, -1022], [-210, -990], [-284, -918, 0], [-200, -962], [-110, -990], [-30, -996]])
		. outline([[48, -1000], [-10, -1046], [-100, -1068], [-190, -1046], [-264, -978, 0], [-180, -1012], [-96, -1030], [-20, -1012]]), '#18040a', '#47111f', $defs, $sil);
	$o .= part(outline([[36, -872], [112, -872], [118, -846], [40, -844]]), $steel[0], $steel[1], $defs, $sil);
	$o .= part(outline([[20, -870], [12, -930], [22, -985], [60, -1004], [118, -990], [134, -950], [134, -890], [118, -866], [60, -860]]), '#08091c', '#222a58', $defs, $sil);
	// the sword: blade, guard, grip, pommel; the near (right) arm raised with it: rerebrace, vambrace, the elbow cop,
	// the gauntlet round the grip, the pauldron over the shoulder
	$o .= part('M33.4 -1066.6L243.3 -1338.3L266 -1380L230.7 -1348.3L14.6 -1081.4Z', '#3c4678', '#dfe6ff', $defs, $sil, false);
	$o .= part('M72.3 -1044.8L-15.7 -1114.2L-24.3 -1103.2L63.7 -1033.8Z' . limb([24, -1074], 8, [-22.5, -1015], 8) . ell(-28, -1006, 14, 14), '#4a3614', '#c8a650', $defs, $sil, false);
	$o .= part(flesh([[-20, -830, 34, 34], [-60, -885, 32, 31], [-100, -935, 28, 28]]) . flesh([[-100, -940, 26, 26], [-55, -990, 25, 23], [-15, -1030, 21, 21]]), $steel[0], $steel[1], $defs, $sil);
	$o .= part(outline([[-122, -924], [-112, -956], [-86, -962], [-74, -940], [-90, -918], [-112, -914]]) . outline([[-118, -930], [-156, -962, 0], [-108, -954]]), '#080a1c', '#202a5c', $defs, $sil);
	$o .= part(outline([[-30, -1020], [-10, -1048], [20, -1064], [42, -1048], [34, -1022], [6, -1010]]), $steel[0], $steel[1], $defs, $sil);
	$o .= part(outline([[-104, -798], [-96, -852], [-52, -888], [10, -886], [46, -850], [44, -806, 0], [10, -796], [-30, -804, 0], [-64, -784], [-96, -788, 0]]), '#080a1c', '#222b5e', $defs, $sil);
	// the kite shield on the far arm, its face turned to the moon
	$shield = outline([[185, -790], [232, -812], [290, -814], [335, -792], [342, -720], [326, -620], [294, -540], [262, -466, 0], [232, -542], [204, -628], [186, -720]]);
	$o .= part($shield, '#070c24', '#1c2c5e', $defs, $sil);
	// details: the shield's gold rim and our full moon, the visor and the helm's ridge, the tabard's trim and the belt,
	// plate lines, the blade's fuller and its edge catching the moon, a glint at the tip
	$o .= '<path d="' . $shield . '" fill="none" stroke="#7c6230" stroke-width="7"/>';
	$o .= '<ellipse cx="266" cy="-700" rx="32" ry="42" fill="#9a978a"/><ellipse cx="266" cy="-700" rx="39" ry="50" fill="none" stroke="#7c6230" stroke-width="3"/>'
		. '<g fill="#6e6b62"><ellipse cx="257" cy="-712" rx="9" ry="12"/><ellipse cx="278" cy="-706" rx="6" ry="7"/><ellipse cx="262" cy="-684" rx="7" ry="8"/></g>';
	$o .= '<path d="M70 -946H134" stroke="#02030a" stroke-width="7" stroke-linecap="round"/><path d="M92 -914l4 -6m12 6l4 -6m12 6l4 -6" stroke="#02030a" stroke-width="3"/>'
		. '<path d="M104 -1000L106 -870" stroke="#8a96d8" stroke-width="2.5" opacity=".55"/>';
	$o .= '<path d="M-12 -404L-30 -600L-34 -760M150 -760L150 -600L168 -414" fill="none" stroke="#7c6230" stroke-width="4" opacity=".85"/>'
		. '<circle cx="70" cy="-730" r="17" fill="#8a7038" opacity=".9"/><circle cx="70" cy="-730" r="23" fill="none" stroke="#7c6230" stroke-width="2.5" opacity=".8"/>';
	$o .= '<path d="M-52 -604H142" stroke="#060509" stroke-width="14"/><rect x="50" y="-613" width="22" height="18" rx="3" fill="none" stroke="#8c723a" stroke-width="3.5"/>';
	$o .= '<path d="M-66 -548C0 -558 80 -558 152 -546M-70 -500C0 -512 80 -512 156 -498M-88 -824C-60 -852 -20 -864 26 -854M-90 -806C-60 -832 -20 -840 34 -832" stroke="#04050c" stroke-width="3" fill="none" opacity=".85"/>';
	$o .= '<path d="M24 -1074L229.7 -1334.1" stroke="#262c58" stroke-width="3"/><path d="M30.3 -1069L236 -1329" stroke="#ffffff" stroke-width="3" opacity=".9" filter="url(#softglow)"/>';
	$o .= glow(264, -1376, 9, '#e4eaff', 0.9);
	return $o;
}

// ------------------------------------------------------------------------------------------------- the paladin
// kneeling on the right knee, aiming a crossbow at the werewolf, its bolt alight with holy light; a green cap with two
// long white feathers, a hooded cloak, a quiver of bolts
function paladin(array &$defs): string
{
	$leather = ['#0b0704', '#24190d'];
	$sil = '';
	$o = '';
	// the cloak down the back to the ground, the quiver and its bolts, the feathers (behind the head)
	$o .= part(outline([[-30, -628], [-104, -600], [-172, -514], [-222, -384], [-256, -236], [-282, -90], [-298, -8, 0], [-218, -4], [-148, -10, 0], [-118, -84], [-88, -224], [-64, -382], [-44, -522]]), '#040b07', '#11261a', $defs, $sil);
	$o .= part(flesh([[-90, -420, 22, 22], [-52, -664, 20, 20]]), '#0b0704', '#24180c', $defs, $sil);
	$o .= part(outline([[-64, -664], [-82, -712, 0], [-66, -700], [-54, -664]]) . outline([[-50, -668], [-52, -722, 0], [-40, -706], [-38, -668]]) . outline([[-36, -664], [-22, -716, 0], [-16, -698], [-26, -662]]), '#4a4e66', '#c8ccdf', $defs, $sil, false);
	$o .= part(outline([[24, -760], [-36, -812], [-108, -850], [-186, -872, 0], [-120, -838], [-50, -792]]) . outline([[36, -770], [-6, -842], [-58, -902], [-120, -940, 0], [-72, -886], [-12, -820]]), '#4a5068', '#d8dcf0', $defs, $sil);
	// the left leg, knee up, the foot planted
	$o .= part(flesh([[30, -335, 46, 46], [90, -332, 44, 40], [145, -322, 35, 35]]) . flesh([[145, -322, 33, 33], [146, -200, 28, 36], [140, -58, 23, 23]])
		. outline([[110, -66], [162, -68], [210, -36], [228, -6, 0], [114, -4, 0], [100, -30]]), '#060b07', '#132018', $defs, $sil);
	// the jerkin, then the right leg kneeling: its shin along the ground, the toes tucked under
	$o .= part(outline([[-56, -345], [-70, -430], [-74, -520], [-60, -588], [-20, -614], [40, -624], [96, -606], [118, -545], [112, -455], [92, -375], [76, -342]]), $leather[0], $leather[1], $defs, $sil);
	$o .= part(flesh([[-10, -340, 48, 48], [-36, -190, 44, 40], [-60, -45, 34, 34]]) . flesh([[-60, -40, 32, 32], [-130, -46, 26, 30], [-200, -52, 22, 22]])
		. outline([[-230, -96], [-196, -84], [-184, -34], [-200, -4, 0], [-246, -6, 0], [-252, -50]]), '#070c08', '#17271c', $defs, $sil);
	// the far (left) arm under the crossbow's fore-end
	$o .= part(flesh([[88, -606, 26, 26], [130, -580, 24, 23], [174, -552, 21, 21]]) . flesh([[174, -552, 21, 21], [210, -590, 19, 18], [242, -628, 17, 17]]) . ell(248, -632, 19, 15, -30), '#090604', '#1c1309', $defs, $sil);
	// the head, the cap
	$o .= part(outline([[30, -658], [20, -698], [34, -736], [72, -750], [106, -732], [116, -704], [126, -688], [114, -678], [116, -662], [100, -646], [64, -640]]), '#120c08', '#4e3a2c', $defs, $sil);
	$o .= part(outline([[2, -712], [14, -770], [58, -796], [104, -782], [126, -746], [158, -726, 0], [118, -716], [58, -712]]), '#06150c', '#1a3a24', $defs, $sil);
	// the crossbow: the stock at the cheek, the prod
	$o .= part('M8 -560L32 -594L348 -656L352 -636L62 -574L38 -550Z', '#0d0804', '#2e2013', $defs, $sil);
	$o .= part(outline([[300, -752, 0], [322, -710], [334, -646], [322, -582], [300, -538, 0], [308, -584], [318, -646], [308, -708]]), '#1e170f', '#6a583e', $defs, $sil);
	// the near (right) arm, its hand at the trigger
	$o .= part(flesh([[-10, -592, 28, 28], [10, -545, 27, 26], [30, -500, 24, 24]]) . flesh([[30, -498, 24, 24], [70, -548, 23, 21], [110, -594, 18, 18]]) . ell(116, -598, 18, 15, -20), $leather[0], $leather[1], $defs, $sil);
	$clip = clipOf('clip-paladin', $sil, $defs);
	// the string drawn back, the bolt and its holy light, the belt and buckle, the eye, the cap's gold pin
	$o .= '<path d="M300 -750L218 -644L300 -540" fill="none" stroke="#c4c9e0" stroke-width="2.6" opacity=".8"/>';
	$o .= '<path d="M218 -644H356" stroke="#aab0c8" stroke-width="5" stroke-linecap="round"/><path d="M356 -651l22 7l-22 7Z" fill="#fff4cc"/>';
	$o .= lightOn($clip, 300, -650, 170, '#ffd98a', 0.7);
	$o .= glow(372, -644, 13, '#ffe6a0', 1.0);
	$o .= '<path d="M-62 -360H80" stroke="#0a0603" stroke-width="16"/><rect x="18" y="-370" width="24" height="20" rx="3" fill="none" stroke="#8c723a" stroke-width="4"/>';
	$o .= '<circle cx="94" cy="-706" r="4.5" fill="#05050c"/><circle cx="22" cy="-752" r="7" fill="#8c723a"/>';
	return $o;
}

// ------------------------------------------------------------------------------------------------- the sorcerer
// a long robe and a tall pointed hat with a wide brim, a long white beard; the staff held high in the left hand with a
// violet orb of energy, fire in the right hand thrust forward
function sorcerer(array &$defs): string
{
	$robe = ['#070416', '#1b163f'];
	$skin = ['#120c08', '#4e3a2c'];
	$sil = '';
	$o = '';
	// the staff with its claw, the far (left) arm in its wide sleeve, the hand on the staff
	$o .= part('M168 -8L184 -8L240 -1050L226 -1052Z', '#0c0804', '#2e2215', $defs, $sil);
	$o .= part(outline([[214, -1046], [204, -1088, 0], [222, -1066], [233, -1104, 0], [244, -1066], [262, -1088, 0], [254, -1044]]), '#140e07', '#44351f', $defs, $sil);
	$o .= part(flesh([[80, -752, 30, 30], [115, -716, 29, 28], [150, -682, 27, 27]]) . outline([[132, -708], [168, -742], [204, -778], [230, -746], [226, -684], [200, -614, 0], [168, -640], [134, -672]]), '#06040f', '#120f2c', $defs, $sil);
	$o .= part(ell(214, -766, 19, 16, -20), $skin[0], $skin[1], $defs, $sil);
	// the robe, wide at the hem and blown back, a foot showing in front
	$o .= part(outline([[164, -16], [204, -10], [208, 0, 0], [150, 0, 0]]), '#06040f', '#15112f', $defs, $sil);
	$o .= part(outline([[-60, -770], [-90, -640], [-122, -480], [-162, -320], [-214, -160], [-266, -20, 0], [-182, -32], [-92, -8], [0, -16], [90, -4], [166, -12, 0], [150, -142], [126, -320], [104, -500], [94, -660], [74, -772], [10, -796]]), $robe[0], $robe[1], $defs, $sil);
	// the face, the long white beard
	$o .= part(outline([[0, -810], [-10, -850], [8, -884], [44, -894], [80, -876], [90, -850], [102, -834], [90, -824], [92, -808], [72, -794], [36, -790]]), $skin[0], $skin[1], $defs, $sil);
	$o .= part(outline([[14, -822], [52, -802], [88, -808], [102, -814], [100, -760], [88, -700], [62, -612, 0], [42, -666], [20, -730], [6, -782]]), '#34374e', '#a8acc8', $defs, $sil);
	// the hat: a tall cone bending back at its tip, a wide brim
	$o .= part(outline([[-58, -888], [-50, -990], [-62, -1090], [-94, -1170], [-136, -1208, 0], [-112, -1162], [-84, -1102], [-40, -1012], [20, -944], [94, -894], [20, -900]]), '#060414', '#1a1442', $defs, $sil);
	$o .= part(outline([[-152, -878, 0], [-60, -908], [80, -914], [214, -880, 0], [150, -862], [0, -858], [-110, -862]]), '#070416', '#1d1748', $defs, $sil);
	// the near (right) arm thrust forward, its bell sleeve, the hand with the fire
	$o .= part(flesh([[-30, -746, 32, 32], [5, -698, 31, 30], [40, -650, 30, 30]]) . outline([[30, -676], [80, -650], [124, -628], [146, -616], [142, -560], [122, -498], [96, -452, 0], [72, -520], [36, -600], [10, -640]]), '#08061a', '#1e1948', $defs, $sil);
	$o .= part(ell(150, -594, 21, 17, -10), $skin[0], $skin[1], $defs, $sil);
	$clip = clipOf('clip-sorcerer', $sil, $defs);
	// the robe's folds, the hat's gold band, stars on the robe, its hem, the eye under the brim
	$o .= '<path d="M20 -560C10 -400 -10 -200 -34 -24M66 -520C72 -360 78 -200 88 -14M-40 -540C-70 -380 -110 -200 -152 -34" stroke="#04030c" stroke-width="5" fill="none" opacity=".7"/>'
		. '<path d="M104 -420C110 -300 122 -160 142 -30M-130 -300C-150 -220 -180 -120 -210 -40" stroke="#4c40a0" stroke-width="3" fill="none" opacity=".45"/>';
	$o .= '<path d="M-54 -896C-6 -912 60 -914 96 -900" fill="none" stroke="#7c6230" stroke-width="7"/>';
	$o .= '<g fill="#cdbcff" opacity=".5"><circle cx="-60" cy="-380" r="4"/><circle cx="40" cy="-250" r="3"/><circle cx="-120" cy="-150" r="3.5"/><circle cx="80" cy="-440" r="3"/><circle cx="-20" cy="-540" r="2.5"/><circle cx="20" cy="-120" r="3"/><circle cx="-80" cy="-260" r="2.5"/></g>';
	$o .= '<path d="' . smooth([[-246, -40], [-120, -52], [40, -50], [158, -34]], false) . '" fill="none" stroke="#7c6230" stroke-width="5" opacity=".7"/>';
	$o .= '<circle cx="62" cy="-852" r="4" fill="#05050c"/>';
	// the orb: violet energy, thin arcs crackling round it, its light on the hat and the face; the fire in the right hand
	$o .= lightOn($clip, 200, -990, 200, '#a98cff', 0.6);
	$o .= lightOn($clip, 150, -600, 150, '#ff9a48', 0.7);
	$o .= glow(233, -1102, 40, '#a688ff', 1.0);
	$arcs = '';
	for ($k = 0; $k < 6; $k++) {
		$a = $k * 1.05 + rnd(-0.25, 0.25);
		$q = [];
		for ($s = 0; $s <= 3; $s++) {
			$r = 30 + $s * 26;
			$q[] = [233 + cos($a + $s * 0.35 + rnd(-0.12, 0.12)) * $r, -1102 + sin($a + $s * 0.35 + rnd(-0.12, 0.12)) * $r];
		}
		$arcs .= '<path d="' . smooth($q, false) . '"/>';
	}
	$o .= '<g fill="none" stroke="#e6dcff" stroke-width="2.4" stroke-linecap="round" opacity=".8" filter="url(#softglow)">' . $arcs . '</g>';
	$o .= glow(158, -606, 22, '#ff9a3c', 1.0);
	$o .= '<path d="M142 -604C136 -640 158 -652 150 -684C174 -660 180 -636 170 -604Z" fill="#ffd27a" opacity=".9" filter="url(#softglow)"/>';
	return $o;
}

// ------------------------------------------------------------------------------------------------- the druid
// a robe and a wolf's pelt worn as a hood (its head on the druid's, ears up, muzzle over the brow) down the back; a
// gnarled staff held across the body with an icy crystal, the other hand raised with healing light
function druid(array &$defs): string
{
	$fur = ['#0d0b09', '#2e2924'];
	$robe = ['#050e0b', '#132c24'];
	$skin = ['#120c08', '#4e3a2c'];
	$sil = '';
	$o = '';
	// the pelt down the back, ragged at its foot
	$o .= part(outline([[-30, -868], [-96, -840], [-150, -740], [-186, -600], [-204, -440], [-218, -326, 0], [-184, -354], [-160, -318, 0], [-138, -366], [-112, -336, 0], [-92, -420], [-66, -600], [-40, -760]]), $fur[0], $fur[1], $defs, $sil);
	// the far (left) arm raised forward in its sleeve, the palm up
	$o .= part(flesh([[76, -750, 28, 28], [113, -756, 26, 25], [150, -760, 24, 24]]) . flesh([[150, -760, 23, 24], [180, -792, 22, 23], [204, -818, 21, 21]]), $robe[0], $robe[1], $defs, $sil);
	$o .= part(outline([[198, -836], [234, -852], [254, -838], [238, -818], [210, -810]]), $skin[0], $skin[1], $defs, $sil);
	// the robe
	$o .= part(outline([[-56, -762], [-86, -640], [-108, -470], [-142, -290], [-176, -110], [-200, -6, 0], [-90, -2], [40, -8], [160, -4, 0], [146, -130], [126, -300], [106, -480], [90, -640], [72, -760], [8, -780]]), $robe[0], $robe[1], $defs, $sil);
	// the face, the hood: the wolf's head with its muzzle over the brow, a nose, its ears up
	$o .= part(outline([[-2, -788], [-12, -824], [6, -856], [42, -864], [78, -846], [88, -822], [100, -806], [88, -798], [90, -782], [72, -770], [36, -768]]), $skin[0], $skin[1], $defs, $sil);
	$o .= part(outline([[-52, -846], [-56, -896], [-26, -934], [18, -950], [64, -944], [96, -930], [128, -916], [164, -902], [184, -890], [186, -878], [176, -872], [146, -868], [104, -864], [60, -858], [30, -856]])
		. outline([[-10, -930], [6, -996, 0], [34, -944]]) . outline([[30, -946], [50, -1002, 0], [70, -942]]), $fur[0], $fur[1], $defs, $sil);
	// the gnarled staff across the body, its knots, roots holding the crystal; the near (right) arm, its hand on the staff
	$o .= part('M64 -8L80 -8L246 -1008L232 -1012Z' . ell(122, -340, 14, 10, -80) . ell(160, -560, 12, 9, -80) . ell(206, -800, 13, 9, -80), '#0c0804', '#2e2215', $defs, $sil);
	$o .= part(outline([[228, -1004], [206, -1046, 0], [226, -1030], [238, -1070, 0], [250, -1030], [272, -1050, 0], [254, -1002]]), '#140e07', '#44351f', $defs, $sil);
	$o .= part(flesh([[-30, -736, 30, 30], [-5, -688, 29, 28], [20, -640, 27, 27]]) . flesh([[20, -640, 26, 26], [94, -664, 24, 23], [160, -688, 21, 21]]), '#060f0c', '#16322b', $defs, $sil);
	$o .= part(ell(176, -690, 20, 17, -10), $skin[0], $skin[1], $defs, $sil);
	$clip = clipOf('clip-druid', $sil, $defs);
	// fur along the pelt and the hood, the wolf's eye and nose, the rope belt, the face's eye
	$o .= '<g fill="' . $fur[0] . '" filter="url(#rim-hero)">' . paths(fur([[-218, -330], [-204, -440], [-186, -600], [-150, -740], [-96, -840], [-30, -868]], 22, 14, [-0.3, 0.4])) . '</g>';
	$o .= '<g fill="' . $fur[0] . '" filter="url(#rim-hero)">' . paths(fur([[-52, -846], [-56, -896], [-26, -936], [20, -950]], 16, 12, [-0.4, -0.2])) . '</g>';
	$o .= '<ellipse cx="96" cy="-904" rx="9" ry="5" fill="#05050c"/><circle cx="98" cy="-904" r="2.4" fill="#ffd27a" opacity=".85"/><ellipse cx="182" cy="-884" rx="7" ry="6" fill="#030305"/>';
	$o .= '<path d="M-96 -480C-30 -490 60 -490 112 -480" stroke="#5a4428" stroke-width="8" fill="none"/><path d="M40 -482l-8 60m14 -60l6 56" stroke="#5a4428" stroke-width="5"/>';
	$o .= '<circle cx="60" cy="-818" r="4" fill="#05050c"/>';
	// the crystal and the healing light: icy blue and green, motes round them, their light on the hood and the face
	$o .= lightOn($clip, 236, -1010, 160, '#86f0ff', 0.4);
	$o .= lightOn($clip, 240, -850, 130, '#9dffbe', 0.55);
	$o .= glow(240, -1050, 30, '#8ff0ff', 1.0);
	$o .= '<path d="M240 -1088L258 -1050L240 -1012L222 -1050Z" fill="#e4fdff" opacity=".95"/>';
	$o .= glow(246, -858, 20, '#9dffbe', 0.9);
	$motes = '';
	for ($k = 0; $k < 18; $k++) {
		$a = rnd(0, 6.28);
		$r = rnd(50, 140);
		$cy = $k % 2 ? -1050 : -858;
		$motes .= '<circle cx="' . f(244 + cos($a) * $r) . '" cy="' . f($cy + sin($a) * $r * 0.8) . '" r="' . f(rnd(2, 4.6)) . '"/>';
	}
	$o .= '<g fill="#c4ffe0" opacity=".8" filter="url(#softglow)">' . $motes . '</g>';
	return $o;
}

// ------------------------------------------------------------------------------------------------- the werewolf
// hunched on its rock facing the heroes: digitigrade legs (thigh forward, shin back, a long foot), a barrel chest and
// a humped back, long arms reaching with big claws, a long muzzle with the jaws open, ears laid back, a bushy tail
function werewolf(array &$defs): string
{
	// the far leg and the far arm, then the body
	$farLeg = limb([150, -470], 66, [74, -302], 40) . limb([74, -302], 36, [150, -142], 21) . ell(118, -246, 30, 52, -28)
		. limb([150, -142], 19, [98, -26], 15) . outline([[70, -40], [118, -40], [124, -10], [54, -2, 0], [34, 4, 0], [58, -18]]);
	$farArm = limb([-4, -724], 52, [-66, -566], 38) . limb([-66, -566], 36, [-170, -480], 24) . ell(-120, -530, 56, 26, 30)
		. outline([[-196, -500], [-160, -486], [-170, -456], [-214, -440], [-232, -470]])
		. outline([[-218, -488], [-262, -486], [-292, -458, 0], [-256, -470], [-226, -470]]) . outline([[-216, -466], [-254, -452], [-276, -414, 0], [-248, -440], [-220, -450]]);
	$torso = outline([[-140, -560], [-174, -640], [-164, -722], [-104, -792], [-20, -842], [72, -822], [152, -752], [202, -662], [226, -562], [210, -482], [150, -442], [60, -452], [-40, -482], [-110, -520]]);
	$nearLeg = limb([118, -476], 82, [8, -312], 46) . limb([8, -312], 42, [100, -152], 25) . ell(60, -252, 38, 60, -28)
		. limb([100, -152], 23, [32, -26], 17) . outline([[2, -42], [56, -42], [62, -12], [-14, -2, 0], [-40, 4, 0], [-16, -20]]);
	$neck = outline([[-60, -792], [-150, -796], [-214, -764], [-244, -704], [-206, -660], [-142, -650], [-90, -684]]);
	$skull = outline([[-196, -806], [-250, -800], [-282, -770], [-270, -722], [-226, -704], [-186, -720], [-170, -770]]);
	$upperJaw = outline([[-214, -794], [-282, -792], [-352, -764], [-398, -742], [-412, -726], [-402, -714], [-340, -718], [-280, -724], [-232, -712]]);
	$lowerJaw = outline([[-244, -692], [-302, -678], [-362, -652], [-390, -638], [-382, -626], [-330, -632], [-270, -648], [-222, -662]]);
	$ears = outline([[-214, -792], [-176, -824], [-114, -858, 0], [-150, -808], [-176, -780]]) . outline([[-190, -800], [-150, -828], [-96, -848, 0], [-132, -806], [-160, -788]]);
	$nearArm = limb([-62, -730], 64, [-152, -562], 44) . limb([-152, -562], 42, [-300, -480], 28) . ell(-212, -540, 72, 34, 22)
		. outline([[-322, -506], [-286, -490], [-296, -458], [-342, -440], [-360, -472]])
		. outline([[-344, -494], [-392, -494], [-424, -464, 0], [-386, -476], [-352, -476]])
		. outline([[-344, -472], [-390, -460], [-414, -420, 0], [-384, -446], [-348, -456]])
		. outline([[-334, -452], [-370, -428], [-382, -386, 0], [-360, -418], [-330, -440]]);
	$tail = outline([[198, -572], [270, -546], [330, -466], [362, -364], [368, -262], [352, -176, 0], [330, -262], [300, -364], [256, -452], [198, -494]]);
	$body = $torso . $nearLeg . $neck . $skull . $upperJaw . $lowerJaw . $ears . $nearArm . $tail;
	// fur (each line runs with the outside on its left): the mane down the neck and the hump, the back to the rump,
	// the chest ruff, under the jaw, the arms' backs, the thighs' backs, both sides of the tail
	$furD = fur([[-200, -790], [-150, -808], [-90, -820], [-20, -846], [72, -826], [152, -756], [202, -666], [226, -566]], 38, 15, [0.45, -0.25])
		. fur([[-150, -540], [-172, -600], [-176, -650], [-200, -680]], 26, 13, [-0.4, 0.5])
		. fur([[-200, -668], [-240, -680], [-262, -690]], 18, 11, [0.0, 0.8])
		. fur([[-200, -540], [-140, -560], [-80, -620], [-40, -700]], 22, 14, [0.3, 0.3])
		. fur([[30, -470], [90, -420], [140, -330]], 20, 14, [0.5, 0.2])
		. fur([[198, -572], [270, -546], [330, -466], [362, -364], [368, -262]], 34, 13, [0.2, -0.3])
		. fur([[368, -262], [330, -262], [300, -364], [256, -452], [198, -494]], 26, 14, [0.4, 0.3]);
	$sil = $farLeg . $farArm . $body . $furD;
	// the moon's light reaches round it most where it covers the moon's disc: the rims masked to the moon's glow
	// (the moon at (2100, 470) is (-118, -682) in the werewolf's units at its place (2200, 1048), scale 0.85)
	$defs[] = '<radialGradient id="wolf-moonlight" cx="-118" cy="-682" r="760" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#fff"/><stop offset=".45" stop-color="#fff"/><stop offset="1" stop-color="#3a3a3a"/></radialGradient>';
	$defs[] = '<mask id="wolf-moonmask" maskUnits="userSpaceOnUse" x="-700" y="-1200" width="1400" height="1400"><rect x="-700" y="-1200" width="1400" height="1400" fill="url(#wolf-moonlight)"/></mask>';
	$o = '<g mask="url(#wolf-moonmask)"><g fill="#07080f" filter="url(#rim-wolf)">' . paths($sil) . '</g></g>';
	// the far leg and arm a shade lighter (a little air between), the mouth's dark red behind the jaws
	$o .= '<g fill="#0d0f1e">' . paths($farLeg . $farArm) . '</g>';
	$o .= '<path d="' . outline([[-226, -716], [-300, -726], [-380, -720], [-372, -650], [-300, -654], [-236, -680]]) . '" fill="#4a0810"/>';
	$o .= '<g fill="#07080f">' . paths($body . $furD) . '</g>';
	// form, faintly: the muscles and the fur's run on the dark side
	$o .= '<path d="M140 -560C100 -640 60 -720 30 -790M70 -500C30 -570 0 -660 -10 -730M-120 -640C-104 -676 -86 -716 -76 -756M156 -300C160 -360 166 -420 176 -464M-30 -360C-18 -420 -8 -470 2 -500M-160 -520C-200 -504 -240 -490 -270 -480" stroke="#1c1f38" stroke-width="5" fill="none" stroke-linecap="round" opacity=".9"/>';
	// the fangs, the nose, the glowing eye
	$o .= '<path d="M-390 -720l9 24l9 -26Z M-354 -724l8 24l9 -25Z M-318 -726l6 20l7 -21Z M-372 -640l8 -22l9 21Z M-336 -646l7 -20l8 19Z M-300 -650l6 -16l7 15Z" fill="#eceffd"/>';
	$o .= '<ellipse cx="-406" cy="-734" rx="12" ry="9" fill="#020205"/>';
	$o .= glow(-262, -766, 11, '#ff2a2a', 1.0);
	$o .= '<path d="M-282 -770L-246 -764L-250 -758L-282 -762Z" fill="#ffd6d6"/>';
	return $o;
}

/** One figure at its place: (x, y) is where its feet stand; $haze 1 or 2 puts air in front of it. */
function figure(string $name, float $x, float $y, float $scale, array &$defs, int $haze = 0): string
{
	figureDefs($defs);
	$inner = match ($name) {
		'knight' => knight($defs),
		'paladin' => paladin($defs),
		'sorcerer' => sorcerer($defs),
		'druid' => druid($defs),
		'werewolf' => werewolf($defs),
		default => '',
	};
	return '<g transform="translate(' . f($x) . ' ' . f($y) . ') scale(' . $scale . ')"' . ($haze ? ' filter="url(#haze' . $haze . ')"' : '') . '>' . $inner . '</g>';
}

/** The four heroes on their ledge and the werewolf on its rock, with their shadows. */
function figures(array &$defs): string
{
	$out = '<g fill="#03040f" opacity=".55" filter="url(#blur14)"><ellipse cx="440" cy="1062" rx="300" ry="20"/><ellipse cx="2200" cy="1048" rx="250" ry="18"/></g>';
	$out .= figure('sorcerer', 236, 1000, 0.58, $defs);
	$out .= figure('druid', 470, 996, 0.56, $defs);
	$out .= figure('paladin', 300, 1060, 0.66, $defs);
	$out .= figure('knight', 560, 1064, 0.66, $defs);
	$out .= figure('werewolf', 2200, 1048, 0.85, $defs);
	return $out;
}
