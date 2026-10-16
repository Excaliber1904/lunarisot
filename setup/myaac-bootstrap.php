<?php

// Adaptation of canary/docker/quickstart/myaac/bootstrap.php (Canary v3.6.1).
// Writes config.local.php, imports the MyAAC schema into the Canary database,
// adds the columns MyAAC expects, and makes Canary account #1 (@admin) the site super admin.
// Safe to re-run: every step checks whether it has already been done.
//
// Defaults fit the local Windows layout. The VPS installer overrides them with environment variables:
//   TIBIAOT_WEB, TIBIAOT_SERVER, TIBIAOT_SITE_URL, TIBIAOT_TIMEZONE,
//   TIBIAOT_DB_HOST, TIBIAOT_DB_NAME, TIBIAOT_DB_USER, TIBIAOT_DB_PASSWORD

declare(strict_types=1);

function env_or(string $name, string $default): string
{
	$value = getenv($name);
	return $value === false || $value === '' ? $default : $value;
}

define('ROOT', __DIR__ . '/..');
define('WEB', rtrim(env_or('TIBIAOT_WEB', ROOT . '/website'), '/\\'));
define('SERVER', rtrim(env_or('TIBIAOT_SERVER', ROOT . '/server'), '/\\'));
define('SITE_URL', rtrim(env_or('TIBIAOT_SITE_URL', 'http://localhost:8080'), '/') . '/');
define('TIMEZONE', env_or('TIBIAOT_TIMEZONE', 'America/New_York'));
// The first news post of a fresh install (the launch: Saturday 12 December 2026, 00:00 US Eastern; D8, and the
// countdown of deploy/WEBSITE-PLAN.md D-W8)
const LUNARIS_FIRST_NEWS = '<p>LunarisOT opens on <b>Saturday, 12 December 2026, at 00:00 US Eastern</b>.</p>'
	. '<p>Make your account now and read the <a href="/server-info">rates and rules</a>. On launch day, download the client and log in with your e-mail.</p>';

function read_secrets(): array
{
	$secrets = [];
	$file = ROOT . '/secrets.local.txt';
	if (!is_file($file)) {
		return $secrets;
	}
	foreach (file($file, FILE_IGNORE_NEW_LINES) as $line) {
		$line = ltrim($line, "\u{FEFF}");
		if (preg_match('/^([A-Z_]+)=(.*)$/', $line, $m)) {
			$secrets[$m[1]] = $m[2];
		}
	}
	return $secrets;
}

$secrets = read_secrets();
$db = [
	'host' => env_or('TIBIAOT_DB_HOST', '127.0.0.1'),
	'port' => '3306',
	'name' => env_or('TIBIAOT_DB_NAME', 'canary'),
	'user' => env_or('TIBIAOT_DB_USER', $secrets['DB_USER'] ?? 'canary'),
	'password' => env_or('TIBIAOT_DB_PASSWORD', $secrets['DB_PASSWORD'] ?? ''),
];

function connect(array $db): PDO
{
	return new PDO("mysql:host={$db['host']};port={$db['port']};dbname={$db['name']};charset=utf8mb4", $db['user'], $db['password'], [
		PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
		PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
	]);
}

function table_exists(PDO $pdo, string $table): bool
{
	$statement = $pdo->prepare('SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = ?');
	$statement->execute([$table]);
	return (int)$statement->fetchColumn() > 0;
}

function column_exists(PDO $pdo, string $table, string $column): bool
{
	$statement = $pdo->prepare('SELECT COUNT(*) FROM information_schema.columns WHERE table_schema = DATABASE() AND table_name = ? AND column_name = ?');
	$statement->execute([$table, $column]);
	return (int)$statement->fetchColumn() > 0;
}

function add_column_if_missing(PDO $pdo, string $table, string $column, string $definition): void
{
	if (!table_exists($pdo, $table) || column_exists($pdo, $table, $column)) {
		return;
	}
	$pdo->exec("ALTER TABLE `{$table}` ADD `{$column}` {$definition}");
}

// Same splitter as the upstream bootstrap: PDO::exec cannot run multi-statement scripts reliably.
function execute_sql_script(PDO $pdo, string $sql): void
{
	$statement = '';
	$quote = null;
	$escaped = false;
	$lineComment = false;
	$blockComment = false;
	$length = strlen($sql);

	for ($index = 0; $index < $length; ++$index) {
		$char = $sql[$index];
		$next = $index + 1 < $length ? $sql[$index + 1] : '';

		if ($lineComment) {
			if ($char === "\n") {
				$lineComment = false;
			}
			continue;
		}
		if ($blockComment) {
			if ($char === '*' && $next === '/') {
				$blockComment = false;
				++$index;
			}
			continue;
		}
		if ($quote !== null) {
			$statement .= $char;
			if ($escaped) {
				$escaped = false;
			} elseif ($char === '\\') {
				$escaped = true;
			} elseif ($char === $quote) {
				$quote = null;
			}
			continue;
		}
		if ($char === '-' && $next === '-' && ($index + 2 >= $length || ctype_space($sql[$index + 2]))) {
			$lineComment = true;
			++$index;
			continue;
		}
		if ($char === '#') {
			$lineComment = true;
			continue;
		}
		if ($char === '/' && $next === '*') {
			$blockComment = true;
			++$index;
			continue;
		}
		if ($char === "'" || $char === '"' || $char === '`') {
			$quote = $char;
			$statement .= $char;
			continue;
		}
		if ($char === ';') {
			$trimmed = trim($statement);
			if ($trimmed !== '') {
				$pdo->exec($trimmed);
			}
			$statement = '';
			continue;
		}
		$statement .= $char;
	}

	$trimmed = trim($statement);
	if ($trimmed !== '') {
		$pdo->exec($trimmed);
	}
}

function write_myaac_config(array $db): void
{
	$config = [
		'env' => 'prod',
		'server_path' => str_replace('\\', '/', realpath(SERVER)) . '/',
		'site_url' => SITE_URL,
		'database_overwrite' => true,
		'database_type' => 'mysql',
		'database_host' => $db['host'],
		'database_port' => $db['port'],
		'database_user' => $db['user'],
		'database_password' => $db['password'],
		'database_name' => $db['name'],
		'database_encryption' => 'sha1',
		'gzip_output' => false,
		'cache_engine' => 'auto',
		'cache_prefix' => 'myaac_tibiaot_',
		'database_auto_migrate' => true,
		// payment keys (website/plugins/lunaris-payments), outside the web root: /opt/tibiaot/payments.local.php on the VPS
		'lunaris_payments_config' => env_or('TIBIAOT_PAYMENTS_CONFIG', str_replace('\\', '/', realpath(ROOT)) . '/payments.local.php'),
		// the Content-Security-Policy (website/plugins/lunaris-security) is enforced since the Phase 5 crawl found no
		// violation on any guest or admin page (2026-10-02); TIBIAOT_CSP_ENFORCE=false makes it report-only again,
		// e.g. to try a new page or plugin (reports: system/logs/csp-report.log)
		'lunaris_csp_enforce' => env_or('TIBIAOT_CSP_ENFORCE', 'true') !== 'false',
	];

	$content = "<?php\n// Generated by setup/myaac-bootstrap.php. Contains the database password - keep private.\n";
	$content .= "\$config['installed'] = true;\n";
	foreach ($config as $key => $value) {
		$content .= "\$config['{$key}'] = " . var_export($value, true) . ";\n";
	}

	if (file_put_contents(WEB . '/config.local.php', $content) === false) {
		throw new RuntimeException('Could not write website/config.local.php.');
	}
	echo 'Wrote ' . WEB . "/config.local.php\n";
}

function import_myaac_schema(PDO $pdo): void
{
	if (table_exists($pdo, 'myaac_account_actions')) {
		echo "MyAAC schema already exists.\n";
		return;
	}
	echo "Importing MyAAC schema...\n";
	execute_sql_script($pdo, file_get_contents(WEB . '/install/includes/schema.sql'));
}

function set_myaac_database_version(PDO $pdo): void
{
	if (!preg_match('/const\s+DATABASE_VERSION\s*=\s*(\d+);/', file_get_contents(WEB . '/common.php'), $matches)) {
		throw new RuntimeException('Could not detect MyAAC DATABASE_VERSION.');
	}
	$statement = $pdo->prepare('INSERT INTO myaac_config (`name`, `value`) VALUES (?, ?) ON DUPLICATE KEY UPDATE `value` = VALUES(`value`)');
	$statement->execute(['database_version', $matches[1]]);
}

function ensure_canary_myaac_columns(PDO $pdo): void
{
	add_column_if_missing($pdo, 'accounts', 'key', "VARCHAR(64) NOT NULL DEFAULT '' AFTER `email`");
	add_column_if_missing($pdo, 'accounts', 'created', "INT(11) NOT NULL DEFAULT 0 AFTER `key`");
	add_column_if_missing($pdo, 'accounts', 'rlname', "VARCHAR(255) NOT NULL DEFAULT '' AFTER `created`");
	add_column_if_missing($pdo, 'accounts', 'location', "VARCHAR(255) NOT NULL DEFAULT '' AFTER `rlname`");
	add_column_if_missing($pdo, 'accounts', 'country', "VARCHAR(3) NOT NULL DEFAULT '' AFTER `location`");
	add_column_if_missing($pdo, 'accounts', 'web_lastlogin', "INT(11) NOT NULL DEFAULT 0 AFTER `country`");
	add_column_if_missing($pdo, 'accounts', 'web_flags', "INT(11) NOT NULL DEFAULT 0 AFTER `web_lastlogin`");
	add_column_if_missing($pdo, 'accounts', 'email_verified', "TINYINT(1) NOT NULL DEFAULT 0 AFTER `web_flags`");
	add_column_if_missing($pdo, 'accounts', 'email_new', "VARCHAR(255) NOT NULL DEFAULT '' AFTER `email_verified`");
	add_column_if_missing($pdo, 'accounts', 'email_new_time', "INT(11) NOT NULL DEFAULT 0 AFTER `email_new`");
	add_column_if_missing($pdo, 'accounts', 'email_code', "VARCHAR(255) NOT NULL DEFAULT '' AFTER `email_new_time`");
	add_column_if_missing($pdo, 'accounts', 'email_next', "INT(11) NOT NULL DEFAULT 0 AFTER `email_code`");
	// when the password-reset code was sent: it works TIBIAOT_RESET_CODE_HOURS (system/functions_custom.php; Astra review 03, A-04)
	add_column_if_missing($pdo, 'accounts', 'email_code_time', "INT(11) NOT NULL DEFAULT 0 AFTER `email_code`");
	add_column_if_missing($pdo, 'accounts', 'premium_points', "INT(11) NOT NULL DEFAULT 0 AFTER `email_next`");

	add_column_if_missing($pdo, 'players', 'created', 'INT(11) NOT NULL DEFAULT 0');
	if (!column_exists($pdo, 'players', 'deletion')) {
		add_column_if_missing($pdo, 'players', 'deleted', 'TINYINT(1) NOT NULL DEFAULT 0');
	}
	add_column_if_missing($pdo, 'players', 'hide', 'TINYINT(1) NOT NULL DEFAULT 0');
	add_column_if_missing($pdo, 'players', 'comment', "VARCHAR(5000) NOT NULL DEFAULT ''");

	if (table_exists($pdo, 'guilds')) {
		add_column_if_missing($pdo, 'guilds', 'motd', "VARCHAR(255) NOT NULL DEFAULT ''");
		add_column_if_missing($pdo, 'guilds', 'description', "VARCHAR(5000) NOT NULL DEFAULT ''");
		add_column_if_missing($pdo, 'guilds', 'logo_name', "VARCHAR(255) NOT NULL DEFAULT 'default.gif'");
	}

	// The Discord bridge reads the last hour's deaths every minute and Last Kills sorts by time: an index on the time
	// (Canary's schema has none; an online change for InnoDB; Phase 5 row "On the VPS", overnight chat 2026-10-04)
	if (table_exists($pdo, 'player_deaths')) {
		$pdo->exec('ALTER TABLE `player_deaths` ADD INDEX IF NOT EXISTS `time` (`time`)');
		// LunarisOT (the reward wall chat, 2026-10-08; owner D98 (3)): a player's summon by its own name beside its master's
		// (the game's death script writes them and adds them at its start too); the death lists say "<summon> of <Master>"
		add_column_if_missing($pdo, 'player_deaths', 'killed_by_summon', "VARCHAR(255) NOT NULL DEFAULT ''");
		add_column_if_missing($pdo, 'player_deaths', 'mostdamage_by_summon', "VARCHAR(255) NOT NULL DEFAULT ''");
	}
}

function already_installed(PDO $pdo): bool
{
	if (!table_exists($pdo, 'myaac_config')) {
		return false;
	}
	$statement = $pdo->prepare('SELECT `value` FROM myaac_config WHERE `name` = ? LIMIT 1');
	$statement->execute(['tibiaot_installed']);
	return $statement->fetchColumn() !== false;
}

function finish_myaac_install(PDO $pdo): void
{
	global $cache, $config, $db, $eloquentConnection, $hooks, $locale, $ots, $twig;

	if (already_installed($pdo)) {
		echo "MyAAC already installed.\n";
		return;
	}

	chdir(WEB);
	require_once WEB . '/common.php';
	require_once SYSTEM . 'functions.php';
	require_once BASE . 'install/includes/locale.php';
	require_once SYSTEM . 'init.php';

	// Make the existing Canary god account (id 1, "admin" / "@admin") the website super admin.
	$pdo->exec('UPDATE accounts SET web_flags = ' . (FLAG_ADMIN + FLAG_SUPER_ADMIN) . ', email_verified = 1, created = UNIX_TIMESTAMP() WHERE id = 1');
	$pdo->exec('UPDATE accounts SET email_verified = 1, created = UNIX_TIMESTAMP() WHERE id <> 1 AND created = 0');
	$pdo->exec('UPDATE players SET created = UNIX_TIMESTAMP() WHERE created = 0');

	require BASE . 'install/includes/import_base_data.php';

	if (function_exists('clearCache')) {
		clearCache();
	}

	foreach ([17, 20, 22, 27, 30, 31, 45] as $migration) {
		$path = SYSTEM . "migrations/{$migration}.php";
		if (is_file($path)) {
			require $path;
			if (isset($up) && is_callable($up)) {
				$up();
			}
			unset($up);
		}
	}

	if (class_exists(\MyAAC\Models\News::class) && \MyAAC\Models\News::count() === 0) {
		\MyAAC\Models\News::create([
			'type' => 1,
			'date' => time(),
			'category' => 2,
			'title' => 'Welcome to LunarisOT',
			'body' => LUNARIS_FIRST_NEWS,
			'player_id' => 0,
			'comments' => '',
			'hide' => 0,
		]);
	}

	$statement = $pdo->prepare('INSERT INTO myaac_config (`name`, `value`) VALUES (?, ?) ON DUPLICATE KEY UPDATE `value` = VALUES(`value`)');
	$statement->execute(['tibiaot_installed', date(DATE_ATOM)]);
	echo "MyAAC install finished.\n";
}

// TibiaOT's site settings. Applied on every run so re-running the installer restores them.
function apply_tibiaot_settings(): void
{
	global $cache, $config, $db, $eloquentConnection, $hooks, $locale, $ots, $twig;

	chdir(WEB);
	require_once WEB . '/common.php';
	require_once SYSTEM . 'functions.php';
	require_once BASE . 'install/includes/locale.php';
	require_once SYSTEM . 'init.php';

	$values = [
		// The site template LunarisOT's own look will be built on (owner, 2026-09-28).
		'template' => 'tibiacom',
		'anonymous_usage_statistics' => 'false',
		'date_timezone' => TIMEZONE,
		'client' => '1511',
		// Start new website characters in main cities, not the Dawnport tutorial (town 1): Thais, Carlin, Venore.
		'character_towns' => '8,6,9',
		// Tibia 15 has five vocations; MyAAC's default templates stop at Knight. Canary ships a Monk Sample.
		'character_samples' => "1=Sorcerer Sample\n2=Druid Sample\n3=Paladin Sample\n4=Knight Sample\n9=Monk Sample",
		// The 15.x client logs in by e-mail, so the site uses e-mail too (account name still works as a fallback).
		'account_login_by_email' => 'true',
		'account_login_by_email_fallback' => 'true',
		// Canary updates players_online on every login/logout (tibiaot_players_online.lua); no cache, so the list
		// always matches the header count (the query is a small indexed join).
		'online_cache_ttl' => '0',
		// Staff never show as online elsewhere (system/functions_custom.php). Our Team shows the online state of its listed
		// (not hidden) Tutors, Senior Tutors, Gamemasters and Community Managers, never a god's (owner, 2026-10-03,
		// D-W16; system/pages/team.php); no last login.
		'team_status' => 'true',
		'team_lastlogin' => 'false',
		'online_datacenter' => env_or('TIBIAOT_DATACENTER', 'United States'),
		'account_countries_most_popular' => 'us,ca,br,mx,gb',
		// Item icons generated from the 15.11 client's own sprites (tools/itemicons). The default external
		// set is for client 10.92, whose item ids differ from Canary's, so it showed the wrong items.
		// Outfit and mount pictures drawn by us from the 15.11 client, animated (website/plugins/lunaris-site/lib/Outfit.php;
		// owner 2026-10-02). The outside service (outfit-images.ots.me) gave still pictures and saw every visitor.
		'outfit_images_url' => '/outfit',
		'item_images_url' => '/images/items/',
		'item_images_extension' => '.png',
		// Shows the templates' "Shop" menu (Buy Lunari, VIP from the payments plugin). MyAAC has no shop pages of its own.
		'gifts_system' => 'true',
		// Character signatures (tools/signature) drew with Monotype's Arial Bold and a freeware font without its readme,
		// neither ours to share; off until LunarisOT picks an SIL OFL font (A7, 2026-10-01). Both font files are removed.
		'signature_enabled' => 'false',
		// Phase 5 security pass (deploy/WEBSITE-PLAN.md, section 5): MyAAC's own protections, stated so a re-run restores
		// them. 5 wrong passwords from one address lock it for 30 minutes (keyed on the real connection address, not on
		// headers); one new account per address every 10 minutes; CSRF tokens on every form.
		'csrf_protection' => 'true',
		'account_login_ipban_protection' => 'true',
		'account_login_attempts_limit' => '5',
		'account_login_ban_time' => '30',
		'account_create_ip_block_cooldown' => '10',
		// "Your password was changed" (when, from which IP address, what to do if it wasn't you), once mail is on: the e-mail
		// says the password changed, never what it is (mail.password_changed.html.twig). Was off while MyAAC's e-mail held
		// the new password in plain text (owner D-A03, 2026-10-05; Astra review 03, B-01)
		'mail_send_when_change_password' => 'true',
		// a new recovery key is shown once on the page and never e-mailed: MyAAC's e-mail held it in plain text (the website
		// wording review's (4), N-4; the quality backlog chat, 2026-10-15)
		'mail_send_when_generate_reckey' => 'false',
		// the sign-up page sent every visitor's IP to ipinfo.io to guess the country (privacy: nothing leaves the site)
		'account_country_recognize' => 'false',
		// no uploading or switching plugins from the admin panel (plugins are code; they come with the bundle)
		'admin_plugins_manage_enable' => 'false',
		// Less clutter (D-W12): no template switcher for visitors, no load time or view counters in the footer, no forum
		// (Discord is where players talk); the small "Powered by MyAAC" credit stays.
		'template_allow_change' => 'false',
		'footer_load_time' => 'false',
		'footer_visitors_counter' => 'false',
		'footer_views_counter' => 'false',
		'forum' => '',
		// "real map" once (wording review W-31)
		'meta_description' => 'LunarisOT: real map, fair play, no wipes. Client 15.11, Optional PvP, premium free for everyone, English first.',
		'meta_keywords' => 'LunarisOT, OT server, 15.11, real map, Optional PvP, MMORPG, English',
		'meta_og_description' => 'LunarisOT: real map, fair play, no wipes. Client 15.11, Optional PvP, premium free for everyone, English first.',
		// our moon (the theme's pictures, from the Lunaris Client's placeholder art) instead of MyAAC's "M"; a shared link
		// shows the 1200x630 picture (it must be an absolute address)
		'meta_favicon' => '/templates/tibiacom/images/lunaris/favicon-32.png',
		'meta_og_image' => SITE_URL . 'templates/tibiacom/images/lunaris/share.png',
		'meta_og_image_dimensions' => '1200x630',
		// MyAAC's "New guild. Leader must edit this text :)" on every new guild page (owner 2026-10-02: no lazy text)
		'guild_description_default' => 'This guild has not written its description yet.',
		// Character names 3 to 29 characters, as in Tibia (tibia.com's name field: 29) and the game's own Name Change
		// (owner, 2026-10-04: "true to tibia"; MyAAC's default was 21). At most 3 words: Validator::newCharacterName.
		'create_character_name_min_length' => '3',
		'create_character_name_max_length' => '29',
	];
	$settings = \MyAAC\Settings::getInstance();
	foreach ($values as $key => $value) {
		$settings->updateInDatabase('core', $key, $value);
	}

	// Item names (loot lists, tooltips, character equipment) come from the server's items.xml.
	// MyAAC only imports it from Admin > Server Data, so do it here.
	if (\MyAAC\Items::loadFromXML()) {
		echo "Imported item names from the server's items.xml.\n";
	} else {
		echo 'WARNING: item import failed: ' . \MyAAC\Items::getError() . "\n";
	}
	// NPC names (new characters can't be named after NPCs) and weapon requirements, read from Canary's
	// Lua NPCs and items.xml by the patched loaders (system/src/CanaryData.php).
	if (\MyAAC\NPCs::loadFromXML()) {
		echo "Imported NPC names from the server's NPC scripts.\n";
	} else {
		echo "WARNING: no NPCs found in the server's NPC scripts.\n";
	}
	if (\MyAAC\Weapons::loadFromXML()) {
		echo "Imported weapon requirements from the server's items.xml.\n";
	} else {
		echo 'WARNING: weapon import failed: ' . \MyAAC\Weapons::getError() . "\n";
	}
	// Payments plugin tables (lunaris_payments, lunaris_payment_events, lunaris_coin_ledger, lunaris_founders): migrated
	// here only, never on a page view (Phase 5 chat 1 finding (8)); the pages check the version and pause until then
	require_once WEB . '/plugins/lunaris-payments/lib/bootstrap.php';
	\LunarisPayments\Payments::migrate();
	echo 'Payment tables at version ' . \LunarisPayments\Payments::SCHEMA_VERSION . ".\n";
	// the character pages' privacy setting (plugins/lunaris-site/lib/Privacy.php): its table, here and not on a page view
	require_once WEB . '/plugins/lunaris-site/lib/Privacy.php';
	\LunarisSite\Privacy::migrate();
	if (function_exists('clearCache')) {
		clearCache();
	}
	echo "Applied TibiaOT site settings.\n";
}

write_myaac_config($db);
$pdo = connect($db);
import_myaac_schema($pdo);
ensure_canary_myaac_columns($pdo);
set_myaac_database_version($pdo);
finish_myaac_install($pdo);
// Shop menu: MyAAC's "Buy Points", "Shop Offer" and "Shop History" links become the payments plugin's pages
// (website/plugins/lunaris-payments): Buy Lunari, VIP & Loyalty (D78: one page for both, also in the Library: below) and
// Founder Packs.
$pdo->exec("UPDATE myaac_menu SET name = 'Buy Lunari', link = 'coins', access = 0 WHERE link IN ('points', 'coins')");
$pdo->exec("UPDATE myaac_menu SET name = 'VIP & Loyalty', link = 'vip', access = 0 WHERE link IN ('gifts', 'vip')");
$pdo->exec("UPDATE myaac_menu SET name = 'Founder Packs', link = 'founder', access = 0 WHERE link IN ('gifts/history', 'founder')");
// Monsters and Spells are filled from the game server's own data (MyAAC can only import XML, Canary uses
// Lua): monsters by tibiaot_export_monsters.lua on every server start, spells by import-spells.php below.
$pdo->exec("UPDATE myaac_menu SET link = 'monsters', blank = 0 WHERE link = 'https://tibia.fandom.com/wiki/Creatures'");
$pdo->exec("UPDATE myaac_menu SET link = 'spells', blank = 0 WHERE link = 'https://tibia.fandom.com/wiki/Spells'");
apply_tibiaot_settings();

// Replace MyAAC's placeholder Commands page ("!example"). Only while it still holds the default or one of our older lists,
// so edits made later in Admin > Pages are kept.
$commandsBody = <<<'HTML'
<!-- lunarisot-commands v5: same list as !commands in the game -->
<p>Type a command in the game's chat. The same list is in the game: <code>!commands</code>.</p>
<div class="lx-scroll"><table class="lx-table lx-commands">
<thead><tr><th>Command</th><th>What It Does</th></tr></thead>
<tbody>
<tr><td><code>!serverinfo</code></td><td>The rates and rules, and your own rates right now.</td></tr>
<tr><td><code>!commands</code></td><td>This list, in the game.</td></tr>
<tr><td><code>!online</code></td><td>Who is playing.</td></tr>
<tr><td><code>!uptime</code></td><td>How long the server has been online, and when the next server save is.</td></tr>
<tr><td><code>!autoloot on|all|off</code></td><td>Loot the monsters you kill automatically (all = bosses too).</td></tr>
<tr><td><code>!bless</code></td><td>Buy the blessings you are missing (free up to level 50).</td></tr>
<tr><td><code>!aol</code></td><td>Buy an amulet of loss.</td></tr>
<tr><td><code>!balance</code></td><td>Your bank balance.</td></tr>
<tr><td><code>!deposit &lt;amount|all&gt;</code></td><td>Put gold into the bank.</td></tr>
<tr><td><code>!withdraw &lt;amount&gt;</code></td><td>Take gold out of the bank.</td></tr>
<tr><td><code>!transfer &lt;name&gt;, &lt;amount&gt;</code></td><td>Send gold from your bank to another character.</td></tr>
<tr><td><code>!flask on|off</code></td><td>On: empty flasks vanish when you drink a potion. Off: you keep them.</td></tr>
<tr><td><code>!refill</code></td><td>Recharge rings and amulets for silver tokens.</td></tr>
<tr><td><code>!hiddenshop on|off</code></td><td>On: NPC sell lists show only the items you carry. Off: every item again.</td></tr>
<tr><td><code>!livestream help</code></td><td>Stream your game to viewers (level 200+).</td></tr>
<tr><td><code>!time</code></td><td>The time in the game world.</td></tr>
<tr><td><code>!checktaint</code></td><td>Your Soul War taint level.</td></tr>
<tr><td><code>!b &lt;message&gt;</code></td><td>Guild leader and vice-leaders: a message to every guild member online (once every 30 seconds).</td></tr>
<tr><td><code>!outfit</code></td><td>Guild leader: your outfit colors for every guild member online (once every 5 minutes; they keep their own outfit).</td></tr>
</tbody>
</table></div>
<p class="lx-muted">There is no house command: houses are bought, sold and moved out of through the <strong>Cyclopedia</strong> house auction in the game client.</p>
HTML;
// The website copies every item of a "... Sample" character into each new character, and the game gives the vocation's
// starting gear at a character's first login (send_first_items.lua). A Sample that was ever logged in has that gear
// saved, so new characters would start with two sets. Keep only the Samples' store inbox.
$pdo->exec("DELETE `i` FROM `player_items` `i` JOIN `players` `p` ON `p`.`id` = `i`.`player_id` WHERE `p`.`account_id` = 1 AND `p`.`name` LIKE '% Sample' AND `i`.`pid` <> 11");
// The Samples sit on the staff account, but the game's own highscores (the client's Cyclopedia) leave out only group
// 4 and up, so they were listed there (Rook Sample 1st in club, sword and axe). As hidden gamemasters they are left out
// everywhere like the rest of the staff. New characters still start as players: MyAAC sets group 1 when it copies one.
$pdo->exec("UPDATE `players` SET `group_id` = 4, `hide` = 1 WHERE `account_id` = 1 AND `name` LIKE '% Sample' AND `group_id` < 4");
// LunarisOT branding on installs made before the rename: the first news post.
$pdo->exec("UPDATE myaac_news SET title = 'Welcome to LunarisOT' WHERE title = 'Welcome to TibiaOT'");
// Its old text said "The server is up." under the landing's countdown (Phase 5): replaced only while it is unedited.
$pdo->prepare("UPDATE myaac_news SET body = ? WHERE title = 'Welcome to LunarisOT' AND body = 'The server is up. Create an account, make a character and log in with your e-mail in the client.'")->execute([LUNARIS_FIRST_NEWS]);
// Replace MyAAC's placeholder and our own older lists, but not a page the owner edited in Admin > Pages.
$pdo->prepare("UPDATE myaac_pages SET body = ? WHERE name = 'commands' AND (body LIKE '%!example%' OR body LIKE '%<td>!serverinfo</td>%' OR body LIKE '%lunarisot-commands v3%')")->execute([$commandsBody]);
// v4 -> v5 (wording review W-53, US spelling: "colors"): only while the page is still exactly our v4 text, so a page the
// owner edited (its marker may still say v4) is left alone
$pdo->prepare("UPDATE myaac_pages SET body = ? WHERE name = 'commands' AND REPLACE(body, CHAR(13), '') = ?")->execute([$commandsBody,
	str_replace(['lunarisot-commands v5', 'your outfit colors'], ['lunarisot-commands v4', 'your outfit colours'], $commandsBody)]);
// The Downloads page is the lunaris-client plugin's (the clients with sizes and checksums, Phase 4). MyAAC routes database
// pages before plugin pages, so MyAAC's placeholder (a random Google Drive link) and our own older default page are removed;
// a page the owner wrote in Admin > Pages stays.
$pdo->exec("DELETE FROM myaac_pages WHERE name = 'downloads' AND (body LIKE '%drive.google.com%' OR (body LIKE '%client.exe</strong>%' AND body LIKE '%No IP changer is needed.%'))");

// Trust pages (setup/trust-pages.php, owner-reviewed): added when missing, and MyAAC's default rules page (with its
// offensive example names) is replaced. Pages the owner edited in Admin > Pages are left alone.
$trustPages = require __DIR__ . '/trust-pages.php';
$pageExists = $pdo->prepare('SELECT COUNT(*) FROM myaac_pages WHERE `name` = ?');
$insertPage = $pdo->prepare('INSERT INTO myaac_pages (`name`, `title`, `body`, `date`, `player_id`, `php`, `enable_tinymce`, `access`, `hide`) VALUES (?, ?, ?, UNIX_TIMESTAMP(), 0, 0, 1, 0, 0)');
foreach ($trustPages as $pageName => [$pageTitle, $pageBody]) {
	$pageExists->execute([$pageName]);
	if ((int)$pageExists->fetchColumn() === 0) {
		$insertPage->execute([$pageName, $pageTitle, $pageBody]);
	}
}
$pdo->prepare("UPDATE myaac_pages SET title = ?, body = ? WHERE name = 'rules' AND body LIKE '%Copkiller%'")->execute($trustPages['rules']);
// Privacy v2 (Phase 5): names Discord (what the bridge posts there) and the outfit picture service the pages load
// pictures from. Only while the page still has v1's unedited sentence, so the owner's own wording is never overwritten.
$pdo->prepare("UPDATE myaac_pages SET body = ? WHERE name = 'privacy' AND body LIKE '%<!-- lunarisot-trust v1 -->%' AND body LIKE '%Only the payment providers (for your payment) and our hosting company (the server it runs on). We never sell%'")->execute([$trustPages['privacy'][1]]);
// Headings in Title Case (owner, 2026-10-02: "it looks lazy ... when we dont capitalize"): pages made before get the
// same headings as exact replacements, so the rest of a page the owner edited is kept
foreach ([
	['rules', '<h3>1. Play the game yourself</h3>', '<h3>1. Play the Game Yourself</h3>'],
	['rules', '<h3>4. Accounts and trading</h3>', '<h3>4. Accounts and Trading</h3>'],
	// the Lunaris Client is on the Downloads page since Phase 4: the rule no longer says "once it is released"
	['rules', '<li>Allowed: the official client, and the {{ config.lua.serverName }} client with its built-in helpers once it is released.</li>', '<li>Allowed: the official client, and the Lunaris Client with its built-in helpers (both on the Downloads page).</li>'],
	// the Lunaris Client's Helper may attack monsters while the player is at the keyboard (owner, D43/D46, 2026-10-02)
	['rules', '<li>Bots, cavebots, auto-targeting, macros and any program that plays for you are banned.</li>', '<li>Bots, cavebots, macros and any program that plays for you are banned.</li>'],
	['rules', '<li>Allowed: the official client, and the Lunaris Client with its built-in helpers (both on the Downloads page).</li>', '<li>Allowed: the official client, and the Lunaris Client with its built-in Helper (both on the Downloads page).</li>' . "\n" . '<li><b>The Helper</b> may heal you, use potions and food, keep you hasted, change gold, skin corpses and start your next exercise weapon. <b>Attacking monsters with it (auto-target, spells and runes) is allowed only while you are at the keyboard:</b> it stops by itself after 5 minutes without keyboard or mouse, never walks, never attacks players and waits in arenas.</li>'],
	// the Helper's new parts (owner, D48, 2026-10-03): cures, runes, magic shield, the amulet, mana training
	['rules', '<li><b>The Helper</b> may heal you, use potions and food, keep you hasted, change gold, skin corpses and start your next exercise weapon. <b>Attacking monsters with it (auto-target, spells and runes) is allowed only while you are at the keyboard:</b> it stops by itself after 5 minutes without keyboard or mouse, never walks, never attacks players and waits in arenas.</li>', '<li><b>The Helper</b> may heal and cure you, use potions, runes and food, keep you hasted or shielded, put your ring and amulet back on, change gold, skin corpses, train your magic level with a spell and start your next exercise weapon. <b>Attacking monsters with it (auto-target, spells and runes) is allowed only while you are at the keyboard:</b> it stops by itself after 5 minutes without keyboard or mouse, never walks, never attacks players and waits in arenas. After 15 minutes away everything stops but exercise training.</li>'],
	['terms', '<h3>Who we are</h3>', '<h3>Who We Are</h3>'],
	['terms', '<h3>Your account</h3>', '<h3>Your Account</h3>'],
	['terms', '<h3>Lunari, VIP and Founder packs</h3>', '<h3>Lunari, VIP and Founder Packs</h3>'],
	['terms', '<h3>The server</h3>', '<h3>The Server</h3>'],
	['refunds', '<h3>Chargebacks and disputes</h3>', '<h3>Chargebacks and Disputes</h3>'],
	['privacy', '<h3>What we store</h3>', '<h3>What We Store</h3>'],
	['privacy', '<h3>Who else sees it</h3>', '<h3>Who Else Sees It</h3>'],
	['privacy', '<h3>How long we keep it</h3>', '<h3>How Long We Keep It</h3>'],
	['privacy', '<h3>Your choices</h3>', '<h3>Your Choices</h3>'],
	['where-your-money-goes', '<li><b>The server</b>:', '<li><b>The Server</b>:'],
	['where-your-money-goes', '<li><b>Staying safe</b>:', '<li><b>Staying Safe</b>:'],
	['where-your-money-goes', '<li><b>Finding new players</b>:', '<li><b>Finding New Players</b>:'],
	['where-your-money-goes', '<li><b>Making the game better</b>:', '<li><b>Making the Game Better</b>:'],
	['where-your-money-goes', "<h3>What money can't buy</h3>", "<h3>What Money Can't Buy</h3>"],
	// outfit and mount pictures come from our own server since 2026-10-02 (website/plugins/lunaris-site/lib/Outfit.php)
	['privacy', "<p>Pages that show a character's outfit load that picture from an outfit picture service (outfit-images.ots.me), which sees your IP address like any site you visit. We never sell or share your data for advertising.</p>", "<p>Every picture on our pages, outfits included, comes from our own server: no picture service sees your visit. We never sell or share your data for advertising.</p>"],
	// until the owner's e-mail is in config.lua the pages named "the support address on this page", which is nowhere on
	// them (2026-10-03, with the Server Rules v2 below)
	['terms', '{% else %}the support address on this page (published before the launch){% endif %}', '{% else %}our support e-mail (shown here before the launch){% endif %}'],
	['refunds', '{% else %}the support address on this page (published before the launch){% endif %}', '{% else %}our support e-mail (shown here before the launch){% endif %}'],
	['privacy', '{% else %}the support address on this page (published before the launch){% endif %}', '{% else %}our support e-mail (shown here before the launch){% endif %}'],
] as [$pageName, $old, $new]) {
	$pdo->prepare('UPDATE myaac_pages SET body = REPLACE(body, ?, ?) WHERE name = ?')->execute([$old, $new, $pageName]);
}
// Server Rules v2 (owner, 2026-10-03: "better wording so people understand things better"; setup/trust-pages.php): plain
// lines led by their point in bold, the Lunaris Client our official client and the 15.11 client the Standard Client
// (D32), and the owner's four additions (team checks, how to report, what a broken rule brings, a changed client is a
// bot). Swapped in only while the page is still exactly our previous version (v1 with the D48 Helper line, after the
// replacements above; its MD5 without carriage returns), so a page the owner edited in Admin > Pages is left alone.
$pdo->prepare("UPDATE myaac_pages SET body = ? WHERE name = 'rules' AND MD5(REPLACE(body, CHAR(13), '')) = 'a5d69ee27db5d753b9db61e296c609ba'")->execute([$trustPages['rules'][1]]);
// D-W14 (owner, 2026-10-03; website chat 2): the support e-mail and the Discord invite come from their one place each,
// with one fallback while the e-mail is empty ("our support e-mail (coming before the launch)"): the pages' own Twig
// lines become the shared functions (website/plugins/lunaris-site/lib/Contact.php, deploy/OWNER-INPUTS.md). After the
// v2 swap above (it compares the old text), as exact replacements, so the rest of a page the owner edited is kept.
foreach ([
	['rules', '{% if config.social_discord is defined and config.social_discord %}Post it in #bug-reports on our <a href="{{ config.social_discord }}" target="_blank" rel="noopener">Discord</a>', '{% if lunaris_discord() %}Post it in #bug-reports on our <a href="{{ lunaris_discord() }}" target="_blank" rel="noopener">Discord</a>'],
	['rules', '{% if config.lua.ownerEmail %}<a href="mailto:{{ config.lua.ownerEmail }}">{{ config.lua.ownerEmail }}</a>{% else %}our support e-mail (shown here before the launch){% endif %}', '{{ lunaris_contact() }}'],
	['terms', '{% if config.lua.ownerEmail %}<a href="mailto:{{ config.lua.ownerEmail }}">{{ config.lua.ownerEmail }}</a>{% else %}our support e-mail (shown here before the launch){% endif %}', '{{ lunaris_contact() }}'],
	['refunds', '{% if config.lua.ownerEmail %}<a href="mailto:{{ config.lua.ownerEmail }}">{{ config.lua.ownerEmail }}</a>{% else %}our support e-mail (shown here before the launch){% endif %}', '{{ lunaris_contact() }}'],
	['privacy', '{% if config.lua.ownerEmail %}<a href="mailto:{{ config.lua.ownerEmail }}">{{ config.lua.ownerEmail }}</a>{% else %}our support e-mail (shown here before the launch){% endif %}', '{{ lunaris_contact() }}'],
	// MyAAC's "Support List" is "Our Team" (website chat 2; the address stays /team)
	['rules', '<li><b>Never pretend to be staff.</b> The <a href="{{ getLink(\'team\') }}">Support List</a> shows who our staff are.</li>', '<li><b>Never pretend to be staff.</b> <a href="{{ getLink(\'team\') }}">Our Team</a> shows who our staff are.</li>'],
] as [$pageName, $old, $new]) {
	$pdo->prepare('UPDATE myaac_pages SET body = REPLACE(body, ?, ?) WHERE name = ?')->execute([$old, $new, $pageName]);
}
// Terms v2, Refunds v2, Privacy v3, Where Your Money Goes v2 (owner, 2026-10-03, D-W19: "Apply all four";
// setup/trust-pages.php): plain lines led by their point in bold, and the facts the code disagreed with fixed. Then
// Terms v3, Refunds v3 and Privacy v4 (2026-10-04, D64: card payments sold through Link, Stripe's 60-day refunds), then
// Refunds v4 (the owner, the same day: a refund of Lunari already spent locks the account, as a chargeback does), then
// Privacy v5 (the owner, the same day, wording review chat: problem reports from the Lunaris Client, deploy/PLAYER-REPORTS.md;
// from v4 as first written and from v4 with the wording review's 1,000,000 gold line), then Server Rules v3 (the owner,
// the same day: "true to tibia": Tibia's other name rules in "2. Names"; from v2 before and after the wording review's
// "Behavior"), then Privacy v6 (the owner, 2026-10-07, D94 in the Astra 04 round-2 chat: a remembered device that ends
// keeps its row a day as a hidden mark, to catch a copied login; from v5).
// Swapped in only while a page is still exactly one of our previous versions (its MD5 without carriage returns, after
// the replacements above), so a page the owner edited in Admin > Pages is left alone.
foreach ([
	'rules' => ['26344507c487c1607971a6664d3a0733', '562568f89426d9744545c6099c26a7e1'],
	'terms' => ['62ffed0ef499fbad21e01f4cd62362f1', '01c331b1a7f804d47ba473667c26816b'],
	'refunds' => ['29cb324710864ad3f6550d01959b6cfc', 'e5192c98421f85da9c70f4639a7274ff', '7618ddb9db050e67ae89a7ed43f14b51'],
	'privacy' => ['accf3b7c05d2eccfc0d62e0dac5e1eac', '89721f9b9a2abf13aa83e5feb5271b2b', 'f018603cb490f6989f8a1ae559a0c09f', '3b792799a740e6e31c2d6500a2e5266d',
		'383abd3a13095b704b464e7f4c454b09'],
	'where-your-money-goes' => ['64c4ef650266f684e2830155f03467da'],
] as $pageName => $previousMd5s) {
	foreach ($previousMd5s as $previousMd5) {
		$pdo->prepare("UPDATE myaac_pages SET body = ? WHERE name = ? AND MD5(REPLACE(body, CHAR(13), '')) = ?")->execute([$trustPages[$pageName][1], $pageName, $previousMd5]);
	}
}
// Wording review (owner, 2026-10-04; deploy/WEBSITE-WORDING-REVIEW.md W-07, W-09, W-41): US spelling, a plain number, and
// two facts on Where Your Money Goes (loyalty comes with the account's age; no second world promised, FACTS.md "Never
// promise"). After the version swaps above (they compare the old texts), as exact replacements of our own sentences, so
// the rest of a page the owner edited stays.
foreach ([
	['rules', '<h3>3. Behaviour</h3>', '<h3>3. Behavior</h3>'],
	['refunds', '<li><b>A reversed payment takes its Lunari back.</b> A reversed Founder pack is cancelled.</li>', '<li><b>A reversed payment takes its Lunari back.</b> A reversed Founder pack is canceled.</li>'],
	['refunds', '<li><b>Closed in our favour?</b> The account opens again and the Lunari come back.</li>', '<li><b>Closed in our favor?</b> The account opens again and the Lunari come back.</li>'],
	['privacy', '<li><b>Gold transfers of 1kk or more:</b> 180 days.</li>', '<li><b>Gold transfers of 1,000,000 gold (1kk) or more:</b> 180 days.</li>'],
	['where-your-money-goes', '<li><b>Making the Game Better:</b> development and testing time, events, and later a second world.</li>', '<li><b>Making the Game Better:</b> development and testing time, and events.</li>'],
	['where-your-money-goes', '<li><b>Loyalty comes from time played</b>, never from buying.</li>', '<li><b>Loyalty comes with the account\'s age</b>, never from buying.</li>'],
] as [$pageName, $old, $new]) {
	$pdo->prepare('UPDATE myaac_pages SET body = REPLACE(body, ?, ?) WHERE name = ?')->execute([$old, $new, $pageName]);
}
// D78 (owner, 2026-10-07, the website and boosts chat): VIP bought adds loyalty points and VIP adds a little power, so
// Where Your Money Goes and the Terms say what the code does, in the VIP & Loyalty page's own words (setup/
// trust-pages.php). After the replacements above (the loyalty line's old text is theirs), as exact replacements of our
// own lines, so the rest of a page the owner edited stays.
foreach ([
	['where-your-money-goes', '<li><b>No gear, damage or power</b> you can\'t earn by playing.</li>', '<li><b>No weapons or armor for money.</b> Every piece you fight with comes from playing.</li>'],
	['where-your-money-goes', '<li><b>Loyalty comes with the account\'s age</b>, never from buying.</li>', '<li><b>Every loyalty title comes with time.</b> VIP bought only gets you there faster: every 30 days of VIP add 1 loyalty point.</li>'],
	['where-your-money-goes', '<li><b>Everyone plays with premium for free.</b> VIP adds comfort and +10% experience (every perk is on the <a href="/vip">VIP page</a>), never gear or damage.</li>',
		'<li><b>Everyone plays with premium for free.</b> VIP is optional and paid: more experience, a little extra power and comfort, and its own outfit and mounts (every perk is on the <a href="/vip">VIP &amp; Loyalty page</a>).</li>'],
	['terms', '<li><b>Money can\'t buy power</b> you can\'t earn by playing.</li>', '<li><b>No weapons or armor for money:</b> they come from playing.</li>'],
	// D96 (owner, 2026-10-07): Privacy's "Your Choices" names the skills switch, inside v6 (no new version)
	['privacy', '<li><b>Hide your equipment, outfits or mounts</b> from others on your character pages: <a href="/account/manage">Account Management</a>, Character Page.</li>',
		'<li><b>Hide your equipment, outfits, mounts or skills</b> from others on your character pages (the highscores still list skills): <a href="/account/manage">Account Management</a>, Character Page.</li>'],
] as [$pageName, $old, $new]) {
	$pdo->prepare('UPDATE myaac_pages SET body = REPLACE(body, ?, ?) WHERE name = ?')->execute([$old, $new, $pageName]);
}
// D104 (owner, 2026-10-14, playtest chat B): the Lunaris Client is the only client we offer; CipSoft's 15.11 client still
// works but is neither offered nor supported (the owner's wording). The rules line and the FAQ's client answer (D59's,
// above) are swapped only while they are exactly our previous text, so a page or answer the owner edited stays.
$pdo->prepare('UPDATE myaac_pages SET body = REPLACE(body, ?, ?) WHERE name = ?')->execute([
	'<li><b>Allowed clients:</b> the <b>Lunaris Client</b>, our official client, and the <b>Standard Client</b>, the regular 15.11 game client set up for {{ config.lua.serverName }}. Both are on the <a href="{{ getLink(\'downloads\') }}">Downloads</a> page.</li>',
	'<li><b>Allowed clients:</b> the <b>Lunaris Client</b>, our official client, on the <a href="{{ getLink(\'downloads\') }}">Downloads</a> page. CipSoft\'s regular 15.11 game client also works, but we don\'t offer it or support it.</li>',
	'rules']);
$pdo->prepare('UPDATE `myaac_faq` SET `answer` = ? WHERE `answer` = ?')->execute([(require __DIR__ . '/faq-entries.php')['client'][1],
	'Both work with the same account and characters (<a href="/downloads">Downloads</a>):<br><b>Lunaris Client</b>: our official client, with the Helper and the Wheel of Destiny built in. Recommended if you are not sure.<br><b>Standard Client</b>: the regular 15.11 game client, the classic experience.']);
$pdo->exec("UPDATE myaac_menu SET name = 'Who Is Online?' WHERE name = 'Who is Online?'");
// one word for the creature list: the page, its title and the Guides box say Creatures (owner, wording review W-50)
$pdo->exec("UPDATE myaac_menu SET name = 'Creatures' WHERE link = 'monsters' AND name = 'Monsters'");
$pdo->exec("UPDATE guilds SET description = 'This guild has not written its description yet.' WHERE description = 'New guild. Leader must edit this text :)'");
// ...and their menu links (Account: terms, refunds, privacy; Shop: where the money goes), and the Event Schedule under
// Latest News after the News Archive, like tibia.com's (website/plugins/lunaris-events). Menus only for tibiacom: MyAAC's
// kathrine template is removed (Phase 5, owner-approved: tibia.com-style art)
$menuExists = $pdo->prepare('SELECT COUNT(*) FROM myaac_menu WHERE `template` = ? AND `link` = ?');
$insertMenu = $pdo->prepare("INSERT INTO myaac_menu (`template`, `name`, `link`, `access`, `blank`, `color`, `category`, `ordering`, `enabled`) VALUES (?, ?, ?, 0, 0, '', ?, ?, 1)");
foreach (['tibiacom'] as $menuTemplate) {
	foreach ([['Terms of Service', 'terms', 2, 5], ['Refunds', 'refunds', 2, 6], ['Privacy', 'privacy', 2, 7], ['Where Your Money Goes', 'where-your-money-goes', 6, 3], ['Event Schedule', 'events', 1, 2]] as [$menuName, $menuLink, $menuCategory, $menuOrder]) {
		$menuExists->execute([$menuTemplate, $menuLink]);
		if ((int)$menuExists->fetchColumn() === 0) {
			$insertMenu->execute([$menuTemplate, $menuName, $menuLink, $menuCategory, $menuOrder]);
		}
	}
}
$pdo->exec("UPDATE myaac_menu SET ordering = 3 WHERE link = 'change-log' AND category = 1 AND ordering = 2"); // after the Event Schedule
// The Hall of Fame under Community, right after the Highscores (website/plugins/lunaris-rankings); only when missing,
// so re-runs do not move the menu again
foreach (['tibiacom'] as $menuTemplate) {
	$menuExists->execute([$menuTemplate, 'halloffame']);
	if ((int)$menuExists->fetchColumn() === 0) {
		$after = $pdo->prepare("SELECT `ordering` FROM myaac_menu WHERE `template` = ? AND `link` = 'highscores' AND `category` = 3");
		$after->execute([$menuTemplate]);
		$position = (int)($after->fetchColumn() ?: 1) + 1;
		$pdo->prepare('UPDATE myaac_menu SET ordering = ordering + 1 WHERE `template` = ? AND `category` = 3 AND ordering >= ?')->execute([$menuTemplate, $position]);
		$insertMenu->execute([$menuTemplate, 'Hall of Fame', 'halloffame', 3, $position]);
	}
}
// Moon Hunts (Orion's task system, website/plugins/lunaris-rankings) under Community, right after the Hall of Fame
foreach (['tibiacom'] as $menuTemplate) {
	$menuExists->execute([$menuTemplate, 'moonhunts']);
	if ((int)$menuExists->fetchColumn() === 0) {
		$after = $pdo->prepare("SELECT `ordering` FROM myaac_menu WHERE `template` = ? AND `link` = 'halloffame' AND `category` = 3");
		$after->execute([$menuTemplate]);
		$position = (int)($after->fetchColumn() ?: 1) + 1;
		$pdo->prepare('UPDATE myaac_menu SET ordering = ordering + 1 WHERE `template` = ? AND `category` = 3 AND ordering >= ?')->execute([$menuTemplate, $position]);
		$insertMenu->execute([$menuTemplate, 'Moon Hunts', 'moonhunts', 3, $position]);
	}
}
// Livestreams (who is streaming, how to watch; website/plugins/lunaris-rankings) under Community, after Moon Hunts
foreach (['tibiacom'] as $menuTemplate) {
	$menuExists->execute([$menuTemplate, 'livestreams']);
	if ((int)$menuExists->fetchColumn() === 0) {
		$after = $pdo->prepare("SELECT `ordering` FROM myaac_menu WHERE `template` = ? AND `link` = 'moonhunts' AND `category` = 3");
		$after->execute([$menuTemplate]);
		$position = (int)($after->fetchColumn() ?: 1) + 1;
		$pdo->prepare('UPDATE myaac_menu SET ordering = ordering + 1 WHERE `template` = ? AND `category` = 3 AND ordering >= ?')->execute([$menuTemplate, $position]);
		$insertMenu->execute([$menuTemplate, 'Livestreams', 'livestreams', 3, $position]);
	}
}
// Phase 5 (deploy/WEBSITE-PLAN.md, D-W12): the menu keeps only working, current pages. Done once (a marker in
// myaac_config), so later choices in Admin > Menus stay; the switch is `enabled`, which system/template.php respects
// since then. Library's "Server Info" opens our page built from deploy/SERVER-INFO.md (website/plugins/lunaris-site;
// /ots-info and /exp-stages redirect there). Hidden: MyAAC's stock Changelog (a player changelog comes later), Exp
// Stages and Exp Table (stock pages with wrong values), FAQ and Gallery (demo content), the Forum (Discord is where
// players talk), and Terms, Refunds and Privacy (in every page's footer now). The Shop entries, which MyAAC had
// stored switched off, are switched on.
$menuVersion = (int)$pdo->query("SELECT `value` FROM myaac_config WHERE `name` = 'lunaris_menu_version'")->fetchColumn();
if ($menuVersion < 1) {
	$pdo->exec("UPDATE myaac_menu SET link = 'server-info', enabled = 1 WHERE link = 'ots-info'");
	$pdo->exec("UPDATE myaac_menu SET enabled = 0 WHERE link IN ('change-log', 'exp-stages', 'exp-table', 'faq', 'gallery', 'forum', 'terms', 'refunds', 'privacy')");
	$pdo->exec("UPDATE myaac_menu SET enabled = 1 WHERE link IN ('coins', 'vip', 'founder')");
	$pdo->exec("INSERT INTO myaac_config (`name`, `value`) VALUES ('lunaris_menu_version', '1') ON DUPLICATE KEY UPDATE `value` = '1'");
	echo "Menu: stock and demo pages hidden, the Shop entries on (once; change them in Admin > Menus).\n";
}
// Polish (D51, owner 2026-10-02): the Changelog comes back, styled; the theme shows it in the menu from the launch on
// (templates/tibiacom/index.php). Once (version 2), so a later choice in Admin > Menus stays.
if ($menuVersion < 2) {
	$pdo->exec("UPDATE myaac_menu SET enabled = 1 WHERE link = 'change-log'");
	$pdo->exec("UPDATE myaac_changelog SET hide = 1 WHERE body = 'MyAAC installed. (:'"); // MyAAC's own first row
	$pdo->exec("INSERT INTO myaac_config (`name`, `value`) VALUES ('lunaris_menu_version', '2') ON DUPLICATE KEY UPDATE `value` = '2'");
	echo "Menu: the Changelog is on (the theme shows it from the launch).\n";
}

// Support and the FAQ (website chat 2, Part 2): the Support page under Account, right after the Server Rules (plugin
// lunaris-site, /support), added only when missing; MyAAC's "Support List" is "Our Team" (the address stays /team).
foreach (['tibiacom'] as $menuTemplate) {
	$menuExists->execute([$menuTemplate, 'support']);
	if ((int)$menuExists->fetchColumn() === 0) {
		$after = $pdo->prepare("SELECT `ordering` FROM myaac_menu WHERE `template` = ? AND `link` = 'rules' AND `category` = 2");
		$after->execute([$menuTemplate]);
		$position = (int)($after->fetchColumn() ?: 3) + 1;
		$pdo->prepare('UPDATE myaac_menu SET ordering = ordering + 1 WHERE `template` = ? AND `category` = 2 AND ordering >= ?')->execute([$menuTemplate, $position]);
		$insertMenu->execute([$menuTemplate, 'Support', 'support', 2, $position]);
	}
}
$pdo->exec("UPDATE myaac_menu SET name = 'Our Team' WHERE link = 'team' AND name = 'Support List'");
// VIP and Loyalty v2 (D78, owner 2026-10-04: "One page, in Library and Shop"): the page also under Library, right after
// Server Info (like RubinOT's), added only when missing like the entries above
foreach (['tibiacom'] as $menuTemplate) {
	$libraryVip = $pdo->prepare("SELECT COUNT(*) FROM myaac_menu WHERE `template` = ? AND `link` = 'vip' AND `category` = 5");
	$libraryVip->execute([$menuTemplate]);
	if ((int)$libraryVip->fetchColumn() === 0) {
		$after = $pdo->prepare("SELECT `ordering` FROM myaac_menu WHERE `template` = ? AND `link` = 'server-info' AND `category` = 5");
		$after->execute([$menuTemplate]);
		$position = (int)($after->fetchColumn() ?: 4) + 1;
		$pdo->prepare('UPDATE myaac_menu SET ordering = ordering + 1 WHERE `template` = ? AND `category` = 5 AND ordering >= ?')->execute([$menuTemplate, $position]);
		$insertMenu->execute([$menuTemplate, 'VIP & Loyalty', 'vip', 5, $position]);
	}
}
// Our entries, each added ONCE by its key (myaac_lunaris_seed remembers it): an entry the owner edits, hides or deletes
// later is never touched again, and a new key in the file reaches existing sites. FAQ: setup/faq-entries.php, after
// the entries already there; MyAAC's demo entry ("What is this?") is hidden while unedited.
$pdo->exec("CREATE TABLE IF NOT EXISTS `myaac_lunaris_seed` (`kind` VARCHAR(20) NOT NULL, `seed_key` VARCHAR(64) NOT NULL, `row_id` INT NOT NULL DEFAULT 0, `created_at` INT NOT NULL DEFAULT 0, PRIMARY KEY (`kind`, `seed_key`)) ENGINE=InnoDB DEFAULT CHARACTER SET=utf8mb4");
$seeded = $pdo->prepare('SELECT COUNT(*) FROM `myaac_lunaris_seed` WHERE `kind` = ? AND `seed_key` = ?');
$rememberSeed = $pdo->prepare('INSERT INTO `myaac_lunaris_seed` (`kind`, `seed_key`, `row_id`, `created_at`) VALUES (?, ?, ?, UNIX_TIMESTAMP())');
$faqOrdering = (int)$pdo->query('SELECT COALESCE(MAX(`ordering`), 0) FROM `myaac_faq`')->fetchColumn();
$addFaq = $pdo->prepare('INSERT INTO `myaac_faq` (`question`, `answer`, `ordering`, `hide`) VALUES (?, ?, ?, 0)');
foreach (require __DIR__ . '/faq-entries.php' as $seedKey => [$question, $answer]) {
	$seeded->execute(['faq', $seedKey]);
	if ((int)$seeded->fetchColumn() === 0) {
		$addFaq->execute([$question, $answer, ++$faqOrdering]);
		$rememberSeed->execute(['faq', $seedKey, (int)$pdo->lastInsertId()]);
	}
}
$pdo->exec("UPDATE `myaac_faq` SET `hide` = 1 WHERE `question` = 'What is this?' AND `answer` = 'This is website for OTS powered by MyAAC.'");
// D59 (owner, 2026-10-03): the Lunaris Client is the recommended one, the Standard Client the classic experience (as on
// Downloads). The client answer the first seed wrote is swapped only while it is exactly that text (an edit stays).
$pdo->prepare('UPDATE `myaac_faq` SET `answer` = ? WHERE `answer` = ?')->execute([(require __DIR__ . '/faq-entries.php')['client'][1],
	'Both work with the same account and characters (<a href="/downloads">Downloads</a>):<br><b>Standard Client</b>: the regular 15.11 game client, with every feature. Recommended if you are not sure.<br><b>Lunaris Client</b>: our official client, with the Helper built in.']);
// D66 (owner, 2026-10-04): no phone app anywhere on the website for the launch (it comes later), so the phone answer says
// the game is played on a Windows PC; swapped only while the answer is still the first text.
$pdo->prepare('UPDATE `myaac_faq` SET `answer` = ? WHERE `answer` = ?')->execute([(require __DIR__ . '/faq-entries.php')['phone'][1],
	'Yes, with the <b>Lunaris Client for Android</b> (Android 5 or newer, a 64-bit phone).<br>The same account and characters as on a PC: <a href="/downloads">Downloads</a>.']);
// Wording review (owner, 2026-10-04; deploy/WEBSITE-WORDING-REVIEW.md W-05, W-38): the events answer says "from January"
// (the weekend of 19-20 December has none), the rates answer gives the numbers, the PvP answer says it once. Each is
// swapped only while it is still exactly our first text (an answer the owner edited stays).
$faqEntries = require __DIR__ . '/faq-entries.php';
foreach ([
	'events' => 'There is an <b>event every weekend</b>, and the Full Moon from the 12th to the 15th of every month.<br>Dates and times: <a href="/events">Event Schedule</a>, or <code>!events</code> in the game.',
	'rates' => 'Experience comes in stages by level: fast at the start, slower later. Skills and magic level too.<br>The whole table: <a href="/server-info">Server Info</a>, or <code>!serverinfo</code> in the game.',
	'pvp' => 'Players <b>can\'t attack each other</b> outside arenas: no player killing and no skulls.<br>Fights between players happen only in arenas.',
] as $faqKey => $oldAnswer) {
	$pdo->prepare('UPDATE `myaac_faq` SET `answer` = ? WHERE `answer` = ?')->execute([$faqEntries[$faqKey][1], $oldAnswer]);
}
// D78 (owner, 2026-10-07): "VIP adds comfort and a small experience bonus" is untrue since VIP adds a little power: the
// premium answer is swapped only while it is still exactly our first text (an answer the owner edited stays)
$pdo->prepare('UPDATE `myaac_faq` SET `answer` = ? WHERE `answer` = ?')->execute([$faqEntries['premium'][1],
	'Yes. <b>Every account plays with premium for free.</b><br>VIP adds comfort and a small experience bonus on top: <a href="/vip">VIP</a>.']);
// The player changelog (website chat 2, Part 3; setup/changelog-entries.php): each entry added ONCE by its key, as
// "[Area] text" (the page files it under that area); on one day the file's order is kept (a second apart, the first
// entry newest). Rows the owner adds in Admin > Changelog are never touched.
$addChange = $pdo->prepare('INSERT INTO `myaac_changelog` (`body`, `type`, `where`, `date`, `player_id`, `hide`) VALUES (?, ?, ?, ?, 0, 0)');
$changeTypes = ['added' => 1, 'removed' => 2, 'changed' => 3, 'fixed' => 4];
$changeEntries = require __DIR__ . '/changelog-entries.php';
$changeIndex = 0;
foreach ($changeEntries as $seedKey => $entry) {
	$changeIndex++;
	$seeded->execute(['changelog', $seedKey]);
	if ((int)$seeded->fetchColumn() === 0) {
		$when = (new DateTimeImmutable($entry['date'] . ' 12:00:00', new DateTimeZone(TIMEZONE)))->getTimestamp() + (count($changeEntries) - $changeIndex);
		$addChange->execute(['[' . $entry['area'] . '] ' . $entry['text'], $changeTypes[$entry['type']], $entry['where'] === 'website' ? 2 : 1, $when]);
		$rememberSeed->execute(['changelog', $seedKey, (int)$pdo->lastInsertId()]);
	}
}
// D66 (owner, 2026-10-04): no phone app anywhere on the website for the launch (it comes later): its changelog entry is
// hidden (the file no longer has it) and the Downloads page's entry names the PC clients only, each only while it is
// still our first text (an entry the owner edited stays).
$pdo->prepare('UPDATE `myaac_changelog` SET `hide` = 1 WHERE `body` = ?')->execute(["[Client] The Lunaris Client for Android, in two downloads: with or without the game's sounds."]);
$pdo->prepare('UPDATE `myaac_changelog` SET `body` = ? WHERE `body` = ?')->execute(['[Website] ' . $changeEntries['downloads-page']['text'],
	'[Website] Downloads page: both PC clients and the Android app, with their sizes and checksums.']);
// D78 (owner, 2026-10-04): loyalty v2 replaced the first loyalty (7 points a day): that entry is hidden (the file no
// longer has it; 'loyalty-v2' tells the new one)
$pdo->prepare('UPDATE `myaac_changelog` SET `hide` = 1 WHERE `body` = ?')->execute(['[World] Loyalty: 7 points for every day of account age, the full bonus after about 17 months.']);
// Wording review (owner, 2026-10-04; W-05, W-54): "from January" for the weekend events, US spelling (grayed), "the real
// game" (not "the original game"), "experience" (not "exp"), "in the game". Each row only while it is still our first
// text (an entry the owner edited stays).
foreach ([
	'weekend-events' => 'An event every weekend (Rapid Respawn, Double Bestiary, Forge Time and more), Double XP about every two months.',
	'store-removed' => 'Gone from the store: the Tournament category and Death Redemption, which did nothing; Twist of Fate is greyed out.',
	'npc-shops' => 'NPC shops trade as in the original game: 494 prices fixed, 1,119 offers added, 13 NPCs with a new shop.',
	'grimvale-bosses-20-hours' => 'The Lion Sanctum\'s four beasts and Grimvale\'s five werelords can be fought every 20 hours, as in the original game.',
	'stamina' => 'Stamina refills online in protection zones too, 1.5 times as fast as in the original game\'s resting areas.',
	'vip' => 'VIP gives +10% exp, faster exercise, regeneration, an outfit and 3 Pegasus mounts, and starts within 2 minutes.',
	'livestreams' => 'Livestreams from level 200: viewers watch with the streamer\'s client, and streaming without a password gives +5% exp.',
	'report-a-player' => 'Report a player in game with !report name, reason, or right-click Report Player in the Lunaris Client.',
] as $seedKey => $oldText) {
	$area = '[' . $changeEntries[$seedKey]['area'] . '] ';
	$pdo->prepare('UPDATE `myaac_changelog` SET `body` = ? WHERE `body` = ?')->execute([$area . $changeEntries[$seedKey]['text'], $area . $oldText]);
}

require_once __DIR__ . '/import-spells.php';
echo 'Imported ' . import_canary_spells($pdo, SERVER) . " player spells and runes from the server's scripts.\n";

// Canary guidance: clients must use the login-server, never MyAAC's login.php.
if (is_file(WEB . '/login.php')) {
	unlink(WEB . '/login.php');
	echo "Removed website/login.php (client logins go through the login-server).\n";
}

foreach (['system/cache', 'system/cache/twig', 'system/logs', 'system/php_sessions'] as $dir) {
	if (!is_dir(WEB . '/' . $dir)) {
		mkdir(WEB . '/' . $dir, 0777, true);
	}
}

echo "MyAAC is ready.\n";
