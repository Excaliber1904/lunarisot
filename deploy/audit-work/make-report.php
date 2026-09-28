<?php
// Builds deploy/AUDIT-REPORT.md from the audit workflow's journal (finder findings + verifier verdicts).
//   php make-report.php <journal.jsonl> <out.md>
[$_, $journalPath, $outPath] = $argv;

$labels = []; $results = [];
foreach (file($journalPath, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) as $line) {
	$j = json_decode($line, true);
	if (!$j) continue;
	if (($j['type'] ?? '') === 'started') $labels[$j['agentId']] = $j['label'];
	if (($j['type'] ?? '') === 'result' && isset($j['result'])) $results[$j['agentId']] = $j['result'];
}

$areas = ['quests-1' => 'Quests A-F', 'quests-2' => 'Quests F-T', 'quests-3' => 'Quests T-W',
	'map-items' => 'Map and items', 'monsters' => 'Monsters, bosses and raids', 'npcs' => 'NPCs'];
$found = []; $verdicts = [];
foreach ($results as $agentId => $r) {
	$label = $labels[$agentId] ?? '';
	if (!preg_match('/^(audit|verify):(.+)$/', $label, $m)) continue;
	if ($m[1] === 'audit') $found[$m[2]] = $r;
	else foreach (($r['verdicts'] ?? []) as $v) $verdicts[$m[2]][$v['id']] = $v;
}

$sevName = [1 => 'Crash / Lua error', 2 => 'Progression blocker', 3 => 'Exploit', 4 => 'Wrong behaviour / values', 5 => 'Text polish'];
$rows = []; $refuted = []; $counts = [];
foreach ($areas as $key => $name) {
	foreach (($found[$key]['findings'] ?? []) as $f) {
		$v = $verdicts[$key][$f['id']] ?? null;
		$status = $v['verdict'] ?? 'unverified';
		$sev = (int)($v['severity'] ?? $f['severity']);
		$counts[$key][$status] = ($counts[$key][$status] ?? 0) + 1;
		if ($status === 'refuted') { $refuted[] = [$key, $f, $v]; continue; }
		$rows[] = ['area' => $key, 'f' => $f, 'v' => $v, 'status' => $status, 'sev' => $sev];
	}
}
usort($rows, fn($a, $b) => [$a['sev'], $a['status'] === 'confirmed' ? 0 : 1, $a['area'], $a['f']['id']]
	<=> [$b['sev'], $b['status'] === 'confirmed' ? 0 : 1, $b['area'], $b['f']['id']]);

$md = fn($s) => trim(str_replace(["\r\n", "\r"], "\n", (string)$s));
$one = fn($s) => preg_replace('/\s+/', ' ', $md($s));
$o = [];
$o[] = '# TibiaOT datapack audit';
$o[] = '';
$o[] = 'Read-only audit of quests, map, items, monsters, raids and NPCs on Canary v3.6.1 / client 15.11, run 2026-09-27.';
$o[] = 'Six auditor agents (three quest groups, map + items, monsters + raids, NPCs) each searched their area; a separate';
$o[] = 'verifier per area then re-opened every cited file and tried to refute each finding. Nothing in the game was changed.';
$o[] = '';
$o[] = '**How to use this file:** fix from the top down (severity 1 first). "Confirmed" = the verifier re-checked the code and the';
$o[] = 'problem is real. "Uncertain" = needs an in-game test to settle (the test is described). "Unverified" = the verifier did not';
$o[] = 'finish for that area; confirm the root cause before fixing. Refuted findings are listed at the end so they are not re-reported.';
$o[] = '';
$o[] = '## Baseline (before any fix)';
$o[] = '';
$o[] = '| Check | Result |';
$o[] = '|---|---|';
$o[] = '| Server startup log | 0 errors, 0 warnings |';
$o[] = '| `tools/storage-check.php` | 0 undefined storage keys (2610 known paths) |';
$o[] = '| `tools/mapaudit` (logs/mapaudit-baseline-20260927) | Lua positions: 10946 ok, 3784 blocked, 81 missing, 10 custom-only; monster spawns: 82512 ok, 511 blocked, 263 no ground; NPC spawns: 990 ok, 5 blocked, 13 no ground; teleports: 818 ok, 8 blocked, 1511 missing (1503 have destination 0,0,0), 4 custom-only; waypoints: 2 no ground |';
$o[] = '| `scripts/soak-test.ps1` (10 bots + GOD, 10 min) | 11/11 OK, Canary RAM 1455 -> 1458 MB, 0 warnings/errors |';
$o[] = '| `scripts/web-crawl-test.ps1` | 150 pages, 0 problems, 0 slow, no MyAAC errors |';
$o[] = '';
$o[] = '## Summary';
$o[] = '';
$o[] = '| Area | Found | Confirmed | Uncertain | Refuted | Unverified |';
$o[] = '|---|---|---|---|---|---|';
foreach ($areas as $key => $name) {
	$c = $counts[$key] ?? [];
	$total = array_sum($c);
	$note = isset($found[$key]) ? '' : ' (auditor did not finish)';
	$o[] = sprintf('| %s%s | %d | %d | %d | %d | %d |', $name, $note, $total, $c['confirmed'] ?? 0, $c['uncertain'] ?? 0, $c['refuted'] ?? 0, $c['unverified'] ?? 0);
}
$o[] = '';
$bySev = [];
foreach ($rows as $r) $bySev[$r['sev']][$r['status']] = ($bySev[$r['sev']][$r['status']] ?? 0) + 1;
$o[] = '| Severity | Confirmed | Uncertain | Unverified |';
$o[] = '|---|---|---|---|';
foreach ($sevName as $s => $n) $o[] = sprintf('| %d - %s | %d | %d | %d |', $s, $n, $bySev[$s]['confirmed'] ?? 0, $bySev[$s]['uncertain'] ?? 0, $bySev[$s]['unverified'] ?? 0);
$o[] = '';

$o[] = '## Fix list (severity order)';
$o[] = '';
$o[] = '| # | ID | Sev | Status | Area | Title | Fixable on v3.6.1 |';
$o[] = '|---|---|---|---|---|---|---|';
foreach ($rows as $i => $r) {
	$o[] = sprintf('| %d | [%s](#%s) | %d | %s | %s | %s | %s |', $i + 1, $r['f']['id'], strtolower($r['f']['id']), $r['sev'], $r['status'],
		$areas[$r['area']], str_replace('|', '\\|', $one($r['f']['title'])), ($r['f']['fixable_on_v361'] ?? true) ? (($r['f']['needs_map_edit'] ?? false) ? 'yes (map)' : 'yes') : 'no');
}
$o[] = '';

$o[] = '## Findings';
$o[] = '';
foreach ($rows as $r) {
	$f = $r['f']; $v = $r['v'];
	$o[] = sprintf('### %s', $f['id']);
	$o[] = '';
	$o[] = sprintf('**%s** — severity %d (%s), %s, %s, confidence %s%s', $one($f['title']), $r['sev'], $sevName[$r['sev']] ?? '?', $r['status'],
		$areas[$r['area']], $f['confidence'] ?? '?', ($f['fixable_on_v361'] ?? true) ? '' : ', **not fixable on v3.6.1**');
	$o[] = '';
	$o[] = '- Locations: ' . implode(', ', array_map(fn($l) => '`' . $l . '`', $f['locations'] ?? []));
	$o[] = '- Player impact: ' . $one($f['player_impact']);
	$o[] = '- Evidence: ' . $one($f['evidence']);
	$o[] = '- Suggested fix: ' . $one($f['suggested_fix']);
	if (!empty($f['reference']) && $f['reference'] !== 'code-internal') $o[] = '- Reference: ' . $one($f['reference']);
	if ($v) {
		$o[] = '- Verifier: ' . $one($v['reason']);
		if (trim($v['corrections'] ?? '') !== '') $o[] = '- Verifier corrections: ' . $one($v['corrections']);
	}
	$o[] = '';
}

$o[] = '## Refuted (checked and not a bug)';
$o[] = '';
if (!$refuted) $o[] = '(none)';
foreach ($refuted as [$key, $f, $v]) $o[] = sprintf('- **%s** %s — %s', $f['id'], $one($f['title']), $one($v['reason'] ?? ''));
$o[] = '';

$o[] = '## Coverage (what each auditor actually checked)';
$o[] = '';
foreach ($areas as $key => $name) {
	$o[] = "### $name";
	$o[] = '';
	$c = $found[$key]['coverage'] ?? null;
	if (!$c) { $o[] = 'Auditor did not finish; this area still needs an audit.'; $o[] = ''; continue; }
	$o[] = '- Fully checked: ' . ($c['fully_checked'] ? implode('; ', array_map($one, $c['fully_checked'])) : '(none)');
	$o[] = '- Scanned by script only: ' . ($c['scanned_only'] ? implode('; ', array_map($one, $c['scanned_only'])) : '(none)');
	$o[] = '- Not covered: ' . ($c['not_covered'] ? implode('; ', array_map($one, $c['not_covered'])) : '(none)');
	$o[] = '- Method: ' . $one($c['method_notes']);
	$o[] = '';
}

$o[] = '## Next steps';
$o[] = '';
$o[] = '1. Fix session (Opus 5.5, high effort, no ultracode): work down the fix list; one fix per git commit (`tools\\git\\cmd\\git.exe`),';
$o[] = '   copy each changed file to both `deploy/server-overrides/` and `server/`, add a row to `deploy/PATCHES.md`, and test it.';
$o[] = '2. Re-run the baseline checks above; every number must be the same or better.';
$o[] = '3. Play-test the "uncertain" items and anything listed as not covered.';
file_put_contents($outPath, implode("\n", $o) . "\n");
fwrite(STDOUT, sprintf("rows=%d refuted=%d areas_found=%d areas_verified=%d\n", count($rows), count($refuted), count($found), count($verdicts)));
