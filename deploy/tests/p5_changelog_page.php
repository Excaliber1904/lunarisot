<?php
// The player changelog (website chat 2, Part 3; owner D-W20, 2026-10-03: "as pictured", the landing's pillar points at it
// from now on; D51: in the menu from the launch). Our entries (setup/changelog-entries.php): each one added once by its
// key and shown as "[Area] text" filed under its area, one short line in plain words, a known area, kind and place,
// a date not in the future, and its sources kept for us (every commit hash exists in git, a test named). The page:
// newest first, 30 a page, chips with each area's real count, a filter that shows only that area and keeps it while
// paging, no tag shown as text. The landing's "What We Changed" opens it; the menu shows it only from the launch.
// Reads only. Needs the website (http://127.0.0.1:8080).
//   tools\php\php.exe deploy\tests\p5_changelog_page.php
const SITE = 'http://127.0.0.1:8080';
$root = dirname(__DIR__, 2);

$failed = 0;
$passed = 0;
function check(bool $ok, string $what): bool
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
	return $ok;
}
function get(string $url): array
{
	$ch = curl_init($url);
	curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_FOLLOWLOCATION => true, CURLOPT_TIMEOUT => 60]);
	$body = (string)curl_exec($ch);
	$status = (int)curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
	curl_close($ch);
	return [$status, $body];
}
function plain(string $html): string
{
	return trim((string)preg_replace('/\s+/', ' ', html_entity_decode(strip_tags($html), ENT_QUOTES)));
}
function db(): PDO
{
	static $pdo;
	if ($pdo === null) {
		preg_match('/^mysqlPass\s*=\s*"([^"]*)"/m', (string)file_get_contents(dirname(__DIR__, 2) . '/server/config.lua'), $m);
		$pdo = new PDO('mysql:host=127.0.0.1;dbname=canary;charset=utf8mb4', 'canary', $m[1] ?? '', [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);
	}
	return $pdo;
}
/** The rows of a Changelog page: [area, kind, date (Y-m-d), text]. */
function rows(string $html): array
{
	preg_match_all('~<li class="lx-change[^"]*">(.*?)</li>~s', $html, $li);
	$rows = [];
	foreach ($li[1] as $row) {
		preg_match('~<span class="lx-change__where">([^<]*)</span>~', $row, $w);
		preg_match('~lx-change__kind--([a-z]+)~', $row, $k);
		preg_match('~<time class="lx-change__date" datetime="([^"]+)"~', $row, $d);
		preg_match('~<p class="lx-change__text">(.*?)</p>~s', $row, $t);
		$rows[] = [html_entity_decode($w[1] ?? '', ENT_QUOTES), $k[1] ?? '', isset($d[1]) ? substr($d[1], 0, 10) : '', plain($t[1] ?? '')];
	}
	return $rows;
}

$entries = require "$root/setup/changelog-entries.php";
$areasSrc = (string)file_get_contents("$root/website/plugins/lunaris-site/lib/Changelog.php");
preg_match('~AREAS = \[(.*?)\];~s', $areasSrc, $am);
preg_match_all("~'([^']+)' => (\d+)~", $am[1] ?? '', $an);
$areas = $an[1];
check(count($areas) === 12, 'twelve areas, each with an item sprite: ' . implode(', ', $areas));

// --- the entries (setup/changelog-entries.php) ----------------------------------------------------------------------------
$bad = [];
$hashes = [];
foreach ($entries as $key => $e) {
	$why = [];
	if (!preg_match('/^[a-z0-9]+(-[a-z0-9]+)*$/', (string)$key)) { $why[] = 'key'; }
	if (!in_array($e['area'] ?? '', $areas, true)) { $why[] = 'area'; }
	if (!in_array($e['type'] ?? '', ['added', 'changed', 'fixed', 'removed'], true)) { $why[] = 'type'; }
	if (!in_array($e['where'] ?? '', ['server', 'website'], true)) { $why[] = 'where'; }
	if (!preg_match('/^\d{4}-\d{2}-\d{2}$/', $e['date'] ?? '') || strtotime($e['date']) > time()) { $why[] = 'date'; }
	$len = mb_strlen($e['text'] ?? '');
	if ($len < 30 || $len > 160) { $why[] = "length $len"; }
	if (preg_match('/\b(Lua|datapack|storage|KV|C\+\+|\.lua|\.php|TibiaOT|Lunara|D\d{1,2}\b|D-W\d+|commit)\b|the official client/i', $e['text'] ?? '')) { $why[] = 'engine or stale words'; }
	if (trim((string)($e['test'] ?? '')) === '') { $why[] = 'no test'; }
	$commits = array_filter(array_map('trim', explode(',', (string)($e['commit'] ?? ''))));
	if (!$commits) { $why[] = 'no commit'; }
	foreach ($commits as $c) {
		$hashes[$c][] = $key;
	}
	if ($why) {
		$bad[] = "$key (" . implode(', ', $why) . ')';
	}
}
check(count($entries) >= 50 && !$bad, count($entries) . ' entries, each one plain line (30-160 letters) with a known area, kind, place, a past date, a test and a commit' . ($bad ? ': ' . implode('; ', array_slice($bad, 0, 5)) : ''));
// every commit named exists in git (git cat-file --batch-check)
$git = "$root/tools/git/cmd/git.exe";
$proc = proc_open([$git, '-C', $root, 'cat-file', '--batch-check'], [0 => ['pipe', 'r'], 1 => ['pipe', 'w'], 2 => ['pipe', 'w']], $pipes);
$missing = [];
if (is_resource($proc)) {
	fwrite($pipes[0], implode("\n", array_map(static fn($h) => $h . '^{commit}', array_keys($hashes))) . "\n");
	fclose($pipes[0]);
	$out = stream_get_contents($pipes[1]);
	fclose($pipes[1]);
	fclose($pipes[2]);
	proc_close($proc);
	foreach (preg_split('/\R/', trim((string)$out)) as $i => $line) {
		if (str_ends_with($line, 'missing')) {
			$missing[] = array_keys($hashes)[$i];
		}
	}
}
check(isset($out) && !$missing, 'every commit the entries name exists in git (' . count($hashes) . ')' . ($missing ? ': missing ' . implode(', ', $missing) : ''));

// --- added once each, as "[Area] text" ------------------------------------------------------------------------------------
$seeded = db()->query("SELECT seed_key, row_id FROM myaac_lunaris_seed WHERE kind = 'changelog'")->fetchAll(PDO::FETCH_KEY_PAIR);
check(!array_diff(array_keys($entries), array_keys($seeded)), 'every entry was added once, remembered by its key (' . count($seeded) . ')');
$stmt = db()->prepare('SELECT body, type, `where` FROM myaac_changelog WHERE id = ?');
$wrong = [];
foreach ($entries as $key => $e) {
	if (!isset($seeded[$key])) {
		continue;
	}
	$stmt->execute([$seeded[$key]]);
	$row = $stmt->fetch();
	// a row the owner deleted or edited later is theirs: only a row that still starts with our tag is compared
	if ($row && str_starts_with((string)$row['body'], '[' . $e['area'] . '] ') && $row['body'] !== '[' . $e['area'] . '] ' . $e['text']) {
		$wrong[] = $key;
	}
	if ($row && ((int)$row['type'] !== ['added' => 1, 'removed' => 2, 'changed' => 3, 'fixed' => 4][$e['type']] || (int)$row['where'] !== ($e['where'] === 'website' ? 2 : 1))) {
		$wrong[] = "$key (kind/place)";
	}
}
check(!$wrong, 'each row is "[Area] text" with its kind and place' . ($wrong ? ': ' . implode(', ', $wrong) : ''));
check((int)db()->query("SELECT hide FROM myaac_changelog WHERE body = 'MyAAC installed. (:'")->fetchColumn() === 1 || (int)db()->query("SELECT COUNT(*) FROM myaac_changelog WHERE body = 'MyAAC installed. (:'")->fetchColumn() === 0, "MyAAC's own first row stays hidden");

// --- the page ---------------------------------------------------------------------------------------------------------
[$status, $html] = get(SITE . '/change-log');
check($status === 200 && !preg_match('/Fatal error|Warning:|Notice:|Deprecated:|Uncaught/', $html) && str_contains($html, '<h1 class="lx-box__title">Changelog</h1>'), "GET /change-log: $status, the title band says Changelog");
check(str_contains(plain($html), 'What we fixed and added, newest first.'), 'one line says what the page is');
$public = (int)db()->query('SELECT COUNT(*) FROM myaac_changelog WHERE hide = 0')->fetchColumn();
preg_match('~<a href="[^"]*/change-log"[^>]*>All <span class="lx-changes__count">(\d+)</span>~', $html, $all);
check(($all[1] ?? '') === (string)$public, "the All chip counts every shown row ($public)");
$counts = [];
foreach (db()->query('SELECT body FROM myaac_changelog WHERE hide = 0')->fetchAll(PDO::FETCH_COLUMN) as $body) {
	if (preg_match('/^\[([^\]]+)\]/', (string)$body, $m) && in_array($m[1], $areas, true)) {
		$counts[$m[1]] = ($counts[$m[1]] ?? 0) + 1;
	}
}
preg_match_all('~<a href="[^"]*/change-log\?area=([a-z0-9-]+)"[^>]*><img class="lx-sprite" src="images/items/(\d+)\.png"[^>]*/>([^<]+) <span class="lx-changes__count">(\d+)</span>~', $html, $chips, PREG_SET_ORDER);
$ok = count($chips) === count($counts);
foreach ($chips as [, $chipKey, $icon, $name, $count]) {
	$name = html_entity_decode(trim($name), ENT_QUOTES);
	$ok = $ok && (int)$count === ($counts[$name] ?? -1) && $an[2][array_search($name, $areas, true)] === $icon;
}
check($ok && count($chips) >= 8, count($chips) . ' area chips, each with its icon and its real count');
$rows = rows($html);
$dates = array_column($rows, 2);
$sorted = $dates;
rsort($sorted);
check(count($rows) === min(30, $public) && $dates === $sorted, 'newest first, 30 a page (' . count($rows) . ' on the first page)');
check(!preg_match('~<p class="lx-change__text">\s*\[~', $html) && count(array_filter($rows, static fn($r) => in_array($r[0], $areas, true))) === count($rows), 'each row shows its area, never the [tag] in the text');
check(!array_filter($rows, static fn($r) => !in_array($r[1], ['added', 'changed', 'fixed', 'removed'], true)), 'each row has its kind (Added, Changed, Fixed, Removed)');
// the filter, and paging that keeps it
[$qs, $quests] = get(SITE . '/change-log?area=quests');
$questRows = rows($quests);
check($qs === 200 && $questRows && !array_filter($questRows, static fn($r) => $r[0] !== 'Quests') && count($questRows) === min(30, $counts['Quests'] ?? 0)
	&& str_contains($quests, 'class="is-on" aria-current="page"><img class="lx-sprite" src="images/items/2815.png"'), 'the Quests chip shows only Quests (' . count($questRows) . ') and is marked as chosen');
[, $older] = get(SITE . '/changelog/1');
check($public <= 30 || (count(rows($older)) === min(30, $public - 30) && str_contains($html, '/changelog/1">Older')), 'the next page holds the rest (' . count(rows($older)) . ')');
[, $odd] = get(SITE . '/change-log?area=nothing');
check(count(rows($odd)) === count($rows), 'an unknown area shows everything');
[, $filteredPaged] = get(SITE . '/changelog/0?area=quests');
check(!array_filter(rows($filteredPaged), static fn($r) => $r[0] !== 'Quests'), 'paging keeps the area (/changelog/0?area=quests)');

// --- the landing's pillar, the menu ---------------------------------------------------------------------------------------
[, $home] = get(SITE . '/');
check(preg_match('~<a class="land-pillar__proof" href="[^"]*/change-log">What We Changed (&rsaquo;|›)</a>~u', $home) === 1 && str_contains(plain($home), 'Every fix is listed.'), 'the landing\'s "What We Changed" opens the Changelog (D-W20)');
$ini = (string)file_get_contents("$root/website/templates/tibiacom/config.ini");
$launch = preg_match('/^launch_utc\s*=\s*"([^"]+)"/m', $ini, $lm) ? strtotime($lm[1]) : 0;
$inMenu = str_contains($home, 'id="submenu_change-log"');
check(time() < $launch ? !$inMenu : $inMenu, time() < $launch ? 'the menu has no Changelog before the launch (D51)' : 'the menu has the Changelog since the launch (D51)');

echo "$passed passed, $failed failed\n";
exit($failed ? 1 : 0);
