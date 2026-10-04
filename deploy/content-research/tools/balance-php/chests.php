<?php
// chest.lua quest rewards -> chests.json (uid, quest label, item label, rewards [id, count], storage)
require_once __DIR__ . '/lib.php';

function parseChests(): array {
	$lines = file(DP . '/startup/tables/chest.lua');
	$out = []; $quest = ''; $label = ''; $section = '';
	$n = count($lines);
	for ($i = 0; $i < $n; $i++) {
		$l = $lines[$i];
		if (preg_match('/^\s*(ChestAction|ChestUnique)\s*=/', $l, $m)) { $section = $m[1]; continue; }
		if (preg_match('/^\s*--\s*(.+)$/', $l, $m) && !preg_match('/^\s*--\[\[/', $l)) {
			$c = trim($m[1]);
			if (preg_match('/quest|arena|rookgaard|vault|tower|room|cave|treasure|expedition|library|frontier|inferno|tome/i', $c)) $quest = $c;
			$label = $c;
			continue;
		}
		if (preg_match('/^\s*\[(\d+)\]\s*=\s*\{(.*)$/', $l, $m)) {
			$uid = (int)$m[1];
			$inline = preg_match('/--\s*(.+)$/', $m[2], $cm) ? trim($cm[1]) : '';
			$depth = substr_count($l, '{') - substr_count($l, '}');
			$body = $l;
			while ($depth > 0 && ++$i < $n) { $body .= $lines[$i]; $depth += substr_count($lines[$i], '{') - substr_count($lines[$i], '}'); }
			$rewards = [];
			if (($rb = block(stripComments($body), 'reward')) !== null) {
				foreach (entries($rb) as $r) if (preg_match('/^\s*(\d+)\s*,\s*(\d+)/', $r, $rm)) $rewards[] = [(int)$rm[1], (int)$rm[2]];
			}
			$out[] = ['section' => $section, 'uid' => $uid, 'quest' => $quest, 'label' => $inline ?: $label, 'rewards' => $rewards,
				'isKey' => str_contains($body, 'isKey = true'), 'container' => preg_match('/container\s*=\s*(\d+)/', $body, $cm2) ? (int)$cm2[1] : null,
				'storage' => preg_match('/storage\s*=\s*([^,\n]+)/', $body, $sm) ? trim($sm[1]) : null];
		}
	}
	return $out;
}
if (realpath($argv[0] ?? '') === realpath(__FILE__)) {
	$c = parseChests();
	file_put_contents(WORK . '/chests.json', json_encode($c, JSON_PRETTY_PRINT));
	echo count($c), " chests, ", count(array_filter($c, fn($x) => $x['rewards'])), " with rewards\n";
}
