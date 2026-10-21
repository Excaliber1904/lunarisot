<?php
// Cloud T4-06 (2026-10-17): the public Bans list answers any page number. bans.php took any numeric ?page= (also
// /bans/<n>): "1.01" made `OFFSET 0.2`, "1e18" or 9223372036854775807 an offset like 1.8E+20, which MariaDB refuses
// (a syntax error), and the visitor got a blank 500 (no exception page in production). Runs the real page with the PHP
// CLI on the SQLite stand-in (which refuses a non-integer OFFSET too): no server.
//   php deploy/tests/cloud_t4_bans_page.php [bans.php to test]
//   (or CLOUD_T4_BANS=<path>); base: git show 1ce50bcf:website/system/pages/bans.php

require __DIR__ . '/cloud_t4_lib.php';

$page = cloud_t4_path(1, 'CLOUD_T4_BANS', 'website/system/pages/bans.php');
define('MYAAC', true);
define('PLUGINS', cloud_t4_root() . '/website/plugins/');

final class CloudT4MyaacDb extends CloudT4Db
{
	/** @var list<string> */
	public array $sql = [];

	public function prepare(string $query, array $options = []): PDOStatement|false
	{
		$this->sql[] = $query;
		return parent::prepare($query, $options);
	}
}
function setting(string $key)
{
	return ['core.bans_per_page' => 20, 'core.account_country' => false][$key] ?? null;
}
$twig = new class {
	public array $shown = [];
	public function display(string $template, array $vars = []): void
	{
		$this->shown[] = [$template, $vars];
	}
};
$db = new CloudT4MyaacDb();
$db->exec('CREATE TABLE `account_bans` (`account_id` INT, `reason` VARCHAR(255), `banned_at` INT, `expires_at` INT, `banned_by` INT)');

$view = static function (string $pageNumber) use ($page, $db, $twig): string {
	$_GET = ['page' => $pageNumber];
	$db->sql = [];
	ob_start();
	try {
		(static function () use ($page, $db, $twig) {
			require $page;
		})();
		$out = (string)ob_get_clean();
		$limit = preg_grep('/LIMIT/', $db->sql);
		return 'ok' . ($limit ? ' (' . preg_replace('/^.*(LIMIT .*)$/s', '$1', end($limit)) . ')' : '') . ': ' . trim(strip_tags($out));
	} catch (Throwable $e) {
		ob_end_clean();
		return 'error: ' . $e->getMessage();
	}
};

foreach (['1', '2', '1.01', '2.5', '1e18', '9223372036854775807', '99999999999999999999', '-3', '0'] as $n) {
	$r = $view($n);
	cloud_t4_check(str_starts_with($r, 'ok') && !preg_match('/OFFSET \S*[.E]/i', $r), "page \"$n\": $r");
}
$r = $view('2');
cloud_t4_check(str_contains($r, 'LIMIT 21 OFFSET 20'), 'page 2 starts at the 21st ban');

cloud_t4_done('cloud_t4_bans_page');
