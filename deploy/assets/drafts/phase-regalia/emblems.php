<?php
// LunarisOT (S2, 2026-10-07): the Phase Regalia's five phase emblems as pixel maps (ours, drawn by hand here), and the
// regalia's palette from LunarisOT's own colours (website/templates/tibiacom/lunaris.css). The brief
// (deploy/assets/drafts/phase-regalia/BRIEF.md) shows them; the drafts and the clean-up use the same maps and ramps.
// Run: tools\php\php.exe deploy\assets\drafts\phase-regalia\emblems.php <out folder>   (emblems-8x.png, palette.png)
declare(strict_types=1);

// the regalia's ramps (dark to light). Night-blue metal and gold trim from lunaris.css (--lx-night ... --lx-indigo-3,
// --lx-gold-dark ... --lx-gold-light); moon-cloth a softer blue; moonlight the cream (--lx-cream) to white
const RAMPS = [
	'night-blue metal' => ['070b1d', '0e1430', '152049', '24346f', '31458c', '5a70b8', '9fb2e6'],
	'moon-cloth' => ['0b1028', '17204a', '22306a', '34478f', '4d63ad', '7488c8'],
	'gold trim' => ['3a2a0c', '5a4316', 'a8822e', 'd9b45a', 'f0d68a'],
	'moonlight' => ['f6ecd0', 'fff7e0', 'fffdf4'],
	'zenith: white-gold' => ['a8822e', 'f0d68a', 'fff2c4', 'fffdf4'],
	'ascendant: pale blue' => ['3b6fb0', '6fa3e0', 'a9d0ff', 'e3f0ff'],
	'moonless: violet-black' => ['0c0716', '1a0f2e', '3b2466', '6a4bb0', 'e8f0ff'],
	'waning: sea-teal' => ['0d3b3f', '1f6f72', '2fa3a0', '7fe0d6', 'd2fbf5'],
	'meridian: light and shadow' => ['152049', '24346f', 'f0d68a', 'fff7e0'],
];

// the emblems: 5 x 5 inside a 1-pixel near-black edge (7 x 7). Letters: L light, l light 2, m mid, d dark, s star
const EMBLEMS = [
	'zenith (full moon)' => ['.mlm.', 'mLLLl', 'lLLLl', 'mlllm', '.mmm.'],
	'ascendant (waxing crescent, a drawn bow)' => ['..lL.', '...lL', '...mL', '...lL', '..lL.'],
	'moonless (new moon, starlight)' => ['.ddd.', 'd...d', 'd.s.d', 'd...d', '.ddd.'],
	'waning (waning moon, light fading east)' => ['.Llm.', 'LLlmd', 'LLlmd', 'LLlmd', '.Llm.'],
	'meridian (half moon, split)' => ['.Lld.', 'LLldd', 'LLldd', 'LLldd', '.Lld.'],
];
const EMBLEM_COLOURS = [
	'zenith (full moon)' => ['L' => 'fffdf4', 'l' => 'fff2c4', 'm' => 'f0d68a', 'd' => 'a8822e', 's' => 'fffdf4'],
	'ascendant (waxing crescent, a drawn bow)' => ['L' => 'e3f0ff', 'l' => 'a9d0ff', 'm' => '6fa3e0', 'd' => '3b6fb0', 's' => 'e3f0ff'],
	'moonless (new moon, starlight)' => ['L' => 'e8f0ff', 'l' => '6a4bb0', 'm' => '3b2466', 'd' => '6a4bb0', 's' => 'e8f0ff'],
	'waning (waning moon, light fading east)' => ['L' => 'd2fbf5', 'l' => '7fe0d6', 'm' => '2fa3a0', 'd' => '1f6f72', 's' => 'd2fbf5'],
	'meridian (half moon, split)' => ['L' => 'fff7e0', 'l' => 'f0d68a', 'm' => '31458c', 'd' => '152049', 's' => 'fff7e0'],
];
const EDGE = '0a0a10';

function rgb(GdImage $img, string $hex): int
{
	return imagecolorallocate($img, hexdec(substr($hex, 0, 2)), hexdec(substr($hex, 2, 2)), hexdec(substr($hex, 4, 2)));
}

/** an emblem as a 7 x 7 pixel map: [y][x] => hex (edge included) */
function emblemPixels(string $name): array
{
	$rows = EMBLEMS[$name];
	$cols = EMBLEM_COLOURS[$name];
	$px = [];
	foreach ($rows as $y => $row) {
		foreach (str_split($row) as $x => $ch) {
			if ($ch !== '.') {
				$px[$y + 1][$x + 1] = $cols[$ch];
			}
		}
	}
	// the near-black edge around the drawn pixels (the moonless ring's inside stays open: the dark of the new moon)
	$edge = [];
	for ($y = 0; $y < 7; $y++) {
		for ($x = 0; $x < 7; $x++) {
			if (isset($px[$y][$x])) {
				continue;
			}
			$inside = $y >= 2 && $y <= 4 && $x >= 2 && $x <= 4;
			foreach ([[-1, 0], [1, 0], [0, -1], [0, 1]] as [$dx, $dy]) {
				if (isset($px[$y + $dy][$x + $dx]) && !($name === 'moonless (new moon, starlight)' && $inside)) {
					$edge[$y][$x] = EDGE;
				}
			}
		}
	}
	foreach ($edge as $y => $row) {
		foreach ($row as $x => $c) {
			$px[$y][$x] = $c;
		}
	}
	if ($name === 'moonless (new moon, starlight)') {
		for ($y = 2; $y <= 4; $y++) {
			for ($x = 2; $x <= 4; $x++) {
				$px[$y][$x] ??= '0c0716';
			}
		}
	}
	return $px;
}

// make_items.php reads the maps above: the pictures below are drawn only when this file is run itself
if (realpath($_SERVER['SCRIPT_FILENAME'] ?? '') !== __FILE__) {
	return;
}
$out = $argv[1] ?? '';
if ($out === '' || !is_dir($out)) {
	fwrite(STDERR, "usage: emblems.php <out folder>\n");
	exit(2);
}
$font = dirname(__DIR__, 3) . '/ltc/client/data/fonts/ttf/lato-bold.ttf';

// emblems at 1x, 4x and 8x on the dark of a backpack slot and on stone
$img = imagecreatetruecolor(980, 5 * 92 + 20);
imagefill($img, 0, 0, rgb($img, '1b1b20'));
$y0 = 10;
foreach (array_keys(EMBLEMS) as $name) {
	$px = emblemPixels($name);
	// each size twice: on a backpack slot's dark and on grey stone
	foreach ([[1, 14], [4, 60], [8, 160]] as [$s, $x0]) {
		foreach (['2b2b30', '6b6458'] as $k => $bg) {
			$bx = $x0 + $k * (7 * $s + 16);
			imagefilledrectangle($img, $bx - 4, $y0 - 4, $bx + 7 * $s + 3, $y0 + 7 * $s + 3, rgb($img, $bg));
			foreach ($px as $y => $row) {
				foreach ($row as $x => $hex) {
					imagefilledrectangle($img, $bx + $x * $s, $y0 + $y * $s, $bx + ($x + 1) * $s - 1, $y0 + ($y + 1) * $s - 1, rgb($img, $hex));
				}
			}
		}
	}
	imagettftext($img, 15, 0, 320, $y0 + 34, rgb($img, 'f0d68a'), $font, $name);
	$y0 += 92;
}
imagepng($img, "$out/emblems-8x.png");

// the ramps
$img = imagecreatetruecolor(980, count(RAMPS) * 46 + 16);
imagefill($img, 0, 0, rgb($img, '1b1b20'));
$y0 = 10;
foreach (RAMPS as $name => $ramp) {
	foreach ($ramp as $i => $hex) {
		imagefilledrectangle($img, 330 + $i * 70, $y0, 330 + $i * 70 + 62, $y0 + 34, rgb($img, $hex));
		imagettftext($img, 9, 0, 330 + $i * 70 + 4, $y0 + 30, rgb($img, hexdec(substr($hex, 2, 2)) > 140 ? '101018' : 'e8e8f0'), $font, '#' . $hex);
	}
	imagettftext($img, 14, 0, 10, $y0 + 23, rgb($img, 'e8e8f0'), $font, $name);
	$y0 += 46;
}
imagepng($img, "$out/palette.png");
echo "written $out/emblems-8x.png and $out/palette.png\n";
