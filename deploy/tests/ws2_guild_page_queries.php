<?php
// The website stability 2 chat (2026-10-21; cloud T4-16): a guild's page makes no query per member. guilds/show.php
// loaded each member with OTS_Player::load() (a query), the theme's guilds.view.html.twig asked each one's nick
// (getGuildNick() -> loadRank(), a query) and built each link with getPlayerLink() (a query): a 200-member guild was
// about 600 queries per view, for any visitor. Renders the real page (website/system/pages/guilds/show.php) with the
// real template through the site's own Twig (website/vendor), on a SQLite guild of 3 ranks and 30 members; stand-ins
// for MyAAC's guild and player objects run their queries on the same database, so every query is counted. PHP CLI
// only (pdo_sqlite: tools-suite.ps1 passes -d extension=pdo_sqlite).
//   php -d extension=pdo_sqlite deploy/tests/ws2_guild_page_queries.php [show.php] [guilds.view.html.twig]

require __DIR__ . '/cloud_t4_lib.php';

$root = cloud_t4_root();
$page = cloud_t4_path(1, 'WS2_GUILD_SHOW', 'website/system/pages/guilds/show.php');
$template = cloud_t4_path(2, 'WS2_GUILD_VIEW', 'website/templates/tibiacom/guilds.view.html.twig');
define('MYAAC', true);
define('SYSTEM', $root . '/website/system/');
define('BASE_URL', 'https://lunarisot.example/');
define('GUILD_IMAGES_DIR', 'images/guilds/');
require $root . '/website/vendor/autoload.php';
require $root . '/website/system/src/Validator.php';
class_alias(\MyAAC\Validator::class, 'Validator');
class POT
{
	public const ORDER_DESC = 1;
}

/** A query's rows, as the page and the stand-ins read them. */
final class Ws2Rows extends ArrayIterator
{
	public function rowCount(): int
	{
		return $this->count();
	}
	public function fetch(): array|false
	{
		$row = $this->valid() ? $this->current() : false;
		$this->next();
		return $row;
	}
	public function fetchAll(int $mode = PDO::FETCH_ASSOC): array
	{
		$rows = $this->getArrayCopy();
		return $mode === PDO::FETCH_COLUMN ? array_map(static fn($r) => reset($r), $rows) : $rows;
	}
	public function fetchColumn(): mixed
	{
		$row = $this->fetch();
		return $row === false ? false : reset($row);
	}
}

// the database, counting every statement
final class Ws2CountingDb
{
	public int $count = 0;
	private CloudT4Db $pdo;
	public function __construct()
	{
		$this->pdo = new CloudT4Db();
	}
	// a query's rows, read whole, as MariaDB's buffered results are: its rowCount() counts a SELECT's rows (SQLite's says 0)
	public function query(string $query): Ws2Rows
	{
		$this->count++;
		return new Ws2Rows($this->pdo->query($query)->fetchAll(PDO::FETCH_ASSOC));
	}
	public function prepare(string $query): PDOStatement
	{
		$this->count++;
		return $this->pdo->prepare($query);
	}
	public function exec(string $statement): int|false
	{
		return $this->pdo->exec($statement);
	}
	public function quote(string $s): string
	{
		return $this->pdo->quote($s);
	}
	public function hasTable(string $table): bool
	{
		return $this->pdo->hasTable($table);
	}
	public function hasColumn(string $table, string $column): bool
	{
		return $this->pdo->hasColumn($table, $column);
	}
	public function hasTableAndColumns(string $table, array $columns = []): bool
	{
		return false; // no guild_invites: the invitations are another part of the page
	}
}
$db = new Ws2CountingDb();
$db->exec('CREATE TABLE `players` (`id` INTEGER PRIMARY KEY, `name` VARCHAR(255), `level` INT, `vocation` INT, `deletion` INT DEFAULT 0, `account_id` INT)');
$db->exec('CREATE TABLE `guild_ranks` (`id` INTEGER PRIMARY KEY, `guild_id` INT, `name` VARCHAR(255), `level` INT)');
$db->exec('CREATE TABLE `guild_membership` (`player_id` INT PRIMARY KEY, `guild_id` INT, `rank_id` INT, `nick` VARCHAR(15))');
$db->exec("INSERT INTO `guild_ranks` VALUES (1, 7, 'The Leader', 3), (2, 7, 'Vice-Leader', 2), (3, 7, 'Member', 1)");
for ($i = 1; $i <= 30; $i++) {
	$rank = $i === 1 ? 1 : ($i <= 5 ? 2 : 3);
	$db->exec("INSERT INTO `players` VALUES ($i, 'Moon Knight " . chr(64 + $i % 26 + 1) . chr(96 + intdiv($i, 26) + 1) . "', " . (100 + $i) . ", " . (1 + $i % 4) . ", 0, $i)");
	$db->exec("INSERT INTO `guild_membership` VALUES ($i, 7, $rank, " . ($i % 3 === 0 ? "'Title $i'" : "''") . ")");
}

/** MyAAC's OTS_Player, as far as the page and the template use it; load() and the nick's loadRank() query the database. */
class OTS_Player
{
	private array $data = [];
	public function load($id): void
	{
		global $db;
		$this->data = $db->query('SELECT * FROM `players` WHERE `id` = ' . (int)$id)->fetch() ?: [];
	}
	public function setData(array $data): void
	{
		$this->data = $data;
	}
	public function isLoaded(): bool
	{
		return isset($this->data['id']);
	}
	public function getId(): int
	{
		return (int)$this->data['id'];
	}
	public function getName(): string
	{
		return (string)$this->data['name'];
	}
	public function getLevel(): int
	{
		return (int)$this->data['level'];
	}
	public function getVocationName(): string
	{
		return ['None', 'Sorcerer', 'Druid', 'Paladin', 'Knight'][(int)$this->data['vocation']] ?? 'None';
	}
	public function isOnlinePublic(): bool
	{
		return $this->getId() % 5 === 0;
	}
	public function getGuildNick()
	{
		if (!isset($this->data['guildnick']) || !isset($this->data['rank_id'])) {
			global $db; // OTS_Player::loadRank()
			$row = $db->query('SELECT `rank_id`, `nick` FROM `guild_membership` WHERE `player_id` = ' . $this->getId())->fetch() ?: [];
			$this->data['rank_id'] = $row['rank_id'] ?? 0;
			$this->data['guildnick'] = $row['nick'] ?? '';
		}
		return $this->data['guildnick'];
	}
}
class Ws2Rank
{
	public function __construct(private array $row)
	{
	}
	public function getId(): int
	{
		return (int)$this->row['id'];
	}
	public function getName(): string
	{
		return $this->row['name'];
	}
	public function getLevel(): int
	{
		return (int)$this->row['level'];
	}
	public function isLoaded(): bool
	{
		return true;
	}
}
class Ws2Ranks extends ArrayIterator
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
	public function getName(): string
	{
		return 'Moon Riders';
	}
	public function getId(): int
	{
		return 7;
	}
	public function getOwner(): OTS_Player
	{
		$p = new OTS_Player();
		$p->setData(['id' => 1, 'name' => 'Moon Knight Ba', 'level' => 101, 'vocation' => 2]);
		return $p;
	}
	public function getGuildRanksList(): Ws2Ranks
	{
		global $db;
		return new Ws2Ranks(array_map(static fn($r) => new Ws2Rank($r), $db->query('SELECT * FROM `guild_ranks` WHERE `guild_id` = 7 ORDER BY `level` DESC')->fetchAll()));
	}
	public function getCustomField(string $field)
	{
		return $field === 'description' ? 'We hunt at night.' : '';
	}
	public function getCreationData(): int
	{
		return 1760000000;
	}
}

// MyAAC's helpers the page and the template use; getPlayerLink() finds the character by name, as MyAAC's does
function getLink($page, $action = null): string
{
	return BASE_URL . $page . ($action ? '/' . $action : '');
}
function generateLink($url, $name, $blank = false): string
{
	return '<a href="' . $url . '"' . ($blank ? ' target="_blank"' : '') . '>' . $name . '</a>';
}
function escapeHtml($html): string
{
	return htmlspecialchars((string)$html, ENT_QUOTES, 'UTF-8');
}
function getPlayerLink($name, $generate = true): string
{
	global $db;
	$row = $db->query('SELECT `name` FROM `players` WHERE `name` = ' . $db->quote($name))->fetch();
	$url = BASE_URL . 'characters/' . urlencode((string)($row['name'] ?? ''));
	return $generate ? generateLink($url, $row['name'] ?? '') : $url;
}
function setting($key)
{
	return $key === 'core.guild_description_lines_limit' ? 6 : null;
}
function csrfProtect(): void
{
}

// the site's Twig, with the theme's folder first (as MyAAC loads a template's own files)
$loader = new \Twig\Loader\FilesystemLoader([dirname($template), $root . '/website/templates/tibiacom', $root . '/website/system/templates']);
$twig = new \Twig\Environment($loader, ['autoescape' => 'html', 'strict_variables' => false]);
// (as website/system/twig.php registers them: none marked safe, the template prints them with |raw)
foreach (['getLink' => 'getLink', 'generateLink' => 'generateLink', 'getPlayerLink' => 'getPlayerLink'] as $name => $fn) {
	$twig->addFunction(new \Twig\TwigFunction($name, $fn));
}
$twig->addFilter(new \Twig\TwigFilter('urlencode', static fn($s) => urlencode((string)$s)));
$twig->addFunction(new \Twig\TwigFunction('getGuildLink', static fn($s, $p = true) => BASE_URL . 'guilds/' . $s));
$twig->addFunction(new \Twig\TwigFunction('hook', static fn($context, $hook, array $params = []) => '', ['needs_context' => true]));
$twig->addFunction(new \Twig\TwigFunction('csrf', static fn($r = false) => '<input type="hidden" name="csrf_token" value="t"/>', ['is_safe' => ['html']]));
$twig->addGlobal('logged', false);
$twig->addGlobal('template_path', 'templates/tibiacom');
$twig->addGlobal('db', $db);
$viewFile = basename($template);
$display = new class($twig, $viewFile) {
	public string $html = '';
	public function __construct(private \Twig\Environment $twig, private string $view)
	{
	}
	public function display(string $name, array $vars = []): void
	{
		$this->html .= $this->twig->render($name === 'guilds.view.html.twig' ? $this->view : $name, $vars);
	}
	public function render(string $name, array $vars = []): string
	{
		return $this->twig->render($name, $vars);
	}
};

// the page from a folder of its own, with base.php's stand-in (MyAAC's defines the members' table and checks the token)
$dir = sys_get_temp_dir() . '/ws2-guild-show-' . getmypid() . '/';
mkdir($dir);
copy($page, $dir . 'show.php');
file_put_contents($dir . 'base.php', "<?php if (!defined('GUILD_MEMBERS_TABLE')) { define('GUILD_MEMBERS_TABLE', 'guild_membership'); define('MOTD_EXISTS', false); }");
register_shutdown_function(static function () use ($dir) {
	@unlink($dir . 'show.php');
	@unlink($dir . 'base.php');
	@rmdir($dir);
});

$_REQUEST = $_GET = ['guild' => 'Moon Riders'];
$db->count = 0;
(static function () use ($dir, $display, $db) {
	$twig = $display;
	$logged = false;
	$errors = [];
	require $dir . 'show.php';
})();
$queries = $db->count;
$html = $display->html;

cloud_t4_check($queries <= 6, "the page for a guild of 30 members runs at most 6 queries ($queries)");
$listed = 0;
$linksRight = true;
foreach ($db->query('SELECT `name` FROM `players`')->fetchAll(PDO::FETCH_COLUMN) as $name) {
	$link = '<a href="' . BASE_URL . 'characters/' . urlencode($name) . '">' . $name . '</a>';
	$listed += str_contains($html, $link) ? 1 : 0;
}
cloud_t4_check($listed === 30, "every member is listed with MyAAC's own link ($listed of 30)");
cloud_t4_check(substr_count($html, '(Title ') === 10 && str_contains($html, '(Title 3)'), 'every title is shown (' . substr_count($html, '(Title ') . ' of 10)');
cloud_t4_check(str_contains($html, '<b>30</b> Members') && str_contains($html, '6 Online'), 'the header counts 30 members, 6 online');
cloud_t4_check(strpos($html, 'The Leader') < strpos($html, 'Vice-Leader') && strpos($html, 'Vice-Leader') < strpos($html, '>Member<'), 'the ranks in their order, highest first');

cloud_t4_done('ws2_guild_page_queries');
