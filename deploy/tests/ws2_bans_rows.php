<?php
// The website stability 2 chat (2026-10-21; cloud T4's improvement 5): the public Bans list makes no queries per row.
// bans.php asked each row's names one by one: the banned account's character (getPlayerNameByAccount(): the account,
// then its last-login character, two queries), its link (getPlayerLink(): a query), the banner's name
// (getPlayerNameById()) and link: about 5 queries a row, 100 for a page of 20. Runs the real page on a SQLite stand-in
// whose statements buffer their rows as MariaDB's do (rowCount() of a SELECT); MyAAC's helpers are stand-ins that query
// as MyAAC's do, so every query is counted. PHP CLI only (pdo_sqlite: tools-suite.ps1 passes -d extension=pdo_sqlite).
//   php -d extension=pdo_sqlite deploy/tests/ws2_bans_rows.php [bans.php]

require __DIR__ . '/cloud_t4_lib.php';

$page = cloud_t4_path(1, 'WS2_BANS', 'website/system/pages/bans.php');
define('MYAAC', true);
define('PLUGINS', cloud_t4_root() . '/website/plugins/');
define('BASE_URL', 'https://lunarisot.example/');

/** A statement whose rows are read at execute(), as MariaDB's buffered ones: rowCount() counts a SELECT's rows. */
final class Ws2BansStmt
{
	private array $rows = [];
	public function __construct(private PDOStatement $stmt)
	{
	}
	public function execute(array $args = []): bool
	{
		$ok = $this->stmt->execute($args);
		$this->rows = $this->stmt->fetchAll(PDO::FETCH_ASSOC);
		return $ok;
	}
	public function rowCount(): int
	{
		return count($this->rows);
	}
	public function fetchAll(int $mode = PDO::FETCH_ASSOC): array
	{
		return $this->rows;
	}
	public function fetch(): array|false
	{
		return array_shift($this->rows) ?? false;
	}
}
final class Ws2BansDb
{
	public int $count = 0;
	public CloudT4Db $pdo;
	public function __construct()
	{
		$this->pdo = new CloudT4Db();
	}
	public function prepare(string $q): Ws2BansStmt
	{
		$this->count++;
		return new Ws2BansStmt($this->pdo->prepare($q));
	}
	public function query(string $q): Ws2BansStmt
	{
		$st = $this->prepare($q);
		$st->execute();
		return $st;
	}
	public function hasTable(string $t): bool
	{
		return $this->pdo->hasTable($t);
	}
	public function hasColumn(string $t, string $c): bool
	{
		return $this->pdo->hasColumn($t, $c);
	}
}
$db = new Ws2BansDb();
$db->pdo->exec('CREATE TABLE `accounts` (`id` INTEGER PRIMARY KEY)');
$db->pdo->exec('CREATE TABLE `players` (`id` INTEGER PRIMARY KEY, `name` VARCHAR(255), `account_id` INT, `lastlogin` INT)');
$db->pdo->exec('CREATE TABLE `account_bans` (`account_id` INT, `reason` VARCHAR(255), `banned_at` INT, `expires_at` INT, `banned_by` INT)');
$db->pdo->exec("INSERT INTO `players` VALUES (1, 'Gamemaster Lua', 1, 100)");
for ($a = 2; $a <= 26; $a++) {
	$db->pdo->exec("INSERT INTO `accounts` VALUES ($a)");
	// two characters per account: the one logged in last is the one shown
	$db->pdo->exec("INSERT INTO `players` VALUES (" . ($a * 10) . ", 'Old Char " . chr(63 + $a) . "', $a, 100), (" . ($a * 10 + 1) . ", 'Main Char " . chr(63 + $a) . "', $a, 200)");
	$db->pdo->exec("INSERT INTO `account_bans` VALUES ($a, 'Botting', " . (1760000000 + $a) . ', 0, ' . ($a === 20 ? 0 : 1) . ')');
}
$db->pdo->exec("INSERT INTO `accounts` VALUES (27)"); // an account with no character left
$db->pdo->exec("INSERT INTO `account_bans` VALUES (27, 'Spam', 1760000100, 0, 1)");

// MyAAC's helpers as they query (system/functions.php)
function getPlayerNameByAccount($account): string
{
	global $db;
	if (!$db->query('SELECT `id` FROM `accounts` WHERE `id` = ' . (int)$account)->fetch()) {
		return '';
	}
	return (string)($db->query('SELECT `name` FROM `players` WHERE `account_id` = ' . (int)$account . ' ORDER BY `lastlogin` DESC LIMIT 1')->fetch()['name'] ?? '');
}
function getPlayerNameById($id): string
{
	global $db;
	return (string)($db->query('SELECT `name` FROM `players` WHERE `id` = ' . (int)$id)->fetch()['name'] ?? '');
}
function getPlayerLink($name, $generate = true): string
{
	global $db;
	$row = $db->query('SELECT `name` FROM `players` WHERE `name` = ' . $db->pdo->quote((string)$name))->fetch();
	if (!$row) {
		return '(error)';
	}
	return generateLink(BASE_URL . 'characters/' . urlencode($row['name']), $row['name']);
}
function getLink($page, $action = null): string
{
	return BASE_URL . $page;
}
function generateLink($url, $name, $blank = false): string
{
	return '<a href="' . $url . '">' . $name . '</a>';
}
function escapeHtml($s): string
{
	return htmlspecialchars((string)$s, ENT_QUOTES, 'UTF-8');
}
function setting(string $key)
{
	return ['core.bans_per_page' => 20][$key] ?? null;
}
$twig = new class {
	public array $vars = [];
	public function display(string $template, array $vars = []): void
	{
		$this->vars = $vars;
	}
};

$_GET = ['page' => '1'];
$db->count = 0;
ob_start();
(static function () use ($page, $db, $twig) {
	require $page;
})();
ob_end_clean();
$queries = $db->count;
$bans = array_values($twig->vars['bans'] ?? []);

// (three, and one getPlayerLink() for each of the two rows with no name, which keeps MyAAC's "(error)")
cloud_t4_check($queries <= 6, "a page of 20 bans runs at most 6 queries ($queries)");
cloud_t4_check(count($bans) === 20 && ($twig->vars['nextPage'] ?? false) === true, 'the page shows 20 bans and an older page (' . count($bans) . ')');
$expected = static fn(string $n): string => '<a href="' . BASE_URL . 'characters/' . urlencode($n) . '">' . $n . '</a>';
cloud_t4_check(($bans[0]['player'] ?? '') === '(error)', "an account with no character left shows MyAAC's (error), as before: " . ($bans[0]['player'] ?? ''));
cloud_t4_check(($bans[1]['player'] ?? '') === $expected('Main Char Y') && ($bans[1]['addedBy'] ?? '') === $expected('Gamemaster Lua'), "the account's last-login character and the banner, with MyAAC's links: " . ($bans[1]['player'] ?? '') . ' / ' . ($bans[1]['addedBy'] ?? ''));
$byNobody = array_values(array_filter($bans, static fn($b) => str_contains($b['player'], 'Main Char S')))[0] ?? [];
cloud_t4_check(($byNobody['addedBy'] ?? '') === '(error)', 'a ban by nobody (banned_by 0) shows (error), as before: ' . ($byNobody['addedBy'] ?? ''));

cloud_t4_done('ws2_bans_rows');
