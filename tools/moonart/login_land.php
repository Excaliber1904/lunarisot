<?php
/**
 * moonart/login_land.php - the login painting's castle on its crag, the road down to the valley and the foreground
 * ledges (login.php includes it).
 */

// ------------------------------------------------------------------------------------------------- the castle
function castle(array &$defs): string
{
	$out = '';
	// the crag: a wooded hill from the left edge, its crown under the walls, its flank falling steeply into the valley
	// mist (the foreground ledge hides its foot)
	$crown = jag([-60, 556], [1060, 596], 12, 5);
	$flank = [[1060, 596], [1118, 636], [1166, 696], [1206, 772], [1244, 858], [1282, 940], [1322, 1012], [1372, 1076]];
	$flankD = smooth($flank, false);
	$defs[] = '<linearGradient id="g-crag" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="1380" y2="0"><stop offset="0" stop-color="#0d1134"/><stop offset=".7" stop-color="#141a46"/><stop offset="1" stop-color="#232a66"/></linearGradient>';
	$out .= '<path d="M-60 1200L' . substr(pts($crown), 1) . substr($flankD, strpos($flankD, 'C')) . 'L1372 1200Z" fill="url(#g-crag)"/>';
	// the road from the gate, in switchbacks down the crag, half hidden by the pines in front of it
	$out .= road($defs);
	// pines down the crag in bands, mist between them
	$out .= litForest(forest(jag([-40, 700], [1130, 716], 14, 5), 50, 120, 70, [], 8), '#0c1032', '#3e4a98', 2.4, .55);
	$out .= fog(560, 760, 700, 60, .42);
	$out .= litForest(forest(jag([-40, 830], [1222, 852], 16, 5), 60, 140, 80, [], 8), '#0a0d2c', '#3a4590', 2.4, .55);
	$out .= fog(700, 900, 800, 60, .4);
	$out .= litForest(forest(jag([-40, 960], [1290, 966], 16, 5), 60, 130, 70, [], 8), '#090c28', '#36408a', 2.4, .5);
	$out .= fog(900, 1010, 700, 50, .38);
	// moonlight along the flank
	$out .= '<path d="' . $flankD . '" fill="none" stroke="#c6ceff" stroke-width="2.6" opacity=".45" filter="url(#softglow)"/>';
	// the curtain wall on the crown, with merlons and courses of stone
	$wallTop = 470;
	$wall = 'M-60 ' . f(at($crown, -60) + 8) . 'V' . $wallTop . 'H1040V' . f(at($crown, 1040) + 8);
	foreach (array_reverse($crown) as [$x, $y]) {
		if ($x <= 1040) {
			$wall .= 'L' . f($x) . ' ' . f($y + 8);
		}
	}
	$wall .= 'Z';
	$defs[] = '<clipPath id="wallclip"><path d="' . $wall . '"/></clipPath>';
	$out .= '<path d="' . $wall . '" fill="url(#g-castle)"/>';
	$stones = '';
	for ($row = 0, $y = $wallTop + 16; $y < 620; $row++, $y += 18) {
		$stones .= 'M-60 ' . $y . 'H1040';
		for ($x = -60 + ($row % 2) * 16; $x < 1040; $x += 26 + mt_rand(0, 10)) {
			$stones .= 'M' . $x . ' ' . ($y - 18) . 'V' . $y;
		}
	}
	$out .= '<g clip-path="url(#wallclip)"><path d="' . $stones . '" stroke="#0a0d2c" stroke-width="1.6" fill="none" opacity=".55"/></g>';
	$merlons = '';
	for ($x = -60; $x < 1040; $x += 28) {
		$merlons .= 'M' . $x . ' ' . $wallTop . 'h17v-16h-17Z';
	}
	$out .= '<path d="' . $merlons . '" fill="url(#g-castle)"/>';
	// the towers [x, width, top, roof height], the great hall, the keep with its spire and our banner
	$castle = '';
	$roofs = '';
	$win = '';
	$rims = '';
	$dark = '';
	$shade = '';
	$courses = '';
	$finials = '';
	$castle .= 'M330 ' . $wallTop . 'V350H700V' . $wallTop . 'Z';
	$roofs .= 'M312 354L515 200L718 354Z';
	foreach ([0.4, 0.7] as $t) {
		$courses .= 'M' . f(515 - 203 * $t) . ' ' . f(200 + 154 * $t) . 'H' . f(515 + 203 * $t);
	}
	foreach ([380, 448, 516, 584, 652] as $x) {
		$win .= '<rect x="' . $x . '" y="398" width="14" height="32" rx="7"/>';
	}
	foreach ([[60, 96, 290, 150], [250, 74, 360, 110], [770, 84, 330, 120], [1030, 70, 420, 96]] as [$x, $w, $top, $rh]) {
		$foot = $wallTop + 60;
		$apex = $top - 6 - $rh;
		$castle .= 'M' . f($x - $w / 2) . ' ' . f($foot) . 'V' . f($top) . 'H' . f($x + $w / 2) . 'V' . f($foot) . 'Z';
		$castle .= 'M' . f($x - $w / 2 - 6) . ' ' . f($top + 12) . 'V' . f($top - 8) . 'H' . f($x + $w / 2 + 6) . 'V' . f($top + 12) . 'Z';
		$roofs .= 'M' . f($x - $w / 2 - 12) . ' ' . f($top - 6) . 'L' . f($x) . ' ' . f($apex) . 'L' . f($x + $w / 2 + 12) . ' ' . f($top - 6) . 'Z';
		$rims .= '<path d="M' . f($x + $w / 2) . ' ' . f($wallTop + 40) . 'V' . f($top) . 'M' . f($x) . ' ' . f($apex) . 'L' . f($x + $w / 2 + 12) . ' ' . f($top - 6) . '"/>';
		$shade .= '<rect x="' . f($x - $w / 2) . '" y="' . f($top + 12) . '" width="' . f($w) . '" height="' . f($foot - $top - 12) . '"/>';
		for ($cx = $x - $w / 2 - 2; $cx < $x + $w / 2 - 2; $cx += 12) {
			$dark .= 'M' . f($cx) . ' ' . f($top + 12) . 'h6v10h-6Z';
		}
		foreach ([0.4, 0.66, 0.86] as $t) {
			$half = ($w / 2 + 12) * $t;
			$courses .= 'M' . f($x - $half) . ' ' . f($apex + $rh * $t) . 'H' . f($x + $half);
		}
		$finials .= '<path d="M' . f($x) . ' ' . f($apex) . 'V' . f($apex - 18) . '"/><circle cx="' . f($x) . '" cy="' . f($apex - 21) . '" r="3.6" stroke="none" fill="#e6c36a"/>';
		for ($yy = $top + 50; $yy < $wallTop - 20; $yy += 80) {
			$win .= '<rect x="' . f($x - 6) . '" y="' . f($yy) . '" width="12" height="26" rx="6"/>';
		}
		$dark .= 'M' . f($x - 2) . ' ' . f($wallTop + 12) . 'h4v28h-4Z';
	}
	$kx = 890;
	$castle .= 'M' . ($kx - 70) . ' 480V250H' . ($kx + 70) . 'V480Z M' . ($kx - 80) . ' 262V236H' . ($kx + 80) . 'V262Z';
	for ($x = $kx - 80; $x < $kx + 80; $x += 22) {
		$castle .= 'M' . $x . ' 236h12v-16h-12Z';
	}
	$castle .= 'M' . ($kx - 36) . ' 222V120H' . ($kx + 36) . 'V222Z';
	$roofs .= 'M' . ($kx - 48) . ' 124L' . $kx . ' -20L' . ($kx + 48) . ' 124Z';
	foreach ([0.42, 0.7] as $t) {
		$courses .= 'M' . f($kx - 48 * $t) . ' ' . f(-20 + 144 * $t) . 'H' . f($kx + 48 * $t);
	}
	$rims .= '<path d="M' . ($kx + 70) . ' 470V250M' . ($kx + 36) . ' 220V120M' . $kx . ' -20L' . ($kx + 48) . ' 124"/>';
	$shade .= '<rect x="' . ($kx - 70) . '" y="262" width="140" height="210"/><rect x="' . ($kx - 36) . '" y="120" width="72" height="100"/>';
	foreach ([[$kx - 8, 290], [$kx - 8, 370], [$kx - 6, 150]] as [$x, $y]) {
		$win .= '<rect x="' . $x . '" y="' . $y . '" width="16" height="32" rx="8"/>';
	}
	$out .= '<path d="' . $castle . '" fill="url(#g-castle)"/>';
	$out .= '<g fill="url(#g-round)">' . $shade . '</g>';
	$out .= '<path d="' . $roofs . '" fill="url(#g-roof)"/>';
	$out .= '<path d="' . $courses . '" stroke="#0b0f33" stroke-width="2" fill="none" opacity=".6"/>';
	$out .= '<path d="' . $dark . '" fill="#06081d"/>';
	$out .= '<g fill="none" stroke="#cfd5ff" stroke-width="3" opacity=".6" filter="url(#softglow)">' . $rims . '</g>';
	$out .= '<g stroke="#d9b45a" stroke-width="3" fill="none" stroke-linecap="round" filter="url(#softglow)">' . $finials . '</g>';
	$win .= '<path d="M968 560V534a14 14 0 0 1 28 0V560Z"/>';
	foreach ([120, 410, 640] as $x) {
		$win .= '<circle cx="' . $x . '" cy="' . ($wallTop - 26) . '" r="4"/>';
	}
	$out .= '<ellipse cx="982" cy="566" rx="60" ry="20" fill="url(#warm)" opacity=".4"/>';
	$out .= '<ellipse cx="500" cy="420" rx="520" ry="200" fill="url(#warm)" opacity=".08"/>';
	$out .= '<g fill="#ffd27a" filter="url(#lightglow)">' . $win . '</g>';
	// LunarisOT's banner on the spire: navy, a muted gold hem, our moon
	$fx = $kx;
	$out .= '<path d="M' . ($fx - 2) . ' -20V-110h4V-20Z" fill="#0d1034"/>';
	$flag = 'M' . $fx . ' -100C' . ($fx + 40) . ' -116 ' . ($fx + 80) . ' -84 ' . ($fx + 130) . ' -100L' . ($fx + 116) . ' -62L' . ($fx + 130) . ' -24C' . ($fx + 80) . ' -10 ' . ($fx + 40) . ' -40 ' . $fx . ' -24Z';
	$defs[] = '<linearGradient id="g-banner" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#111847"/><stop offset=".3" stop-color="#29387f"/><stop offset=".55" stop-color="#141d52"/><stop offset=".8" stop-color="#25347a"/><stop offset="1" stop-color="#1a255e"/></linearGradient>';
	$out .= '<path d="' . $flag . '" fill="url(#g-banner)" stroke="#a3884b" stroke-width="2" stroke-linejoin="round" stroke-opacity=".7"/>';
	$out .= '<circle cx="' . ($fx + 56) . '" cy="-62" r="17" fill="#c4bfac" opacity=".85"/><circle cx="' . ($fx + 56) . '" cy="-62" r="21" fill="none" stroke="#a3884b" stroke-width="2" opacity=".6"/>';
	$out .= litForest(forest(array_map(static fn($q) => [$q[0], $q[1] + 14], $crown), 50, 120, 22, [[300, 720]], 6), '#0e1236', '#4c57a8', 2.2, .6);
	return $out;
}

/** The road from the gate down the crag's shoulder into the misty valley: a pale track, lanterns along it. */
function road(array &$defs): string
{
	$p = [[982, 566], [1060, 616], [1150, 662], [1180, 720], [1260, 780], [1380, 840], [1520, 896], [1660, 940]];
	$d = smooth($p, false);
	$out = '<path d="' . $d . '" fill="none" stroke="#2c3474" stroke-width="16" stroke-linecap="round" opacity=".5" filter="url(#blur2)"/>';
	$out .= '<path d="' . $d . '" fill="none" stroke="#7c86d0" stroke-width="3" stroke-linecap="round" stroke-dasharray="6 9" opacity=".35"/>';
	$lamps = '';
	foreach ([[1056, 612], [1176, 712], [1300, 800], [1450, 870]] as [$x, $y]) {
		$lamps .= '<circle cx="' . $x . '" cy="' . ($y - 16) . '" r="3.5"/>';
		$out .= '<path d="M' . ($x - 1.5) . ' ' . $y . 'v-14h3v14Z" fill="#0b0d2a"/>';
	}
	$out .= '<g fill="#ffd27a" filter="url(#lightglow)">' . $lamps . '</g>';
	return $out;
}

/** The foreground: the heroes' ledge, the dip in mist, the werewolf's outcrop; rocks, grass, moonlit edges. */
function ground(array &$defs): string
{
	$out = '';
	$ledge = jag([-60, 1046], [820, 1074], 10, 5);
	$drop = jag([820, 1074], [980, 1160], 10, 4);
	$dip = jag([980, 1160], [1700, 1168], 8, 5);
	$rise = [[1700, 1168], [1760, 1120], [1840, 1080], [1920, 1060]];
	$rock = jag([1920, 1060], [2400, 1046], 10, 5);
	$tail = jag([2400, 1046], [2620, 1090], 8, 4);
	$line = array_merge($ledge, array_slice($drop, 1), array_slice($dip, 1), array_slice($rise, 1), array_slice($rock, 1), array_slice($tail, 1));
	$out .= '<path d="' . pts(array_merge($line, [[2620, 1460], [-60, 1460]]), true) . '" fill="url(#g-ground)"/>';
	// the outcrop's face: rock in layers, lit along its top toward the moon
	$face = '';
	for ($k = 0; $k < 9; $k++) {
		$y = 1090 + $k * 34 + rnd(-6, 6);
		$face .= 'M' . f(1760 + $k * 8) . ' ' . f($y) . 'q' . f(rnd(120, 260)) . ' ' . f(rnd(-10, 10)) . ' ' . f(rnd(380, 640)) . ' ' . f(rnd(-6, 12));
	}
	$out .= '<path d="' . $face . '" stroke="#05071a" stroke-width="3" fill="none" opacity=".5"/>';
	$out .= '<path d="' . pts($ledge) . '" fill="none" stroke="#b8c1ff" stroke-width="2.4" opacity=".4" filter="url(#softglow)"/>';
	$out .= '<path d="' . pts($rise) . pts($rock) . '" fill="none" stroke="#e4e9ff" stroke-width="3.2" opacity=".65" filter="url(#softglow)"/>';
	$rocks = '';
	foreach ([[90, 1066, 70], [740, 1084, 60], [870, 1110, 48], [1960, 1078, 70], [2390, 1062, 70], [2480, 1084, 54], [1160, 1176, 40], [1540, 1180, 46]] as [$x, $y, $s]) {
		$h = $s * 0.6;
		$rocks .= '<path d="M' . f($x - $s / 2) . ' ' . f($y) . 'C' . f($x - $s * 0.5) . ' ' . f($y - $h * 0.7) . ' ' . f($x - $s * 0.12) . ' ' . f($y - $h) . ' ' . f($x + $s * 0.12) . ' ' . f($y - $h)
			. 'S' . f($x + $s * 0.52) . ' ' . f($y - $h * 0.45) . ' ' . f($x + $s / 2) . ' ' . f($y) . 'Z" fill="#0c0f30"/>'
			. '<path d="M' . f($x - $s * 0.05) . ' ' . f($y - $h + 1) . 'Q' . f($x + $s * 0.3) . ' ' . f($y - $h * 0.95) . ' ' . f($x + $s * 0.45) . ' ' . f($y - $h * 0.4) . '" fill="none" stroke="#a3adf2" stroke-width="2" opacity=".45" filter="url(#softglow)"/>';
	}
	$out .= $rocks;
	$grass = '';
	foreach ([$ledge, $rock] as $edge) {
		for ($k = 0; $k < 140; $k++) {
			$x = rnd($edge[0][0], end($edge)[0]);
			$y = at($edge, $x) + 2;
			$h = rnd(10, 32);
			$grass .= 'M' . f($x) . ' ' . f($y) . 'q' . f(rnd(-6, 6)) . ' ' . f(-$h * 0.6) . ' ' . f(rnd(-10, 10)) . ' ' . f(-$h);
		}
	}
	$out .= '<path d="' . $grass . '" stroke="#1a2050" stroke-width="2.4" fill="none" stroke-linecap="round"/>';
	$out .= '<path d="' . $grass . '" stroke="#8d97e0" stroke-width="1.2" fill="none" stroke-linecap="round" opacity=".28" transform="translate(2 -1)"/>';
	$out .= fog(1340, 1160, 560, 50, .45);
	return $out;
}
