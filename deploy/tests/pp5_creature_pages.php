<?php
// Creature pages (owner, 2026-10-01: Goshnar's Malice did not display properly; every creature must show the right
// data and picture, bosses animated). Opens the list and every creature's page on the local site and checks: no PHP
// error, the picture is there (animated, drawn from the client; item-shaped creatures as their object), the headline
// keeps the apostrophe, and spot values come from the game (Dragon: 1,000 health, 700 experience, speed 86, fire
// immune, 110% ice, gold 1-104; Goshnar's Malice: Archfoe boss; Feroxa has a page and loot).
//   tools\php\php.exe deploy\tests\pp5_creature_pages.php [http://127.0.0.1:8080]
declare(strict_types=1);

$base = rtrim($argv[1] ?? 'http://127.0.0.1:8080', '/');
$root = dirname(__DIR__, 2);
$pass = $fail = 0;
$check = function (bool $ok, string $what) use (&$pass, &$fail): void {
	$ok ? $pass++ : $fail++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . "\n";
};
$get = function (string $url): array {
	$h = curl_init($url);
	curl_setopt_array($h, [CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 30]);
	$body = (string)curl_exec($h);
	return [curl_getinfo($h, CURLINFO_HTTP_CODE), $body];
};
$errors = '/(Fatal error|Warning:|Notice:|Deprecated:|Uncaught )/';

[$code, $list] = $get("$base/monsters");
$check($code === 200 && !preg_match($errors, $list), 'the list opens without errors');
$cards = preg_match_all('/class="cr-card"/', $list);
$check($cards > 1000, "the list has $cards creature cards");
preg_match('/Bosses \(([\d,]+)\)/', $list, $b);
$check(isset($b[1]) && (int)str_replace(',', '', $b[1]) > 200, 'the boss filter counts ' . ($b[1] ?? '?') . ' bosses');

$lua = (string)file_get_contents("$root/server/config.lua");
preg_match('/^mysqlPass\s*=\s*"([^"]*)"/m', $lua, $m);
$db = new PDO('mysql:host=127.0.0.1;dbname=canary;charset=utf8mb4', 'canary', $m[1] ?? '');
$names = $db->query('SELECT name FROM myaac_monsters WHERE hide = 0 ORDER BY name')->fetchAll(PDO::FETCH_COLUMN);
$check(count($names) === $cards, 'the list shows every visible creature (' . count($names) . ')');

$bad = [];
$noPicture = [];
$animated = 0;
$mh = curl_multi_init();
foreach (array_chunk($names, 40) as $chunk) {
	$hs = [];
	foreach ($chunk as $n) {
		$h = curl_init("$base/monsters?name=" . urlencode($n));
		curl_setopt_array($h, [CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 30]);
		curl_multi_add_handle($mh, $h);
		$hs[$n] = $h;
	}
	do {
		curl_multi_exec($mh, $running);
		curl_multi_select($mh);
	} while ($running);
	foreach ($hs as $n => $h) {
		$body = (string)curl_multi_getcontent($h);
		if (curl_getinfo($h, CURLINFO_HTTP_CODE) !== 200 || !str_contains($body, 'Damage It Takes') || preg_match($errors, $body)) {
			$bad[] = $n;
		}
		if (!preg_match('/<div class="pic"><img src="([^"]+)"/', $body, $im) || str_contains($im[1], 'nophoto')) {
			$noPicture[] = $n;
		} elseif (str_contains($im[1], '/animated/')) {
			$animated++;
		}
		curl_multi_remove_handle($mh, $h);
	}
}
$check(!$bad, count($names) . ' creature pages open without errors' . ($bad ? ': ' . implode(', ', array_slice($bad, 0, 10)) : ''));
$check(!$noPicture, 'every creature has a picture' . ($noPicture ? ': ' . implode(', ', array_slice($noPicture, 0, 10)) : ''));
$check($animated > 1200, "$animated pictures are animated");

// every creature, hidden ones too (any can be the boosted creature or boss of the day), has a picture drawn from the
// client, item-shaped ones as their object (2026-10-02: today's boosted boss Brain Head had none). Only creatures the
// client draws as nothing (or lacks) get the site's fallback; a new creature without a picture fails here: run
// tools\php\php.exe tools\fetch-creature-images.php --animated
$invisible = ['Canopic Jar', 'Cosmic Energy Prism A', 'Cosmic Energy Prism B', 'Cosmic Energy Prism C', 'Cosmic Energy Prism D',
	'Demon Summoner', 'Electric Sparks', 'Greater Canopic Jar', 'Spyrat', 'Void'];
$withoutPicture = [];
foreach ($db->query('SELECT name, look FROM myaac_monsters ORDER BY name')->fetchAll(PDO::FETCH_ASSOC) as $r) {
	$look = json_decode((string)$r['look'], true) ?: [];
	$file = str_replace(' ', '', strtolower(trim((string)$r['name']))) . '.gif';
	if ($look && !is_file("$root/website/images/monsters/animated/$file") && !in_array($r['name'], $invisible, true)) {
		$withoutPicture[] = $r['name'];
	}
}
$check(!$withoutPicture, 'every creature (hidden ones too) has a picture drawn from the client' . ($withoutPicture ? ': ' . implode(', ', array_slice($withoutPicture, 0, 10)) . ' (run tools\fetch-creature-images.php --animated)' : ''));
[, $brain] = $get("$base/monsters?name=" . urlencode('Brain Head'));
$check(str_contains($brain, 'images/monsters/animated/brainhead.gif'), 'Brain Head (item-shaped): its animated picture');

[, $malice] = $get("$base/monsters?name=" . urlencode("Goshnar's Malice"));
$check(str_contains($malice, 'images/monsters/animated/goshnar%27smalice.gif'), "Goshnar's Malice: its animated picture (the apostrophe is encoded)");
$check(str_contains($malice, 'Archfoe Boss'), "Goshnar's Malice: Archfoe Boss");
// the theme draws page titles as text since Phase 5 (headline.php still draws pictures: checked below)
$check(str_contains($malice, '<h1 class="lx-box__title">Goshnar&#039;s Malice</h1>'), "Goshnar's Malice: the headline keeps its name");

[, $dragon] = $get("$base/monsters?name=Dragon");
foreach (['<b>1,000</b><span>Health' => 'health 1,000', '<b>700</b><span>Experience' => 'experience 700', '<b>86</b><span>Speed' => 'speed 86', '<b>Immune</b><span>Fire' => 'immune to fire', '<b>110%</b><span>Ice' => 'takes 110% ice', '1-104 Gold Coin' => 'gold 1-104'] as $needle => $what) {
	$check(str_contains($dragon, $needle), "Dragon: $what");
}

[$code, $feroxa] = $get("$base/monsters?name=Feroxa");
$check($code === 200 && str_contains($feroxa, 'Nemesis Boss') && preg_match('/(\d+) items, the most frequent first/', $feroxa, $f) && (int)$f[1] > 10, 'Feroxa: a page with its loot (' . ($f[1] ?? 0) . ' items)');

$headline = imagecreatefromstring((string)$get("$base/templates/tibiacom/headline.php?t=" . rawurlencode("Goshnar's Malice"))[1]);
$check($headline !== false, 'the headline picture draws a name with an apostrophe');

echo ($fail === 0 ? 'DONE' : 'FAILED') . " $pass passed, $fail failed\n";
exit($fail === 0 ? 0 : 1);
