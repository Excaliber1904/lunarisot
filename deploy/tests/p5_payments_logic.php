<?php
/**
 * Payments logic test (website/plugins/lunaris-payments) on a scratch database: no website, game or payment mock
 * needed, so it can run while those are busy.
 *
 * It makes test_lunaris_payments (accounts, account_bans, store_history, coins_transactions, lunaris_founders and
 * players copied EMPTY from the live database with CREATE TABLE ... LIKE, then the plugin's own tables made by
 * Payments::ensureSchema), points the plugin at it for this run only (its own $db and key file with made-up
 * secrets), sends it webhooks signed the way the providers sign them (deploy/tests/payments-mock/lib.php) and
 * checks every coin. The live database is only read (table layouts). The scratch database is dropped at the end.
 *
 *   tools\php\php.exe deploy\tests\p5_payments_logic.php
 *
 * Covers the security pass (deploy/WEBSITE-PLAN.md section 5): S3 NOWPayments credits only a "finished" deposit
 * that covers the amount.
 */

require __DIR__ . '/payments-mock/lib.php'; // defines MYAAC, loads Json.php, signs like the providers

use LunarisPayments\Payments;
use LunarisPayments\Providers\Provider;
use LunarisPayments\UserError;

const SCRATCH = 'test_lunaris_payments';
const GOD = 9001;       // the lock character's player id
const ADMIN = 1;        // admin account id written into the ledger

$root = dirname(__DIR__, 2);
$passed = 0;
$failed = 0;
$paymentLog = [];

function check(bool $ok, string $what): bool
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? '  ok   ' : '  FAIL ') . $what . PHP_EOL;
	return $ok;
}

// ---------------------------------------------------------------------------------------------- the plugin's world
// MyAAC is not loaded: the few things the plugin uses from it are stood in for here
$tmp = sys_get_temp_dir() . DIRECTORY_SEPARATOR . 'lunaris-p5-' . bin2hex(random_bytes(4));
mkdir($tmp . '/cache/paypal-certs', 0777, true);
define('BASE', $root . '/website/');
define('BASE_URL', 'http://127.0.0.1:8080/');
define('CACHE', $tmp . '/cache/');

function fetchDatabaseConfig(string $name, &$value): bool
{
	$value = null;
	return false; // the schema is new every run: ensureSchema makes the tables
}

function registerDatabaseConfig(string $name, $value): void
{
}

function updateDatabaseConfig(string $name, $value): void
{
}

function log_append(string $file, string $line): void
{
	$GLOBALS['paymentLog'][] = $line;
}

function getLink(string $page): string
{
	return BASE_URL . $page;
}

function setting(string $key): mixed
{
	return false; // mail off: receipts are only logged
}

function _mail(...$args): bool
{
	return false;
}

/** Made-up keys for this run only (never the real key file). */
function keys(): array
{
	static $keys;
	return $keys ??= [
		'stripe' => 'whsec_p5_' . bin2hex(random_bytes(16)),
		'paypal' => 'WH-P5-' . strtoupper(bin2hex(random_bytes(8))),
		'nowpayments' => bin2hex(random_bytes(16)),
	];
}

/** Writes the scratch key file and makes the plugin read it again. */
function useMode(string $mode): void
{
	global $tmp, $config;
	$file = $tmp . '/payments.local.php';
	file_put_contents($file, '<?php return ' . var_export([
		'mode' => $mode,
		'providers' => [
			'stripe' => ['enabled' => true, 'secret_key' => 'sk_test_p5', 'webhook_secret' => keys()['stripe']],
			'paypal' => ['enabled' => true, 'client_id' => 'p5', 'client_secret' => 'p5', 'webhook_id' => keys()['paypal']],
			'nowpayments' => ['enabled' => true, 'api_key' => 'p5', 'ipn_secret' => keys()['nowpayments']],
		],
		'lock_banned_by' => 'GOD',
		'api_base' => ['paypal' => MOCK_BASE . '/paypal'], // sandbox only: the mock certificate's host
	], true) . ';');
	$config['lunaris_payments_config'] = $file;
	\Closure::bind(static function (): void {
		self::$config = null;
		self::$providers = [];
	}, null, Payments::class)();
}

$config = ['lua' => ['serverName' => 'LunarisOT']];
$lib = getenv('LUNARIS_PAYMENTS_LIB') ?: $root . '/website/plugins/lunaris-payments/lib'; // another copy, e.g. the last commit's
foreach (['Http.php', 'Payments.php', 'providers/Provider.php', 'providers/Stripe.php', 'providers/PayPal.php', 'providers/NowPayments.php'] as $file) {
	require_once $lib . '/' . $file; // not bootstrap.php: the page helpers (Ui.php) are not needed here
}

// ---------------------------------------------------------------------------------------------- scratch database
$site = (static function () use ($root): array {
	$config = [];
	require $root . '/website/config.local.php';
	return $config;
})();
$live = (string)$site['database_name'];
if ($live === SCRATCH || !str_starts_with(SCRATCH, 'test_')) {
	exit("refusing: the scratch database must be a test_ database other than the live one\n");
}
$connect = static fn(string $database = '') => new PDO('mysql:host=' . ($site['database_host'] ?? '127.0.0.1') . ';port=' . ($site['database_port'] ?? 3306)
	. ($database !== '' ? ';dbname=' . $database : '') . ';charset=utf8mb4', (string)$site['database_user'], (string)$site['database_password'],
	[PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$server = $connect();
unset($site);
$server->exec('DROP DATABASE IF EXISTS `' . SCRATCH . '`');
$server->exec('CREATE DATABASE `' . SCRATCH . '` CHARACTER SET utf8mb4');
register_shutdown_function(static function () use ($server, $tmp): void {
	$GLOBALS['db'] = null; // closes the plugin's connection (and any transaction left open) so the drop never waits
	$server->exec('DROP DATABASE IF EXISTS `' . SCRATCH . '`');
	$files = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($tmp, FilesystemIterator::SKIP_DOTS), RecursiveIteratorIterator::CHILD_FIRST);
	foreach ($files as $file) {
		$file->isDir() ? rmdir($file->getPathname()) : unlink($file->getPathname());
	}
	rmdir($tmp);
	echo 'Scratch database ' . SCRATCH . " dropped.\n";
});
foreach (['accounts', 'account_bans', 'store_history', 'coins_transactions', 'lunaris_founders', 'players'] as $table) {
	$server->exec('CREATE TABLE `' . SCRATCH . "`.`{$table}` LIKE `{$live}`.`{$table}`");
}
$db = $connect(SCRATCH); // the plugin's database for this run (Payments::db() reads the global $db)
$db->exec("INSERT INTO `players` (`id`, `name`, `group_id`, `account_id`, `conditions`) VALUES (" . GOD . ", 'GOD', 6, 1, '')");
useMode('sandbox');
Payments::ensureSchema();

// the mock PayPal certificate, where PayPal::certificate() keeps downloaded ones (so nothing is downloaded)
$certUrl = MOCK_BASE . '/paypal/v1/notifications/certs/CERT-mock';
file_put_contents(CACHE . 'paypal-certs/' . hash('sha256', $certUrl) . '.pem', paypal_mock_keys()[1]);

// ---------------------------------------------------------------------------------------------- helpers
function one(string $sql, array $args = []): mixed
{
	$stmt = $GLOBALS['db']->prepare($sql);
	$stmt->execute($args);
	return $stmt->fetchColumn();
}

function coins(int $account): int
{
	return (int)one('SELECT `coins` FROM `accounts` WHERE `id` = ?', [$account]);
}

function setCoins(int $account, int $coins): void
{
	$GLOBALS['db']->prepare('UPDATE `accounts` SET `coins` = ? WHERE `id` = ?')->execute([$coins, $account]); // e.g. spent in the game
}

function payment(int $id): array
{
	return Payments::paymentById($id);
}

function locked(int $account): bool
{
	return Payments::isLocked($account);
}

/** A new account with no coins. */
function account(): int
{
	static $next = 501;
	$id = $next++;
	$GLOBALS['db']->prepare("INSERT INTO `accounts` (`id`, `name`, `password`, `email`) VALUES (?, ?, '', ?)")->execute([$id, "p5-{$id}", "p5-{$id}@example.invalid"]);
	return $id;
}

/** A pending order, as Payments::createOrder leaves it once the provider made the checkout. */
function order(int $account, string $provider, string $packageId): array
{
	$package = Payments::package($packageId);
	$ref = 'LN-P5' . strtoupper(bin2hex(random_bytes(6)));
	$checkout = ['stripe' => 'cs_test_' . bin2hex(random_bytes(12)), 'paypal' => strtoupper(bin2hex(random_bytes(8))), 'nowpayments' => (string)random_int(4000000000, 4999999999)][$provider];
	$GLOBALS['db']->prepare('INSERT INTO `lunaris_payments` (`order_ref`, `account_id`, `provider`, `package_id`, `coins`, `amount_cents`, `currency`, `sandbox`, `provider_ref`, `email`, `ip`, `created_at`, `updated_at`)
		VALUES (?, ?, ?, ?, ?, ?, ?, 1, ?, ?, ?, ?, ?)')
		->execute([$ref, $account, $provider, $packageId, $package['total'], $package['cents'], Payments::currency(), $checkout, "p5-{$account}@example.invalid", '127.0.0.1', time(), time()]);
	return Payments::paymentByRef($ref);
}

/** @return array{0: int, 1: string} what the webhook answered */
function nowpayments(array $ipn, ?string $raw = null): array
{
	$body = $raw ?? json_encode($ipn, JSON_UNESCAPED_SLASHES);
	return Payments::handleWebhook('nowpayments', ['x-nowpayments-sig' => nowpayments_signature($body, keys()['nowpayments'])], $body, '127.0.0.1');
}

/** An IPN for a NOWPayments order: $paid of $asked BTC. */
function ipn(array $order, string $status, int $paymentId, float|string $asked, float|string $paid): array
{
	return ['payment_id' => $paymentId, 'invoice_id' => (int)$order['provider_ref'], 'payment_status' => $status, 'pay_address' => 'p5-address',
		'price_amount' => (float)Provider::money((int)$order['amount_cents']), 'price_currency' => 'usd', 'pay_amount' => $asked, 'actually_paid' => $paid,
		'pay_currency' => 'btc', 'order_id' => $order['order_ref'], 'outcome_amount' => $paid, 'outcome_currency' => 'btc'];
}

// ================================================================================================ S3
echo "S3 NOWPayments: only a \"finished\" deposit that covers the amount pays\n";
$cases = [
	['0.00012345', '0.00012345', 0], ['1.2e-5', '0.000012', 0], ['0.000012', '1.2E-5', 0], ['1e2', '100.00', 0], ['0', '-0.0', 0],
	['0.1', '0.10000000000000001', -1], ['0.0024', '0.0023999999999999999', 1], ['155.38559757', '155.3855975', 1], ['9.99', '10', -1],
	['-1', '0', -1], ['2.5E+3', '2499.9999', 1], ['0.00012', '0.0024', -1],
];
$compare = is_callable([Provider::class, 'compareDecimals']) ? [Provider::class, 'compareDecimals'] : static fn() => false; // false: an older plugin
$exact = true;
foreach ($cases as [$a, $b, $want]) {
	$exact = $exact && $compare($a, $b) === $want && $compare($b, $a) === -$want;
}
check($exact, 'decimals compared exactly as written (1.2e-5 = 0.000012; 0.1 < 0.10000000000000001, which floats call equal)');
check($compare(null, '1') === null && $compare('1', '') === null && $compare('0x10', '1') === null && $compare(0.5, '1') === null && $compare('1e1234567', '1') === null,
	'anything that is not a written decimal: no answer (not "paid")');

// the reviewer's case: a p6000 order (7,200 Lunari, $239.99) paid with 5% of the BTC asked
$buyer = account();
$o = order($buyer, 'nowpayments', 'p6000');
[$status, $result] = nowpayments(ipn($o, 'confirmed', 5100000001, 0.0024, 0.00012));
check($status === 200 && $result === 'ignored' && coins($buyer) === 0 && payment((int)$o['id'])['status'] === 'pending', '"confirmed" for 5% of the price: ignored, no coins (it credited 7,200 before)');
[, $result] = nowpayments(ipn($o, 'sending', 5100000001, 0.0024, 0.00012));
check($result === 'ignored' && coins($buyer) === 0, '"sending" for it: ignored, no coins');
[, $result] = nowpayments(ipn($o, 'partially_paid', 5100000001, 0.0024, 0.00012));
check($result === 'review' && payment((int)$o['id'])['status'] === 'review' && coins($buyer) === 0, '"partially_paid": sent to review');
[, $result] = nowpayments(ipn($o, 'finished', 5100000001, 0.0024, 0.00012));
$p = payment((int)$o['id']);
check($result === 'ignored' && $p['status'] === 'review' && (int)$p['coins_credited'] === 0 && coins($buyer) === 0, 'then marked "finished" in the dashboard: stays in review, no coins');

$o = order($buyer, 'nowpayments', 'p6000');
[, $result] = nowpayments(ipn($o, 'finished', 5100000002, 0.0024, 0.0023));
$p = payment((int)$o['id']);
check($result === 'review' && $p['status'] === 'review' && str_contains($p['note'], 'finished with 0.0023 btc paid of 0.0024 btc') && coins($buyer) === 0, '"finished" with less than asked: review ("finished with 0.0023 btc paid of 0.0024 btc"), no coins');

$o = order($buyer, 'nowpayments', 'p750');
$raw = '{"payment_id":5100000003,"invoice_id":' . (int)$o['provider_ref'] . ',"payment_status":"finished","price_amount":29.99,"price_currency":"usd",'
	. '"pay_amount":0.10000000000000001,"actually_paid":0.1,"pay_currency":"ltc","order_id":"' . $o['order_ref'] . '"}';
[, $result] = nowpayments([], $raw);
check($result === 'review' && coins($buyer) === 0, '"finished" a hair short (0.1 of 0.10000000000000001; floats call them equal): review');

$o = order($buyer, 'nowpayments', 'p750');
$raw = '{"payment_id":5100000004,"invoice_id":' . (int)$o['provider_ref'] . ',"payment_status":"finished","price_amount":29.99,"price_currency":"usd",'
	. '"pay_amount":1.2e-5,"actually_paid":0.000012,"pay_currency":"btc","order_id":"' . $o['order_ref'] . '"}';
[, $result] = nowpayments([], $raw);
check($result === 'credited' && coins($buyer) === 790 && payment((int)$o['id'])['status'] === 'paid', '"finished" with exactly the amount (written 1.2e-5 and 0.000012): +790');

$o = order($buyer, 'nowpayments', 'p250');
[, $result] = nowpayments(ipn($o, 'finished', 5100000005, '0.0008', '0.00080001'));
check($result === 'credited' && coins($buyer) === 1040, '"finished" with a little more than asked (amounts sent as strings): +250');

$o = order($buyer, 'nowpayments', 'p250');
$ipn = ipn($o, 'finished', 5100000006, 0.0008, 0.0008);
unset($ipn['actually_paid']);
[, $result] = nowpayments($ipn);
check($result === 'review' && coins($buyer) === 1040, '"finished" without actually_paid: review');

// a Founder pack paid in crypto: recorded only by the full "finished"
$o = order($buyer, 'nowpayments', 'f_crescent');
[, $result] = nowpayments(ipn($o, 'sending', 5100000007, 0.0007, 0.0007));
check($result === 'ignored' && (int)one('SELECT COUNT(*) FROM `lunaris_founders` WHERE `payment_id` = ?', [$o['id']]) === 0, 'Founder pack: "sending" records nothing');
[, $result] = nowpayments(ipn($o, 'finished', 5100000007, 0.0007, 0.0007));
check($result === 'credited' && (int)one('SELECT COUNT(*) FROM `lunaris_founders` WHERE `payment_id` = ? AND `revoked` = 0', [$o['id']]) === 1 && coins($buyer) === 1040,
	'Founder pack: "finished" with the full amount records the pack (no coins before the launch)');

// ================================================================================================
echo "{$passed} passed, {$failed} failed\n";
if ($failed > 0) {
	echo "Plugin log:\n  " . implode("\n  ", array_slice($paymentLog, -15)) . "\n";
}
exit($failed > 0 ? 1 : 0);
