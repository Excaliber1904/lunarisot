<?php
// Which locked outfits (outfits.xml unlocked="no") and mounts (mounts.xml) have no way to get them in our datapack?
// Conservative: an outfit counts as obtainable if either look type appears as a number in any file that grants
// outfits (addOutfit/addOutfitAddon), in the store catalog, founder packs, Moon Hunts shop or VIP.
require_once __DIR__ . '/lib.php';
$S = REPO . '/server';

$outfits = []; // name => [looks], from, premium
foreach (simplexml_load_file("$S/data/XML/outfits.xml")->outfit as $o) {
	if ((string)$o['unlocked'] === 'yes' || (string)$o['enabled'] === 'no') continue;
	$n = (string)$o['name'];
	$outfits[$n]['looks'][] = (int)$o['looktype'];
	$outfits[$n]['from'] = (string)$o['from'] ?: '-';
}
$mounts = [];
foreach (simplexml_load_file("$S/data/XML/mounts.xml")->mount as $m) $mounts[(int)$m['id']] = ['name' => (string)$m['name'], 'type' => (string)$m['type'], 'client' => (int)$m['clientid']];

// NPCs on the map
$npcOnMap = [];
preg_match_all('/<npc\s+name="([^"]+)"/i', file_get_contents(DP . '/world/otservbr-npc.xml'), $mm);
foreach ($mm[1] as $n) $npcOnMap[strtolower($n)] = true;

$lookSrc = []; $mountSrc = [];
$add = function (array &$set, int $k, string $why) { $set[$k][$why] = true; };
$scan = [DP, "$S/data"];
$skippedNpc = [];
foreach ($scan as $root) {
	foreach (new RecursiveIteratorIterator(new RecursiveDirectoryIterator($root)) as $f) {
		if (!str_ends_with($f->getFilename(), '.lua')) continue;
		$p = str_replace('\\', '/', $f->getPathname());
		if (str_contains($p, '/monster/')) continue;
		$src = file_get_contents($p);
		$rel = substr($p, strlen($S) + 1);
		$isNpc = str_contains($p, '/npc/');
		if ($isNpc && preg_match('/internalNpcName\s*=\s*"([^"]+)"/', $src, $nm) && !isset($npcOnMap[strtolower($nm[1])])) {
			if (preg_match('/addOutfit|addMount/', $src)) $skippedNpc[] = $nm[1];
			continue; // an NPC that is not placed on the map grants nothing
		}
		$why = basename(dirname($p)) . '/' . basename($p);
		if (preg_match('/addOutfit(Addon)?\(/', $src) || str_contains($p, 'gamestore/catalog/cosmetics_outfits') || str_contains($p, 'moon_hunts') || str_contains($p, 'systems/vip.lua')) {
			$body = preg_replace('/^.*lookType\s*=.*$/mi', '', $src); // NPC/monster appearance lines
			preg_match_all('/\b(\d{3,4})\b/', $body, $nums);
			foreach (array_unique($nums[1]) as $n) $add($lookSrc, (int)$n, $why);
		}
		// mounts: explicit patterns only (small ids collide with everything)
		$pats = ['/addMount\(\s*(\d+)/', '/mountId\s*=\s*(\d+)/', '/\bmount\s*=\s*(\d+)/', '/\bID\s*=\s*(\d+)/', '/doPlayerAddMount\([^,]+,\s*(\d+)/'];
		if (str_contains($p, 'actions/mounts/') || str_contains($p, 'cosmetics_mounts') || preg_match('/addMount|AddMount/', $src)) {
			foreach ($pats as $pt) if (preg_match_all($pt, $src, $mm2)) foreach ($mm2[1] as $n) $add($mountSrc, (int)$n, $why);
			if (str_contains($p, 'cosmetics_mounts') && preg_match_all('/\bid\s*=\s*(\d+)/', $src, $mm3)) foreach ($mm3[1] as $n) $add($mountSrc, (int)$n, 'store');
			if (preg_match_all('/mountId\s*=\s*\{([^}]*)\}/', $src, $mm4)) foreach ($mm4[1] as $lst) { preg_match_all('/\d+/', $lst, $x); foreach ($x[0] as $n) $add($mountSrc, (int)$n, $why); }
			if (preg_match_all('/mounts\s*=\s*\{([^}]*)\}/', $src, $mm5)) foreach ($mm5[1] as $lst) { preg_match_all('/\d+/', $lst, $x); foreach ($x[0] as $n) $add($mountSrc, (int)$n, $why); }
		}
	}
}
// founder packs (website)
$fo = file_get_contents(REPO . '/website/plugins/lunaris-payments/lib/offers.php');
if (preg_match_all("/'mounts'\s*=>\s*\[([^\]]*)\]/", $fo, $m1)) foreach ($m1[1] as $l) { preg_match_all('/=>\s*(\d+)/', $l, $x); foreach ($x[1] as $n) $add($mountSrc, (int)$n, 'founder pack'); }
if (preg_match_all("/'outfits'\s*=>\s*\[(.*?)\]\]/", $fo, $m2)) foreach ($m2[1] as $l) { preg_match_all('/\d{3,4}/', $l, $x); foreach ($x[0] as $n) $add($lookSrc, (int)$n, 'founder pack'); }

$noOut = []; $storeOnlyOut = [];
foreach ($outfits as $n => $o) {
	$src = [];
	foreach ($o['looks'] as $l) foreach ($lookSrc[$l] ?? [] as $w => $_) $src[$w] = true;
	if (!$src) $noOut[] = "$n (" . implode('/', $o['looks']) . ", outfits.xml from=\"{$o['from']}\")";
	elseif (count($src) === 1 && isset($src['catalog/cosmetics_outfits.lua'])) $storeOnlyOut[] = $n;
}
$noMount = []; $storeOnlyMount = [];
foreach ($mounts as $id => $m) {
	$src = $mountSrc[$id] ?? [];
	if (!$src) $noMount[] = "{$m['name']} (id $id, type {$m['type']})";
	elseif (array_keys($src) == ['store'] || array_keys($src) == ['catalog/cosmetics_mounts.lua', 'store'] || array_keys($src) == ['store', 'catalog/cosmetics_mounts.lua']) $storeOnlyMount[] = $m['name'];
}
$tourn = file_get_contents("$S/data/modules/scripts/gamestore/catalog/tournament_exclusive_offers.lua");
preg_match_all('/name\s*=\s*"([^"]+)"/', $tourn, $tn);
$out = "## Outfits and mounts with no way to obtain them in our datapack\n\n";
$out .= "Method: every locked outfit (outfits.xml unlocked=\"no\", " . count($outfits) . " outfits) and every mount (mounts.xml, " . count($mounts) . ") was looked up in the files that grant them: any number in a file that calls addOutfit/addOutfitAddon (NPC appearance lines removed; NPCs not placed on the map skipped: " . implode(', ', array_unique($skippedNpc)) . "), the store catalogs, the Moon Hunts shop, VIP and the website founder packs; for mounts only explicit patterns (addMount(n), mountId = n, mount = n, the taming table, catalog ids). This over-counts sources, so the lists below are conservative (anything listed really has no grant we could find).\n\n";
$out .= "### Locked outfits with no grant found (" . count($noOut) . ")\n\n" . ($noOut ? '- ' . implode("\n- ", $noOut) : 'none') . "\n\n";
$out .= "### Mounts with no grant found (" . count($noMount) . ")\n\n" . ($noMount ? '- ' . implode("\n- ", $noMount) : 'none') . "\n\n";
$out .= "### Store-only (coins) today: outfits " . count($storeOnlyOut) . ", mounts " . count($storeOnlyMount) . "\n\nOutfits: " . implode(', ', $storeOnlyOut) . "\n\nMounts: " . implode(', ', $storeOnlyMount) . "\n\n";
$out .= "### Tournament-exclusive offers held back for events/bosses/founder packs (tournament_exclusive_offers.lua, not in the store)\n\n" . implode(', ', array_unique($tn[1])) . "\n";
file_put_contents(WORK . '/out-unobtainable.md', $out);
echo $out;
