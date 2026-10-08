<?php
// The mutation check of deploy/release/release-datapack.php (the release build chat, 2026-10-07; lesson L31): every
// rule and check of the tool is broken on purpose, one at a time, in a copy in the temp folder, and
// deploy/tests/release_datapack_test.php must then fail on that copy. A test that still passes proves nothing.
//   tools\php\php.exe deploy\release\mutation-check.php
// "NO MATCH" means the code moved: update that entry's old text here.
declare(strict_types=1);
$repo = dirname(__DIR__, 2);
$tool = __DIR__ . '/release-datapack.php';
$test = $repo . '/deploy/tests/release_datapack_test.php';
$work = sys_get_temp_dir() . '/release-datapack-mutation-' . getmypid();
@mkdir($work, 0777, true);

// name, the text as it is, the broken text
$M = [
	['build: held files left out', <<<'OLD'
				unlink("$out/$f");
OLD, <<<'NEW'
				// (mutated) unlink("$out/$f");
NEW],
	['build: a held file pattern must still match', <<<'OLD'
if (!$m) { fail("the held file
OLD, <<<'NEW'
if (false) { fail("the held file
NEW],
	['build: held lines taken out', <<<'OLD'
file_put_contents($path, str_replace($block, '', $text));
OLD, <<<'NEW'
// (mutated)
NEW],
	['build: held lines there exactly once', <<<'OLD'
if ($n !== 1) { fail("the held lines of
OLD, <<<'NEW'
if ($n < 1) { fail("the held lines of
NEW],
	['build: held items taken out', <<<'OLD'
if (preg_match('/^(\s*)<item\s+id="(\d+)"/', $lines[$i], $m) && $held((int)$m[2])) {
OLD, <<<'NEW'
if (false) {
NEW],
	['build: held items there exactly once', <<<'OLD'
if ($n !== 1) { fail("items.xml has the held item
OLD, <<<'NEW'
if ($n > 1) { fail("items.xml has the held item
NEW],
	['build: the release\'s server appearances', <<<'OLD'
copy($serverApp, "$out/data/items/appearances.dat");
OLD, <<<'NEW'
// (mutated)
NEW],
	['build: the held paths for install.sh', <<<'OLD'
file_put_contents($heldOut, implode("\n", $heldPaths) . "\n");
OLD, <<<'NEW'
file_put_contents($heldOut, '');
NEW],
	['build: its own check runs', <<<'OLD'
$problems = check($l, $p, $out);
OLD, <<<'NEW'
$problems = [];
NEW],
	['build: a refused build leaves nothing', <<<'OLD'
		removeTree($out);
		throw $e;
OLD, <<<'NEW'
		throw $e;
NEW],
	['check: a held file', <<<'OLD'
foreach (matchHeld($pattern, $files) as $f) { $problems[] = "$f: a held file ($why)"; }
OLD, <<<'NEW'
foreach (matchHeld($pattern, $files) as $f) { }
NEW],
	['check: held lines', <<<'OLD'
$problems[] = "$file: the held lines \""
OLD, <<<'NEW'
$x = "$file: the held lines \""
NEW],
	['check: a held item', <<<'OLD'
$problems[] = "data/items/items.xml:" . ($i + 1) . ": item $id is held ($r[2])"; continue 2;
OLD, <<<'NEW'
continue 2;
NEW],
	['check: an item of ours not launched', <<<'OLD'
$problems[] = "data/items/items.xml:" . ($i + 1) . ": item $id is ours and not launched";
OLD, <<<'NEW'
;
NEW],
	['check: a Quest Log module of ours', <<<'OLD'
$problems[] = "$f: Quest Log module {$m[1]} is ours and not launched";
OLD, <<<'NEW'
;
NEW],
	['check: a custom map not launched', <<<'OLD'
$problems[] = "$f: a custom map the release list does not launch";
OLD, <<<'NEW'
;
NEW],
	['check: a map named # is off', <<<'OLD'
$m[1][0] !== '#' &&
OLD, <<<'NEW'
true &&
NEW],
	['check: a held creature named', <<<'OLD'
if (isset($p['creatures'][$s])) {
OLD, <<<'NEW'
if (false) {
NEW],
	['check: comments may name anything', <<<'OLD'
(string)preg_replace('/--.*$/', '', $line) : $line;
OLD, <<<'NEW'
$line : $line;
NEW],
	['check: a held global defined', <<<'OLD'
$problems[] = "$at: the held global $g is defined ($why)";
OLD, <<<'NEW'
;
NEW],
	['check: a held talkaction in any case', <<<'OLD'
$k = mb_strtolower(trim($w));
OLD, <<<'NEW'
$k = $w;
NEW],
	['check: a held achievement named as held', <<<'OLD'
if (isset($p['achievementsHeld'][$id])) { $problems[] =
OLD, <<<'NEW'
if (false) { $problems[] =
NEW],
	['check: an achievement of ours not launched', <<<'OLD'
elseif (!isset($p['launchAchievements'][$id])) { $problems[] =
OLD, <<<'NEW'
elseif (false) { $problems[] =
NEW],
	['check: the catalog loading a module of ours', <<<'OLD'
$problems[] = "$at: the Quest Log catalog loads module
OLD, <<<'NEW'
$x = "$at: the Quest Log catalog loads module
NEW],
	['check: a race or look of ours', <<<'OLD'
if ($id >= $a && $id <= $b && !isset($p['launchIDs'][$kind][$id])) {
OLD, <<<'NEW'
if (false) {
NEW],
	['check: a launched map missing', <<<'OLD'
if (!in_array($m, $files, true)) {
OLD, <<<'NEW'
if (false) {
NEW],
	// (the adversarial review's findings, 2026-10-08: L1, L2, L4, M4)
	['build: a held item on one line goes alone', <<<'OLD'
if (preg_match('#^\s*<item\b[^>]*(/>|>.*?</item>)\s*(<!--.*?-->\s*)*$#', $lines[$i])) { continue; }
OLD, <<<'NEW'
if (preg_match('#/>\s*$#', $lines[$i])) { continue; }
NEW],
	['build: every other item stays', <<<'OLD'
if ($after !== $keep) {
OLD, <<<'NEW'
if (false) {
NEW],
	['build: held names install.sh takes', <<<'OLD'
if (!preg_match('#^[A-Za-z0-9_\#-][A-Za-z0-9._\#/-]*$#', $f) || str_contains($f, '..')) {
OLD, <<<'NEW'
if (false) {
NEW],
	['check: an item range around ours', <<<'OLD'
if ($inside) { $problems[] =
OLD, <<<'NEW'
if (false) { $problems[] =
NEW],
	['check: a race outside the monster folder', <<<'OLD'
'race' => '/\b(?:race|raceId|raceid|bossRaceId|RACE_ID)\s*=\s*(\d+)/',
OLD, <<<'NEW'
'race' => '/\b(?:raceId|bossRaceId|RACE_ID)\s*=\s*(\d+)/',
NEW],
	['check: an item look of ours', <<<'OLD'
'object' => '/\blookTypeEx\s*=\s*(\d+)/',
OLD, <<<'NEW'
'object' => '/(?!)/',
NEW],
	['check: an effect of ours', <<<'OLD'
'effect' => '/\bsendMagicEffect\s*\(\s*(\d+)/',
OLD, <<<'NEW'
'effect' => '/(?!)/',
NEW],
	['check: an outfit of ours in XML', <<<'OLD'
'outfit' => '/\blooktype="(\d+)"/i',
OLD, <<<'NEW'
'outfit' => '/(?!)/',
NEW],
	['check: a long string', <<<'OLD'
|\[(=*)\[(.{1,120}?)\]\3\]/
OLD, <<<'NEW'
/
NEW],
	['check: an escaped quote', <<<'OLD'
: (string)preg_replace('/\\\\(.)/s', '$1', $s);
OLD, <<<'NEW'
: $s;
NEW],
	['check: spaces around a name in a file', <<<'OLD'
$out[] = mb_strtolower(trim($s));
OLD, <<<'NEW'
$out[] = mb_strtolower($s);
NEW],
	['list: spaces around a held name', <<<'OLD'
$p['creatures'][mb_strtolower(trim((string)$c))] = $why;
OLD, <<<'NEW'
$p['creatures'][mb_strtolower((string)$c)] = $why;
NEW],
	['check: a held global defined mid-line', <<<'OLD'
return preg_match('/(?<![\w.:])' . $q . '\s*(?:,
OLD, <<<'NEW'
return preg_match('/^\s*(?:local\s+)?' . $q . '\s*(?:,
NEW],
	['check: a held global before other names', <<<'OLD'
$q . '\s*(?:,\s*' . $target . '\s*)*=(?!=)/', $code) === 1
OLD, <<<'NEW'
$q . '\s*=(?!=)/', $code) === 1
NEW],
	['check: every word of a TalkAction', <<<'OLD'
foreach ($wm[1] as $w) {
OLD, <<<'NEW'
foreach (array_slice($wm[1], 0, 1) as $w) {
NEW],
	['check: achievements of ours anywhere', <<<'OLD'
if (preg_match_all('/\bACHIEVEMENTS\s*\[\s*(\d+)\s*\]\s*=(?!=)/', $code, $am)) {
OLD, <<<'NEW'
if (false) {
NEW],
	['minimap: rows off at the launch', <<<'OLD'
				unset($lines[$at[0]]);
OLD, <<<'NEW'
				// (mutated) unset($lines[$at[0]]);
NEW],
	['minimap: rows kept before the launch', <<<'OLD'
if ($l['stage'] === 'launch') {
OLD, <<<'NEW'
if (true) {
NEW],
	['minimap: each row there exactly once', <<<'OLD'
if (count($at) !== 1) { fail('the minimap row
OLD, <<<'NEW'
if (count($at) > 1) { fail('the minimap row
NEW],
	['minimap: a map not launched is hidden', <<<'OLD'
$f[2] = 'hidden';
OLD, <<<'NEW'
$f[2] = $f[2];
NEW],
	['list: unknown keys', <<<'OLD'
if ($extra) { fail('the release list has unknown keys: '
OLD, <<<'NEW'
if (false) { fail('the release list has unknown keys: '
NEW],
	['list: the stage', <<<'OLD'
if (!in_array($l['stage'] ?? null, ['beta', 'launch'], true)) {
OLD, <<<'NEW'
if (false) {
NEW],
	['list: what and decision', <<<'OLD'
if (trim((string)($e['what'] ?? '')) === '' || trim((string)($e['decision'] ?? '')) === '') {
OLD, <<<'NEW'
if (false) {
NEW],
	['list: each part\'s own keys', <<<'OLD'
if ($bad) { fail("$part entry
OLD, <<<'NEW'
if (false) { fail("$part entry
NEW],
	['list: paths inside the datapack', <<<'OLD'
if ($rel === '' || $rel[0] === '/' || preg_match('#(^|/)\.\.?(/|$)#', $rel) || str_contains($rel, ':')) {
OLD, <<<'NEW'
if (false) {
NEW],
];

$bad = 0;
$source = file_get_contents($tool);
foreach ($M as $i => [$name, $old, $new]) {
	$n = substr_count($source, $old);
	if ($n !== 1) {
		printf("%2d %-46s NO MATCH (%d)\n", $i + 1, $name, $n);
		$bad++;
		continue;
	}
	$copy = "$work/release-datapack.php";
	file_put_contents($copy, str_replace($old, $new, $source));
	exec(escapeshellarg(PHP_BINARY) . ' -l ' . escapeshellarg($copy) . ' 2>&1', $lint, $lintCode);
	if ($lintCode !== 0) {
		printf("%2d %-46s DID NOT COMPILE\n", $i + 1, $name);
		$bad++;
		continue;
	}
	$out = [];
	exec(escapeshellarg(PHP_BINARY) . ' ' . escapeshellarg($test) . ' ' . escapeshellarg($copy) . ' 2>&1', $out, $code);
	$why = '';
	foreach ($out as $line) {
		if (str_starts_with($line, 'FAIL ')) { $why = substr($line, 5, 70); break; }
	}
	$verdict = $code !== 0 && $why !== '' ? 'caught' : 'NOT CAUGHT';
	if ($verdict !== 'caught') { $bad++; }
	printf("%2d %-46s %-10s %s\n", $i + 1, $name, $verdict, $why);
}
@unlink("$work/release-datapack.php");
@rmdir($work);
printf("%d mutations, %d not caught or broken\n", count($M), $bad);
exit($bad ? 1 : 0);
