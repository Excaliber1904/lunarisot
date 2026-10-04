<?php
// Phase 5 security pass: the public Bans list (MyAAC's system/pages/bans.php) never shows a payment lock (a chargeback,
// or since 2026-10-04 a refund of Lunari already spent; with either wording; a player's payments are private; plugins/lunaris-payments, Payments::LOCK_REASON) and calls a permanent ban
// (Canary's expires_at 0) "Never". Writes two rows into the game's account_bans for the test accounts @bot7 and @bot8
// (offline, without bans of their own) and deletes exactly those rows again, also when a check fails. Run it only
// while no other chat uses the game's tables. Needs the website (http://127.0.0.1:8080) and the database.
//   tools\php\php.exe deploy\tests\p5_bans_page.php
$root = dirname(__DIR__, 2);
const LOCK_REASON = 'Payment reversed or refunded. Contact support on the website.';
const LOCK_REASON_OLD = 'Payment reversed (chargeback). Contact support on the website.'; // locks made before 2026-10-04
const RULE_REASON = 'p5_bans_page: a rule ban (test row)';

$failed = 0;
function check(bool $ok, string $text): void
{
	global $failed;
	echo ($ok ? 'PASS ' : 'FAIL ') . $text . "\n";
	if (!$ok) {
		$failed++;
	}
}

$lua = (string)file_get_contents($root . '/server/config.lua');
$get = fn(string $k): string => preg_match('/^\s*' . $k . '\s*=\s*"([^"]*)"/m', $lua, $m) ? $m[1] : '';
$db = new PDO('mysql:host=127.0.0.1;dbname=' . ($get('mysqlDatabase') ?: 'canary') . ';charset=utf8mb4', $get('mysqlUser') ?: 'canary', $get('mysqlPass'), [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);

// the plugin's lock reason is the one this test (and the page) hides
$payments = (string)file_get_contents($root . '/website/plugins/lunaris-payments/lib/Payments.php');
check(str_contains($payments, "public const LOCK_REASON = '" . LOCK_REASON . "';") && str_contains($payments, "public const LOCK_REASON_OLD = '" . LOCK_REASON_OLD . "';"),
	'the payments plugin locks with the reason this test uses (and knows the old one)');

$accounts = [];
foreach (['@bot7', '@bot8'] as $email) {
	$stmt = $db->prepare('SELECT a.id, (SELECT p.name FROM players p WHERE p.account_id = a.id ORDER BY p.id LIMIT 1) AS name,
		(SELECT COUNT(*) FROM players p JOIN players_online o ON o.player_id = p.id WHERE p.account_id = a.id) AS online,
		(SELECT COUNT(*) FROM account_bans b WHERE b.account_id = a.id) AS bans FROM accounts a WHERE a.email = ?');
	$stmt->execute([$email]);
	$accounts[$email] = $stmt->fetch(PDO::FETCH_ASSOC) ?: null;
}
$ready = $accounts['@bot7'] && $accounts['@bot8'] && $accounts['@bot7']['name'] && $accounts['@bot8']['name']
	&& !$accounts['@bot7']['online'] && !$accounts['@bot8']['online'] && !$accounts['@bot7']['bans'] && !$accounts['@bot8']['bans'];
check($ready, 'test accounts @bot7 and @bot8 exist, are offline and have no ban of their own');
if (!$ready) {
	echo "Not run: nothing was written.\n";
	exit(1);
}
$godId = (int)$db->query("SELECT id FROM players WHERE group_id >= 5 ORDER BY group_id DESC, id LIMIT 1")->fetchColumn();
$locked = (int)$accounts['@bot7']['id'];
$banned = (int)$accounts['@bot8']['id'];

$insert = $db->prepare('INSERT INTO account_bans (account_id, reason, banned_at, expires_at, banned_by) VALUES (?, ?, ?, 0, ?)');
try {
	$insert->execute([$locked, LOCK_REASON, time(), $godId]);
	$insert->execute([$banned, RULE_REASON, time(), $godId]);

	$ctx = stream_context_create(['http' => ['timeout' => 60, 'ignore_errors' => true]]);
	$html = (string)@file_get_contents('http://127.0.0.1:8080/bans', false, $ctx);
	$status = $http_response_header[0] ?? 'no answer';
	check(str_contains($status, '200'), "GET /bans: $status");
	$name = fn(string $n): string => htmlspecialchars($n, ENT_QUOTES);
	check(str_contains($html, RULE_REASON) && str_contains($html, '>' . $name($accounts['@bot8']['name']) . '<'), 'a rule ban is listed with its character and reason');
	check((bool)preg_match('#<td>\s*Never\s*</td>#', $html) && !str_contains($html, '1969') && !str_contains($html, '1970'), "a permanent ban (expires_at 0) expires \"Never\", not in 1969");
	check(!str_contains($html, 'Payment reversed') && !str_contains($html, '>' . $name($accounts['@bot7']['name']) . '<'), 'a payment lock is not on the public list (neither the reason nor the character)');
	// a lock made with the old wording (before 2026-10-04) stays private too
	$db->prepare('UPDATE account_bans SET reason = ? WHERE account_id = ? AND reason = ?')->execute([LOCK_REASON_OLD, $locked, LOCK_REASON]);
	$html = (string)@file_get_contents('http://127.0.0.1:8080/bans', false, $ctx);
	check(!str_contains($html, 'Payment reversed') && !str_contains($html, '>' . $name($accounts['@bot7']['name']) . '<') && str_contains($html, RULE_REASON), 'a lock with the old wording is not listed either');
} finally {
	$delete = $db->prepare('DELETE FROM account_bans WHERE account_id = ? AND reason = ?');
	$delete->execute([$locked, LOCK_REASON]);
	$delete->execute([$locked, LOCK_REASON_OLD]);
	$delete->execute([$banned, RULE_REASON]);
	$left = $db->prepare('SELECT COUNT(*) FROM account_bans WHERE account_id IN (?, ?)');
	$left->execute([$locked, $banned]);
	check((int)$left->fetchColumn() === 0, 'the two test rows are deleted again');
}

echo $failed ? "$failed check(s) failed\n" : "The public Bans list keeps payment locks private\n";
exit($failed ? 1 : 0);
