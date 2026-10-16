<?php
// The quality backlog chat (2026-10-15, part E1; the quality review's (13)): the Spells page reads its vocation with
// type checks. Requests with an unknown name, an unknown id, an array and nothing leave no new warning in the website's
// log (the PHP server's error output) and show every spell; a real vocation still filters. Needs the
// website on http://127.0.0.1:8080 (read only).
//   tools\php\php.exe deploy\tests\qb_spells_page.php
declare(strict_types=1);
$root = dirname(__DIR__, 2);
$base = getenv('TIBIAOT_WEBSITE') ?: 'http://127.0.0.1:8080';
// (the PHP server's error output, logs\website-<its start>.log since start-all keeps each start's log; the newest)
$logs = array_filter(glob("$root/logs/website-*.log") ?: [], fn($l) => !str_contains($l, '.out.'));
usort($logs, fn($a, $b) => filemtime($b) <=> filemtime($a));
$log = $logs[0] ?? "$root/logs/website.log";
$failed = 0;
function check(bool $ok, string $what): void
{
	global $failed;
	if (!$ok) {
		$failed++;
	}
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
}
function fetch(string $url): array
{
	$ctx = stream_context_create(['http' => ['timeout' => 30, 'ignore_errors' => true]]);
	$body = @file_get_contents($url, false, $ctx);
	$status = 0;
	foreach ($http_response_header ?? [] as $h) {
		if (preg_match('#^HTTP/\S+ (\d+)#', $h, $m)) {
			$status = (int)$m[1];
		}
	}
	return [$status, (string)$body];
}

clearstatcache();
$before = is_file($log) ? filesize($log) : 0;
$cases = [
	'unknown name' => '/?subtopic=spells&vocation=Nonsense',
	'unknown id' => '/?subtopic=spells&vocation_id=99',
	'an array' => '/?subtopic=spells&vocation_id[]=1',
	'a name as an array' => '/?subtopic=spells&vocation[]=Knight',
	'no vocation' => '/?subtopic=spells',
];
$all = null;
foreach ($cases as $what => $path) {
	[$status, $body] = fetch($base . $path);
	$rows = substr_count($body, '<tr');
	$all ??= $rows;
	check($status === 200 && $rows > 20 && $rows === $all, "[warning] $what: the page answers with every spell ($status, $rows rows)");
}
[$status, $knight] = fetch($base . '/?subtopic=spells&vocation=Knight');
[$status2, $knightById] = fetch($base . '/?subtopic=spells&vocation_id=4');
$k1 = substr_count($knight, '<tr');
$k2 = substr_count($knightById, '<tr');
check($status === 200 && $status2 === 200 && $k1 > 5 && $k1 < $all && $k1 === $k2, "a real vocation still filters, by name and by id ($k1 and $k2 rows of $all)");

sleep(1);
clearstatcache();
$new = is_file($log) ? (string)file_get_contents($log, false, null, $before) : '';
$warnings = array_values(array_filter(explode("\n", $new), fn($l) => stripos($l, 'spells.php') !== false));
check($warnings === [], '[warning] no new line about spells.php in the website\'s log (' . count($warnings) . ($warnings ? ': ' . substr($warnings[0], 0, 200) : '') . ')');

echo PHP_EOL . ($failed === 0 ? 'VERDICT PASS' : "VERDICT FAIL ($failed)") . PHP_EOL;
exit($failed === 0 ? 0 : 1);
