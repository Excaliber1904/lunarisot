<?php
// Antirra Grayhound's boss card, the in-game inset (S1b, 2026-10-07; D80, deploy/marketing/PRESENTING-NEW-AREAS.md): a
// 7 x 3 square view of the binding circle's floor (black marble 410, grey stone 429) with Antirra, a party of three in
// the classic outfits of C3's staged pictures and her Moon's Mark filling under the knight. CipSoft's floors and outfits
// come from S1's outfit renderer (port 7390, our 15.11 client, nothing copied into the repo); her sprite and the mark are
// ours (deploy/assets/lunaris/). Writes inset-1x.png (224 x 96) and inset-2x.png beside this file.
//   tools\php\php.exe deploy\marketing\cards\antirra-grayhound\inset.php [--mark-frame 7] [--phase 0]
$opt = getopt('', ['mark-frame:', 'phase:']);
$markFrame = (int) ($opt['mark-frame'] ?? 7);
$phase = (int) ($opt['phase'] ?? 0);
$R = realpath(__DIR__ . '/../../../..');
$api = 'http://127.0.0.1:7390/api/render.png';
$get = function ($q) use ($api) {
	$im = @imagecreatefromstring(@file_get_contents("$api?$q"));
	if (!$im) throw new Exception("the outfit renderer (port 7390) gave nothing for $q");
	imagealphablending($im, true);
	return $im;
};
$png = function ($p) { $im = imagecreatefrompng($p); if (!$im) throw new Exception("cannot read $p"); return $im; };
$cols = 7; $rows = 3; $W = $cols * 32; $H = $rows * 32;
$o = imagecreatetruecolor($W, $H);
imagealphablending($o, true);
$floors = [$get('kind=object&id=410&dir=0&group=0&phase=0'), $get('kind=object&id=429&dir=0&group=0&phase=0')];
for ($ty = 0; $ty < $rows; $ty++) for ($tx = 0; $tx < $cols; $tx++) {
	$f = $floors[($tx + $ty) % 2];
	imagecopy($o, $f, $tx * 32, $ty * 32, imagesx($f) - 32, imagesy($f) - 32, 32, 32);
}
// a thing on square (tx, ty): its frame's bottom-right 32 x 32 on that square, as the client draws it
$put = function ($im, $tx, $ty) use ($o) { imagecopy($o, $im, ($tx + 1) * 32 - imagesx($im), ($ty + 1) * 32 - imagesy($im), 0, 0, imagesx($im), imagesy($im)); };
$out = fn($id, $dir, $look) => $get("kind=outfit&id=$id&dir=$dir&group=0&phase=0&$look");
// the mark first (it lies on the floor), then the figures from the back row to the front, left to right
$put($png("$R/deploy/assets/lunaris/antirra-moon-mark/frames/$markFrame.png"), 3, 1); // the mark the knight just left
$put($out(129, 1, 'head=78&body=86&legs=79&feet=95&addons=3'), 1, 1);     // hunter, facing east
$put($out(131, 1, 'head=95&body=113&legs=113&feet=115&addons=3'), 2, 2);  // knight, facing east
$put($out(130, 1, 'head=19&body=107&legs=107&feet=114&addons=3'), 1, 2);  // mage, facing east
$put($png("$R/deploy/assets/lunaris/antirra-grayhound/frames/idle-w-$phase.png"), 5, 2);
imagepng($o, __DIR__ . '/inset-1x.png', 9);
$o2 = imagecreatetruecolor($W * 2, $H * 2);
imagecopyresized($o2, $o, 0, 0, 0, 0, $W * 2, $H * 2, $W, $H);
imagepng($o2, __DIR__ . '/inset-2x.png', 9);
echo "inset-1x.png {$W} x {$H}, inset-2x.png\n";
// the card's large render: her standing frame cropped to her own pixels, at exactly 5x (whole-number scaling only)
$hero = $png("$R/deploy/assets/lunaris/antirra-grayhound/frames/idle-s-3.png");
$x0 = 64; $y0 = 64; $x1 = -1; $y1 = -1;
for ($y = 0; $y < 64; $y++) for ($x = 0; $x < 64; $x++) if (((imagecolorat($hero, $x, $y) >> 24) & 127) < 64) { $x0 = min($x0, $x); $x1 = max($x1, $x); $y0 = min($y0, $y); $y1 = max($y1, $y); }
$hw = $x1 - $x0 + 1; $hh = $y1 - $y0 + 1;
$h5 = imagecreatetruecolor($hw * 5, $hh * 5);
imagealphablending($h5, false); imagesavealpha($h5, true);
imagefill($h5, 0, 0, imagecolorallocatealpha($h5, 0, 0, 0, 127));
imagecopyresized($h5, $hero, 0, 0, $x0, $y0, $hw * 5, $hh * 5, $hw, $hh);
imagepng($h5, __DIR__ . '/hero-5x.png', 9);
echo "hero-5x.png " . ($hw * 5) . " x " . ($hh * 5) . "\n";
