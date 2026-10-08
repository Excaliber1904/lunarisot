<?php
// The release copy of the server files (the release build chat, 2026-10-07; the owner's D101; deploy/RELEASE-BUILD-CHAT-
// PROMPT.md parts A and C): what the VPS bundle carries as server-overrides, built from the last commit (never another
// chat's unsaved work) without the held content the release list names, and the check that stops a release when held
// content is in it. The repo, server\ and deploy\server-overrides keep everything (D93); only the release leaves it out.
//
//   tools\php\php.exe deploy\release\release-datapack.php build --out <new folder> --server-appearances <file>
//       [--list deploy\release\release-list.json] [--source git:HEAD | --source dir:<folder>] [--held-out <file>]
//   tools\php\php.exe deploy\release\release-datapack.php check --dir <a datapack folder> [--list ...]
//
// build: the source (git: the commit's deploy/server-overrides; dir: a folder, for tests), then
//   - the held entries' files are left out (each pattern must still match a file: a renamed file must not slip through);
//   - their lines are taken out (each block must be in its file exactly once);
//   - their items.xml ids are taken out (each id exactly once as its own element; one only inside a fromid/toid range
//     is refused; every other item must stay as it was, in its order);
//   - a held file's name must be one install.sh takes in release-held.txt;
//   - data/items/appearances.dat is the release's server appearances (tools/boss-sprites release), always;
//   - --held-out gets the held files' paths (the bundle's release-held.txt: install.sh moves them out of a server an
//     earlier bundle shipped them to);
//   then the check runs on the result: a release that fails it is not written.
// check: stops (exit 1) on held content anywhere in a datapack folder: a held file or line; an items.xml id held or in
//   our object range unless launched, or a fromid/toid range taking one in; a held creature named as a whole string
//   (spawns, createMonster, BossLever, Moon Hunts; quoted, escaped or a long string); a held Lua global defined (in any
//   assignment, a function of it, _G or rawset); a held talkaction among a TalkAction's words; an achievement of ours
//   (4000+) or a Quest Log module of ours (100-124) the list does not launch; a custom map the list does not launch, or
//   a launched one missing; a race, outfit, item look or effect id of ours that is not launched, in any Lua or XML file.
//   (Not seen: a name built by joining strings, "Moon" .. "wailer".)
// The test: deploy/tests/release_datapack_test.php (and deploy/tests/release-build-run.ps1 for the whole bundle).
declare(strict_types=1);
error_reporting(E_ALL);

$REPO = dirname(__DIR__, 2);
$GIT = $REPO . '/tools/git/cmd/git.exe';

final class ReleaseError extends Exception {}

function fail(string $msg): never { throw new ReleaseError($msg); }

// ---- the list (the same rules as tools/boss-sprites' readReleaseList, for the fields this tool reads) ----

const OUR_RANGES = ['object' => [64000, 64999], 'outfit' => [4000, 4999], 'effect' => [1000, 1099], 'race' => [10000, 10999]];
const LAUNCH_KEYS = ['what', 'decision', 'sources', 'maps', 'questLog', 'achievements'];
const HELD_KEYS = ['what', 'decision', 'sources', 'objects', 'items', 'files', 'lines', 'creatures', 'globals', 'talkactions', 'achievements'];

function readList(string $path): array {
	$raw = @file_get_contents($path);
	if ($raw === false) { fail("no release list at $path"); }
	$l = json_decode($raw, true, 64, JSON_THROW_ON_ERROR);
	if (!is_array($l) || array_is_list($l)) { fail("the release list is not an object"); }
	$extra = array_diff(array_keys($l), ['about', 'stage', 'launch', 'held', 'minimap']);
	if ($extra) { fail('the release list has unknown keys: ' . implode(', ', $extra)); }
	if (!in_array($l['stage'] ?? null, ['beta', 'launch'], true)) { fail('the release list\'s stage must be beta or launch'); }
	foreach (['launch' => LAUNCH_KEYS, 'held' => HELD_KEYS] as $part => $keys) {
		if (!is_array($l[$part] ?? null) || !array_is_list($l[$part])) { fail("the release list's $part is not a list"); }
		foreach ($l[$part] as $e) {
			if (!is_array($e)) { fail("a $part entry is not an object"); }
			$bad = array_diff(array_keys($e), $keys);
			if ($bad) { fail("$part entry \"" . ($e['what'] ?? '?') . '" has keys a ' . $part . ' entry does not take: ' . implode(', ', $bad)); }
			if (trim((string)($e['what'] ?? '')) === '' || trim((string)($e['decision'] ?? '')) === '') { fail("a $part entry without what it is or its decision"); }
		}
	}
	return $l;
}

// "64000-64025" or "64000" as [first, last]
function idRange(string $s): array {
	if (!preg_match('/^(\d+)(?:-(\d+))?$/', $s, $m)) { fail("\"$s\" is not an id or a first-last range"); }
	$a = (int)$m[1];
	$b = isset($m[2]) ? (int)$m[2] : $a;
	if ($b < $a) { fail("\"$s\": the range ends before it starts"); }
	return [$a, $b];
}

// what the list holds and launches, in the shapes the steps use
function plan(array $l, string $repo): array {
	$p = ['files' => [], 'lines' => [], 'items' => [], 'creatures' => [], 'globals' => [], 'talkactions' => [], 'achievementsHeld' => [],
		'launchMaps' => [], 'launchQuestLog' => [], 'launchAchievements' => [], 'launchIDs' => ['object' => [], 'outfit' => [], 'effect' => [], 'race' => []]];
	foreach ($l['held'] as $e) {
		$why = 'held by ' . $e['decision'];
		foreach ($e['files'] ?? [] as $f) { $p['files'][] = [norm($f), $why]; }
		foreach ($e['lines'] ?? [] as $x) {
			if (!is_string($x['file'] ?? null) || !is_array($x['text'] ?? null) || !$x['text']) { fail("a held line without its file or text ($why)"); }
			$p['lines'][] = [norm($x['file']), array_map('strval', $x['text']), $why];
		}
		foreach ($e['items'] ?? [] as $r) { $p['items'][] = [...idRange((string)$r), $why]; }
		// (names compared trimmed and in lower case, as the check reads the strings in the files)
		foreach ($e['creatures'] ?? [] as $c) { $p['creatures'][mb_strtolower(trim((string)$c))] = $why; }
		foreach ($e['globals'] ?? [] as $g) {
			if (!preg_match('/^[A-Za-z_]\w*$/', (string)$g)) { fail("\"$g\" is not a Lua name ($why)"); }
			$p['globals'][(string)$g] = $why;
		}
		foreach ($e['talkactions'] ?? [] as $t) { $p['talkactions'][mb_strtolower(trim((string)$t))] = $why; }
		foreach ($e['achievements'] ?? [] as $a) { $p['achievementsHeld'][(int)$a] = $why; }
	}
	foreach ($l['launch'] as $e) {
		foreach ($e['maps'] ?? [] as $m) { $p['launchMaps'][norm((string)$m)] = true; }
		foreach ($e['questLog'] ?? [] as $q) { $p['launchQuestLog'][(int)$q] = true; }
		foreach ($e['achievements'] ?? [] as $a) { $p['launchAchievements'][(int)$a] = true; }
		// a launched object source's ids (the client files' side checks the source itself: tools/boss-sprites release)
		foreach ($e['sources'] ?? [] as $s) {
			$j = json_decode((string)@file_get_contents("$repo/deploy/assets/lunaris/$s/object.json"), true);
			if (!is_array($j) || !isset($j['kind'], $j['id'])) { fail("the release list launches the source \"$s\", which has no deploy/assets/lunaris/$s/object.json"); }
			$p['launchIDs'][$j['kind']][(int)$j['id']] = true;
			if (isset($j['race']['id'])) { $p['launchIDs']['race'][(int)$j['race']['id']] = true; }
		}
	}
	foreach (array_keys($p['achievementsHeld']) as $a) {
		if (isset($p['launchAchievements'][$a])) { fail("achievement $a is both launched and held"); }
	}
	return $p;
}

function norm(string $rel): string {
	$rel = str_replace('\\', '/', $rel);
	if ($rel === '' || $rel[0] === '/' || preg_match('#(^|/)\.\.?(/|$)#', $rel) || str_contains($rel, ':')) { fail("\"$rel\" is not a plain path inside the datapack"); }
	return $rel;
}

// ---- files ----

// every file under $dir, relative with slashes, sorted
function allFiles(string $dir): array {
	$out = [];
	$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($dir, FilesystemIterator::SKIP_DOTS));
	foreach ($it as $f) {
		if ($f->isFile()) { $out[] = str_replace('\\', '/', substr($f->getPathname(), strlen($dir) + 1)); }
	}
	sort($out, SORT_STRING);
	return $out;
}

// the files a held pattern names: a path, or a path whose last part has * (no other wildcard)
function matchHeld(string $pattern, array $files): array {
	if (str_contains(dirname($pattern), '*') || preg_match('/[?\[\]]/', $pattern)) { fail("\"$pattern\": a held file is a path, or a * in its last part only"); }
	$re = '#^' . str_replace('\*', '[^/]*', preg_quote($pattern, '#')) . '$#i';
	return array_values(array_filter($files, fn($f) => preg_match($re, $f) === 1));
}

function removeTree(string $dir): void {
	if (!is_dir($dir)) { return; }
	$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($dir, FilesystemIterator::SKIP_DOTS), RecursiveIteratorIterator::CHILD_FIRST);
	foreach ($it as $f) { $f->isDir() ? rmdir($f->getPathname()) : unlink($f->getPathname()); }
	rmdir($dir);
}

function copyTree(string $from, string $to): void {
	foreach (allFiles($from) as $rel) {
		$dst = "$to/$rel";
		if (!is_dir(dirname($dst))) { mkdir(dirname($dst), 0777, true); }
		if (!copy("$from/$rel", $dst)) { fail("could not copy $rel"); }
	}
}

// a native program with its arguments as they are (no shell); its exit code and output
function run(array $cmd, ?string $cwd = null): array {
	$p = proc_open($cmd, [1 => ['pipe', 'w'], 2 => ['pipe', 'w']], $pipes, $cwd);
	if (!is_resource($p)) { fail('could not start ' . $cmd[0]); }
	$out = stream_get_contents($pipes[1]);
	$err = stream_get_contents($pipes[2]);
	fclose($pipes[1]);
	fclose($pipes[2]);
	return [proc_close($p), $out . $err];
}

// a block of lines as it stands in $text (the file's own line ends), and how often
function blockOf(string $text, array $lines): string {
	$eol = str_contains($text, "\r\n") ? "\r\n" : "\n";
	return implode($eol, $lines) . $eol;
}

// ---- items.xml ----

// every <item> element's id (or "fromid-toid"), in the file's order, items inside items too
function itemKeys(string $xml): array {
	$d = new DOMDocument();
	if (!@$d->loadXML($xml, LIBXML_NONET)) { fail('items.xml does not parse as XML'); }
	$keys = [];
	foreach ($d->getElementsByTagName('item') as $e) {
		$keys[] = $e->hasAttribute('id') ? $e->getAttribute('id') : $e->getAttribute('fromid') . '-' . $e->getAttribute('toid');
	}
	return $keys;
}

// items.xml without the held ids' <item> elements; every held id must be there exactly once, never inside a range, and
// every other item stays as it was, in its order (the adversarial review's L1, 2026-10-08: a held item closed on its own
// line, or followed by a comment, took the next items with it; the items are compared before and after)
function stripItems(string $xml, array $ranges, array &$report): string {
	if (!$ranges) { return $xml; }
	$held = fn(int $id) => array_filter($ranges, fn($r) => $id >= $r[0] && $id <= $r[1]);
	$eol = str_contains($xml, "\r\n") ? "\r\n" : "\n";
	$lines = explode($eol, $xml);
	$out = [];
	$found = [];
	for ($i = 0; $i < count($lines); $i++) {
		if (preg_match('/^(\s*)<item\s+id="(\d+)"/', $lines[$i], $m) && $held((int)$m[2])) {
			$id = (int)$m[2];
			$found[$id] = ($found[$id] ?? 0) + 1;
			// on one line: <item id="..." ... /> or <item id="...">...</item>, a comment after it allowed
			if (preg_match('#^\s*<item\b[^>]*(/>|>.*?</item>)\s*(<!--.*?-->\s*)*$#', $lines[$i])) { continue; }
			$j = $i;
			while ($j < count($lines) && !preg_match('#^' . preg_quote($m[1], '#') . '</item>\s*$#', $lines[$j])) { $j++; }
			if ($j >= count($lines)) { fail("items.xml: item $id has no closing </item> at its own indent"); }
			$i = $j;
			continue;
		}
		$out[] = $lines[$i];
	}
	foreach ($ranges as $r) {
		for ($id = $r[0]; $id <= $r[1]; $id++) {
			$n = $found[$id] ?? 0;
			if ($n !== 1) { fail("items.xml has the held item $id $n times as its own <item id=\"$id\"> element, not once ($r[2]; one inside a fromid/toid range cannot be taken out alone)"); }
		}
		$report[] = sprintf('items.xml: items %d-%d taken out (%s)', $r[0], $r[1], $r[2]);
	}
	$result = implode($eol, $out);
	$keep = array_values(array_filter(itemKeys($xml), fn(string $k) => !(ctype_digit($k) && $held((int)$k))));
	$after = itemKeys($result);
	if ($after !== $keep) {
		$lost = array_values(array_diff($keep, $after));
		fail('items.xml: taking the held items out would change other items (' . ($lost ? 'item ' . implode(', item ', array_slice($lost, 0, 5)) . ' would go' : 'their order') . '): write each held item as its own element');
	}
	return $result;
}

// ---- build ----

function build(array $l, array $p, string $source, string $out, string $serverApp, ?string $heldOut, string $repo, string $git): array {
	if (file_exists($out)) { fail("--out $out exists: build into a new folder"); }
	if (!is_file($serverApp)) { fail("--server-appearances $serverApp is not a file (tools/boss-sprites release makes it)"); }
	$report = [];
	mkdir($out, 0777, true);
	try {
		if (str_starts_with($source, 'git:')) {
			$rev = substr($source, 4);
			if (!preg_match('/^[\w.\/^~-]+$/', $rev)) { fail("--source git:$rev is not a revision"); }
			$tar = tempnam(sys_get_temp_dir(), 'rdp');
			[$code, $msg] = run([$git, 'archive', '--format=tar', '-o', $tar, "$rev:deploy/server-overrides"], $repo);
			if ($code !== 0) { @unlink($tar); fail("git archive $rev:deploy/server-overrides failed ($code): " . trim($msg)); }
			[$code, $msg] = run(['tar', '-xf', $tar, '-C', $out]);
			@unlink($tar);
			if ($code !== 0) { fail("tar could not unpack the commit's files ($code): " . trim($msg)); }
			[, $sha] = run([$git, 'rev-parse', $rev], $repo);
			$report[] = 'source: the commit ' . substr(trim($sha), 0, 8) . "'s deploy/server-overrides (" . count(allFiles($out)) . ' files)';
		} elseif (str_starts_with($source, 'dir:')) {
			$dir = substr($source, 4);
			if (!is_dir($dir)) { fail("--source dir:$dir is not a folder"); }
			copyTree($dir, $out);
			$report[] = "source: the folder $dir (" . count(allFiles($out)) . ' files)';
		} else {
			fail("--source is git:<revision> or dir:<folder>, not $source");
		}
		$files = allFiles($out);
		$heldPaths = [];
		foreach ($p['files'] as [$pattern, $why]) {
			$m = matchHeld($pattern, $files);
			if (!$m) { fail("the held file $pattern ($why) is not in the source: was it moved or renamed? Update the release list"); }
			foreach ($m as $f) {
				// (the rule install.sh reads release-held.txt by: a name it refuses would stop every VPS install there,
				// after the engine and database steps; the adversarial review's L4)
				if (!preg_match('#^[A-Za-z0-9_\#-][A-Za-z0-9._\#/-]*$#', $f) || str_contains($f, '..')) {
					fail("the held file $f ($why) has a name install.sh refuses in release-held.txt (letters, digits, . _ # - and / only): rename it");
				}
				unlink("$out/$f");
				$heldPaths[] = $f;
			}
			$report[] = sprintf('left out: %s (%d file(s); %s)', $pattern, count($m), $why);
		}
		foreach ($p['lines'] as [$file, $lines, $why]) {
			$path = "$out/$file";
			if (!is_file($path)) { fail("the held lines' file $file ($why) is not in the release (held whole, or moved?)"); }
			$text = file_get_contents($path);
			$block = blockOf($text, $lines);
			$n = substr_count($text, $block);
			if ($n !== 1) { fail("the held lines of $file ($why) are there $n times, not once: the file changed; update the release list"); }
			file_put_contents($path, str_replace($block, '', $text));
			$report[] = sprintf('taken out: %d line(s) of %s (%s)', count($lines), $file, $why);
		}
		$xmlPath = "$out/data/items/items.xml";
		if ($p['items']) {
			if (!is_file($xmlPath)) { fail('the release has no data/items/items.xml to take the held items out of'); }
			file_put_contents($xmlPath, stripItems(file_get_contents($xmlPath), $p['items'], $report));
		}
		if (!is_dir("$out/data/items")) { mkdir("$out/data/items", 0777, true); }
		copy($serverApp, "$out/data/items/appearances.dat");
		$report[] = 'data/items/appearances.dat: the release\'s server appearances (sha256 ' . substr(hash_file('sha256', $serverApp), 0, 16) . ')';
		$problems = check($l, $p, $out);
		if ($problems) {
			fail("the release's server files hold held content (" . count($problems) . "):\n" . legend($l) . '  ' . implode("\n  ", $problems));
		}
		$report[] = 'check: no held content in the release\'s server files';
		if ($heldOut !== null) {
			sort($heldPaths, SORT_STRING);
			file_put_contents($heldOut, implode("\n", $heldPaths) . "\n");
		}
		return $report;
	} catch (Throwable $e) {
		removeTree($out);
		throw $e;
	}
}

// ---- check ----

// ids of ours wherever a Lua or XML file gives them: a race, an outfit, an item look, an effect (the adversarial review's
// M4, 2026-10-08: the Almanac's fight script names race 10001 outside the monster folder)
const ID_PATTERNS = [
	'lua' => [
		'race' => '/\b(?:race|raceId|raceid|bossRaceId|RACE_ID)\s*=\s*(\d+)/',
		'outfit' => '/\blookType\s*=\s*(\d+)/',
		'object' => '/\blookTypeEx\s*=\s*(\d+)/',
		'effect' => '/\bsendMagicEffect\s*\(\s*(\d+)/',
	],
	'xml' => [
		'race' => '/\b(?:race|raceid|raceId)="(\d+)"/',
		'outfit' => '/\blooktype="(\d+)"/i',
		'object' => '/\blooktypeex="(\d+)"/i',
	],
];

// the string literals of a line ("...", '...', or [[...]] and [=[...]=] on one line), unescaped, trimmed, in lower case
// (the adversarial review's L2: a long string, an escaped quote or spaces around a name hid it)
function stringsIn(string $line, bool $xml): array {
	$out = [];
	if (preg_match_all('/"((?:[^"\\\\\r\n]|\\\\.){1,120})"|\'((?:[^\'\\\\\r\n]|\\\\.){1,120})\'|\[(=*)\[(.{1,120}?)\]\3\]/', $line, $mm, PREG_SET_ORDER)) {
		foreach ($mm as $m) {
			if (isset($m[4]) && $m[4] !== '') {
				$s = $m[4]; // (a long string has no escapes)
			} else {
				$s = (isset($m[2]) && $m[2] !== '') ? $m[2] : $m[1];
				$s = $xml ? html_entity_decode($s, ENT_QUOTES | ENT_XML1, 'UTF-8') : (string)preg_replace('/\\\\(.)/s', '$1', $s);
			}
			$out[] = mb_strtolower(trim($s));
		}
	}
	return $out;
}

// a held global defined in a line of Lua code (comments taken off): assigned alone or among several names, anywhere on
// the line, as a function of it, or through _G or rawset (a guarded use, "if G then", "G and G.x()", "G.x = 1", passes)
function definesGlobal(string $code, string $g): bool {
	$q = preg_quote($g, '/');
	$target = '[A-Za-z_][\w.\[\]"\']*';
	// (the name, not a field of something, followed by the rest of a list of names and "=": "G = ", "a, G = ", "G, b = ")
	return preg_match('/(?<![\w.:])' . $q . '\s*(?:,\s*' . $target . '\s*)*=(?!=)/', $code) === 1
		|| preg_match('/\bfunction\s+' . $q . '\s*[.:(]|_G\s*[.\[]\s*["\']?' . $q . '["\']?\s*\]?\s*=(?!=)|rawset\s*\(\s*_G\s*,\s*["\']' . $q . '["\']/', $code) === 1;
}

// every place a datapack folder holds content the list holds or does not launch, as "file:line: what (why)"
function check(array $l, array $p, string $dir): array {
	$problems = [];
	$files = allFiles($dir);
	foreach ($p['files'] as [$pattern, $why]) {
		foreach (matchHeld($pattern, $files) as $f) { $problems[] = "$f: a held file ($why)"; }
	}
	foreach ($p['lines'] as [$file, $lines, $why]) {
		if (is_file("$dir/$file") && str_contains(str_replace("\r\n", "\n", file_get_contents("$dir/$file")), implode("\n", $lines))) {
			$problems[] = "$file: the held lines \"" . trim($lines[0]) . '" (' . $why . ')';
		}
	}
	// items.xml: held ids, and any id of our object range that is not launched
	$xml = "$dir/data/items/items.xml";
	if (is_file($xml)) {
		foreach (file($xml) as $i => $line) {
			// a fromid/toid range that takes in a held id or an id of ours not launched, its two ends outside or not (the
			// adversarial review's L2)
			if (preg_match('/\bfromid="(\d+)"/', $line, $fa) && preg_match('/\btoid="(\d+)"/', $line, $ta)) {
				[$a, $b] = [(int)$fa[1], (int)$ta[1]];
				$inside = [];
				foreach ($p['items'] as $r) {
					if ($a <= $r[1] && $b >= $r[0]) { $inside[] = "held items ($r[2])"; }
				}
				for ($id = max($a, OUR_RANGES['object'][0]); $id <= min($b, OUR_RANGES['object'][1]); $id++) {
					if (!isset($p['launchIDs']['object'][$id])) { $inside[] = 'ids of ours not launched'; break; }
				}
				if ($inside) { $problems[] = "data/items/items.xml:" . ($i + 1) . ": items $a-$b take in " . implode(' and ', array_unique($inside)); }
			}
			if (preg_match_all('/\b(?:id|fromid|toid)="(\d+)"/', $line, $mm)) {
				foreach ($mm[1] as $id) {
					$id = (int)$id;
					foreach ($p['items'] as $r) {
						if ($id >= $r[0] && $id <= $r[1]) { $problems[] = "data/items/items.xml:" . ($i + 1) . ": item $id is held ($r[2])"; continue 2; }
					}
					if ($id >= OUR_RANGES['object'][0] && $id <= OUR_RANGES['object'][1] && !isset($p['launchIDs']['object'][$id])) {
						$problems[] = "data/items/items.xml:" . ($i + 1) . ": item $id is ours and not launched";
					}
				}
			}
		}
	}
	$isQL = '#^data-otservbr-global/lib/core/quests/catalog/(\d{3})_[^/]+\.lua$#';
	foreach ($files as $f) {
		$ext = strtolower(pathinfo($f, PATHINFO_EXTENSION));
		// Quest Log modules of ours (100-124: Track B)
		if (preg_match($isQL, $f, $m) && (int)$m[1] >= 100 && (int)$m[1] <= 124 && !isset($p['launchQuestLog'][(int)$m[1]])) {
			$problems[] = "$f: Quest Log module {$m[1]} is ours and not launched";
		}
		// custom maps: only launched ones (a name starting with # is off)
		if (preg_match('#^data-otservbr-global/world/custom/([^/]+)\.otbm$#i', $f, $m) && $m[1][0] !== '#' && !isset($p['launchMaps'][$f])) {
			$problems[] = "$f: a custom map the release list does not launch";
		}
		if ($ext !== 'lua' && $ext !== 'xml') { continue; }
		$text = file_get_contents("$dir/$f");
		$lines = preg_split('/\r?\n/', $text);
		foreach ($lines as $i => $line) {
			$at = "$f:" . ($i + 1);
			// a held creature named as a whole string: a spawn, createMonster, BossLever, a hunt list, a type's own name
			if ($p['creatures']) {
				foreach (stringsIn($line, $ext === 'xml') as $s) {
					if (isset($p['creatures'][$s])) { $problems[] = "$at: the held creature \"$s\" (" . $p['creatures'][$s] . ')'; }
				}
			}
			$code = $ext === 'lua' ? (string)preg_replace('/--.*$/', '', $line) : $line; // (a Lua comment may name anything)
			// an id of ours that is not launched: a race, an outfit, an item look, an effect
			foreach (ID_PATTERNS[$ext] as $kind => $re) {
				if (preg_match_all($re, $code, $mm)) {
					foreach ($mm[1] as $id) {
						$id = (int)$id;
						[$a, $b] = OUR_RANGES[$kind];
						if ($id >= $a && $id <= $b && !isset($p['launchIDs'][$kind][$id])) { $problems[] = "$at: $kind $id is ours and not launched"; }
					}
				}
			}
			if ($ext !== 'lua') { continue; }
			foreach ($p['globals'] as $g => $why) {
				if (definesGlobal($code, $g)) { $problems[] = "$at: the held global $g is defined ($why)"; }
			}
			// a held talkaction among the words a TalkAction is made with
			if (preg_match_all('/\bTalkAction\s*\(([^)]*)\)/', $code, $tm)) {
				foreach ($tm[1] as $words) {
					preg_match_all('/["\']([^"\']+)["\']/', $words, $wm);
					foreach ($wm[1] as $w) {
						$k = mb_strtolower(trim($w));
						if (isset($p['talkactions'][$k])) { $problems[] = "$at: the held talkaction $w (" . $p['talkactions'][$k] . ')'; }
					}
				}
			}
			// achievements of ours: launched ones only (the register's entries, and ACHIEVEMENTS[n] = anywhere)
			$ids = [];
			if (str_ends_with($f, 'register_achievements.lua') && preg_match('/^\s*\[(\d+)\]\s*=\s*\{/', $code, $m)) { $ids[] = (int)$m[1]; }
			if (preg_match_all('/\bACHIEVEMENTS\s*\[\s*(\d+)\s*\]\s*=(?!=)/', $code, $am)) { foreach ($am[1] as $x) { $ids[] = (int)$x; } }
			foreach ($ids as $id) {
				if ($id < 4000) { continue; }
				if (isset($p['achievementsHeld'][$id])) { $problems[] = "$at: the held achievement $id (" . $p['achievementsHeld'][$id] . ')'; }
				elseif (!isset($p['launchAchievements'][$id])) { $problems[] = "$at: achievement $id is ours and not launched"; }
			}
			// the Quest Log catalog's list naming a module of ours that is not launched
			if (str_ends_with($f, 'quests/catalog/init.lua') && preg_match('/"(\d{3})_[^"]+"/', $code, $m) && (int)$m[1] >= 100 && (int)$m[1] <= 124 && !isset($p['launchQuestLog'][(int)$m[1]])) {
				$problems[] = "$at: the Quest Log catalog loads module {$m[1]}, ours and not launched";
			}
		}
	}
	foreach (array_keys($p['launchMaps']) as $m) {
		if (!in_array($m, $files, true)) { $problems[] = "$m: the release list launches this map, but the release lacks it"; }
	}
	return $problems;
}

// ---- the minimap's hidden areas (deploy/ltc/minimap/hidden-areas.tsv) for the release ----

// the release's copy of hidden-areas.tsv: at the stage "launch" the rows the list marks hiddenUntil "launch" come off
// (each must be there exactly once, at any stage, or the list no longer fits the file); a custom map the list does not
// launch is "hidden" whatever its line says (held: none of its squares on the minimap)
function minimapRelease(array $l, string $tsv): array {
	$eol = str_contains($tsv, "\r\n") ? "\r\n" : "\n";
	$lines = explode($eol, $tsv);
	$report = [];
	$launchMaps = [];
	foreach ($l['launch'] as $e) {
		foreach ($e['maps'] ?? [] as $m) { $launchMaps[strtolower(basename((string)$m))] = true; }
	}
	foreach ($l['minimap'] ?? [] as $m) {
		if (($m['hiddenUntil'] ?? '') !== 'launch' || !is_array($m['rows'] ?? null) || !$m['rows']) { fail('a minimap entry needs hiddenUntil "launch" and its rows'); }
		foreach ($m['rows'] as $row) {
			$at = array_keys($lines, (string)$row, true);
			if (count($at) !== 1) { fail('the minimap row "' . $row . '" (' . $m['decision'] . ') is in hidden-areas.tsv ' . count($at) . ' times, not once: update the release list'); }
			if ($l['stage'] === 'launch') {
				unset($lines[$at[0]]);
				$lines = array_values($lines);
				$parts = explode("\t", (string)$row);
				$report[] = 'minimap: shown from the launch (' . $m['decision'] . '): ' . ($parts[7] ?? $row);
			}
		}
		if ($l['stage'] !== 'launch') { $report[] = 'minimap: still hidden until the launch (' . $m['decision'] . '): ' . count($m['rows']) . ' row(s)'; }
	}
	foreach ($lines as $i => $line) {
		$f = explode("\t", $line);
		if (($f[0] ?? '') === 'map' && count($f) >= 3 && !isset($launchMaps[strtolower($f[1])]) && $f[2] !== 'hidden') {
			$f[2] = 'hidden';
			$f[3] = ($f[3] ?? '') . ' (held: the release list does not launch it)';
			$lines[$i] = implode("\t", $f);
			$report[] = "minimap: the custom map {$f[1]} hidden (not launched)";
		}
	}
	return [implode($eol, $lines), $report];
}

// the held entries, one line each: what the short reasons in the problems name
function legend(array $l): string {
	$out = '';
	foreach ($l['held'] as $e) { $out .= '  (held by ' . $e['decision'] . ': ' . $e['what'] . ")\n"; }
	return $out;
}

// ---- the command line ----

function opts(array $argv): array {
	$o = [];
	for ($i = 2; $i < count($argv); $i++) {
		if (!str_starts_with($argv[$i], '--') || !isset($argv[$i + 1])) { fail("unexpected argument {$argv[$i]} (every value needs its --option)"); }
		$o[substr($argv[$i], 2)] = $argv[++$i];
	}
	return $o;
}

if (realpath($_SERVER['SCRIPT_FILENAME'] ?? '') === realpath(__FILE__)) {
	try {
		$cmd = $argv[1] ?? '';
		$o = opts($argv);
		$unknown = array_diff(array_keys($o), ['list', 'out', 'server-appearances', 'source', 'held-out', 'dir', 'tsv']);
		if ($unknown) { fail('unknown option(s): --' . implode(', --', $unknown)); }
		$listPath = $o['list'] ?? "$REPO/deploy/release/release-list.json";
		$l = readList($listPath);
		$p = plan($l, $REPO);
		if ($cmd === 'build') {
			foreach (['out', 'server-appearances'] as $k) { if (!isset($o[$k])) { fail("build needs --$k"); } }
			$report = build($l, $p, $o['source'] ?? 'git:HEAD', $o['out'], $o['server-appearances'], $o['held-out'] ?? null, $REPO, $GIT);
			echo implode("\n", $report), "\n";
			exit(0);
		}
		if ($cmd === 'minimap') {
			foreach (['tsv', 'out'] as $k) { if (!isset($o[$k])) { fail("minimap needs --$k"); } }
			$tsv = @file_get_contents($o['tsv']);
			if ($tsv === false) { fail("no hidden-areas file at {$o['tsv']}"); }
			[$text, $report] = minimapRelease($l, $tsv);
			file_put_contents($o['out'], $text);
			echo implode("\n", $report), "\n";
			exit(0);
		}
		if ($cmd === 'check') {
			if (!isset($o['dir']) || !is_dir($o['dir'])) { fail('check needs --dir <a datapack folder>'); }
			$problems = check($l, $p, rtrim($o['dir'], '/\\'));
			if ($problems) {
				echo 'HELD CONTENT in ', $o['dir'], ' (', count($problems), "):\n", legend($l), '  ', implode("\n  ", $problems), "\n";
				exit(1);
			}
			echo "check: no held content in {$o['dir']}\n";
			exit(0);
		}
		fail('a command: build or check (see the head of this file)');
	} catch (ReleaseError | JsonException $e) {
		fwrite(STDERR, 'release-datapack: ' . $e->getMessage() . "\n");
		exit(1);
	}
}
