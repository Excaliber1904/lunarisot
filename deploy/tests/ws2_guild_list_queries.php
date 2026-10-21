<?php
// The website stability 2 chat (2026-10-21; cloud T4-16): the guild list makes no query per guild. guilds/list.php
// went through OTS_Guilds_List, which loads each guild again (new OTS_Guild($id): a query), and read each one's logo
// and description with getCustomField() (two more): about 3 queries per guild on every view. Runs the real page on a
// SQLite stand-in of 20 guilds; the stand-ins for MyAAC's list and guild query as MyAAC's do (OTS_Base_List::rewind and
// current, OTS_Guild::load and getCustomField), so every query is counted. PHP CLI only (pdo_sqlite: tools-suite.ps1
// passes -d extension=pdo_sqlite).
//   php -d extension=pdo_sqlite deploy/tests/ws2_guild_list_queries.php [list.php]

require __DIR__ . '/cloud_t4_lib.php';

$page = cloud_t4_path(1, 'WS2_GUILD_LIST', 'website/system/pages/guilds/list.php');
define('MYAAC', true);
define('BASE_URL', 'https://lunarisot.example/');
define('GUILD_IMAGES_DIR', sys_get_temp_dir() . '/ws2-guild-logos-' . getmypid() . '/');
mkdir(GUILD_IMAGES_DIR);
file_put_contents(GUILD_IMAGES_DIR . 'moon.gif', 'GIF89a');
register_shutdown_function(static function () {
	@unlink(GUILD_IMAGES_DIR . 'moon.gif');
	@rmdir(GUILD_IMAGES_DIR);
});

final class Ws2ListRows extends ArrayIterator
{
	public function fetch(): array|false
	{
		$row = $this->valid() ? $this->current() : false;
		$this->next();
		return $row;
	}
	public function fetchAll(int $mode = PDO::FETCH_ASSOC): array
	{
		return $this->getArrayCopy();
	}
	public function fetchColumn(): mixed
	{
		$row = $this->fetch();
		return $row === false ? false : reset($row);
	}
}
final class Ws2ListDb
{
	public int $count = 0;
	private CloudT4Db $pdo;
	public function __construct()
	{
		$this->pdo = new CloudT4Db();
	}
	public function query(string $query): Ws2ListRows
	{
		$this->count++;
		return new Ws2ListRows($this->pdo->query($query)->fetchAll(PDO::FETCH_ASSOC));
	}
	public function exec(string $statement): int|false
	{
		return $this->pdo->exec($statement);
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
$db = new Ws2ListDb();
$db->exec('CREATE TABLE `guilds` (`id` INTEGER PRIMARY KEY, `name` VARCHAR(255), `logo_name` VARCHAR(255), `description` TEXT)');
for ($i = 1; $i <= 20; $i++) {
	$db->exec("INSERT INTO `guilds` VALUES ($i, 'Guild " . chr(84 - $i) . "', " . ($i === 3 ? "'moon.gif'" : "'gone.gif'") . ", " . ($i === 5 ? "'Line one\nLine two'" : "''") . ")");
}

/** MyAAC's OTS_Guilds_List and OTS_Guild as far as the page used them, with their queries. */
class OTS_Guild
{
	private array $data;
	public function __construct(int $id)
	{
		global $db; // OTS_Guild::load()
		$this->data = $db->query('SELECT `id`, `name` FROM `guilds` WHERE `id` = ' . $id)->fetch() ?: [];
	}
	public function getName(): string
	{
		return (string)$this->data['name'];
	}
	public function getCustomField(string $field)
	{
		global $db;
		return $db->query("SELECT `$field` FROM `guilds` WHERE `id` = " . (int)$this->data['id'])->fetch()[$field];
	}
}
class OTS_Guilds_List implements IteratorAggregate, Countable
{
	public function orderBy($field): void
	{
	}
	public function count(): int
	{
		global $db;
		return (int)$db->query('SELECT COUNT(*) FROM `guilds`')->fetchColumn();
	}
	public function getIterator(): Iterator
	{
		global $db; // OTS_Base_List::rewind(), then current() makes each object from its id
		$ids = array_column($db->query('SELECT `id` FROM `guilds` ORDER BY `name`')->fetchAll(), 'id');
		return new ArrayIterator(array_map(static fn($id) => new OTS_Guild((int)$id), $ids));
	}
}
function getGuildLink($name, $generate = true): string
{
	return BASE_URL . 'guilds/' . urlencode($name);
}
function setting($key)
{
	return $key === 'core.guild_description_lines_limit' ? 6 : null;
}
function admin(): bool
{
	return false;
}
$twig = new class {
	public array $vars = [];
	public function display(string $template, array $vars = []): void
	{
		$this->vars = $vars;
	}
};

$dir = sys_get_temp_dir() . '/ws2-guild-list-' . getmypid() . '/';
mkdir($dir);
copy($page, $dir . 'list.php');
file_put_contents($dir . 'base.php', '<?php');
register_shutdown_function(static function () use ($dir) {
	@unlink($dir . 'list.php');
	@unlink($dir . 'base.php');
	@rmdir($dir);
});

$db->count = 0;
(static function () use ($dir, $db, $twig) {
	require $dir . 'list.php';
})();
$queries = $db->count;
$guilds = $twig->vars['guilds'] ?? [];

cloud_t4_check($queries <= 2, "the list of 20 guilds runs at most 2 queries ($queries)");
cloud_t4_check(count($guilds) === 20 && $guilds[0]['name'] === 'Guild @' && $guilds[19]['name'] === 'Guild S', 'every guild, by name (' . count($guilds) . ', first ' . ($guilds[0]['name'] ?? '-') . ')');
$byName = array_column($guilds, null, 'name');
cloud_t4_check(($byName['Guild Q']['logo'] ?? '') === 'moon.gif' && ($byName['Guild A']['logo'] ?? '') === 'default.gif', 'a logo on disk is shown, a missing one is the default');
cloud_t4_check(($byName['Guild O']['description'] ?? '') === "Line one<br />\nLine two", 'a description keeps its lines');
cloud_t4_check(($byName['Guild O']['link'] ?? '') === BASE_URL . 'guilds/Guild+O', 'the link as before');

cloud_t4_done('ws2_guild_list_queries');
