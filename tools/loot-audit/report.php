<?php
// Writes the loot audit's readable report: deploy/LOOT-AUDIT.md (method, rules, totals that add up, what was left for
// a decision) and deploy/loot-audit-changes.txt (every change, per creature, as apply.php wrote it).
//   tools\php\php.exe tools\loot-audit\report.php <repo> <audit dir>
declare(strict_types=1);

[$script, $repo, $dir] = array_pad($argv, 3, null);
if ($dir === null) {
	fwrite(STDERR, "usage: php report.php <repo> <audit dir>\n");
	exit(2);
}
$audit = json_decode((string)file_get_contents("$dir/audit.json"), true);
$changes = (string)file_get_contents("$dir/changes.txt");
copy("$dir/changes.txt", "$repo/deploy/loot-audit-changes.txt");

$t = ['creatures' => count($audit), 'matched' => 0, 'not' => 0, 'right' => 0, 'changed' => 0, 'add' => 0, 'remove' => 0, 'amount' => 0, 'kept' => 0, 'skipped' => 0, 'skippedCreatures' => 0];
$unresolved = [];
$skipped = [];
$statDiffs = [];
$notOnWiki = [];
$keptWhy = [];
foreach ($audit as $name => $r) {
	if (!$r['wiki']) {
		$t['not']++;
		$notOnWiki[] = $name;
		continue;
	}
	$t['matched']++;
	$acts = $r['actions'] ?? [];
	$acts ? $t['changed']++ : $t['right']++;
	foreach ($acts as $a) {
		$t[$a['do']]++;
	}
	foreach ($r['kept'] ?? [] as $k) {
		$t['kept']++;
		$why = preg_replace('/ \(\d+\)$/', '', $k['why']);
		$keptWhy[$why] = ($keptWhy[$why] ?? 0) + 1;
	}
	if (!empty($r['skipped'])) {
		$t['skipped'] += count($r['skipped']);
		$t['skippedCreatures']++;
		$skipped[] = sprintf('%s (%d items on TibiaWiki "%s")', $name, count($r['skipped']), $r['wiki']);
	}
	foreach ($r['unresolved'] ?? [] as $u) {
		$unresolved[$u][] = $name;
	}
	if (!empty($r['stat_diff'])) {
		$d = $r['stat_diff'];
		$statDiffs[] = sprintf('| %s | %s | %s |', $name, isset($d['hp']) ? number_format($d['hp'][0]) . ' / ' . number_format($d['hp'][1]) : '=', isset($d['exp']) ? number_format($d['exp'][0]) . ' / ' . number_format($d['exp'][1]) : '=');
	}
}
preg_match('/^Written: (\d+) files, (\d+) added, (\d+) removed, (\d+) amounts/m', $changes, $w);
// planned but not written: creatures whose file has no loot table, and the forms that copy their boss's table
$notWritten = ['files' => 0, 'add' => 0, 'remove' => 0, 'amount' => 0, 'names' => []];
$mirrored = 0;
foreach ($audit as $name => $r) {
	$skippedFile = str_contains($changes, "SKIP $name:");
	$isMirror = str_contains($changes, "$name (" . ($r['file'] ?? '') . "): the loot table of");
	$mirrored += $isMirror ? 1 : 0;
	if (($skippedFile || $isMirror) && !empty($r['actions'])) {
		$notWritten['files'] += $skippedFile ? 1 : 0;
		$notWritten['names'][] = $name;
		foreach ($r['actions'] as $a) {
			$notWritten[$a['do']]++;
		}
	}
}
ksort($unresolved);
arsort($keptWhy);

$md = [];
$md[] = '# Loot audit (2026-10-01)';
$md[] = '';
$md[] = 'Owner request (2026-10-01): "deep research on the loot drops for all monsters particularly using tibia wiki and any other credible source to accurately reflect the loot dropped by creatures. not the loot rate as that will change with the server but the loot type and quantity".';
$md[] = '';
$md[] = 'Snapshot of TibiaWiki taken 2026-10-01 (re-run the tools to refresh). Tools: `tools/loot-audit/` (`fetch-wiki.php` → `audit.php` → `apply.php` → `report.php`). Every single change is listed in `deploy/loot-audit-changes.txt`.';
$md[] = '';
$md[] = '## Sources';
$md[] = '';
$md[] = '- **TibiaWiki creature pages** (2,196 pages with the creature infobox): the loot list, amounts and rarity.';
$md[] = '- **TibiaWiki loot statistics** (1,423 pages): what players actually got, per game version, with kill counts (reward-chest statistics for bosses).';
$md[] = '- **TibiaWiki item pages** (2,582): the item id (Canary uses the client ids), whether it stacks, and "dropped by" (catches drops a creature\'s own page forgot, e.g. Arbaziloth\'s Inferniarch weapons).';
$md[] = '';
$md[] = '## Rules';
$md[] = '';
$md[] = '- **Chances of existing drops were not touched** (the owner: the rate is the server\'s choice).';
$md[] = '- **Missing items** (on the creature\'s TibiaWiki list, not in our file) are added. Chance: the statistics\' share of kills when the sample is big enough (100+ kills or 10+ drops), else the middle of TibiaWiki\'s rarity band (always 100%, common 40%, uncommon 12%, semi-rare 2.5%, rare 0.5%, very rare 0.12%), else 1% (coins: always).';
$md[] = '- **Amounts** (stackable items only; others always drop one): (1) the statistics\' observed range when the sample has seen the whole range (game version 10 or newer, 30+ drops and 5 drops per possible amount; e.g. Dragon Ham 1-2 in 10,517 drops although the infobox still says 1-3); (2) else the infobox amount, for bosses only widening ours (their infobox ranges come from a handful of kills), and an infobox more than 3 times the observed maximum is treated as a typo (Orc Cult Priest "1-1816"); (3) else ours, widened to anything the statistics saw.';
$md[] = '- **Items nobody has seen it drop** are removed only when TibiaWiki lists at least 3 items for the creature, the item is in neither its list, nor any of its loot statistics, nor the item\'s "dropped by", and the statistics (if any) cover at least 50 kills. Entries with a sub type, text or action id stay.';
$md[] = '- **One item in two lines** (old files split gold above 100 into two entries): merged into one line with the TibiaWiki amount.';
$md[] = '- **Creatures with no loot here** (a boss\'s earlier form, a summon, a copy) get nothing added unless it is a regular creature of that very name; the rest are listed below.';
$md[] = '- New lines are written by item id (with the name as a comment), so the engine never has to guess between two items of one name. Files changed get the line `-- TibiaOT loot audit 2026-10-01 ...` above the table. The Time Guardian\'s Blazing and Freezing forms keep sharing its table (Q1-016).';
$md[] = '';
$md[] = '## Totals (they add up)';
$md[] = '';
$md[] = '| | Count |';
$md[] = '|---|---|';
$md[] = "| Creature types in our monster files | {$t['creatures']} |";
$md[] = "| ... found on TibiaWiki | {$t['matched']} |";
$md[] = "| ... not on TibiaWiki (internal forms, event and test creatures; listed below) | {$t['not']} |";
$md[] = "| Found ones whose loot was already right | {$t['right']} |";
$md[] = "| Found ones with changes | {$t['changed']} |";
$md[] = "| Files written | " . ($w[1] ?? '?') . " ($t[changed] creatures with changes, less $notWritten[files] without a loot table to change; the $mirrored forms that copy their boss are written with the boss's table) |";
$md[] = "| Items added | {$t['add']} planned - {$notWritten['add']} not written (" . implode(', ', $notWritten['names']) . ") = " . ($w[2] ?? '?') . ' written |';
$md[] = "| Items removed (never seen; incl. merged second lines) | {$t['remove']} |";
$md[] = "| Amounts corrected | {$t['amount']} planned - {$notWritten['amount']} not written = " . ($w[4] ?? '?') . ' written |';
$md[] = "| Items removed, written | " . ($w[3] ?? '?') . ' |';
$md[] = "| Our extra items kept (reasons below) | {$t['kept']} |";
$md[] = "| Items not added to creatures with no loot here | {$t['skipped']} (on {$t['skippedCreatures']} creatures) |";
$md[] = '';
$md[] = 'Why extra items were kept:';
$md[] = '';
foreach ($keptWhy as $why => $n) {
	$md[] = "- $n: $why";
}
$md[] = '';
$md[] = '## Left for later (also in `deploy/LAUNCH-PLAN.md`)';
$md[] = '';
$md[] = '### Items TibiaWiki lists that our items.xml does not define (' . count($unresolved) . ')';
$md[] = '';
$md[] = 'They exist in the 15.11 client, but without an items.xml entry (weight, description) they were not added. Add them to items.xml, then re-run the audit.';
$md[] = '';
foreach ($unresolved as $item => $who) {
	$md[] = "- $item: " . implode(', ', array_unique($who));
}
$md[] = '';
$md[] = '### Creatures with no loot here that TibiaWiki gives loot (' . count($skipped) . ')';
$md[] = '';
$md[] = 'Most are a boss\'s earlier forms, summons or copies that are right to drop nothing; check the regular ones by hand.';
$md[] = '';
foreach ($skipped as $s) {
	$md[] = "- $s";
}
$md[] = '- Monk of the Order (its file has no loot table at all)';
$md[] = '';
$md[] = '### Health or experience different from TibiaWiki (' . count($statDiffs) . ', not changed)';
$md[] = '';
$md[] = 'Not part of the loot request and they change the game\'s balance; many are CipSoft rebalances after 15.11 (e.g. +7.5% experience on several 2025 creatures) or internal forms. Owner decision D30 (2026-10-01): keep ours for now, may be updated later. Ours / TibiaWiki:';
$md[] = '';
$md[] = '| Creature | Health | Experience |';
$md[] = '|---|---|---|';
array_push($md, ...$statDiffs);
$md[] = '';
$md[] = '### Not on TibiaWiki (' . count($notOnWiki) . ')';
$md[] = '';
$md[] = implode(', ', $notOnWiki);
$md[] = '';
file_put_contents("$repo/deploy/LOOT-AUDIT.md", implode("\n", $md));
echo "deploy/LOOT-AUDIT.md and deploy/loot-audit-changes.txt written\n";
