<?php
// Antirra's locked palette (S1b, 2026-10-07): the brief's ramps (deploy/assets/briefs/antirra-grayhound.md, approved by the
// owner: "keep it") with a mix between every two neighbours and one darker end per ramp, so shading keeps its steps.
// Writes palette-ext.png (one pixel per colour), the palette `boss-sprites art palette -palette` and make_frames.php use.
//   tools\php\php.exe deploy\assets\drafts\antirra-grayhound\palette_ext.php
$ramps = [
	'outline' => ['0b0908'],
	'bone' => ['efe3c8', 'cdbb94', '9a8662', '5e4f38', '3a3024'],          // + darker end
	'mane' => ['c9c6bd', '9a968c', '6d6a62', '43413c', '262522'],          // + darker end
	'oxblood' => ['a84a36', '7a2e22', '4f1b15', '2c0f0c', '1a0806'],       // + darker end
	'bronze' => ['e0b070', 'c08a4a', '8c5e2c', '5a3a1a', '35210e'],        // + a highlight and a darker end
	'moon' => ['e6fff8', '9ff0dc', '4fbfaa', '23766a', '134540'],          // + darker end
	'mirror' => ['bfe6ef', '6aa9bd', '2e5a6e', '1a3340'],                  // + darker end
];
$rgb = fn($h) => [hexdec(substr($h, 0, 2)), hexdec(substr($h, 2, 2)), hexdec(substr($h, 4, 2))];
$out = [];
foreach ($ramps as $name => $list) {
	foreach ($list as $i => $h) {
		$out[] = $rgb($h);
		if (isset($list[$i + 1])) {
			[$r1, $g1, $b1] = $rgb($h); [$r2, $g2, $b2] = $rgb($list[$i + 1]);
			$out[] = [intdiv($r1 + $r2, 2), intdiv($g1 + $g2, 2), intdiv($b1 + $b2, 2)];
		}
	}
}
$im = imagecreatetruecolor(count($out), 1);
foreach ($out as $i => [$r, $g, $b]) imagesetpixel($im, $i, 0, imagecolorallocate($im, $r, $g, $b));
imagepng($im, __DIR__ . '/palette-ext.png');
echo count($out), " colours -> palette-ext.png\n";
