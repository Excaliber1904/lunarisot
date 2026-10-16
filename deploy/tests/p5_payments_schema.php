<?php
// The payment tables are migrated by the installer only, never on a page view (Phase 5 chat 1 finding (8); overnight
// chat, 2026-10-04). website/plugins/lunaris-payments: Payments::migrate() is the installer's step
// (setup/myaac-bootstrap.php, run by install.sh on every install); pages read the stored version once
// (Payments::schemaReady) and, while it is behind, show "Payments are being updated", webhooks answer 503 (the
// providers send them again) and payments.log says so at most every 10 minutes.
//   1. The version logic on a scratch database `test_lunaris_payments_schema` (made and dropped here; MyAAC's config
//      functions stood in for by an in-memory table): behind = nothing created, refused, logged once; migrate() makes
//      the tables and the version; a re-run changes nothing.
//   2. The pages while behind: the test starts its own PHP web server on port 8096 whose router (this file) marks the
//      payment tables as behind in that process's memory (no database change, no log line): /founder, /vip, Buy
//      Lunari, the return page, the account page, a character page, a webhook (503). Logs in as Bot Tester 3's account
//      on that server (website login only, setup/bot-accounts.local.sql).
//   3. The live site as it is (current schema): the shop pages show no such note. 4. The sources: nothing but the
//      installer and the tests calls migrate(), no page or hook calls ensureSchema().
// The live database is only read. Needs the website on port 8080 (for 3) and nothing else.
//   tools\php\php.exe deploy\tests\p5_payments_schema.php
const SITE = 'http://127.0.0.1:8080';
const TEST_PORT = 8096;
const SCRATCH = 'test_lunaris_payments_schema';
const NOTE = 'Payments are being updated.';
$root = dirname(__DIR__, 2);

// --- router mode: php -S 127.0.0.1:8096 -t website deploy/tests/p5_payments_schema.php (started by the test) -----------
if (PHP_SAPI === 'cli-server') {
	$path = rawurldecode(parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH) ?? '/');
	$file = $_SERVER['DOCUMENT_ROOT'] . $path;
	if ($path !== '/' && is_file($file) && strtolower(pathinfo($file, PATHINFO_EXTENSION)) !== 'php') {
		return false; // pictures and styles as they are
	}
	$_SERVER['QUERY_STRING'] = $_SERVER['QUERY_STRING'] ?? '';
	$_SERVER['SCRIPT_FILENAME'] = $_SERVER['DOCUMENT_ROOT'] . '/index.php';
	$_SERVER['SCRIPT_NAME'] = $_SERVER['PHP_SELF'] = '/index.php';
	chdir($_SERVER['DOCUMENT_ROOT']);
	// MyAAC's own index.php; right after its functions load, the payment tables are marked behind for this process
	$code = (string)file_get_contents('index.php');
	$anchor = "require_once SYSTEM . 'functions.php';";
	if (substr_count($code, $anchor) !== 1) {
		http_response_code(500);
		echo 'p5_payments_schema: index.php changed, the test router cannot mark the tables behind';
		return true;
	}
	$mark = " require_once PLUGINS . 'lunaris-payments/lib/bootstrap.php';"
		. ' \Closure::bind(static function (): void { self::$schemaOk = false; }, null, \LunarisPayments\Payments::class)();';
	unset($path, $file);
	eval('?>' . str_replace($anchor, $anchor . $mark, $code));
	return true;
}

$failed = 0;
$passed = 0;
function check(bool $ok, string $what): bool
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
	return $ok;
}

// a port another program holds is refused before anything starts: part 2 logs Bot Tester 3's account in and posts a
// webhook there (R1, the beta readiness chat, 2026-10-15; RUNNER-GROUPING.md section 15)
$probe = @fsockopen('127.0.0.1', TEST_PORT, $errno, $errstr, 0.5);
if ($probe) {
	fclose($probe);
	check(false, 'port ' . TEST_PORT . ' is free (this test talks only to a server it started: free the port and run it again)');
	echo "$passed passed, $failed failed\n";
	exit(1);
}

// --- 1. the version logic on a scratch database ------------------------------------------------------------------------
echo "--- 1. the version logic (scratch database " . SCRATCH . ") ---\n";
define('MYAAC', true);
$tmp = sys_get_temp_dir() . DIRECTORY_SEPARATOR . 'lunaris-p5schema-' . bin2hex(random_bytes(4));
mkdir($tmp . '/cache', 0777, true);
define('CACHE', $tmp . '/cache/');
define('BASE', $root . '/website/');

// MyAAC's myaac_config functions, on a table in memory; counts the reads. (Inside a block: PHP declares top-level
// functions while compiling the file, and in router mode they would clash with MyAAC's own.)
$stored = [];
$reads = 0;
$logLines = [];
if (!function_exists('fetchDatabaseConfig')) {
	function fetchDatabaseConfig(string $name, &$value): bool
	{
		global $stored, $reads;
		$reads++;
		$value = $stored[$name] ?? null;
		return array_key_exists($name, $stored);
	}
	function registerDatabaseConfig(string $name, $value): void
	{
		$GLOBALS['stored'][$name] = $value;
	}
	function updateDatabaseConfig(string $name, $value): void
	{
		$GLOBALS['stored'][$name] = $value;
	}
	function log_append(string $file, string $line): void
	{
		$GLOBALS['logLines'][] = "$file: $line";
	}
}

$lib = $root . '/website/plugins/lunaris-payments/lib';
foreach (['Json.php', 'Http.php', 'Payments.php', 'providers/Provider.php', 'providers/Stripe.php', 'providers/PayPal.php', 'providers/NowPayments.php'] as $f) {
	require_once $lib . '/' . $f;
}
use LunarisPayments\Payments;
use LunarisPayments\SchemaBehind;

$site = (static function () use ($root): array {
	$config = [];
	require $root . '/website/config.local.php';
	return $config;
})();
if ((string)$site['database_name'] === SCRATCH || !str_starts_with(SCRATCH, 'test_')) {
	exit("refusing: the scratch database must be a test_ database other than the live one\n");
}
$connect = static fn(string $database = '') => new PDO('mysql:host=' . ($site['database_host'] ?? '127.0.0.1') . ';port=' . ($site['database_port'] ?? 3306)
	. ($database !== '' ? ';dbname=' . $database : '') . ';charset=utf8mb4', (string)$site['database_user'], (string)$site['database_password'],
	[PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$server = $connect();
$live = (string)$site['database_name'];
unset($site);
$server->exec('DROP DATABASE IF EXISTS `' . SCRATCH . '`');
$server->exec('CREATE DATABASE `' . SCRATCH . '` CHARACTER SET utf8mb4');
register_shutdown_function(static function () use ($server, $tmp): void {
	$GLOBALS['db'] = null;
	$server->exec('DROP DATABASE IF EXISTS `' . SCRATCH . '`');
	foreach (glob($tmp . '/cache/*') ?: [] as $f) {
		unlink($f);
	}
	@rmdir($tmp . '/cache');
	@rmdir($tmp);
	echo 'Scratch database ' . SCRATCH . " dropped.\n";
});
// migrate() also adds accounts.vip_until: the live accounts table's layout, empty
$server->exec('CREATE TABLE `' . SCRATCH . "`.`accounts` LIKE `{$live}`.`accounts`");
$server->exec('ALTER TABLE `' . SCRATCH . '`.`accounts` DROP COLUMN IF EXISTS `vip_until`');
$db = $connect(SCRATCH); // Payments::db() reads the global $db

$newRequest = static function (): void { // what a new page view starts with
	\Closure::bind(static function (): void {
		self::$schemaOk = null;
	}, null, Payments::class)();
	$GLOBALS['reads'] = 0;
};
$tables = static fn(): array => $GLOBALS['db']->query("SELECT `table_name` FROM information_schema.tables WHERE table_schema = '" . SCRATCH . "' ORDER BY 1")->fetchAll(PDO::FETCH_COLUMN);
$columns = static fn(string $t): array => $GLOBALS['db']->query("SELECT `column_name` FROM information_schema.columns WHERE table_schema = '" . SCRATCH . "' AND table_name = '$t'")->fetchAll(PDO::FETCH_COLUMN);
$before = $tables();

// a database without the version (a fresh site whose installer has not run)
$newRequest();
check(Payments::schemaReady() === false, 'no stored version: the tables count as behind');
check(count($logLines) === 1 && str_contains($logLines[0], 'payments.log: schema behind') && str_contains($logLines[0], 'version none') && str_contains($logLines[0], 'needs ' . Payments::SCHEMA_VERSION), 'payments.log says so once, with both versions');
check(Payments::schemaReady() === false && $reads === 1 && count($logLines) === 1, 'asked again in the same request: no second read, no second log line');
$threw = false;
try {
	Payments::ensureSchema();
} catch (SchemaBehind) {
	$threw = true;
}
check($threw, 'code that needs the tables is refused (SchemaBehind), not migrated');
[$status, $result] = Payments::handleWebhook('stripe', [], '{"id":"evt_p5"}', '127.0.0.1');
check($status === 503 && $result === 'payments are being updated, retry later', "a webhook is answered 503 \"retry later\" (the provider sends it again): $status");
check($tables() === $before && !in_array('vip_until', $columns('accounts'), true) && !isset($stored['lunaris_payments_schema']), 'nothing was created or changed: same tables, no new column, no version stored');
$newRequest();
Payments::schemaReady();
check(count($logLines) === 1, 'a later request within 10 minutes: not logged again');
touch(CACHE . 'lunaris-payments-schema-behind', time() - 601);
$newRequest();
Payments::schemaReady();
check(count($logLines) === 2, 'after 10 minutes it is logged again');

// an older version stored (new code, installer not run since the update)
$stored['lunaris_payments_schema'] = Payments::SCHEMA_VERSION - 1;
$newRequest();
check(Payments::schemaReady() === false && $reads === 1, 'version ' . (Payments::SCHEMA_VERSION - 1) . ' stored: behind');
check($tables() === $before && $stored['lunaris_payments_schema'] === Payments::SCHEMA_VERSION - 1, 'still nothing created and the version untouched');

// the installer's step
Payments::migrate();
$made = array_values(array_diff($tables(), $before));
$sortedMade = $made;
sort($sortedMade);
check($sortedMade === ['lunaris_coin_ledger', 'lunaris_founders', 'lunaris_payment_events', 'lunaris_payments'], 'migrate() makes the four tables: ' . implode(', ', $sortedMade));
check(in_array('transmission', $columns('lunaris_payment_events'), true) && in_array('vip_until', $columns('accounts'), true) && in_array('vip_days_bought', $columns('accounts'), true)
	&& in_array('vip_taken', $columns('lunaris_founders'), true), 'and the columns added later (PayPal transmission id, accounts.vip_until, accounts.vip_days_bought, lunaris_founders.vip_taken)');
check((int)$stored['lunaris_payments_schema'] === Payments::SCHEMA_VERSION, 'and stores version ' . Payments::SCHEMA_VERSION);
$newRequest();
$lines = count($logLines);
check(Payments::schemaReady() === true && $reads === 1 && count($logLines) === $lines, 'the next request: ready after one read, nothing logged');
$ok = true;
try {
	Payments::ensureSchema();
	Payments::migrate(); // install.sh runs the installer on every install
} catch (Throwable $e) {
	$ok = false;
	echo '   ' . $e->getMessage() . "\n";
}
check($ok && $tables() === array_merge($before, $made) && (int)$stored['lunaris_payments_schema'] === Payments::SCHEMA_VERSION, 'a second migrate() (a re-run of the installer) changes nothing and fails nothing');
$stored['lunaris_payments_schema'] = Payments::SCHEMA_VERSION + 1;
$newRequest();
check(Payments::schemaReady() === true, 'a newer stored version (code rolled back) still counts as ready');

// --- 2. the pages while behind (a second web server, memory only) --------------------------------------------------------
echo "--- 2. the pages while the tables are behind (port " . TEST_PORT . ", memory only) ---\n";
final class Browser
{
	private string $jar;

	public function __construct(private string $base)
	{
		$this->jar = sys_get_temp_dir() . '/lunaris-p5schema-jar-' . getmypid() . '-' . bin2hex(random_bytes(4)) . '.txt'; // one per browser
		@unlink($this->jar);
	}

	public function __destruct()
	{
		@unlink($this->jar);
	}

	/** @return array{0: int, 1: string} */
	public function request(string $method, string $path, ?array $form = null, ?string $raw = null): array
	{
		$ch = curl_init($this->base . $path);
		curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_COOKIEJAR => $this->jar, CURLOPT_COOKIEFILE => $this->jar, CURLOPT_FOLLOWLOCATION => false, CURLOPT_TIMEOUT => 60]);
		if ($method === 'POST') {
			curl_setopt($ch, CURLOPT_POST, true);
			curl_setopt($ch, CURLOPT_POSTFIELDS, $raw ?? http_build_query($form ?? []));
			if ($raw !== null) {
				curl_setopt($ch, CURLOPT_HTTPHEADER, ['Content-Type: application/json']);
			}
		}
		$body = (string)curl_exec($ch);
		$status = (int)curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
		curl_close($ch);
		return [$status, $body];
	}

	public function login(string $email, string $password): bool
	{
		preg_match('/name="csrf_token" value="([a-f0-9]+)"/', $this->request('GET', '/account/manage')[1], $m);
		$this->request('POST', '/account/manage', ['account_login' => $email, 'password_login' => $password, 'csrf_token' => $m[1] ?? '']);
		return str_contains($this->request('GET', '/account/manage')[1], 'Lunari and VIP'); // the payments box, also while behind
	}
}
$clean = static fn(string $html): bool => !preg_match('/Fatal error|Warning:|Notice:|Deprecated:|Uncaught|SQLSTATE/', $html);

$php = PHP_BINARY;
$web = proc_open([$php, '-S', '127.0.0.1:' . TEST_PORT, '-t', "$root/website", __FILE__], [0 => ['pipe', 'r'], 1 => ['file', 'NUL', 'w'], 2 => ['file', 'NUL', 'w']], $pipes, "$root/website");
$up = false;
for ($i = 0; $i < 50 && is_resource($web); $i++) {
	usleep(200000);
	$ch = curl_init('http://127.0.0.1:' . TEST_PORT . '/terms');
	curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 5]);
	curl_exec($ch);
	// (and the answer is our own server's: a php -S that could not take the port has ended)
	$up = (int)curl_getinfo($ch, CURLINFO_RESPONSE_CODE) === 200 && proc_get_status($web)['running'];
	curl_close($ch);
	if ($up) {
		break;
	}
}
try {
	if (check($up, 'the test server answers on port ' . TEST_PORT)) {
		$guest = new Browser('http://127.0.0.1:' . TEST_PORT);
		[$s, $b] = $guest->request('GET', '/founder');
		check($s === 200 && $clean($b) && str_contains($b, NOTE) && !str_contains($b, 'Become a Founder') && str_contains($b, 'Founder Packs'), "/founder shows the note in its own box, not the packs ($s)");
		[$s, $b] = $guest->request('GET', '/vip');
		check($s === 200 && $clean($b) && str_contains($b, NOTE) && !str_contains($b, '+10% Experience'), "/vip shows the note, not the perks ($s)");
		[$s, $b] = $guest->request('GET', '/coins');
		check($s === 200 && $clean($b) && str_contains($b, 'Lunari Packages') && !str_contains($b, NOTE), "Buy Lunari for a visitor still lists the packages (no table is read) ($s)");
		[$s, $b] = $guest->request('POST', '/payments/webhook/stripe', null, '{"id":"evt_p5_schema","type":"checkout.session.completed"}');
		check($s === 503 && str_contains($b, '"result":"payments are being updated, retry later"'), "a webhook is answered 503 \"retry later\" ($s)");
		$name = 'Bot Tester 3';
		[$s, $b] = $guest->request('GET', '/characters/' . rawurlencode($name));
		check($s === 200 && $clean($b) && str_contains($b, $name), "a character page still works (the VIP and Founder rows are left out) ($s)");

		preg_match('/password: (\S+)/', (string)@file_get_contents("$root/setup/bot-accounts.local.sql"), $m);
		$user = new Browser('http://127.0.0.1:' . TEST_PORT);
		if (check(($m[1] ?? '') !== '' && $user->login('@bot3', $m[1]), "Bot Tester 3's account logs in on the test server (website login only)")) {
			[$s, $b] = $user->request('GET', '/account/manage');
			check($s === 200 && $clean($b) && str_contains($b, NOTE) && str_contains($b, 'Lunari and VIP'), "the account page shows the note in the Lunari and VIP box ($s)");
			[$s, $b] = $user->request('GET', '/coins');
			check($s === 200 && $clean($b) && str_contains($b, NOTE) && str_contains($b, 'Buy Lunari') && !str_contains($b, 'name="package"'), "Buy Lunari for a logged-in player shows the note, not the buy form ($s)");
			[$s, $b] = $user->request('GET', '/coins/return?order=LN-0000000000000000');
			check($s === 200 && $clean($b) && str_contains($b, NOTE) && str_contains($b, 'you do not need to pay again'), "the return page after paying says the order is safe ($s)");
			[$s, $b] = $user->request('POST', '/founder', ['package' => 'f_crescent', 'provider' => 'paypal']);
			check($clean($b) && str_contains($b, NOTE) && $s !== 302, "buying is refused before any order is made (no redirect to a provider) ($s)");
		}
	}
} finally {
	if (is_resource($web)) {
		$status = proc_get_status($web);
		if (!empty($status['pid'])) {
			exec('taskkill /F /T /PID ' . (int)$status['pid'] . ' 2>NUL'); // only the server this test started
		}
		proc_close($web);
	}
}

// --- 3. the live site as it is ---------------------------------------------------------------------------------------------
echo "--- 3. the live site (current schema) ---\n";
$liveSite = new Browser(SITE);
foreach (['/founder' => 'Become a Founder', '/vip' => '+10% Experience', '/coins' => 'Lunari Packages'] as $page => $want) {
	[$s, $b] = $liveSite->request('GET', $page);
	check($s === 200 && str_contains($b, $want) && !str_contains($b, NOTE), "$page as usual, no note ($s)");
}

// --- 4. the sources ----------------------------------------------------------------------------------------------------
echo "--- 4. the sources ---\n";
$callers = [];
$ensure = [];
$it = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($root . '/website/plugins', FilesystemIterator::SKIP_DOTS));
foreach ($it as $f) {
	if ($f->getExtension() !== 'php') {
		continue;
	}
	$src = (string)file_get_contents($f->getPathname());
	$rel = str_replace('\\', '/', substr($f->getPathname(), strlen($root) + 1));
	if (str_contains($src, 'Payments::migrate(') && !str_ends_with($rel, 'lib/Payments.php')) {
		$callers[] = $rel;
	}
	if (preg_match('/Payments::ensureSchema\(/', $src) && !str_ends_with($rel, 'lib/Payments.php')) {
		$ensure[] = $rel;
	}
}
check($callers === [], 'no page, hook or admin page migrates' . ($callers ? ': ' . implode(', ', $callers) : ''));
check($ensure === [], 'no page or hook calls ensureSchema() (they read schemaReady() and show the note)' . ($ensure ? ': ' . implode(', ', $ensure) : ''));
$boot = (string)file_get_contents($root . '/setup/myaac-bootstrap.php');
check(str_contains($boot, '\LunarisPayments\Payments::migrate();') && !str_contains($boot, 'Payments::ensureSchema()'), 'the installer (setup/myaac-bootstrap.php) migrates');
$install = (string)file_get_contents($root . '/deploy/linux/install.sh');
check(str_contains($install, 'php "$BASE/setup/myaac-bootstrap.php"'), 'install.sh runs the installer on every run');

echo "$passed passed, $failed failed\n";
exit($failed ? 1 : 0);
