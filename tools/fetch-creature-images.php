<?php
// Hosts the website's creature pictures ourselves (owner-approved, 2026-09-30): for every creature on the site
// (myaac_monsters, visible) without a picture in website/images/monsters, downloads the same picture the site shows
// today from MyAAC's default renderers (outfit-images.ots.me for creatures, the item image service for item-shaped ones)
// and saves it as <name without spaces>.gif. Pages then load them from our own server: faster, and nothing breaks if the
// service is down. Re-run after a Canary update adds creatures; existing pictures are never replaced.
//   tools\php\php.exe tools\fetch-creature-images.php [--dry-run] [--limit=N]
//   tools\php\php.exe tools\fetch-creature-images.php --animated   (animated pictures drawn from the game client)
$root = dirname(__DIR__);
$dry = in_array('--dry-run', $argv, true);
$limit = null;
foreach ($argv as $arg) {
	if (preg_match('/^--limit=(\d+)$/', $arg, $m)) {
		$limit = (int)$m[1];
	}
}
const OUTFIT_URL = 'https://outfit-images.ots.me/latest/outfit.php';
const ITEM_URL_DEFAULT = 'https://item-images.ots.me/latest_otbr/';

$lua = (string)file_get_contents($root . '/server/config.lua');
$animated = in_array('--animated', $argv, true);
preg_match('/^mysqlPass\s*=\s*"([^"]*)"/m', $lua, $m);
$db = new PDO('mysql:host=127.0.0.1;dbname=canary;charset=utf8mb4', 'canary', $m[1] ?? '', [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$itemUrl = (string)($db->query("SELECT value FROM myaac_settings WHERE name = 'core.item_images_url'")->fetchColumn() ?: ITEM_URL_DEFAULT);
$dir = $root . '/website/images/monsters/';
$log = $root . '/logs/creature-images-' . date('Ymd-His') . '.txt';

// --animated: an animated picture of every creature drawn from the game client itself (tools/creatureimages; owner,
// 2026-10-01: animated pictures for the bosses; the outfit service only gives a still frame). Written to
// website/images/monsters/animated/, always redrawn (it costs no downloads). The pages use it when it exists.
if ($animated) {
	$jobs = [];
	// every creature, also those hidden from the creature list (any of them can be the boosted creature or boss of the
	// day, 2026-10-02: Brain Head had no picture); an item-shaped creature (look "typeEx") is drawn as its object
	foreach ($db->query('SELECT name, look FROM myaac_monsters ORDER BY name')->fetchAll(PDO::FETCH_ASSOC) as $monster) {
		$look = json_decode((string)$monster['look'], true) ?: [];
		$file = str_replace(' ', '', strtolower(trim((string)$monster['name']))) . '.gif';
		if (!empty($look['type'])) {
			$jobs[] = ['file' => $file, 'type' => (int)$look['type'],
				'head' => (int)($look['head'] ?? 0), 'body' => (int)($look['body'] ?? 0), 'legs' => (int)($look['legs'] ?? 0),
				'feet' => (int)($look['feet'] ?? 0), 'addons' => (int)($look['addons'] ?? 0)];
		} elseif (!empty($look['typeEx'])) {
			$jobs[] = ['file' => $file, 'type' => 0, 'item' => (int)$look['typeEx']];
		}
	}
	$jobsFile = $root . '/logs/creature-images-animated-jobs.json';
	file_put_contents($jobsFile, json_encode($jobs));
	$exe = $root . '/tools/creatureimages/creatureimages' . (PHP_OS_FAMILY === 'Windows' ? '.exe' : '');
	if ($dry) {
		echo count($jobs) . " creatures would be drawn by $exe\n";
		exit(0);
	}
	passthru(escapeshellarg($exe) . ' ' . escapeshellarg($root . '/client/assets') . ' ' . escapeshellarg($jobsFile) . ' ' . escapeshellarg($dir . 'animated'), $code);
	exit($code);
}

$ctx = stream_context_create(['http' => ['timeout' => 20, 'ignore_errors' => true, 'header' => "User-Agent: LunarisOT creature image cache\r\n"]]);
$done = $skipped = $failed = $bytes = 0;
$lines = [];
foreach ($db->query('SELECT name, look FROM myaac_monsters WHERE hide = 0 ORDER BY name')->fetchAll(PDO::FETCH_ASSOC) as $monster) {
	$name = trim((string)$monster['name']);
	$file = str_replace(' ', '', strtolower($name)) . '.gif';
	if ($name === '' || is_file($dir . strtolower($name) . '.gif') || is_file($dir . $file)) {
		$skipped++;
		continue;
	}
	$look = json_decode((string)$monster['look'], true) ?: [];
	if (!empty($look['typeEx'])) {
		// item-shaped (a tower, a prism): the pages show our own item sprite (images/items), nothing to fetch
		$skipped++;
		continue;
	} elseif (!empty($look['type'])) {
		$url = OUTFIT_URL . '?id=' . (int)$look['type'] . '&addons=' . (int)($look['addons'] ?? 0) . '&head=' . (int)($look['head'] ?? 0) . '&body=' . (int)($look['body'] ?? 0) . '&legs=' . (int)($look['legs'] ?? 0) . '&feet=' . (int)($look['feet'] ?? 0);
	} else {
		$lines[] = "no look      $name";
		$failed++;
		continue;
	}
	if ($limit !== null && $done + $failed >= $limit) {
		break;
	}
	if ($dry) {
		$lines[] = "would fetch  $name  $url";
		$done++;
		continue;
	}
	$body = @file_get_contents($url, false, $ctx);
	$status = $http_response_header[0] ?? 'no answer';
	if ($body === false || !str_contains($status, '200') || strncmp($body, 'GIF8', 4) !== 0 || strlen($body) < 60) {
		$lines[] = "FAILED       $name  $url  ($status, " . strlen((string)$body) . ' bytes)';
		$failed++;
	} else {
		file_put_contents($dir . $file, $body);
		$lines[] = sprintf('saved        %-40s %6d bytes  %s', $file, strlen($body), $url);
		$done++;
		$bytes += strlen($body);
	}
	usleep(150000); // polite: at most about 6 requests a second
}
$summary = sprintf('%s: %d saved (%.1f KB), %d already had a picture, %d failed', $dry ? 'Dry run' : 'Done', $done, $bytes / 1024, $skipped, $failed);
file_put_contents($log, implode("\n", $lines) . "\n" . $summary . "\n");
echo $summary . "\nLog: $log\n";
exit($failed > 0 ? 1 : 0);
