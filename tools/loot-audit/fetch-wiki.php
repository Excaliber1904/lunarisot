<?php
// Downloads the TibiaWiki data the loot audit compares against (owner, 2026-10-01: "deep research on the loot drops
// for all monsters ... the loot type and quantity"). Read-only MediaWiki API calls, 50 pages per call, a pause between
// calls. Cached as JSON in <out dir>; a second run only fetches what is missing (delete the files to refresh).
//   tools\php\php.exe tools\loot-audit\fetch-wiki.php <out dir> [<repo>]
//     creatures.json   every page that uses Template:Infobox Creature: title => wikitext
//     lootstats.json   "Loot Statistics:<title>" for each creature: title => wikitext (absent = the wiki has none)
//     items.json       every item named in a creature's loot (and, with <repo>, in our monster files' loot):
//                      name => wikitext of its page (Infobox Object: itemid, stackable, droppedby)
//     item-titles.json every item page title by lower-case name (with <repo>)
declare(strict_types=1);

$out = $argv[1] ?? null;
if ($out === null) {
	fwrite(STDERR, "usage: php fetch-wiki.php <out dir>\n");
	exit(2);
}
@mkdir($out, 0777, true);
const API = 'https://tibia.fandom.com/api.php';
$ctx = stream_context_create(['http' => ['timeout' => 60, 'ignore_errors' => true, 'header' => "User-Agent: LunarisOT loot audit (TibiaOT; read-only, 50 pages per call)\r\n"]]);

function api(array $params): array
{
	global $ctx;
	$params += ['format' => 'json', 'formatversion' => '2'];
	$url = API . '?' . http_build_query($params);
	for ($try = 1; $try <= 4; $try++) {
		$body = @file_get_contents($url, false, $ctx);
		$json = $body !== false ? json_decode($body, true) : null;
		if (is_array($json) && !isset($json['error'])) {
			usleep(350000);
			return $json;
		}
		fwrite(STDERR, "retry $try: " . substr((string)$body, 0, 200) . "\n");
		sleep(3 * $try);
	}
	throw new RuntimeException("API failed: $url");
}

function load(string $file): array
{
	return is_file($file) ? (json_decode((string)file_get_contents($file), true) ?: []) : [];
}

function save(string $file, array $data): void
{
	ksort($data);
	file_put_contents($file, json_encode($data, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));
}

// pages => wikitext, 50 titles per call (missing pages are recorded as null)
function contents(array $titles, callable $progress): array
{
	$result = [];
	foreach (array_chunk($titles, 50) as $chunk) {
		$json = api(['action' => 'query', 'prop' => 'revisions', 'rvprop' => 'content', 'rvslots' => 'main', 'redirects' => '1', 'titles' => implode('|', $chunk)]);
		$map = [];
		foreach (['normalized', 'redirects'] as $kind) {
			foreach ($json['query'][$kind] ?? [] as $n) {
				$map[$n['to']][] = $n['from'];
			}
		}
		foreach ($json['query']['pages'] ?? [] as $page) {
			$text = isset($page['missing']) ? null : ($page['revisions'][0]['slots']['main']['content'] ?? null);
			// give the text back under every name it was asked for
			$names = [$page['title']];
			foreach ($map[$page['title']] ?? [] as $from) {
				$names[] = $from;
				foreach ($map[$from] ?? [] as $from2) {
					$names[] = $from2;
				}
			}
			foreach ($names as $name) {
				if (in_array($name, $chunk, true)) {
					$result[$name] = $text;
				}
			}
		}
		foreach ($chunk as $t) {
			$result[$t] ??= null;
		}
		$progress(count($result));
	}
	return $result;
}

// 1. creatures
$creaturesFile = "$out/creatures.json";
$creatures = load($creaturesFile);
if (!$creatures) {
	$titles = [];
	$continue = [];
	do {
		$json = api(['action' => 'query', 'list' => 'embeddedin', 'eititle' => 'Template:Infobox Creature', 'einamespace' => '0', 'eilimit' => '500'] + $continue);
		foreach ($json['query']['embeddedin'] as $p) {
			$titles[] = $p['title'];
		}
		$continue = isset($json['continue']['eicontinue']) ? ['eicontinue' => $json['continue']['eicontinue']] : [];
	} while ($continue);
	echo count($titles) . " pages use the creature infobox\n";
	$all = contents($titles, fn($n) => print("\r  creatures: $n"));
	echo "\n";
	foreach ($all as $title => $text) {
		if (is_string($text) && preg_match('/\{\{Infobox Creature/i', $text)) { // pages may start with a disambiguation note
			$creatures[$title] = $text;
		}
	}
	save($creaturesFile, $creatures);
}
echo count($creatures) . " creature pages\n";

// 2. loot statistics
$statsFile = "$out/lootstats.json";
$stats = load($statsFile);
$want = array_values(array_diff(array_map(fn($t) => "Loot Statistics:$t", array_keys($creatures)), array_keys($stats)));
if ($want) {
	$stats += contents($want, fn($n) => print("\r  loot statistics: $n / " . count($want)));
	echo "\n";
	save($statsFile, $stats);
}
echo count(array_filter($stats, 'is_string')) . " loot statistics pages\n";

// 3. items named in loot (infobox loot and statistics)
$names = [];
foreach ($creatures as $text) {
	if (preg_match_all('/\{\{Loot Item\|([^}]*)\}\}/i', $text, $m)) {
		foreach ($m[1] as $args) {
			foreach (explode('|', $args) as $a) {
				$a = trim($a);
				if ($a !== '' && !str_contains($a, '=') && !preg_match('/^[\d\-+?]+$/', $a) && !preg_match('/^(always|common|uncommon|semi-rare|rare|very rare)$/i', $a)) {
					$names[$a] = true;
					break;
				}
			}
		}
	}
}
foreach ($stats as $text) {
	if (is_string($text) && preg_match_all('/^\|([^|=\n]+?), times:/m', $text, $m)) {
		foreach ($m[1] as $n) {
			if (trim($n) !== 'Empty') {
				$names[trim($n)] = true;
			}
		}
	}
}
$itemsFile = "$out/items.json";
$items = load($itemsFile);
$want = array_values(array_diff(array_keys($names), array_keys($items)));
if ($want) {
	$items += contents($want, fn($n) => print("\r  items: $n / " . count($want)));
	echo "\n";
	save($itemsFile, $items);
}
echo count($items) . " item pages (" . count(array_filter($items, 'is_null')) . " missing)\n";

// 4. item pages for every item in our monster files' loot (optional <repo>): their "droppedby" lists protect drops
//    the creature's own page forgot (Arbaziloth's Inferniarch weapons). Titles come from the list of all item pages.
$repo = $argv[2] ?? null;
if ($repo !== null) {
	require __DIR__ . '/lib.php';
	$titlesFile = "$out/item-titles.json";
	$titles = load($titlesFile);
	if (!$titles) {
		$continue = [];
		do {
			$json = api(['action' => 'query', 'list' => 'embeddedin', 'eititle' => 'Template:Infobox Object', 'einamespace' => '0', 'eilimit' => '500'] + $continue);
			foreach ($json['query']['embeddedin'] as $p) {
				$titles[strtolower($p['title'])] = $p['title'];
			}
			$continue = isset($json['continue']['eicontinue']) ? ['eicontinue' => $json['continue']['eicontinue']] : [];
		} while ($continue);
		save($titlesFile, $titles);
	}
	echo count($titles) . " item page titles\n";
	$xmlItems = loadItemsXml("$repo/server/data/items/items.xml");
	$need = [];
	foreach (loadOurMonsters($repo) as $m) {
		foreach ($m['loot'] as $e) {
			$id = ourItemId($e, $xmlItems);
			$name = $id !== null ? ($xmlItems['byId'][$id]['name'] ?? null) : $e['name'];
			$title = $name !== null ? ($titles[strtolower($name)] ?? null) : null;
			if ($title !== null && !array_key_exists($title, $items)) {
				$need[$title] = true;
			}
		}
	}
	if ($need) {
		$items += contents(array_keys($need), fn($n) => print("\r  our loot items: $n / " . count($need)));
		echo "\n";
		save($itemsFile, $items);
	}
	echo count($items) . " item pages after our loot items\n";
}