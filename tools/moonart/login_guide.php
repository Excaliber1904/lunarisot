<?php
/**
 * moonart/login_guide.php - a rough layout guide for the AI-painted login background (Option B, wheel and login art
 * chat): flat shapes only, our own picture, given to the image model as its layout reference so the moon, the castle,
 * the werewolf and the five heroes land where the Lunaris Client's login screen leaves them visible (the logo and the
 * login box in the middle, the three panels along the foot; deploy/LOGIN-ART-RESEARCH.md section 2).
 *
 *   tools\php\php.exe tools\moonart\login_guide.php <output png>
 *
 * 1920 x 1080 (16:9). The moon in the middle behind the logo; the castle on its cliff at the left balancing the
 * werewolf on its crag at the right; a road up the middle into the misty valley; the five heroes seen from behind,
 * two left, the monk smaller in the middle on the road, two right (paladin, knight | monk | sorcerer, druid).
 */

if (PHP_SAPI !== 'cli' || !isset($argv[1])) {
	fwrite(STDERR, "usage: login_guide.php <output png>\n");
	exit(2);
}
$w = 1920;
$h = 1080;
$im = imagecreatetruecolor($w, $h);
imagealphablending($im, true);
$rgb = static fn(int $r, int $g, int $b, int $a = 0): int => imagecolorallocatealpha($im, $r, $g, $b, $a);
$poly = static function (array $p, int $c) use ($im): void {
	imagefilledpolygon($im, array_merge(...$p), $c);
};

// the sky, the moon and its halo
for ($y = 0; $y < $h; $y++) {
	$t = min(1.0, $y / 760);
	imageline($im, 0, $y, $w, $y, $rgb((int)(6 + 34 * $t), (int)(8 + 30 * $t), (int)(26 + 70 * $t)));
}
for ($r = 440; $r > 232; $r -= 8) {
	imagefilledellipse($im, 960, 280, $r * 2, $r * 2, $rgb(170, 180, 240, 124));
}
imagefilledellipse($im, 960, 280, 460, 460, $rgb(236, 239, 250));
foreach ([[900, 230, 70], [1020, 320, 46], [930, 360, 34], [1050, 210, 30]] as [$cx, $cy, $d]) {
	imagefilledellipse($im, $cx, $cy, $d, $d, $rgb(200, 204, 218));
}

// far mountains, the valley's mist, the road up the middle
$poly([[520, 740], [640, 600], [720, 650], [820, 560], [900, 640], [960, 600], [1040, 640], [1120, 560], [1220, 650], [1300, 600], [1400, 740]], $rgb(48, 54, 118));
imagefilledrectangle($im, 480, 700, 1440, 770, $rgb(150, 160, 220, 90));
$poly([[880, 1080], [1040, 1080], [972, 740], [948, 740]], $rgb(74, 80, 146));

// the castle on its cliff at the left: towers with cone roofs, battlements, lit windows
$poly([[0, 1080], [0, 400], [200, 380], [470, 420], [560, 560], [640, 760], [720, 1080]], $rgb(22, 26, 66));
$stone = $rgb(30, 36, 86);
$roof = $rgb(40, 46, 104);
$lit = $rgb(255, 200, 110);
foreach ([[70, 70, 170], [190, 60, 230], [300, 90, 120], [420, 64, 210]] as [$x, $tw, $top]) {
	imagefilledrectangle($im, $x - $tw / 2, $top, $x + $tw / 2, 430, $stone);
	$poly([[$x - $tw / 2 - 10, $top], [$x, $top - 110], [$x + $tw / 2 + 10, $top]], $roof);
	for ($yy = $top + 30; $yy < 410; $yy += 60) {
		imagefilledrectangle($im, $x - 5, $yy, $x + 5, $yy + 18, $lit);
	}
}
imagefilledrectangle($im, 0, 330, 470, 440, $stone);
for ($x = 0; $x < 470; $x += 24) {
	imagefilledrectangle($im, $x, 318, $x + 12, 332, $stone);
}
$poly([[300, 120], [300, 60], [350, 75], [300, 90]], $rgb(30, 44, 120));

// the werewolf on its crag at the right, further back: hunched, arms spread with claws, facing left; red eyes
$poly([[1240, 1080], [1330, 760], [1440, 700], [1920, 680], [1920, 1080]], $rgb(20, 22, 54));
$wolf = $rgb(30, 26, 48);
// drawn 1.3 times larger about its feet (1720, 700): it towers over the right side
$big = static fn(array $p): array => array_map(static fn($q) => [(int)round(1720 + ($q[0] - 1720) * 1.3), (int)round(700 + ($q[1] - 700) * 1.3)], $p);
$poly($big([[1580, 700], [1560, 560], [1590, 450], [1670, 380], [1750, 370], [1820, 420], [1860, 540], [1840, 640], [1810, 700]]), $wolf);
$poly($big([[1590, 330], [1650, 300], [1700, 320], [1730, 390], [1660, 420], [1600, 400]]), $wolf);
$poly($big([[1500, 352], [1600, 330], [1606, 380], [1514, 378]]), $wolf);
$poly($big([[1630, 306], [1652, 250], [1668, 312]]), $wolf);
$poly($big([[1668, 312], [1700, 262], [1708, 326]]), $wolf);
$poly($big([[1670, 420], [1580, 460], [1500, 500], [1460, 530], [1476, 546], [1530, 530], [1610, 500], [1690, 470]]), $wolf);
$poly($big([[1820, 430], [1890, 490], [1906, 570], [1890, 584], [1860, 520], [1800, 470]]), $wolf);
$poly($big([[1620, 700], [1636, 620], [1700, 612], [1686, 700]]), $wolf);
$poly($big([[1760, 700], [1774, 620], [1830, 620], [1822, 700]]), $wolf);
[[$ex, $ey]] = $big([[1606, 346]]);
imagefilledellipse($im, $ex, $ey, 13, 10, $rgb(255, 40, 40));

// the five heroes seen from behind: shoulders, cloaks, heads; what each holds
$dark = $rgb(10, 10, 26);
$rim = $rgb(150, 160, 230);
$hero = static function (int $x, int $headY, float $s) use ($im, $poly, $dark, $rim): void {
	$body = [[(int)($x - 120 * $s), 1080], [(int)($x - 92 * $s), (int)($headY + 90 * $s)], [(int)($x - 40 * $s), (int)($headY + 52 * $s)],
		[(int)($x + 40 * $s), (int)($headY + 52 * $s)], [(int)($x + 92 * $s), (int)($headY + 90 * $s)], [(int)($x + 120 * $s), 1080]];
	$head = [$x, $headY + (int)(18 * $s), (int)(64 * $s), (int)(76 * $s)];
	// a thin moonlit edge first (the same shapes a little larger), then the dark figure
	$poly(array_map(static fn($q) => [$q[0] + ($q[0] < $x ? -3 : 3), $q[1] - 3], $body), $rim);
	imagefilledellipse($im, $head[0], $head[1] - 2, $head[2] + 6, $head[3] + 6, $rim);
	$poly($body, $dark);
	imagefilledellipse($im, ...$head, ...[$dark]);
};
// paladin (far left): hood, crossbow raised to the right, a golden bolt
$hero(250, 640, 1.15);
$poly([[290, 700], [460, 670], [462, 684], [292, 714]], $dark);
imagefilledellipse($im, 470, 676, 26, 26, $rgb(255, 214, 120));
// knight (left of the middle): a kite shield on the back with our full moon, a sword raised
$hero(610, 600, 1.25);
$poly([[560, 700], [660, 700], [654, 800], [610, 880], [566, 800]], $rgb(24, 34, 92));
imagefilledellipse($im, 610, 750, 44, 44, $rgb(206, 204, 190));
$poly([[690, 680], [790, 470], [800, 476], [702, 690]], $rgb(190, 200, 240));
// monk (the middle, further back on the road): fists glowing gold
$hero(960, 790, 0.62);
imagefilledellipse($im, 912, 840, 22, 22, $rgb(255, 170, 70));
imagefilledellipse($im, 1008, 840, 22, 22, $rgb(255, 170, 70));
// sorcerer (right of the middle): a pointed hat, a staff with a violet orb, fire in the other hand
$hero(1310, 600, 1.25);
$poly([[1250, 612], [1310, 450], [1370, 612]], $dark);
$poly([[1220, 616], [1400, 616], [1380, 632], [1240, 632]], $dark);
imageline($im, 1430, 1000, 1450, 500, $dark);
imagefilledellipse($im, 1452, 488, 40, 40, $rgb(170, 130, 255));
imagefilledellipse($im, 1200, 760, 30, 30, $rgb(255, 150, 60));
// druid (far right): a wolf-pelt hood with ears, a staff with an icy crystal
$hero(1680, 640, 1.15);
$poly([[1650, 640], [1658, 600], [1672, 640]], $dark);
$poly([[1690, 640], [1702, 598], [1712, 640]], $dark);
imageline($im, 1790, 1010, 1810, 560, $dark);
imagefilledellipse($im, 1812, 548, 30, 30, $rgb(140, 240, 255));

imagepng($im, $argv[1]);
echo 'wrote ' . $argv[1] . "\n";
