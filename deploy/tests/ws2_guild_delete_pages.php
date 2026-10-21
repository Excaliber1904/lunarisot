<?php
// The website stability 2 chat (2026-10-21; owner D119): the three pages that delete a guild say why when it is not
// deleted, and never "Guild Deleted" then. guilds/delete_guild.php (the leader), delete_by_admin.php (an Admin) and
// cleanup_guilds.php (the leaderless guilds) called delete_guild() and showed their success whatever it did. Runs the
// three real pages with the PHP CLI; delete_guild() is a stand-in that refuses with D119's words or deletes, so the
// pages are tested on their own (deploy/tests/ws2_guild_delete.php tests the function). No server.
//   php deploy/tests/ws2_guild_delete_pages.php [folder holding the three pages]   (or WS2_GUILD_PAGES=<folder>)

require __DIR__ . '/cloud_t4_lib.php';

global $argv;
$folder = rtrim($argv[1] ?? (getenv('WS2_GUILD_PAGES') ?: cloud_t4_root() . '/website/system/pages/guilds'), '/\\') . '/';
$root = cloud_t4_root();
define('MYAAC', true);

// a scratch folder: the three pages and a base.php that stands in for the real one (it only calls csrfProtect())
$dir = sys_get_temp_dir() . '/ws2-guild-pages-' . getmypid() . '/';
mkdir($dir);
foreach (['delete_guild.php', 'delete_by_admin.php', 'cleanup_guilds.php'] as $file) {
	copy($folder . $file, $dir . $file);
}
file_put_contents($dir . 'base.php', '<?php csrfProtect();');
register_shutdown_function(static function () use ($dir) {
	array_map('unlink', glob($dir . '*'));
	@rmdir($dir);
});

require $root . '/website/system/src/Validator.php';
class_alias(\MyAAC\Validator::class, 'Validator');
class POT
{
	public const ORDER_DESC = 1;
}
function csrfProtect(): void
{
}
function csrf(bool $return = false): string
{
	return '<input type="hidden" name="csrf_token" value="t"/>';
}
function isRequestMethod(string $method): bool
{
	return strtolower($_SERVER['REQUEST_METHOD']) === strtolower($method);
}
function getLink($page, $action = null): string
{
	return 'https://lunarisot.example/' . $page;
}
function admin(): bool
{
	return true;
}
function superAdmin(): bool
{
	return true;
}
function escapeHtml(string $html): string
{
	return htmlspecialchars($html, ENT_QUOTES, 'UTF-8');
}

/** delete_guild() stand-in: what it answers is set by the test. */
$answer = [false, null];
$calls = [];
function delete_guild($id, ?string &$refused = null): bool
{
	global $answer, $calls;
	$calls[] = (int)$id;
	$refused = $answer[1];
	return $answer[0];
}

class Ws2PageLoaded
{
	public function __construct(private bool $loaded = false, private int $id = 0)
	{
	}
	public function isLoaded(): bool
	{
		return $this->loaded;
	}
	public function getId(): int
	{
		return $this->id;
	}
}
class Ws2PageRanks
{
	public function orderBy($field, $order = null): void
	{
	}
}
class OTS_Guild
{
	public function find(string $name): void
	{
	}
	public function isLoaded(): bool
	{
		return true;
	}
	public function getId(): int
	{
		return 7;
	}
	public function getName(): string
	{
		return 'Moon Riders';
	}
	public function getOwner(): Ws2PageLoaded
	{
		return new Ws2PageLoaded(!$GLOBALS['leaderless'], 41);
	}
	public function getGuildRanksList(): Ws2PageRanks
	{
		return new Ws2PageRanks();
	}
}
class OTS_Guilds_List extends ArrayIterator
{
	public function init(): void
	{
		$this->append(new OTS_Guild());
	}
}
$account_logged = new class {
	public function getPlayersList(bool $onlyActive = false): array
	{
		return [new Ws2PageLoaded(true, 41)];
	}
};
$twig = new class {
	public array $shown = [];
	public function display(string $template, array $vars = []): void
	{
		$this->shown[] = $template . ': ' . json_encode($vars, JSON_UNESCAPED_SLASHES);
	}
	public function render(string $template, array $vars = []): string
	{
		return '';
	}
};

/** One POST to a page as a logged-in leader (and Admin): what it showed. */
$post = static function (string $page) use ($dir, $twig, $account_logged): string {
	$twig->shown = [];
	$_SERVER['REQUEST_METHOD'] = 'POST';
	$_GET = $_REQUEST = ['guild' => 'Moon Riders'];
	$_POST = ['todo' => 'save', 'csrf_token' => 't'];
	$logged = true;
	ob_start();
	(static function () use ($dir, $page, $twig, $logged, $account_logged) {
		$db = null;
		$errors = [];
		require $dir . $page;
	})();
	return (string)ob_get_clean() . "\n" . implode("\n", $twig->shown);
};

$gold = "Withdraw the guild's gold first.";
$online = 'A member is online: try again when all are offline.';
$GLOBALS['leaderless'] = false;
foreach (['delete_guild.php', 'delete_by_admin.php'] as $page) {
	foreach ([$gold, $online] as $why) {
		$answer = [false, $why];
		$out = $post($page);
		cloud_t4_check(str_contains($out, $why) && !str_contains($out, 'Guild Deleted') && !str_contains($out, 'has been deleted'), "$page: a refused deletion says \"$why\", never \"Guild Deleted\"");
	}
	$answer = [true, null];
	$out = $post($page);
	cloud_t4_check(str_contains($out, 'Guild Deleted') && str_contains($out, 'has been deleted'), "$page: a deletion still says \"Guild Deleted\"");
}

// the cleanup: a leaderless guild kept for its gold is named with the reason, not listed as deleted
$GLOBALS['leaderless'] = true;
$answer = [false, $gold];
$out = $post('cleanup_guilds.php');
$deletedPart = explode('error_box', $out)[0];
cloud_t4_check(!str_contains(substr($deletedPart, (int)strpos($deletedPart, 'Deleted guilds')), 'Moon Riders') && str_contains($out, 'Moon Riders: ' . $gold), 'cleanup_guilds.php: a leaderless guild kept for its gold is not listed as deleted, and its reason is shown');
$answer = [true, null];
$out = $post('cleanup_guilds.php');
cloud_t4_check(str_contains($out, '<li>Moon Riders'), 'cleanup_guilds.php: a deleted leaderless guild is still listed as deleted');

cloud_t4_done('ws2_guild_delete_pages');
