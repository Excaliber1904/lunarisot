<?php
// Cloud T4-10 (2026-10-17): the guild cleanups run only from their button (a POST with the page's token).
// guilds/cleanup_guilds.php and cleanup_players.php acted on any request, and base.php's csrfProtect() checks POSTs
// only: a plain link (the guild list's own, or one another site sends a logged-in Admin; the session cookie is
// SameSite=Lax, which a top-level link carries) made a Super Admin's request delete every guild whose leader was not
// in it (its bank balance with it), and an Admin's go through every character on the server. Runs both real pages with
// the PHP CLI and stand-ins for MyAAC's guild and player objects: no server.
//   php deploy/tests/cloud_t4_guild_cleanup_get.php [folder holding cleanup_guilds.php and cleanup_players.php]
//   (or CLOUD_T4_GUILD_PAGES=<folder>); base: git show 1ce50bcf:website/system/pages/guilds/cleanup_guilds.php (and
//   cleanup_players.php) into one folder

require __DIR__ . '/cloud_t4_lib.php';

global $argv;
$folder = rtrim($argv[1] ?? (getenv('CLOUD_T4_GUILD_PAGES') ?: cloud_t4_root() . '/website/system/pages/guilds'), '/\\') . '/';
define('MYAAC', true);

// a scratch folder: the two pages and a base.php that stands in for the real one (it only calls csrfProtect())
$dir = sys_get_temp_dir() . '/cloud-t4-cleanup-' . getmypid() . '/';
mkdir($dir);
foreach (['cleanup_guilds.php', 'cleanup_players.php'] as $file) {
	copy($folder . $file, $dir . $file);
}
file_put_contents($dir . 'base.php', '<?php csrfProtect();');
register_shutdown_function(static function () use ($dir) {
	array_map('unlink', glob($dir . '*'));
	@rmdir($dir);
});

$changes = [];
function csrfProtect(): void
{
	// MyAAC's: a POST without the page's token stops the request; the tests below send it
}
function isRequestMethod(string $method): bool
{
	return strtolower($_SERVER['REQUEST_METHOD']) === strtolower($method);
}
function csrf(bool $return = false): string
{
	return '<input type="hidden" name="csrf_token" value="t"/>';
}
function getLink($page, $action = null): string
{
	return 'https://lunarisot.example/' . $page;
}
function superAdmin(): bool
{
	return true;
}
function admin(): bool
{
	return true;
}
// (the website stability 2 chat, 2026-10-21: as the real one since D119, the reason of a refusal by reference)
function delete_guild($id, ?string &$refused = null): bool
{
	global $changes;
	$refused = null;
	$changes[] = "guild $id deleted";
	return true;
}
function escapeHtml(string $html): string
{
	return htmlspecialchars($html, ENT_QUOTES, 'UTF-8');
}
/** A guild whose leader is not in it (cleanup_guilds deletes it), and a character whose rank's guild is gone. */
class CloudT4Loaded
{
	public function __construct(private bool $loaded = false)
	{
	}
	public function isLoaded(): bool
	{
		return $this->loaded;
	}
}
class CloudT4Guild
{
	public function getOwner(): CloudT4Loaded
	{
		return new CloudT4Loaded(false);
	}
	public function getName(): string
	{
		return 'Moon Riders';
	}
	public function getId(): int
	{
		return 7;
	}
}
class OTS_Guilds_List extends ArrayIterator
{
	public function init(): void
	{
		$this->append(new CloudT4Guild());
	}
}
class CloudT4Rank
{
	public function isLoaded(): bool
	{
		return true;
	}
	public function getGuild(): CloudT4Loaded
	{
		return new CloudT4Loaded(false);
	}
	public function getId(): int
	{
		return 3;
	}
	public function getName(): string
	{
		return 'Member';
	}
	public function delete(): void
	{
		global $changes;
		$changes[] = 'rank 3 deleted';
	}
}
class CloudT4Player
{
	public function getRank(): CloudT4Rank
	{
		return new CloudT4Rank();
	}
	public function setRank(): void
	{
		global $changes;
		$changes[] = 'a character left its rank';
	}
	public function setGuildNick(string $nick): void
	{
	}
	public function getName(): string
	{
		return 'Aldo';
	}
}
class OTS_Players_List extends ArrayIterator
{
	public function init(): void
	{
		$this->append(new CloudT4Player());
	}
}
$twig = new class {
	public function display(string $template, array $vars = []): void
	{
	}
};

$run = static function (string $page, string $method) use ($dir, $twig): string {
	global $changes;
	$changes = [];
	$_SERVER['REQUEST_METHOD'] = $method;
	$_POST = $method === 'POST' ? ['csrf_token' => 't'] : [];
	$logged = true;
	$account_logged = null;
	ob_start();
	(static function () use ($dir, $page, $twig, $logged, $account_logged) {
		$db = null;
		require $dir . $page;
	})();
	return (string)ob_get_clean();
};

$out = $run('cleanup_guilds.php', 'GET');
cloud_t4_check($changes === [], 'a link (GET) to Cleanup Guilds as Super Admin deletes nothing (' . (implode(', ', $changes) ?: 'nothing') . ')');
cloud_t4_check(str_contains($out, '<form method="post"') && str_contains($out, 'Cleanup Guilds</button>'), 'it shows the Cleanup Guilds button instead');
$run('cleanup_guilds.php', 'POST');
cloud_t4_check($changes === ['guild 7 deleted'], 'the button (POST with the token) cleans up (' . (implode(', ', $changes) ?: 'nothing') . ')');

$out = $run('cleanup_players.php', 'GET');
cloud_t4_check($changes === [], 'a link (GET) to Cleanup Players as Admin changes nothing (' . (implode(', ', $changes) ?: 'nothing') . ')');
cloud_t4_check(str_contains($out, 'Cleanup Players</button>'), 'it shows the Cleanup Players button instead');
$run('cleanup_players.php', 'POST');
cloud_t4_check(in_array('a character left its rank', $changes, true), 'the button (POST with the token) cleans up (' . (implode(', ', $changes) ?: 'nothing') . ')');

cloud_t4_done('cloud_t4_guild_cleanup_get');
