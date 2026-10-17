<?php
// Cloud T4-09 (2026-10-17): the guild invite page answers a visitor who is not logged in. guilds/invite.php showed its
// error ("You are not logged in. You can't invite players."), then built the invite form from $guild, which it reads
// only when there is no error: getName() on null, a fatal error, a blank 500 after the error box, for anyone opening
// ?subtopic=guilds&action=invite&guild=<any name>. Runs the real page with the PHP CLI and stand-ins for the
// database and the templates: no server.
//   php deploy/tests/cloud_t4_guild_invite.php [invite.php to test]
//   (or CLOUD_T4_INVITE=<path>); base: git show 1ce50bcf:website/system/pages/guilds/invite.php

require __DIR__ . '/cloud_t4_lib.php';

$page = cloud_t4_path(1, 'CLOUD_T4_INVITE', 'website/system/pages/guilds/invite.php');
$root = cloud_t4_root();
define('MYAAC', true);
define('SYSTEM', $root . '/website/system/');

// the page includes guilds/base.php from its own folder: a copy of the page next to the real base.php's stand-in
$dir = sys_get_temp_dir() . '/cloud-t4-invite-' . getmypid() . '/';
mkdir($dir);
copy($page, $dir . 'invite.php');
file_put_contents($dir . 'base.php', '<?php csrfProtect();');
register_shutdown_function(static function () use ($dir) {
	@unlink($dir . 'invite.php');
	@unlink($dir . 'base.php');
	@rmdir($dir);
});

require $root . '/website/system/src/Validator.php';
class_alias(\MyAAC\Validator::class, 'Validator');
function csrfProtect(): void
{
}
function getLink($page, $action = null): string
{
	return 'https://lunarisot.example/' . $page;
}
$twig = new class {
	public array $shown = [];
	public function display(string $template, array $vars = []): void
	{
		$this->shown[] = $template . ': ' . json_encode($vars);
	}
	public function render(string $template, array $vars = []): string
	{
		return $template;
	}
};
$db = new class extends CloudT4Db {
	public function hasTableAndColumns(string $table, array $columns): bool
	{
		return true;
	}
};

$_GET = $_REQUEST = ['guild' => 'Moon Riders'];
$_POST = [];
$logged = false;
try {
	(static function () use ($dir, $db, $twig, $logged) {
		require $dir . 'invite.php';
	})();
	$error = null;
} catch (Throwable $e) {
	$error = get_class($e) . ': ' . $e->getMessage();
}
cloud_t4_check($error === null, 'a visitor who is not logged in gets a page, not an error (' . ($error ?? 'none') . ')');
cloud_t4_check(str_contains(implode("\n", $twig->shown), "You are not logged in. You can't invite players."), 'with the "not logged in" message');
cloud_t4_check(!str_contains(implode("\n", $twig->shown), 'guilds.invite.html.twig'), 'and no invite form');

cloud_t4_done('cloud_t4_guild_invite');
