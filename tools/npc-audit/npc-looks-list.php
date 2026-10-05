<?php
// Lists every NPC of the datapack with its look, for the NPC looks audit (owner rule 2026-10-04: every look we cannot
// verify is researched to the most accurate version; matcher tools/npc-audit/look-match.js).
// Usage: tools\php\php.exe tools\npc-audit\npc-looks-list.php [<npc dir>] [--compact]
//   default: a TSV (file, name, lookType, head, body, legs, feet, addons, lookTypeEx, mount)
//   --compact: one line per NPC "file|name|type|head|body|legs|feet|addons|typeEx" for pasting into the browser
$dir = $argv[1] ?? 'C:/Users/svega/TibiaOT/server/data-otservbr-global/npc';
if ($dir === '--compact') { $dir = 'C:/Users/svega/TibiaOT/server/data-otservbr-global/npc'; }
$compact = in_array('--compact', $argv, true);
$rows = [];
foreach (glob(rtrim($dir, '/\\') . '/*.lua') as $file) {
	$src = file_get_contents($file);
	$name = null;
	if (preg_match('/internalNpcName\s*=\s*"([^"]+)"/', $src, $m)) {
		$name = $m[1];
	} elseif (preg_match('/npcConfig\.name\s*=\s*"([^"]+)"/', $src, $m)) {
		$name = $m[1];
	} elseif (preg_match('/local npcName\s*=\s*"([^"]+)"/', $src, $m)) {
		$name = $m[1]; // John (Bounac), A Bloodshade: missed by the audit (NPC looks follow-up, 2026-10-05)
	}
	$look = ['lookType' => 0, 'lookHead' => 0, 'lookBody' => 0, 'lookLegs' => 0, 'lookFeet' => 0, 'lookAddons' => 0, 'lookTypeEx' => 0, 'lookMount' => 0];
	if (preg_match('/npcConfig\.outfit\s*=\s*\{(.*?)\}/s', $src, $m)) {
		foreach ($look as $key => $_) {
			if (preg_match('/\b' . $key . '\s*=\s*(\d+)/', $m[1], $v)) {
				$look[$key] = (int)$v[1];
			}
		}
	}
	$rows[] = [basename($file, '.lua'), $name ?? '', $look];
}
foreach ($rows as [$file, $name, $l]) {
	if ($compact) {
		echo implode('|', [$file, $name, $l['lookType'], $l['lookHead'], $l['lookBody'], $l['lookLegs'], $l['lookFeet'], $l['lookAddons'], $l['lookTypeEx']]) . "\n";
	} else {
		echo implode("\t", [$file, $name, $l['lookType'], $l['lookHead'], $l['lookBody'], $l['lookLegs'], $l['lookFeet'], $l['lookAddons'], $l['lookTypeEx'], $l['lookMount']]) . "\n";
	}
}
fwrite(STDERR, count($rows) . " NPC files\n");
