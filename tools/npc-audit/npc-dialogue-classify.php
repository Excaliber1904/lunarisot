<?php
// N3 (NPC plan, deploy/LAUNCH-PLAN.md): classifies the silent NPCs that npc-dialogue.php lists (npc-empty.txt) against
// real Tibia. For each NPC it reads TibiaWiki (the NPC page, "<Name> (NPC)" when the name is shared with a creature or
// item, and the "/Transcripts" subpage) through the MediaWiki API, 50 pages per call, and CipSoft's own transcripts
// listed in github.com/s2ward/tibia (data/npcs/text/<City>/<Name>.txt; one tree listing, the texts fetched on demand).
// Read-only; everything is cached in <audit dir>/n3-cache so a second run fetches only what is missing.
//   tools\php\php.exe tools\npc-audit\npc-dialogue-classify.php <audit dir>
// Writes <audit dir>/n3-classify.json (per NPC: our place, wiki page, city, place, transcript keywords) and
// n3-classify.txt (by city: TALKS / SILENT / CHECK with the reason). The class is a first pass: "CHECK" rows and the
// quest roles (N4) are decided by hand in the tracker.
declare(strict_types=1);

$dir = rtrim($argv[1] ?? '', '\\/');
if ($dir === '' || !is_file("$dir/npc-empty.txt")) {
	fwrite(STDERR, "usage: php npc-dialogue-classify.php <audit dir with npc-empty.txt>\n");
	exit(2);
}
$cache = "$dir/n3-cache";
@mkdir($cache, 0777, true);
$ctx = stream_context_create(['http' => ['timeout' => 60, 'ignore_errors' => true, 'header' => "User-Agent: LunarisOT NPC audit (TibiaOT; read-only)\r\n"]]);

function fetchUrl(string $url): ?string
{
	global $ctx;
	for ($try = 1; $try <= 4; $try++) {
		$body = @file_get_contents($url, false, $ctx);
		$status = isset($http_response_header[0]) ? (int)explode(' ', $http_response_header[0])[1] : 0;
		if ($status === 404) {
			return null;
		}
		if ($body !== false && $status === 200) {
			usleep(300000);
			return $body;
		}
		fwrite(STDERR, "retry $try ($status): $url\n");
		sleep(3 * $try);
	}
	throw new RuntimeException("fetch failed: $url");
}

function loadJson(string $file): array
{
	return is_file($file) ? (json_decode((string)file_get_contents($file), true) ?: []) : [];
}

function saveJson(string $file, array $data): void
{
	ksort($data);
	file_put_contents($file, json_encode($data, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));
}

// TibiaWiki pages => wikitext (null = missing), 50 titles per call, cached
function wikiPages(array $titles): array
{
	global $cache;
	$file = "$cache/wiki.json";
	$have = loadJson($file);
	$todo = array_values(array_filter(array_unique($titles), fn($t) => !array_key_exists($t, $have)));
	foreach (array_chunk($todo, 50) as $chunk) {
		$url = 'https://tibia.fandom.com/api.php?' . http_build_query(['action' => 'query', 'prop' => 'revisions', 'rvprop' => 'content', 'rvslots' => 'main', 'redirects' => '1', 'format' => 'json', 'formatversion' => '2', 'titles' => implode('|', $chunk)]);
		$json = json_decode((string)fetchUrl($url), true);
		$map = [];
		foreach (['normalized', 'redirects'] as $kind) {
			foreach ($json['query'][$kind] ?? [] as $n) {
				$map[$n['to']][] = $n['from'];
			}
		}
		foreach ($json['query']['pages'] ?? [] as $page) {
			$text = isset($page['missing']) ? null : ($page['revisions'][0]['slots']['main']['content'] ?? null);
			$names = [$page['title']];
			foreach ($map[$page['title']] ?? [] as $from) {
				$names[] = $from;
				foreach ($map[$from] ?? [] as $from2) {
					$names[] = $from2;
				}
			}
			foreach ($names as $name) {
				if (in_array($name, $chunk, true)) {
					$have[$name] = $text;
				}
			}
		}
		foreach ($chunk as $t) {
			if (!array_key_exists($t, $have)) {
				$have[$t] = null;
			}
		}
		saveJson($file, $have);
		fwrite(STDERR, "wiki: " . count($have) . " pages cached\n");
	}
	return $have;
}

function infobox(string $text, string $field): ?string
{
	return preg_match('/\|\s*' . preg_quote($field, '/') . '\s*=\s*([^\n|]*)/i', $text, $m) ? trim($m[1]) : null;
}

// TibiaWiki writes positions as 126.85 = 126*256 + 85
function wikiCoord(?string $v): ?int
{
	if ($v === null || !preg_match('/^(\d+)\.(\d+)$/', $v, $m)) {
		return null;
	}
	return (int)$m[1] * 256 + (int)$m[2];
}

// keywords a transcript answers: "Player: <word>" lines (TibiaWiki) or "<player>: word" (CipSoft logs)
function transcriptKeywords(string $text): array
{
	$keywords = [];
	foreach (preg_split('/\R/', $text) as $line) {
		// TibiaWiki: ''Player'': '''word'''<br>
		if (preg_match("/^\s*(?:'{2,3}|\*)*\s*(?:Player|You|\{\{Player\}\})\s*(?:'{2,3}|\*)*\s*:\s*(.+)$/i", $line, $m)) {
			$word = strtolower(trim(strip_tags(preg_replace('/\[\[(?:[^|\]]*\|)?([^\]]*)\]\]|\'\'\'?|\{\{[^}]*\}\}/', '$1', $m[1]))));
			$word = trim($word, " .!?\"'");
			if ($word !== '' && strlen($word) < 60) {
				$keywords[$word] = true;
			}
		}
	}
	return array_keys($keywords);
}

// 1. the silent NPCs
$npcs = [];
$section = '';
foreach (file("$dir/npc-empty.txt", FILE_IGNORE_NEW_LINES) as $line) {
	if (preg_match('/^== (.+) ==$/', $line, $m)) {
		$section = str_contains($m[1], 'own') ? 'own greeting' : 'default greeting';
		continue;
	}
	if ($section !== '' && preg_match('/^(.+) \[(\d+),(\d+),(\d+)\] \(([^,)]+)/', $line, $m)) {
		$npcs[] = ['name' => $m[1], 'pos' => [(int)$m[2], (int)$m[3], (int)$m[4]], 'file' => $m[5], 'greeting' => $section];
	}
}

// 2. TibiaWiki pages
$titles = [];
foreach ($npcs as $n) {
	foreach ([$n['name'], $n['name'] . ' (NPC)'] as $t) {
		$titles[] = $t;
		$titles[] = "$t/Transcripts";
	}
}
$wiki = wikiPages($titles);

// 3. CipSoft transcripts (s2ward/tibia): one tree listing (file names use "_" for spaces). The GitHub API allows 60
// calls an hour without a login; when it refuses, list the files with a blobless clone instead
// (git clone --filter=blob:none --no-checkout --depth 1 https://github.com/s2ward/tibia; git ls-tree -r --name-only
// HEAD data/npcs/text) and write n3-cache/s2ward-tree.json as { "lower-case name": [paths] }.
$treeFile = "$cache/s2ward-tree.json";
$tree = loadJson($treeFile);
if (!$tree) {
	$json = json_decode((string)fetchUrl('https://api.github.com/repos/s2ward/tibia/git/trees/main?recursive=1'), true);
	foreach ($json['tree'] ?? [] as $entry) {
		if (preg_match('#^data/npcs/text/([^/]+)/([^/]+)\.txt$#', $entry['path'], $m)) {
			$tree[strtolower(str_replace('_', ' ', $m[2]))][] = $entry['path'];
		}
	}
	saveJson($treeFile, $tree);
}
$cipsoftFile = "$cache/s2ward-texts.json";
$cipsoft = loadJson($cipsoftFile);

// 4. CipSoft's NPC list in the 15.11 client (map-*.dat, protobuf: field 1 areas, field 2 NPCs {1 name, 2 {x,y,z},
// 3 area id}), as tools/npc-audit/npc-presence.php reads it: is the NPC still in the game, and in which area
function varint(string $b, int &$i): int
{
	$r = 0;
	$s = 0;
	do {
		$c = ord($b[$i++]);
		$r |= ($c & 0x7f) << $s;
		$s += 7;
	} while ($c & 0x80);
	return $r;
}
function msg(string $b): array
{
	$i = 0;
	$n = strlen($b);
	$o = [];
	while ($i < $n) {
		$k = varint($b, $i);
		$f = $k >> 3;
		$w = $k & 7;
		if ($w == 0) {
			$v = varint($b, $i);
		} elseif ($w == 2) {
			$l = varint($b, $i);
			$v = substr($b, $i, $l);
			$i += $l;
		} elseif ($w == 5) {
			$v = unpack('V', substr($b, $i, 4))[1];
			$i += 4;
		} else {
			$i += 8;
			$v = 0;
		}
		$o[$f][] = $v;
	}
	return $o;
}
$client = [];
$repo = dirname(__DIR__, 2);
$mapFile = glob("$repo/client/assets/map-*.dat")[0] ?? null;
if ($mapFile) {
	$top = msg((string)file_get_contents($mapFile));
	$areas = [];
	foreach ($top[1] ?? [] as $a) {
		$m = msg($a);
		$areas[$m[1][0]] = $m[2][0] ?? '?';
	}
	foreach ($top[2] ?? [] as $e) {
		$m = msg($e);
		$p = msg($m[2][0]);
		$client[strtolower($m[1][0])][] = [$p[1][0] ?? 0, $p[2][0] ?? 0, $p[3][0] ?? 0, $areas[$m[3][0] ?? -1] ?? '?'];
	}
}

// 5. classify
$rows = [];
foreach ($npcs as $n) {
	$row = $n + ['page' => null, 'kind' => null, 'city' => null, 'status' => null, 'wikiPos' => null, 'far' => null, 'job' => null, 'wikiKeywords' => [], 'cipsoft' => [], 'cipsoftKeywords' => [], 'notes' => null, 'client' => null];
	// nearest place of that name in CipSoft's list
	foreach ($client[strtolower($n['name'])] ?? [] as $c) {
		$d = max(abs($c[0] - $n['pos'][0]), abs($c[1] - $n['pos'][1])) + ($c[2] === $n['pos'][2] ? 0 : 1000);
		if ($row['client'] === null || $d < $row['client']['distance']) {
			$row['client'] = ['pos' => [$c[0], $c[1], $c[2]], 'area' => $c[3], 'distance' => $d];
		}
	}
	foreach ([$n['name'] . ' (NPC)', $n['name']] as $t) {
		$text = $wiki[$t] ?? null;
		if ($text !== null && stripos($text, '{{Infobox NPC') !== false) {
			$row['page'] = $t;
			$row['kind'] = 'npc';
			$row['city'] = infobox($text, 'city');
			$row['status'] = infobox($text, 'status');
			$row['job'] = infobox($text, 'job');
			$x = wikiCoord(infobox($text, 'posx'));
			$y = wikiCoord(infobox($text, 'posy'));
			$z = infobox($text, 'posz');
			if ($x !== null && $y !== null) {
				$row['wikiPos'] = [$x, $y, (int)$z];
				$row['far'] = max(abs($x - $n['pos'][0]), abs($y - $n['pos'][1])) > 10 || (int)$z !== $n['pos'][2];
			}
			$row['notes'] = mb_substr(trim(preg_replace('/\s+/', ' ', infobox($text, 'notes') ?? '')), 0, 160);
			$tr = $wiki["$t/Transcripts"] ?? null;
			if ($tr !== null) {
				$row['wikiKeywords'] = transcriptKeywords($tr);
			}
			break;
		}
		if ($text !== null && $row['kind'] === null) {
			$row['kind'] = stripos($text, '{{Infobox Creature') !== false ? 'creature page' : (stripos($text, 'disambig') !== false ? 'disambiguation' : 'other page');
		}
	}
	foreach ($tree[strtolower($n['name'])] ?? [] as $path) {
		if (!array_key_exists($path, $cipsoft)) {
			$cipsoft[$path] = fetchUrl('https://raw.githubusercontent.com/s2ward/tibia/main/' . implode('/', array_map('rawurlencode', explode('/', $path))));
			saveJson($cipsoftFile, $cipsoft);
		}
		$row['cipsoft'][] = $path;
		$row['cipsoftKeywords'] = array_values(array_unique(array_merge($row['cipsoftKeywords'], transcriptKeywords((string)$cipsoft[$path]))));
	}
	$greetings = ['hi', 'hello', 'bye', 'farewell', 'hail', 'hail king', 'hail queen', 'greetings', 'salutations', 'good bye', 'goodbye'];
	$talk = array_values(array_diff(array_merge($row['wikiKeywords'], $row['cipsoftKeywords']), $greetings));
	$row['talkKeywords'] = $talk;
	$hasTranscript = $row['cipsoft'] || ($row['page'] && ($wiki[$row['page'] . '/Transcripts'] ?? null) !== null);
	if ($row['kind'] !== 'npc' && !$row['cipsoft']) {
		$row['class'] = 'CHECK';
		$row['reason'] = $row['kind'] === null ? 'no TibiaWiki NPC page' : $row['kind'];
	} elseif ($talk) {
		$row['class'] = 'TALKS';
		$row['reason'] = count($talk) . ' keywords' . ($row['cipsoft'] ? ' (CipSoft transcript)' : '');
	} elseif ($hasTranscript) {
		// answers the greeting (and maybe the farewell) with its own lines: only those to write
		$row['class'] = 'GREETS';
		$row['reason'] = 'transcript has only the greeting';
	} else {
		$row['class'] = 'SILENT';
		$row['reason'] = 'no transcript';
	}
	$rows[] = $row;
}
saveJson("$dir/n3-classify.json", array_combine(array_map(fn($r) => $r['name'] . ' ' . implode(',', $r['pos']), $rows), $rows));

// 6. report by city (TibiaWiki's city, else the client's area)
$byCity = [];
foreach ($rows as $r) {
	$byCity[$r['city'] ?: ($r['client']['area'] ?? '(no city)')][] = $r;
}
ksort($byCity);
$counts = ['TALKS' => 0, 'GREETS' => 0, 'SILENT' => 0, 'CHECK' => 0];
$out = [];
foreach ($byCity as $city => $list) {
	$c = ['TALKS' => 0, 'GREETS' => 0, 'SILENT' => 0, 'CHECK' => 0];
	foreach ($list as $r) {
		$c[$r['class']]++;
		$counts[$r['class']]++;
	}
	$out[] = sprintf("== %s: %d (talks %d, greets %d, silent %d, check %d) ==", $city, count($list), $c['TALKS'], $c['GREETS'], $c['SILENT'], $c['CHECK']);
	usort($list, fn($a, $b) => [$a['class'], $a['name']] <=> [$b['class'], $b['name']]);
	foreach ($list as $r) {
		$clientNote = $r['client'] === null ? ' NOT IN CLIENT' : ($r['client']['distance'] > 10 ? ' client at ' . implode(',', $r['client']['pos']) : '');
		$out[] = sprintf("%-6s %s [%s]%s%s%s - %s%s%s", $r['class'], $r['name'], implode(',', $r['pos']), $clientNote, $r['status'] && $r['status'] !== 'active' ? " ({$r['status']})" : '', $r['far'] ? ' FAR from wiki ' . implode(',', $r['wikiPos']) : '', $r['reason'], $r['job'] ? '; job: ' . $r['job'] : '', $r['notes'] ? '; notes: ' . $r['notes'] : '');
	}
	$out[] = '';
}
array_unshift($out, sprintf("Silent NPCs: %d (talk in real Tibia %d, only greet %d, silent %d, check by hand %d)\n", count($rows), $counts['TALKS'], $counts['GREETS'], $counts['SILENT'], $counts['CHECK']));
file_put_contents("$dir/n3-classify.txt", implode("\n", $out));
echo $out[0];
