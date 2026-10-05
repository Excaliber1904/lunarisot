<?php
/**
 * Payments logic test (website/plugins/lunaris-payments) on a scratch database: no website, game or payment mock
 * needed, so it can run while those are busy.
 *
 * It makes test_lunaris_payments (accounts, account_bans, store_history, coins_transactions, lunaris_founders and
 * players copied EMPTY from the live database with CREATE TABLE ... LIKE, then the plugin's own tables made by
 * Payments::migrate, the installer's step), points the plugin at it for this run only (its own $db and key file with made-up
 * secrets), sends it webhooks signed the way the providers sign them (deploy/tests/payments-mock/lib.php) and
 * checks every coin. The live database is only read (table layouts). The scratch database is dropped at the end.
 *
 *   tools\php\php.exe deploy\tests\p5_payments_logic.php
 *
 * Covers the security pass (deploy/WEBSITE-PLAN.md section 5): S3 NOWPayments credits only a "finished" deposit
 * that covers the amount; S4 the chargeback lock stays while another reversed payment of the account misses coins;
 * S5 a refund made while a dispute is open keeps its coins when the dispute closes; PayPal: a signed delivery serves
 * one event (a body forged to the same CRC32 is refused) and only within its transmission time window; Stripe: the
 * event's livemode must match the payments mode; Admin > Payments refuses to refund a charged-back payment. Stripe
 * Managed Payments (the owner's choice, 2026-10-04): the checkout's fields, and the order finished on the return page
 * (credited once even when the webhook follows) against a local stand-in for Stripe's API on port 8097. S6 (the owner,
 * 2026-10-04): a refund that takes back Lunari already spent locks the account as a chargeback does, except one the
 * admin made or marked (which also lifts a lock the provider's webhook for it put first); every payment that misses
 * spent coins holds the one ban, an admin's unlock releases them for good, and a lock with the old wording still counts.
 * Astra's review 02 (deploy/reviews/astra, rounds 1 and 2): events out of order, Founder packs, refunds and disputes
 * together, owner D79/D82; its locking fixes (A-16, A-22, A-23) against a second process that holds the rows another
 * request would (deploy/tests/p5_payments_holder.php).
 *
 * LUNARIS_PAYMENTS_LIB=<folder> runs it against another copy of the plugin's lib (e.g. the last commit's, to see
 * the old code fail).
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
	return false; // the schema is new every run: Payments::migrate makes the tables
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

/**
 * Writes the scratch key file and makes the plugin read it again. $stripeBase: where Stripe's API is (by default a
 * port that refuses at once; the Managed Payments section points it at its local stub), $managed: Managed Payments.
 */
function useMode(string $mode, string $stripeBase = 'http://127.0.0.1:9/stripe', bool $managed = false): void
{
	global $tmp, $config;
	$file = $tmp . '/payments.local.php';
	file_put_contents($file, '<?php return ' . var_export([
		'mode' => $mode,
		'providers' => [
			'stripe' => ['enabled' => true, 'secret_key' => 'sk_test_p5', 'webhook_secret' => keys()['stripe'], 'managed_payments' => $managed],
			'paypal' => ['enabled' => true, 'client_id' => 'p5', 'client_secret' => 'p5', 'webhook_id' => keys()['paypal']],
			'nowpayments' => ['enabled' => true, 'api_key' => 'p5', 'ipn_secret' => keys()['nowpayments']],
		],
		'lock_banned_by' => 'GOD',
		// sandbox only: the mock certificate's host; no provider API is ever called from here (port 9 refuses at once)
		'api_base' => ['paypal' => MOCK_BASE . '/paypal', 'stripe' => $stripeBase, 'nowpayments' => 'http://127.0.0.1:9/nowpayments'],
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
// the installer's step (an older lib, LUNARIS_PAYMENTS_LIB, still migrated in ensureSchema)
method_exists(Payments::class, 'migrate') ? Payments::migrate() : Payments::ensureSchema();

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

/** @return array{0: int, 1: string} what the webhook answered */
function stripe(string $type, array $object, ?bool $livemode = false, ?string $eventId = null): array
{
	$event = ['id' => $eventId ?? 'evt_' . bin2hex(random_bytes(12)), 'object' => 'event', 'type' => $type, 'livemode' => $livemode, 'created' => time(), 'data' => ['object' => $object]];
	if ($livemode === null) {
		unset($event['livemode']);
	}
	$body = json_encode($event, JSON_UNESCAPED_SLASHES);
	return Payments::handleWebhook('stripe', ['stripe-signature' => stripe_signature($body, keys()['stripe'])], $body, '127.0.0.1');
}

/** @return array{0: int, 1: string, 2: string, 3: array} what the webhook answered, the body and the headers sent */
function paypal(string $type, array $resource, ?string $transmission = null, ?int $time = null): array
{
	$body = json_encode(['id' => 'WH-P5-' . strtoupper(bin2hex(random_bytes(10))), 'event_version' => '1.0', 'create_time' => gmdate('Y-m-d\TH:i:s\Z'),
		'resource_type' => 'mock', 'event_type' => $type, 'resource' => $resource], JSON_UNESCAPED_SLASHES);
	$headers = array_change_key_case(paypal_headers($body, keys()['paypal'], $transmission, $time), CASE_LOWER);
	return [...Payments::handleWebhook('paypal', $headers, $body, '127.0.0.1'), $body, $headers];
}

/**
 * $body with its placeholder characters changed (only their low 5 bits: the result stays between ` and DEL, all
 * fine inside a JSON string) so that its CRC32 is $target. CRC32 is affine over the bits: flipping a set of bits
 * changes it by the XOR of what each flip changes, so the flips are found by Gaussian elimination over GF(2).
 */
function crc32_forge(string $body, string $placeholder, int $target): ?string
{
	$at = strpos($body, $placeholder);
	$bits = strlen($placeholder) * 5;
	$flip = static function (string $s, int $i) use ($at): string {
		$s[$at + intdiv($i, 5)] = chr(ord($s[$at + intdiv($i, 5)]) ^ (1 << $i % 5));
		return $s;
	};
	$base = crc32($body);
	$basis = []; // highest bit => [change of the CRC, which flips make it]
	for ($i = 0; $i < $bits; $i++) {
		[$v, $mask] = [crc32($flip($body, $i)) ^ $base, 1 << $i];
		for ($bit = 31; $bit >= 0 && $v !== 0; $bit--) {
			if (($v >> $bit & 1) === 0) {
				continue;
			}
			if (!isset($basis[$bit])) {
				$basis[$bit] = [$v, $mask];
				break;
			}
			$v ^= $basis[$bit][0];
			$mask ^= $basis[$bit][1];
		}
	}
	[$want, $mask] = [$target ^ $base, 0];
	for ($bit = 31; $bit >= 0; $bit--) {
		if (($want >> $bit & 1) === 1) {
			if (!isset($basis[$bit])) {
				return null;
			}
			$want ^= $basis[$bit][0];
			$mask ^= $basis[$bit][1];
		}
	}
	for ($i = 0; $i < $bits; $i++) {
		if ($mask >> $i & 1) {
			$body = $flip($body, $i);
		}
	}
	return $body;
}

/** A completed PayPal capture of the order (what PAYMENT.CAPTURE.COMPLETED carries). */
function capture(array $order): array
{
	return ['id' => 'CAP' . strtoupper(bin2hex(random_bytes(7))), 'status' => 'COMPLETED', 'amount' => ['currency_code' => 'USD', 'value' => Provider::money((int)$order['amount_cents'])],
		'custom_id' => $order['order_ref'], 'supplementary_data' => ['related_ids' => ['order_id' => $order['provider_ref']]]];
}

/** A card payment (Stripe) completed and credited; returns the payment row. */
function paidStripe(int $account, string $packageId): array
{
	$o = order($account, 'stripe', $packageId);
	stripe('checkout.session.completed', ['id' => $o['provider_ref'], 'object' => 'checkout.session', 'client_reference_id' => $o['order_ref'], 'payment_status' => 'paid',
		'amount_total' => (int)$o['amount_cents'], 'currency' => 'usd', 'payment_intent' => 'pi_p5_' . bin2hex(random_bytes(8)), 'metadata' => ['order' => $o['order_ref']]]);
	return payment((int)$o['id']);
}

/** A PayPal payment captured and credited; returns the payment row. */
function paidPayPal(int $account, string $packageId): array
{
	$o = order($account, 'paypal', $packageId);
	paypal('PAYMENT.CAPTURE.COMPLETED', capture($o));
	return payment((int)$o['id']);
}

function lastEvent(): array
{
	return $GLOBALS['db']->query('SELECT * FROM `lunaris_payment_events` ORDER BY `id` DESC LIMIT 1')->fetch(PDO::FETCH_ASSOC);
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

// ================================================================================================ S4
echo "S4 chargeback lock: one ban per account, kept while another reversed payment misses coins\n";
// the reviewer's case with PayPal: P1 (250) and P2 (7,200) paid, everything spent, P1 disputed, P2 reversed, then the
// buyer cancels the P1 dispute
$a = account();
$q1 = paidPayPal($a, 'p250');
$q2 = paidPayPal($a, 'p6000');
check($q1['status'] === 'paid' && $q2['status'] === 'paid' && coins($a) === 7450, 'PayPal: two payments, 250 + 7,200 Lunari');
setCoins($a, 0); // spent in the game
paypal('CUSTOMER.DISPUTE.CREATED', ['dispute_id' => 'PP-P5-1', 'reason' => 'MERCHANDISE_OR_SERVICE_NOT_RECEIVED', 'disputed_transactions' => [['seller_transaction_id' => $q1['provider_payment_id']]]]);
[, $result] = paypal('PAYMENT.CAPTURE.REVERSED', ['id' => 'RV-P5-1', 'custom_id' => $q2['order_ref'],
	'links' => [['rel' => 'up', 'href' => 'https://api-m.sandbox.paypal.com/v2/payments/captures/' . $q2['provider_payment_id']]]]);
$q1 = payment((int)$q1['id']);
$q2 = payment((int)$q2['id']);
check($result === 'charged_back' && (int)$q1['locked'] === 1 && (int)$q2['locked'] === 1 && (int)$q1['dispute_short'] === 250 && (int)$q2['dispute_short'] === 7200 && locked($a)
	&& (int)one('SELECT COUNT(*) FROM `account_bans` WHERE `account_id` = ?', [$a]) === 1, 'both reversed with the coins spent: one ban, held by both payments (2026-10-04: every payment that misses spent coins holds it)');
check(str_contains(lastEvent()['message'], 'already locked by another reversed payment'), 'the second reversal says the account was already locked');
[, $result] = paypal('CUSTOMER.DISPUTE.RESOLVED', ['dispute_id' => 'PP-P5-1', 'dispute_outcome' => ['outcome_code' => 'CANCELED_BY_BUYER'],
	'disputed_transactions' => [['seller_transaction_id' => $q1['provider_payment_id']]]]);
$q1 = payment((int)$q1['id']);
$q2 = payment((int)$q2['id']);
check($result === 'dispute_won' && locked($a) && (int)$q2['locked'] === 1 && (int)$q1['locked'] === 0 && $q1['status'] === 'paid' && coins($a) === 0,
	'the buyer cancels the first dispute: the account stays locked (it was unlocked before), the reversed P2 holds the lock now');
check(str_contains(lastEvent()['message'], "account stays locked (payment {$q2['id']} is still reversed)"), 'the event log says why');
$refused = '';
try {
	Payments::createOrder($a, 'p5@example.invalid', 'p250', 'stripe', '127.0.0.1');
} catch (UserError $ex) {
	$refused = $ex->getMessage();
}
check(str_contains($refused, 'locked because of a reversed or refunded payment'), 'the locked account still cannot buy');

// Stripe: two disputes with the coins spent, the first one won, then the second
$s = account();
$c1 = paidStripe($s, 'p250');
$c2 = paidStripe($s, 'p6000');
setCoins($s, 0);
stripe('charge.dispute.created', ['id' => 'dp_p5_1', 'payment_intent' => $c1['provider_payment_id'], 'reason' => 'fraudulent']);
stripe('charge.dispute.created', ['id' => 'dp_p5_2', 'payment_intent' => $c2['provider_payment_id'], 'reason' => 'fraudulent']);
[, $result] = stripe('charge.dispute.closed', ['id' => 'dp_p5_1', 'payment_intent' => $c1['provider_payment_id'], 'status' => 'won']);
check($result === 'dispute_won' && locked($s) && (int)payment((int)$c2['id'])['locked'] === 1, 'Stripe: the first of two disputes won: still locked, the second payment holds the lock');
[, $result] = stripe('charge.dispute.closed', ['id' => 'dp_p5_2', 'payment_intent' => $c2['provider_payment_id'], 'status' => 'won']);
$c2 = payment((int)$c2['id']);
check($result === 'dispute_won' && !locked($s) && (int)$c2['locked'] === 0 && $c2['status'] === 'paid' && str_contains(lastEvent()['message'], 'account unlocked'),
	'the second dispute won too: unlocked');

// the other order: the second dispute won first (it never held the lock), then the first
$t = account();
$d1 = paidStripe($t, 'p250');
$d2 = paidStripe($t, 'p750');
setCoins($t, 0);
stripe('charge.dispute.created', ['id' => 'dp_p5_3', 'payment_intent' => $d1['provider_payment_id'], 'reason' => 'fraudulent']);
stripe('charge.dispute.created', ['id' => 'dp_p5_4', 'payment_intent' => $d2['provider_payment_id'], 'reason' => 'fraudulent']);
stripe('charge.dispute.closed', ['id' => 'dp_p5_4', 'payment_intent' => $d2['provider_payment_id'], 'status' => 'won']);
check(locked($t) && (int)payment((int)$d1['id'])['locked'] === 1, 'the second dispute won first: still locked by the first');
stripe('charge.dispute.closed', ['id' => 'dp_p5_3', 'payment_intent' => $d1['provider_payment_id'], 'status' => 'won']);
check(!locked($t), 'then the first: unlocked');

// another chargeback whose coins were all taken back does not keep the lock
$u = account();
$e1 = paidStripe($u, 'p250');
$e2 = paidStripe($u, 'p750');
setCoins($u, 790); // 250 spent
stripe('charge.dispute.created', ['id' => 'dp_p5_5', 'payment_intent' => $e2['provider_payment_id'], 'reason' => 'fraudulent']); // 790 there: all taken
stripe('charge.dispute.created', ['id' => 'dp_p5_6', 'payment_intent' => $e1['provider_payment_id'], 'reason' => 'fraudulent']); // 250 short: locked
check(locked($u) && (int)payment((int)$e2['id'])['dispute_short'] === 0 && (int)payment((int)$e1['id'])['locked'] === 1, 'one reversal fully taken back, one short: locked by the short one');
stripe('charge.dispute.closed', ['id' => 'dp_p5_6', 'payment_intent' => $e1['provider_payment_id'], 'status' => 'won']);
check(!locked($u) && payment((int)$e2['id'])['status'] === 'chargeback', 'its dispute won: unlocked (the other reversal misses no coins)');

// ================================================================================================ S5
echo "S5 refund made while a dispute is open: its share stays taken when the dispute closes\n";
// p6000: 7,200 Lunari for $239.99 (23999 cents); half refunded = 12000 cents = ceil(7200 * 12000 / 23999) = 3,601 Lunari
$dispute = static fn(array $p, string $dp) => stripe('charge.dispute.created', ['id' => $dp, 'payment_intent' => $p['provider_payment_id'], 'reason' => 'general']);
$refund = static fn(array $p, int $cents) => stripe('charge.refunded', ['id' => 'ch_' . $p['order_ref'], 'payment_intent' => $p['provider_payment_id'], 'amount' => 23999, 'amount_refunded' => $cents, 'currency' => 'usd']);
$close = static fn(array $p, string $dp, string $status) => stripe('charge.dispute.closed', ['id' => $dp, 'payment_intent' => $p['provider_payment_id'], 'status' => $status]);

$v = account();
$f = paidStripe($v, 'p6000');
$dispute($f, 'dp_p5_10');
[, $result] = $refund($f, 23999);
$f = payment((int)$f['id']);
check(coins($v) === 0 && $result === 'refunded' && $f['status'] === 'chargeback' && (int)$f['refunded_cents'] === 23999 && (int)$f['refund_coins'] === 0,
	'dispute (7,200 taken), then a full refund: nothing more to take, still "chargeback"');
[, $result] = $close($f, 'dp_p5_10', 'warning_closed');
$f = payment((int)$f['id']);
check($result === 'dispute_won' && coins($v) === 0 && $f['status'] === 'refunded' && (int)$f['refund_coins'] === 7200 && (int)$f['dispute_coins'] === 0,
	'the inquiry closes for us: balance stays 0 (it gave the 7,200 back before), status refunded');

$w = account();
$g = paidStripe($w, 'p6000');
$dispute($g, 'dp_p5_11');
$refund($g, 12000);
[, $result] = $close($g, 'dp_p5_11', 'won');
$g = payment((int)$g['id']);
check($result === 'dispute_won' && coins($w) === 3599 && $g['status'] === 'part_refunded' && (int)$g['refund_coins'] === 3601 && str_contains(lastEvent()['message'], '+3599 coins back, 3601 stay taken for the refund'),
	'half refunded during the dispute, dispute won: 3,599 back, 3,601 stay taken, part refunded');
$refund($g, 23999);
$g = payment((int)$g['id']);
check(coins($w) === 0 && $g['status'] === 'refunded' && (int)$g['refund_coins'] === 7200, 'the rest refunded later: the other 3,599 go, nothing taken twice');

$x = account();
$h = paidStripe($x, 'p6000');
$dispute($h, 'dp_p5_12');
$refund($h, 12000);
[, $result] = $close($h, 'dp_p5_12', 'lost');
$h = payment((int)$h['id']);
check($result === 'ignored' && coins($x) === 0 && $h['status'] === 'chargeback' && (int)$h['dispute_coins'] === 7200, 'half refunded, dispute lost (the player\'s favour): nothing comes back');

$y = account();
$k = paidStripe($y, 'p6000');
setCoins($y, 2200); // 5,000 spent
$dispute($k, 'dp_p5_13');
check(coins($y) === 0 && locked($y) && (int)payment((int)$k['id'])['dispute_short'] === 5000, '5,000 spent, dispute: the 2,200 left are taken, 5,000 short, locked');
$refund($k, 12000);
$close($k, 'dp_p5_13', 'won');
$k = payment((int)$k['id']);
check(coins($y) === 0 && $k['status'] === 'part_refunded' && (int)$k['refund_coins'] === 3601 && (int)$k['refund_short'] === 1401 && locked($y) && (int)$k['locked'] === 1
	&& str_contains(lastEvent()['message'], 'account stays locked: the refund misses 1401 spent coins'),
	'half refunded during it, dispute won: nothing back (the 2,200 cover part of the 3,601), 1,401 short for the refund: stays locked (a refund of spent coins locks, 2026-10-04)');
$z = account();
$l = paidStripe($z, 'p6000');
setCoins($z, 2200);
$refund($l, 12000);
$l = payment((int)$l['id']);
check(coins($z) === 0 && $l['status'] === 'part_refunded' && (int)$l['refund_coins'] === 3601 && (int)$l['refund_short'] === 1401 && locked($z) && (int)$l['locked'] === 1,
	'the same refund without a dispute ends the same way (0 Lunari, 3,601 refunded, 1,401 short, locked)');

$pq = account();
$n = paidPayPal($pq, 'p750');
paypal('CUSTOMER.DISPUTE.CREATED', ['dispute_id' => 'PP-P5-10', 'reason' => 'UNAUTHORISED', 'disputed_transactions' => [['seller_transaction_id' => $n['provider_payment_id']]]]);
paypal('PAYMENT.CAPTURE.REFUNDED', ['id' => 'RF-P5-10', 'amount' => ['currency_code' => 'USD', 'value' => '29.99'], 'custom_id' => $n['order_ref'],
	'seller_payable_breakdown' => ['total_refunded_amount' => ['currency_code' => 'USD', 'value' => '29.99']],
	'links' => [['rel' => 'up', 'href' => 'https://api-m.sandbox.paypal.com/v2/payments/captures/' . $n['provider_payment_id']]]]);
[, $result] = paypal('CUSTOMER.DISPUTE.RESOLVED', ['dispute_id' => 'PP-P5-10', 'dispute_outcome' => ['outcome_code' => 'CANCELED_BY_BUYER'],
	'disputed_transactions' => [['seller_transaction_id' => $n['provider_payment_id']]]]);
$n = payment((int)$n['id']);
check($result === 'dispute_won' && coins($pq) === 0 && $n['status'] === 'refunded' && (int)$n['refund_coins'] === 790, 'PayPal: refunded while the claim is open, the buyer cancels it: no coins back, refunded');

// ================================================================================================ PayPal replays
echo "PayPal: a signed delivery serves one event, within a window around its transmission time\n";
$mm = account();
$o1 = order($mm, 'paypal', 'p750');
$o2 = order($mm, 'paypal', 'p6000');
[$status, $result, $body1, $headers1] = paypal('PAYMENT.CAPTURE.COMPLETED', capture($o1));
check($status === 200 && $result === 'credited' && coins($mm) === 790 && lastEvent()['transmission'] === $headers1['paypal-transmission-id'],
	'a genuine delivery: credited, its transmission id kept with the event');

// someone who saw that delivery keeps its headers and swaps the body: the 7,200 Lunari order, padded to the same CRC32
$pad = str_repeat('`', 10);
$forged = crc32_forge(json_encode(['id' => 'WH-P5-FORGED-' . strtoupper(bin2hex(random_bytes(6))), 'event_version' => '1.0', 'create_time' => gmdate('Y-m-d\TH:i:s\Z'),
	'resource_type' => 'capture', 'event_type' => 'PAYMENT.CAPTURE.COMPLETED', 'resource' => capture($o2), 'pad' => $pad], JSON_UNESCAPED_SLASHES), $pad, crc32($body1));
check($forged !== null && crc32($forged) === crc32($body1) && is_array(json_decode($forged, true)), 'a forged body (another order, 7,200 Lunari) with the CRC32 of the genuine one');
try {
	$events = Payments::provider('paypal')->parseWebhook($headers1, (string)$forged);
} catch (Throwable $ex) {
	$events = [];
}
check(($events[0]['order'] ?? '') === $o2['order_ref'] && ($events[0]['action'] ?? '') === 'paid', "PayPal's signature alone accepts it with the genuine headers (it covers only the CRC32)");
[$status, $result] = Payments::handleWebhook('paypal', $headers1, (string)$forged, '127.0.0.1');
check($status === 400 && $result === 'replayed delivery' && payment((int)$o2['id'])['status'] === 'pending' && coins($mm) === 790
	&& lastEvent()['result'] === 'bad_signature' && str_contains(lastEvent()['message'], $headers1['paypal-transmission-id'] . ' already carried another event'),
	'but its transmission id already carried an event: refused (400), logged, nothing credited');
[$status, $result] = Payments::handleWebhook('paypal', $headers1, $body1, '127.0.0.1');
check($status === 200 && $result === 'duplicate' && coins($mm) === 790, 'the genuine delivery again (a retry that keeps its transmission id): "duplicate"');
[$status, $result] = Payments::handleWebhook('paypal', array_change_key_case(paypal_headers($body1, keys()['paypal']), CASE_LOWER), $body1, '127.0.0.1');
check($status === 200 && $result === 'duplicate', 'the same event in a new transmission: "duplicate"');

$o3 = order($mm, 'paypal', 'p250');
[$status, $result] = paypal('PAYMENT.CAPTURE.COMPLETED', capture($o3), null, time() - 3 * 86400 - 20 * 3600);
check($status === 200 && $result === 'credited' && coins($mm) === 1040, 'a delivery sent 3 days 20 hours ago (a retry that keeps its first time): taken');
$o4 = order($mm, 'paypal', 'p250');
[$status] = paypal('PAYMENT.CAPTURE.COMPLETED', capture($o4), null, time() - 4 * 86400 - 3600);
check($status === 400 && payment((int)$o4['id'])['status'] === 'pending' && str_contains(lastEvent()['message'], 'outside the accepted window'), 'one sent 4 days and 1 hour ago: refused');
[$status] = paypal('PAYMENT.CAPTURE.COMPLETED', capture($o4), null, time() + 3600);
check($status === 400 && payment((int)$o4['id'])['status'] === 'pending', 'one dated an hour ahead of our clock: refused');

// a delivery whose processing failed does not use up its transmission id: PayPal's retry of it goes through
$db->exec('RENAME TABLE `store_history` TO `store_history_off`');
[$status, $result, $body5, $headers5] = paypal('PAYMENT.CAPTURE.COMPLETED', capture($o4));
$db->exec('RENAME TABLE `store_history_off` TO `store_history`');
check($status === 500 && $result === 'error' && payment((int)$o4['id'])['status'] === 'pending' && coins($mm) === 1040, 'processing fails (a table missing): 500, nothing kept');
[$status, $result] = Payments::handleWebhook('paypal', $headers5, $body5, '127.0.0.1');
check($status === 200 && $result === 'credited' && coins($mm) === 1290, 'its retry with the same transmission id and body: credited');

// ================================================================================================ Stripe livemode
echo "Stripe: the event's livemode must match the payments mode\n";
$session = static fn(array $o) => ['id' => $o['provider_ref'], 'object' => 'checkout.session', 'client_reference_id' => $o['order_ref'], 'payment_status' => 'paid',
	'amount_total' => (int)$o['amount_cents'], 'currency' => 'usd', 'payment_intent' => 'pi_p5_' . bin2hex(random_bytes(8))];
$sl = account();
$o = order($sl, 'stripe', 'p250');
[$status] = stripe('checkout.session.completed', $session($o), true);
check($status === 400 && payment((int)$o['id'])['status'] === 'pending' && coins($sl) === 0 && lastEvent()['result'] === 'bad_signature'
	&& str_contains(lastEvent()['message'], 'livemode true does not match the payments mode (sandbox)'), 'sandbox site, a live-mode event: refused (400), logged');
[$status] = stripe('checkout.session.completed', $session($o), null);
check($status === 400 && payment((int)$o['id'])['status'] === 'pending', 'an event without livemode: refused');
[$status, $result] = stripe('checkout.session.completed', $session($o), false);
check($status === 200 && $result === 'credited' && coins($sl) === 250, 'a test-mode event: credited');
useMode('live');
$o = order($sl, 'stripe', 'p250');
[$status] = stripe('checkout.session.completed', $session($o), false);
check($status === 400 && payment((int)$o['id'])['status'] === 'pending' && coins($sl) === 250, 'live site, a test-mode event: refused (400)');
[$status, $result] = stripe('checkout.session.completed', $session($o), true);
check($status === 200 && $result === 'credited' && coins($sl) === 500, 'live site, a live-mode event: credited');
useMode('sandbox');

// ================================================================================================ Stripe: Managed Payments, on return
echo "Stripe: Managed Payments fields, and the order finished when the buyer comes back (a local stand-in for Stripe's API)\n";
// The stand-in: records each request and the checkout's form; answers a session as control.json says
$stub = $tmp . '/stripe-stub';
mkdir($stub);
file_put_contents($stub . '/router.php', <<<'PHP'
<?php
$dir = __DIR__;
$path = (string)parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
$auth = ($_SERVER['HTTP_AUTHORIZATION'] ?? '') === 'Bearer sk_test_p5' ? 'auth' : 'noauth';
file_put_contents("$dir/requests.log", $_SERVER['REQUEST_METHOD'] . " $path $auth\n", FILE_APPEND);
header('Content-Type: application/json');
if ($_SERVER['REQUEST_METHOD'] === 'POST' && $path === '/stripe/v1/checkout/sessions') {
	$body = (string)file_get_contents('php://input');
	file_put_contents("$dir/form.txt", $body);
	parse_str($body, $form);
	$n = (int)@file_get_contents("$dir/n") + 1;
	file_put_contents("$dir/n", (string)$n);
	$id = 'cs_test_stub' . $n;
	file_put_contents("$dir/$id.json", json_encode(['client_reference_id' => $form['client_reference_id'] ?? null]));
	echo json_encode(['id' => $id, 'url' => 'https://checkout.stripe.test/' . $id]);
	return true;
}
if ($_SERVER['REQUEST_METHOD'] === 'GET' && preg_match('#^/stripe/v1/checkout/sessions/(cs_test_stub\d+)$#', $path, $m)) {
	$control = json_decode((string)@file_get_contents("$dir/control.json"), true) ?: [];
	if (!empty($control['http'])) {
		http_response_code((int)$control['http']);
		echo '{"error":{"message":"stub failure"}}';
		return true;
	}
	$saved = json_decode((string)@file_get_contents("$dir/{$m[1]}.json"), true) ?: [];
	echo json_encode(array_replace(['id' => $m[1], 'object' => 'checkout.session', 'livemode' => false, 'status' => 'open',
		'payment_status' => 'unpaid', 'amount_total' => 999, 'currency' => 'usd', 'payment_intent' => null], $saved, $control['session'] ?? []));
	return true;
}
if ($_SERVER['REQUEST_METHOD'] === 'POST' && $path === '/stripe/v1/refunds') {
	parse_str((string)file_get_contents('php://input'), $form);
	$control = json_decode((string)@file_get_contents("$dir/control.json"), true) ?: [];
	echo json_encode(array_replace(['id' => 're_stub', 'object' => 'refund', 'status' => 'succeeded', 'amount' => 0, 'payment_intent' => $form['payment_intent'] ?? null], $control['refund'] ?? []));
	return true;
}
http_response_code(404);
echo '{"error":{"message":"no such route"}}';
return true;
PHP);
$stubPort = 8097;
if (@fsockopen('127.0.0.1', $stubPort, $errno, $errstr, 0.3)) {
	exit("port {$stubPort} is busy: the Stripe stand-in needs it\n");
}
$stubProc = proc_open([PHP_BINARY, '-S', '127.0.0.1:' . $stubPort, $stub . '/router.php'], [1 => ['file', 'NUL', 'w'], 2 => ['file', 'NUL', 'w']], $stubPipes);
register_shutdown_function(static function () use ($stubProc): void {
	proc_terminate($stubProc);
	proc_close($stubProc);
});
for ($i = 0; $i < 50 && !@fsockopen('127.0.0.1', $stubPort, $errno, $errstr, 0.2); $i++) {
	usleep(100000);
}
$stubBase = 'http://127.0.0.1:' . $stubPort . '/stripe';
$control = static fn(array $c) => file_put_contents($stub . '/control.json', json_encode($c));
$requests = static fn(): array => file_exists($stub . '/requests.log') ? file($stub . '/requests.log', FILE_IGNORE_NEW_LINES) : [];
$lastForm = static function () use ($stub): array {
	parse_str((string)file_get_contents($stub . '/form.txt'), $form);
	return $form;
};
$newest = static fn(int $account): array => payment((int)one('SELECT MAX(`id`) FROM `lunaris_payments` WHERE `account_id` = ?', [$account]));

// 1. Managed Payments on: the checkout asks Stripe to be the merchant of record, tax included, the eligible tax code
useMode('sandbox', $stubBase, true);
$mp = account();
$url = Payments::createOrder($mp, 'mp@example.invalid', 'p250', 'stripe', '127.0.0.1');
$o = $newest($mp);
$form = $lastForm();
$price = $form['line_items'][0]['price_data'] ?? [];
check(str_starts_with($url, 'https://checkout.stripe.test/') && ($form['managed_payments']['enabled'] ?? '') === 'true' && ($price['tax_behavior'] ?? '') === 'inclusive'
	&& ($price['product_data']['tax_code'] ?? '') === 'txcd_10000000' && (int)($price['unit_amount'] ?? 0) === 999 && ($price['currency'] ?? '') === 'usd',
	'Managed Payments on: managed_payments[enabled], the price tax-inclusive (players pay what the page shows), tax code txcd_10000000');
check(($form['success_url'] ?? '') === getLink('coins/return') . '?order=' . $o['order_ref'] . '&session_id={CHECKOUT_SESSION_ID}'
	&& ($form['customer_email'] ?? '') === 'mp@example.invalid' && ($form['client_reference_id'] ?? '') === $o['order_ref'],
	'the success address carries the order and Stripe\'s {CHECKOUT_SESSION_ID}; the buyer\'s email and our order reference go along');

// 2. Back on the return page: only this order's own session is asked about
$before = count($requests());
Payments::handleReturn($mp, $o['order_ref'], ['order' => $o['order_ref'], 'session_id' => 'cs_test_someone_else']);
check(count($requests()) === $before && payment((int)$o['id'])['status'] === 'pending', 'another session id: Stripe is not asked, the order stays pending');
$control(['session' => ['status' => 'open', 'payment_status' => 'unpaid']]);
Payments::handleReturn($mp, $o['order_ref'], ['order' => $o['order_ref'], 'session_id' => $o['provider_ref']]);
$asked = array_slice($requests(), $before);
check($asked === ['GET /stripe/v1/checkout/sessions/' . $o['provider_ref'] . ' auth'] && payment((int)$o['id'])['status'] === 'pending' && coins($mp) === 0,
	'its own session, not paid yet: asked once (with the key), still pending, no coins');
$control(['session' => ['status' => 'complete', 'payment_status' => 'paid', 'payment_intent' => 'pi_stub_mp1']]);
$p = Payments::handleReturn($mp, $o['order_ref'], ['order' => $o['order_ref'], 'session_id' => $o['provider_ref']]);
check($p['status'] === 'paid' && coins($mp) === 250 && $p['provider_payment_id'] === 'pi_stub_mp1' && lastEvent()['event_id'] === 'return-session-' . $o['provider_ref'] . '-paid'
	&& lastEvent()['result'] === 'credited', 'paid: credited on return (+250), the payment intent kept for refunds and disputes');
[$status, $result] = stripe('checkout.session.completed', ['id' => $o['provider_ref'], 'object' => 'checkout.session', 'client_reference_id' => $o['order_ref'],
	'payment_status' => 'paid', 'payment_intent' => 'pi_stub_mp1', 'amount_total' => 999, 'currency' => 'usd']);
check($status === 200 && $result === 'already_credited' && coins($mp) === 250, 'the webhook arriving afterwards: already credited, never twice');

// 3. What must not credit on return
$o2 = (static function () use ($mp, $newest): array {
	Payments::createOrder($mp, 'mp@example.invalid', 'p250', 'stripe', '127.0.0.1');
	return $newest($mp);
})();
$control(['session' => ['status' => 'complete', 'payment_status' => 'paid', 'livemode' => true, 'payment_intent' => 'pi_stub_live']]);
Payments::handleReturn($mp, $o2['order_ref'], ['order' => $o2['order_ref'], 'session_id' => $o2['provider_ref']]);
check(payment((int)$o2['id'])['status'] === 'pending' && coins($mp) === 250, 'a live-mode session on a sandbox site: not credited');
$control(['http' => 500]);
Payments::handleReturn($mp, $o2['order_ref'], ['order' => $o2['order_ref'], 'session_id' => $o2['provider_ref']]);
check(payment((int)$o2['id'])['status'] === 'pending' && str_contains(implode("\n", array_slice($paymentLog, -3)), 'Stripe session failed (HTTP 500)'),
	'Stripe failing: the order stays pending (the webhook or the next check finishes it), the log says why');
$control(['session' => ['status' => 'complete', 'payment_status' => 'paid', 'amount_total' => 500, 'payment_intent' => 'pi_stub_short']]);
Payments::handleReturn($mp, $o2['order_ref'], ['order' => $o2['order_ref'], 'session_id' => $o2['provider_ref']]);
check(payment((int)$o2['id'])['status'] === 'review' && coins($mp) === 250, 'a paid session for less than the order: held for review, no coins');

// 4. Managed Payments off: the checkout as before (no tax fields), the return check still works
useMode('sandbox', $stubBase, false);
$plain = account();
Payments::createOrder($plain, 'plain@example.invalid', 'p250', 'stripe', '127.0.0.1');
$o3 = $newest($plain);
$form = $lastForm();
$price = $form['line_items'][0]['price_data'] ?? [];
check(!isset($form['managed_payments']) && !isset($price['tax_behavior']) && !isset($price['product_data']['tax_code'])
	&& str_ends_with($form['success_url'] ?? '', '&session_id={CHECKOUT_SESSION_ID}'), 'Managed Payments off: no Managed Payments or tax fields, the session id still comes back');
$control(['session' => ['status' => 'complete', 'payment_status' => 'paid', 'payment_intent' => 'pi_stub_plain']]);
Payments::handleReturn($plain, $o3['order_ref'], ['order' => $o3['order_ref'], 'session_id' => $o3['provider_ref']]);
check(payment((int)$o3['id'])['status'] === 'paid' && coins($plain) === 250, '... and a paid session is credited on return there too');
useMode('sandbox');

// ================================================================================================ adminRefund
echo "Admin > Payments refund: refused for a charged-back payment\n";
$ar = account();
$cb = paidStripe($ar, 'p750');
stripe('charge.dispute.created', ['id' => 'dp_p5_20', 'payment_intent' => $cb['provider_payment_id'], 'reason' => 'fraudulent']);
$refusals = [];
foreach ([true, false] as $byHand) { // "I already refunded it by hand", and "Refund through stripe"
	try {
		$refusals[] = 'not refused: ' . Payments::adminRefund((int)$cb['id'], ADMIN, $byHand);
	} catch (Throwable $ex) {
		$refusals[] = ($ex instanceof UserError ? '' : get_class($ex) . ': ') . $ex->getMessage();
	}
}
$cb = payment((int)$cb['id']);
check(count(array_filter($refusals, static fn($m) => str_starts_with($m, 'This payment is in a dispute (chargeback)'))) === 2 && $cb['status'] === 'chargeback'
	&& (int)$cb['refunded_cents'] === 0 && coins($ar) === 0, 'a charged-back payment: refused, by hand and through the provider (no API call), nothing changes');
$ok = paidStripe($ar, 'p250');
Payments::adminRefund((int)$ok['id'], ADMIN, true);
check(payment((int)$ok['id'])['status'] === 'refunded' && coins($ar) === 0, 'a paid one can still be refunded (marked by hand): its 250 coins taken back');

// ================================================================================================ S6
echo "S6 refund lock (owner, 2026-10-04): a refund that takes back Lunari already spent locks the account, as a chargeback does\n";
$stripeRefund = static fn(array $p, int $cents) => stripe('charge.refunded', ['id' => 'ch_' . $p['order_ref'], 'payment_intent' => $p['provider_payment_id'],
	'amount' => (int)$p['amount_cents'], 'amount_refunded' => $cents, 'currency' => 'usd']);
$bans = static fn(int $account): int => (int)one('SELECT COUNT(*) FROM `account_bans` WHERE `account_id` = ?', [$account]);

$r1 = account();
$rp = paidStripe($r1, 'p750');
[, $result] = $stripeRefund($rp, (int)$rp['amount_cents']);
$rp = payment((int)$rp['id']);
check($result === 'refunded' && coins($r1) === 0 && $rp['status'] === 'refunded' && (int)$rp['refund_short'] === 0 && (int)$rp['locked'] === 0 && !locked($r1),
	'a refund with every Lunari still there: all 790 taken back, no lock');

$r2 = account();
$rp2 = paidStripe($r2, 'p750');
setCoins($r2, 90); // 700 spent in the game
[, $result] = $stripeRefund($rp2, (int)$rp2['amount_cents']);
$rp2 = payment((int)$rp2['id']);
check($result === 'refunded' && coins($r2) === 0 && (int)$rp2['refund_short'] === 700 && (int)$rp2['locked'] === 1 && locked($r2) && $bans($r2) === 1
	&& one('SELECT `reason` FROM `account_bans` WHERE `account_id` = ?', [$r2]) === Payments::LOCK_REASON && str_contains(lastEvent()['message'], '-790 coins, 700 already spent, account locked'),
	'Stripe refunds it on its own after 700 of the 790 were spent: the 90 left are taken, the account is locked ("' . Payments::LOCK_REASON . '")');
$refused = '';
try {
	Payments::createOrder($r2, 'p5@example.invalid', 'p250', 'stripe', '127.0.0.1');
} catch (UserError $ex) {
	$refused = $ex->getMessage();
}
check(str_contains($refused, 'locked because of a reversed or refunded payment'), 'the locked account cannot buy ("' . $refused . '")');
$stripeRefund($rp2, (int)$rp2['amount_cents']); // the same total in another delivery
check(locked($r2) && $bans($r2) === 1 && (int)payment((int)$rp2['id'])['refund_short'] === 700 && coins($r2) === 0, 'the same refund again: nothing changes');

$r3 = account();
$rp3 = paidStripe($r3, 'p6000'); // 7,200 Lunari for 23999 cents: half = 3,601 Lunari
setCoins($r3, 2000);
$stripeRefund($rp3, 12000);
$rp3 = payment((int)$rp3['id']);
check(coins($r3) === 0 && $rp3['status'] === 'part_refunded' && (int)$rp3['refund_coins'] === 3601 && (int)$rp3['refund_short'] === 1601 && locked($r3),
	'half refunded after spending: its share (3,601) taken as far as there (2,000), 1,601 short, locked');

$r4 = account();
$rp4 = paidStripe($r4, 'p750');
setCoins($r4, 0);
$said = Payments::adminRefund((int)$rp4['id'], ADMIN, true);
$rp4 = payment((int)$rp4['id']);
check(!locked($r4) && $bans($r4) === 0 && (int)$rp4['locked'] === 0 && $rp4['status'] === 'refunded' && (int)$rp4['refund_short'] === 0 && !str_contains($said, 'locked')
	&& str_contains((string)one("SELECT `note` FROM `lunaris_coin_ledger` WHERE `payment_id` = ? AND `reason` = 'refund' ORDER BY `id` DESC LIMIT 1", [$rp4['id']]), '790 coins were already spent'),
	'an admin marks a refund of spent Lunari in Admin > Payments: no lock and nothing owed (the admin chose it; Astra 02 A-15), the ledger keeps the 790 already spent');
$stripeRefund($rp4, (int)$rp4['amount_cents']); // the provider's webhook for that same refund, after it
check(!locked($r4) && (int)payment((int)$rp4['id'])['locked'] === 0, "... and the provider's webhook for it afterwards changes nothing");

$r5 = account();
$rp5 = paidStripe($r5, 'p6000');
setCoins($r5, 0);
$stripeRefund($rp5, 12000); // the provider's webhook came first ...
check(locked($r5) && (int)payment((int)$rp5['id'])['locked'] === 1, "the provider's refund webhook comes first: locked");
Payments::adminRefund((int)$rp5['id'], ADMIN, true); // ... then the admin marks the whole refund
$rp5 = payment((int)$rp5['id']);
check(!locked($r5) && $bans($r5) === 0 && (int)$rp5['locked'] === 0 && $rp5['status'] === 'refunded' && str_contains(lastEvent()['message'], 'lock lifted (an admin refund), account unlocked'),
	'then the admin marks the refund in Admin > Payments: the lock is lifted');

$r6 = account();
$g1 = paidStripe($r6, 'p250');
$g2 = paidStripe($r6, 'p750');
$g3 = paidStripe($r6, 'p250');
setCoins($r6, 0);
$dispute($g1, 'dp_p5_30');
$stripeRefund($g2, (int)$g2['amount_cents']);
check(locked($r6) && $bans($r6) === 1 && (int)payment((int)$g1['id'])['locked'] === 1 && (int)payment((int)$g2['id'])['locked'] === 1,
	'a chargeback and a refund, both with the Lunari spent: one ban, both payments hold it');
[, $result] = $close($g1, 'dp_p5_30', 'won');
check($result === 'dispute_won' && locked($r6) && (int)payment((int)$g1['id'])['locked'] === 0 && str_contains(lastEvent()['message'], "account stays locked (payment {$g2['id']} is still reversed)"),
	'the dispute won: still locked, the refund holds the lock');
Payments::adminUnlock($r6, ADMIN);
check(!locked($r6) && (int)one('SELECT COUNT(*) FROM `lunaris_payments` WHERE `account_id` = ? AND `locked` = 1', [$r6]) === 0, "an admin unlocks: no ban, no payment holds it");
$dispute($g3, 'dp_p5_31');
check(locked($r6) && (int)payment((int)$g3['id'])['locked'] === 1, 'later a new chargeback with the Lunari spent: locked again');
$close($g3, 'dp_p5_31', 'won');
check(!locked($r6) && $bans($r6) === 0, 'its dispute won: unlocked (what the admin forgave does not hold the lock again)');

$r7 = account();
$db->prepare('INSERT INTO `account_bans` (`account_id`, `reason`, `banned_at`, `expires_at`, `banned_by`) VALUES (?, ?, ?, 0, ?)')->execute([$r7, Payments::LOCK_REASON_OLD, time(), GOD]);
check(locked($r7), 'a lock made with the old wording ("' . Payments::LOCK_REASON_OLD . '") still counts');
Payments::adminUnlock($r7, ADMIN);
check(!locked($r7) && $bans($r7) === 0, "... and an admin's unlock lifts it");

$r8 = account();
$fp = paidStripe($r8, 'f_crescent');
$packCoins = (int)Payments::offers()['founder']['packs']['f_crescent']['coins'];
$db->prepare('UPDATE `lunaris_founders` SET `delivered_at` = ? WHERE `payment_id` = ?')->execute([time(), $fp['id']]); // the game delivered it at the launch
$db->prepare('UPDATE `lunaris_payments` SET `coins_credited` = ? WHERE `id` = ?')->execute([$packCoins, $fp['id']]);
setCoins($r8, 0); // its Lunari spent
$stripeRefund(payment((int)$fp['id']), (int)$fp['amount_cents']);
check($packCoins > 0 && locked($r8) && (int)one('SELECT `revoked` FROM `lunaris_founders` WHERE `payment_id` = ?', [$fp['id']]) === 1 && (int)payment((int)$fp['id'])['refund_short'] === $packCoins,
	"a delivered Founder pack refunded after its {$packCoins} Lunari were spent: the pack is taken back and the account locked");

// D78 (VIP and Loyalty v2): VIP bought counts for loyalty (accounts.vip_days_bought, 1 point per 30 days)
$r9 = account();
setCoins($r9, 1000);
Payments::buyVip($r9, 30);
check((int)one('SELECT `vip_days_bought` FROM `accounts` WHERE `id` = ?', [$r9]) === 30, 'VIP bought on the website counts for loyalty: 30 VIP days bought');
$r10 = account();
$full = paidStripe($r10, 'f_fullmoon');
$fullDays = (int)Payments::offers()['founder']['packs']['f_fullmoon']['vip_days'];
$db->prepare('UPDATE `lunaris_founders` SET `delivered_at` = ? WHERE `payment_id` = ?')->execute([time(), $full['id']]); // the game delivered it
$db->prepare('UPDATE `accounts` SET `vip_days_bought` = ?, `vip_until` = ? WHERE `id` = ?')->execute([$fullDays, time() + $fullDays * 86400, $r10]); // as the delivery counted them (founder.lua)
$stripeRefund(payment((int)$full['id']), (int)$full['amount_cents']);
check($fullDays > 0 && (int)one('SELECT `revoked` FROM `lunaris_founders` WHERE `payment_id` = ?', [$full['id']]) === 1 && (int)one('SELECT `vip_days_bought` FROM `accounts` WHERE `id` = ?', [$r10]) === 0,
	"a delivered Founder pack refunded: its {$fullDays} VIP days bought come off again (loyalty)");

// ================================================================================================ Astra 02
echo "Astra 02 A-04: a refund or dispute that comes before its payment waits (retry later), then applies\n";
$eventStored = static fn(string $eventId): bool => (int)one('SELECT COUNT(*) FROM `lunaris_payment_events` WHERE `event_id` = ?', [$eventId]) === 1;
$completed = static fn(array $o, string $pi) => stripe('checkout.session.completed', ['id' => $o['provider_ref'], 'object' => 'checkout.session', 'client_reference_id' => $o['order_ref'],
	'payment_status' => 'paid', 'amount_total' => (int)$o['amount_cents'], 'currency' => 'usd', 'payment_intent' => $pi]);

$ra = account();
$o = order($ra, 'stripe', 'p750');
$pi = 'pi_p5_early_' . bin2hex(random_bytes(6));
$early = ['id' => 'dp_p5_40', 'payment_intent' => $pi, 'reason' => 'fraudulent'];
[$status, $result] = stripe('charge.dispute.created', $early, false, 'evt_p5_dispute_early');
check($status === 503 && $result === 'retry' && !$eventStored('evt_p5_dispute_early') && lastEvent()['result'] === 'retry' && str_contains(lastEvent()['message'], 'evt_p5_dispute_early'),
	'a dispute before its payment was credited: 503 "retry later", not used up, listed as a problem with its event id');
$completed($o, $pi);
setCoins($ra, 0); // spent
[$status, $result] = stripe('charge.dispute.created', $early, false, 'evt_p5_dispute_early'); // Stripe's retry: the same event
check($status === 200 && $result === 'charged_back' && payment((int)$o['id'])['status'] === 'chargeback' && locked($ra) && $eventStored('evt_p5_dispute_early'),
	"Stripe's retry after the payment: the dispute applies (the 790 were spent: locked)");

$rb = account();
$o = order($rb, 'stripe', 'p6000');
$pi = 'pi_p5_early_' . bin2hex(random_bytes(6));
$partRefund = ['id' => 'ch_p5_early', 'payment_intent' => $pi, 'metadata' => ['order' => $o['order_ref']], 'amount' => 23999, 'amount_refunded' => 12000, 'currency' => 'usd'];
[$status, $result] = stripe('charge.refunded', $partRefund, false, 'evt_p5_refund_early');
check($status === 503 && $result === 'retry' && payment((int)$o['id'])['status'] === 'pending', 'a part refund before the payment was credited: retry later, the order stays pending (it marked it refunded and never credited)');
$completed($o, $pi);
[, $result] = stripe('charge.refunded', $partRefund, false, 'evt_p5_refund_early');
check($result === 'refunded' && coins($rb) === 3599 && payment((int)$o['id'])['status'] === 'part_refunded', 'its retry after the payment: 3,601 of the 7,200 taken back');

$rc = account();
$o = order($rc, 'stripe', 'p250');
$pi = 'pi_p5_early_' . bin2hex(random_bytes(6));
[$status, $result] = stripe('charge.refunded', ['id' => 'ch_p5_full', 'payment_intent' => $pi, 'metadata' => ['order' => $o['order_ref']], 'amount' => 999, 'amount_refunded' => 999, 'currency' => 'usd']);
check($status === 200 && $result === 'refunded' && payment((int)$o['id'])['status'] === 'refunded', 'a full refund before the payment was credited closes the order');
[, $result] = $completed($o, $pi);
check($result === 'ignored' && coins($rc) === 0, 'its payment event afterwards: nothing credited');

$rd = account();
$pd = paidStripe($rd, 'p250');
$won = ['id' => 'dp_p5_41', 'payment_intent' => $pd['provider_payment_id'], 'status' => 'won'];
[$status, $result] = stripe('charge.dispute.closed', $won, false, 'evt_p5_won_early');
check($status === 503 && $result === 'retry' && coins($rd) === 250, 'a dispute closed for us before the dispute itself arrived: it waits');
stripe('charge.dispute.created', ['id' => 'dp_p5_41', 'payment_intent' => $pd['provider_payment_id'], 'reason' => 'general']);
[, $result] = stripe('charge.dispute.closed', $won, false, 'evt_p5_won_early');
check($result === 'dispute_won' && coins($rd) === 250 && payment((int)$pd['id'])['status'] === 'paid', 'then the dispute (250 taken), then the win again: the 250 come back');
$after = stripe('charge.dispute.closed', $won); // a stray one later: nothing to undo, not retried
check($after[0] === 200 && $after[1] === 'ignored', 'another "won" with nothing to undo: ignored (a dispute was seen), not retried');

$re = account();
$o = order($re, 'paypal', 'p250');
$cap = capture($o);
$reversal = ['id' => 'RV-P5-40', 'custom_id' => $o['order_ref'], 'links' => [['rel' => 'up', 'href' => 'https://api-m.sandbox.paypal.com/v2/payments/captures/' . $cap['id']]]];
[$status, $result] = paypal('PAYMENT.CAPTURE.REVERSED', $reversal);
check($status === 503 && $result === 'retry' && payment((int)$o['id'])['status'] === 'pending', 'PayPal: a reversal before its capture was credited: retry later');
paypal('PAYMENT.CAPTURE.COMPLETED', $cap);
[, $result] = paypal('PAYMENT.CAPTURE.REVERSED', $reversal);
check($result === 'charged_back' && coins($re) === 0 && payment((int)$o['id'])['status'] === 'chargeback', '... and once it is credited: charged back');

echo "Astra 02 A-05: a won dispute keeps the lock an earlier refund still holds\n";
$rf = account();
$pf = paidStripe($rf, 'p750'); // 790 Lunari for $29.99
setCoins($rf, 100); // 690 spent
$stripeRefund($pf, 1500); // the provider refunds $15: 396 owed, 100 taken, 296 short: locked
$dispute(payment((int)$pf['id']), 'dp_p5_42'); // the rest disputed: 394 owed, none there
[, $result] = $close(payment((int)$pf['id']), 'dp_p5_42', 'won');
$pf = payment((int)$pf['id']);
check($result === 'dispute_won' && locked($rf) && (int)$pf['locked'] === 1 && (int)$pf['refund_short'] === 296 && str_contains(lastEvent()['message'], 'account stays locked: the refund misses 296 spent coins'),
	"Astra's case: \$15 of \$29.99 refunded after 690 of 790 Lunari were spent, then a dispute won: the account stays locked for the refund's 296 (it was unlocked)");
Payments::adminUnlock($rf, ADMIN);
check(!locked($rf), 'an admin can still unlock it');

echo "Astra 02 A-07, A-08: the panel refunds the rest after a part refund (the whole payment), and says when it is pending\n";
useMode('sandbox', $stubBase);
$rg = account();
$pg = paidStripe($rg, 'p250'); // 250 Lunari for $9.99
$stripeRefund($pg, 200); // the provider refunds $2: 51 taken
$control(['refund' => ['status' => 'succeeded', 'amount' => 799]]);
Payments::adminRefund((int)$pg['id'], ADMIN, false);
$pg = payment((int)$pg['id']);
check(coins($rg) === 0 && (int)$pg['refunded_cents'] === 999 && (int)$pg['refund_coins'] === 250 && $pg['status'] === 'refunded',
	'Stripe answers with the $7.99 of this refund: the whole payment counted, all 250 Lunari back (it counted $7.99 in all and left 50)');
$rh = account();
$ph = paidStripe($rh, 'p250');
$control(['refund' => ['status' => 'pending', 'amount' => 999]]);
$said = Payments::adminRefund((int)$ph['id'], ADMIN, false);
check(coins($rh) === 0 && str_contains($said, "still pending: check it in Stripe's dashboard"), 'a refund Stripe answers "pending": the Lunari go, and the admin is told to check it');
useMode('sandbox');

echo "Astra 02 A-09: an undelivered Founder pack can be refunded in the panel\n";
$ri = account();
$p9 = paidStripe($ri, 'f_crescent');
check(Payments::canAdminRefund($p9) && !Payments::canAdminRefund(order($ri, 'stripe', 'p250')), 'a paid Founder pack not delivered yet: refundable; an order never paid: not');
Payments::adminRefund((int)$p9['id'], ADMIN, true);
$p9 = payment((int)$p9['id']);
check($p9['status'] === 'refunded' && (int)one('SELECT `revoked` FROM `lunaris_founders` WHERE `payment_id` = ?', [$p9['id']]) === 1 && !Payments::canAdminRefund($p9),
	'marked refunded: the pack is cancelled, and it can\'t be refunded twice (it said "never credited" before)');

echo "Astra 02 A-10 (owner D79): a second paid copy of a Founder pack is held for review, then refunded\n";
$rj = account();
$firstPack = paidStripe($rj, 'f_halfmoon');
$secondPack = paidStripe($rj, 'f_halfmoon'); // a checkout left open, paid as well
check($firstPack['status'] === 'paid' && $secondPack['status'] === 'review' && str_contains($secondPack['note'], 'refund this one')
	&& (int)one('SELECT COUNT(*) FROM `lunaris_founders` WHERE `account_id` = ?', [$rj]) === 1, 'the second Half Moon: held for review, one pack for the account');
Payments::adminRefund((int)$secondPack['id'], ADMIN, true);
check(payment((int)$secondPack['id'])['status'] === 'refunded' && (int)one('SELECT COUNT(*) FROM `lunaris_founders` WHERE `account_id` = ? AND `revoked` = 0', [$rj]) === 1,
	'refunded in the panel: closed, the first pack stays');

echo "Astra 02 B-03: a delivery whose processing failed is listed under Webhook problems\n";
check((int)one("SELECT COUNT(*) FROM `lunaris_payment_events` WHERE `result` = 'error' AND `event_id` LIKE 'error-%' AND `message` LIKE '%store_history%'") >= 1,
	'the PayPal delivery that failed above (a table missing) has a row of its own with the reason');

echo "Astra 02 B-04 (owner D79): at most 10 checkouts an hour per account, cancelled ones too\n";
useMode('sandbox', $stubBase);
$rk = account();
[$started, $refusedAt] = [0, ''];
for ($i = 0; $i < 11; $i++) {
	try {
		Payments::createOrder($rk, 'b04@example.invalid', 'p250', 'stripe', '127.0.0.1');
		$started++;
		$o = $newest($rk);
		Payments::handleReturn($rk, $o['order_ref'], ['order' => $o['order_ref'], 'cancel' => '1']);
	} catch (UserError $ex) {
		$refusedAt = $ex->getMessage();
		break;
	}
}
check($started === 10 && str_contains($refusedAt, 'You started too many payments in the last hour'), "10 checkouts started and cancelled, the 11th refused ({$started}: \"{$refusedAt}\")");
useMode('sandbox');

// ================================================================================================ Astra 02, round 2
echo "Astra 02 A-12: a dispute that waited does not count as a dispute seen\n";
$w1 = account();
$o = order($w1, 'paypal', 'p250');
$cap = capture($o);
$reversal = ['id' => 'RV-P5-50', 'custom_id' => $o['order_ref'], 'links' => [['rel' => 'up', 'href' => 'https://api-m.sandbox.paypal.com/v2/payments/captures/' . $cap['id']]]];
$resolved = ['dispute_id' => 'PP-P5-50', 'dispute_outcome' => ['outcome_code' => 'RESOLVED_SELLER_FAVOUR'], 'disputed_transactions' => [['seller_transaction_id' => $cap['id']]]];
[, $result] = paypal('PAYMENT.CAPTURE.REVERSED', $reversal);
check($result === 'retry' && lastEvent()['result'] === 'retry' && (int)lastEvent()['payment_id'] === (int)$o['id'], 'a reversal before its capture was credited waits, leaving a problem row on the payment');
paypal('PAYMENT.CAPTURE.COMPLETED', $cap);
[$status, $result] = paypal('CUSTOMER.DISPUTE.RESOLVED', $resolved);
check($status === 503 && $result === 'retry' && coins($w1) === 250, 'the win arrives before the reversal is sent again: it waits too (the problem row made it "no dispute to undo", used up)');
setCoins($w1, 0);
[, $result] = paypal('PAYMENT.CAPTURE.REVERSED', $reversal);
check($result === 'charged_back' && locked($w1), 'the reversal again: the 250 were spent, locked');
[, $result] = paypal('CUSTOMER.DISPUTE.RESOLVED', $resolved);
check($result === 'dispute_won' && !locked($w1) && payment((int)$o['id'])['status'] === 'paid', 'then the win: unlocked, paid');

echo "Astra 02 A-13: a dispute on a payment held for review is kept\n";
$w2 = account();
$firstPack = paidStripe($w2, 'f_crescent');
$o = order($w2, 'paypal', 'f_crescent');
$cap = capture($o);
[, $result] = paypal('PAYMENT.CAPTURE.COMPLETED', $cap);
check($result === 'review', 'a second Crescent pack, paid with PayPal: held for review');
$disputed = ['dispute_id' => 'PP-P5-51', 'reason' => 'UNAUTHORISED', 'disputed_transactions' => [['seller_transaction_id' => $cap['id']]]];
[, $result] = paypal('CUSTOMER.DISPUTE.CREATED', $disputed);
$second = payment((int)$o['id']);
check($result === 'charged_back' && $second['status'] === 'chargeback' && !Payments::canAdminRefund($second), 'its dispute is kept ("chargeback"), and the panel no longer offers a refund (it was ignored)');
$stripeRefund(payment((int)$firstPack['id']), (int)$firstPack['amount_cents']);
[, $result] = paypal('PAYMENT.CAPTURE.COMPLETED', $cap); // PayPal's own event for it, late (a new event id)
check($result === 'ignored' && (int)one('SELECT COUNT(*) FROM `lunaris_founders` WHERE `payment_id` = ?', [$o['id']]) === 0,
	'the first pack refunded, then a late payment event for the disputed one: no pack (it delivered one before)');
[, $result] = paypal('CUSTOMER.DISPUTE.RESOLVED', ['dispute_outcome' => ['outcome_code' => 'RESOLVED_SELLER_FAVOUR']] + $disputed);
check($result === 'dispute_won' && payment((int)$o['id'])['status'] === 'review', 'the dispute won: back in review (nothing was ever credited)');

echo "Astra 02 A-14: a part refund while an undelivered pack is disputed\n";
$w3 = account();
$fm = paidStripe($w3, 'f_fullmoon');
$dispute($fm, 'dp_p5_52');
$stripeRefund(payment((int)$fm['id']), 5000);
check(payment((int)$fm['id'])['status'] === 'chargeback' && (int)one('SELECT `revoked` FROM `lunaris_founders` WHERE `payment_id` = ?', [$fm['id']]) === 1,
	'the pack disputed before the launch, then $50 refunded: still "chargeback" (it became "part refunded" and the win found no dispute)');
[, $result] = $close(payment((int)$fm['id']), 'dp_p5_52', 'won');
check($result === 'dispute_won' && (int)one('SELECT `revoked` FROM `lunaris_founders` WHERE `payment_id` = ?', [$fm['id']]) === 0 && payment((int)$fm['id'])['status'] === 'part_refunded',
	'the dispute won: the pack is back (the game holds back the refunded share at delivery), part refunded');

echo "Astra 02 A-15: a new dispute does not revive what an admin forgave\n";
$w4 = account();
$pf = paidStripe($w4, 'p250');
setCoins($w4, 50); // 200 spent
$stripeRefund($pf, 500); // $5: 126 owed, 50 there, 76 short
check(locked($w4) && (int)payment((int)$pf['id'])['refund_short'] === 76, "Astra's case: \$5 of \$9.99 refunded after 200 of 250 were spent: 76 short, locked");
Payments::adminUnlock($w4, ADMIN);
check(!locked($w4) && (int)payment((int)$pf['id'])['refund_short'] === 0, 'an admin unlocks: forgiven, nothing owed');
$dispute(payment((int)$pf['id']), 'dp_p5_53');
check(locked($w4), 'then the rest disputed with nothing left: locked again');
[, $result] = $close(payment((int)$pf['id']), 'dp_p5_53', 'won');
check($result === 'dispute_won' && !locked($w4) && (int)payment((int)$pf['id'])['locked'] === 0, 'the dispute won: unlocked (it stayed locked for the forgiven 76)');

echo "Astra 02 A-21: dispute, buy again, win: still one pack\n";
$w5 = account();
$h1 = paidStripe($w5, 'f_halfmoon');
$dispute($h1, 'dp_p5_54');
$h2 = paidStripe($w5, 'f_halfmoon');
check($h2['status'] === 'paid' && (int)one('SELECT COUNT(*) FROM `lunaris_founders` WHERE `account_id` = ? AND `revoked` = 0', [$w5]) === 1, 'the pack disputed, then bought again: one active pack');
[, $result] = $close(payment((int)$h1['id']), 'dp_p5_54', 'won');
$h1 = payment((int)$h1['id']);
check($result === 'dispute_won' && $h1['status'] === 'review' && str_contains($h1['note'], 'bought this pack again')
	&& (int)one('SELECT COUNT(*) FROM `lunaris_founders` WHERE `account_id` = ? AND `revoked` = 0', [$w5]) === 1, 'the first dispute won: no second pack, that payment goes to review (refund one)');

echo "D82 (Astra 02 question 6): a won dispute gives back exactly the VIP time its chargeback took\n";
$vipLeft = static fn(int $a): int => max(0, (int)one('SELECT `vip_until` FROM `accounts` WHERE `id` = ?', [$a]) - time());
$deliveredWithVip = static function (int $secondsLeft) use ($db): array {
	$a = account();
	$p = paidStripe($a, 'f_fullmoon');
	$db->prepare('UPDATE `lunaris_founders` SET `delivered_at` = ? WHERE `payment_id` = ?')->execute([time() - 90 * 86400, $p['id']]); // the game delivered it
	$db->prepare('UPDATE `lunaris_payments` SET `coins_credited` = 2700 WHERE `id` = ?')->execute([$p['id']]);
	$db->prepare('UPDATE `accounts` SET `coins` = 2700, `vip_until` = ?, `vip_days_bought` = 30 WHERE `id` = ?')->execute([time() + $secondsLeft, $a]);
	return [$a, payment((int)$p['id'])];
};
foreach ([[-60 * 86400, 0, 'its VIP ran out 60 days ago'], [40 * 86400, 30 * 86400, '40 days of VIP left'], [10 * 86400, 10 * 86400, '10 days of VIP left']] as $n => [$left, $want, $words]) {
	[$a, $p] = $deliveredWithVip($left);
	$dispute($p, 'dp_p5_6' . $n);
	$taken = (int)one('SELECT `vip_taken` FROM `lunaris_founders` WHERE `payment_id` = ?', [$p['id']]);
	$leftAfterTake = $vipLeft($a);
	$close(payment((int)$p['id']), 'dp_p5_6' . $n, 'won');
	$back = $vipLeft($a) - $leftAfterTake;
	check(abs($taken - $want) <= 5 && abs($back - $want) <= 5 && (int)one('SELECT `vip_taken` FROM `lunaris_founders` WHERE `payment_id` = ?', [$p['id']]) === 0,
		sprintf('a delivered Full Moon, %s: the chargeback takes %.1f days, the won dispute gives back %.1f (want %.1f)', $words, $taken / 86400, $back / 86400, $want / 86400));
}

echo "Astra 02 A-16, A-22, A-23: what another request holds is waited for, then seen\n";
/**
 * Another request holding rows (deploy/tests/p5_payments_holder.php: a second process and connection): its first
 * statement takes the locks, then it waits $hold seconds, runs the rest and commits. Returns once the locks are held;
 * the function it returns waits for the commit and says whether it came.
 */
$holder = static function (array $sql, float $hold = 1.5) use ($root, $tmp): callable {
	$proc = proc_open([PHP_BINARY, $root . '/deploy/tests/p5_payments_holder.php'], [0 => ['pipe', 'r'], 1 => ['pipe', 'w'], 2 => ['file', $tmp . '/holder.err', 'a']], $pipes);
	fwrite($pipes[0], json_encode(['database' => SCRATCH, 'sql' => $sql, 'hold' => $hold]));
	fclose($pipes[0]);
	$said = trim((string)fgets($pipes[1]));
	$finish = static function () use ($proc, $pipes, $tmp, &$said): bool {
		$said .= ' ' . trim((string)stream_get_contents($pipes[1]));
		fclose($pipes[1]);
		$ok = proc_close($proc) === 0 && $said === 'locked committed';
		if (!$ok) {
			echo "  holder said \"{$said}\"" . (is_file($tmp . '/holder.err') ? ': ' . trim((string)file_get_contents($tmp . '/holder.err')) : '') . "\n";
		}
		return $ok;
	};
	if ($said !== 'locked') {
		$finish();
		return static fn(): bool => false;
	}
	return $finish;
};

$x1 = account();
$q1 = order($x1, 'stripe', 'f_halfmoon');
$q2 = order($x1, 'stripe', 'f_halfmoon');
$done = $holder([ // the first payment's event: it holds the account while it adds its pack
	"SELECT `id` FROM `accounts` WHERE `id` = {$x1} FOR UPDATE",
	"INSERT INTO `lunaris_founders` (`account_id`, `payment_id`, `pack`, `name`, `coins`, `vip_days`, `deliver_after`, `created_at`) VALUES ({$x1}, {$q1['id']}, 'f_halfmoon', 'Half Moon', 1300, 0, 0, " . time() . ')',
	"UPDATE `lunaris_payments` SET `status` = 'paid', `paid_at` = " . time() . " WHERE `id` = {$q1['id']}",
]);
$t = microtime(true);
[, $result] = $completed($q2, 'pi_p5_a22_' . bin2hex(random_bytes(6)));
$waited = microtime(true) - $t;
check($done() && $waited >= 1.0 && $result === 'review' && payment((int)$q2['id'])['status'] === 'review'
	&& (int)one('SELECT COUNT(*) FROM `lunaris_founders` WHERE `account_id` = ? AND `revoked` = 0', [$x1]) === 1,
	sprintf("A-22: a second Half Moon paid while the first one's event held the account: it waits (%.1f s), sees that pack and goes to review (its old snapshot missed it: two packs)", $waited));

$x2 = account();
for ($i = 0; $i < 9; $i++) {
	$db->prepare("UPDATE `lunaris_payments` SET `status` = 'cancelled' WHERE `id` = ?")->execute([order($x2, 'stripe', 'p250')['id']]);
}
$now = time();
$done = $holder([ // another checkout of the account, making the 10th order of the hour
	"SELECT `id` FROM `accounts` WHERE `id` = {$x2} FOR UPDATE",
	"INSERT INTO `lunaris_payments` (`order_ref`, `account_id`, `provider`, `package_id`, `coins`, `amount_cents`, `currency`, `status`, `created_at`, `updated_at`)
		VALUES ('LN-P5A23" . strtoupper(bin2hex(random_bytes(4))) . "', {$x2}, 'stripe', 'p250', 250, 999, " . $db->quote(Payments::currency()) . ", 'cancelled', {$now}, {$now})",
]);
$t = microtime(true);
$refused = '';
try {
	Payments::createOrder($x2, 'a23@example.invalid', 'p250', 'stripe', '127.0.0.1');
} catch (UserError $ex) {
	$refused = $ex->getMessage();
}
$waited = microtime(true) - $t;
check($done() && $waited >= 1.0 && str_contains($refused, 'You started too many payments in the last hour') && (int)one('SELECT COUNT(*) FROM `lunaris_payments` WHERE `account_id` = ?', [$x2]) === 10,
	sprintf('A-23: 9 checkouts this hour and another request making the 10th: this one waits for it (%.1f s) and is refused (it counted 9 and made an 11th)', $waited));

$x3 = account();
$p16 = paidStripe($x3, 'p250');
setCoins($x3, 0);
$done = $holder([ // a chargeback of spent Lunari being saved: it holds the payment, then bans and marks it
	"SELECT `id` FROM `lunaris_payments` WHERE `id` = {$p16['id']} FOR UPDATE",
	"INSERT INTO `account_bans` (`account_id`, `reason`, `banned_at`, `expires_at`, `banned_by`) VALUES ({$x3}, " . $db->quote(Payments::LOCK_REASON) . ', ' . time() . ', 0, ' . GOD . ')',
	"UPDATE `lunaris_payments` SET `status` = 'chargeback', `locked` = 1 WHERE `id` = {$p16['id']}",
]);
$t = microtime(true);
Payments::adminUnlock($x3, ADMIN);
$waited = microtime(true) - $t;
check($done() && $waited >= 1.0 && !locked($x3) && $bans($x3) === 0 && (int)one('SELECT COUNT(*) FROM `lunaris_payments` WHERE `account_id` = ? AND `locked` = 1', [$x3]) === 0,
	sprintf('A-16: an admin unlocks while a chargeback that locks is being saved: the unlock waits for it (%.1f s) and lifts that lock too (it left a ban no payment held)', $waited));

// ================================================================================================ Astra 02, round 3
$packRevoked = static fn(int $paymentId): int => (int)one('SELECT `revoked` FROM `lunaris_founders` WHERE `payment_id` = ?', [$paymentId]);
$activePacks = static fn(int $account): int => (int)one('SELECT COUNT(*) FROM `lunaris_founders` WHERE `account_id` = ? AND `revoked` = 0', [$account]);

echo "Astra 02 A-25: a buyer's cancel that waited for a refund does not overwrite it\n";
$y1 = account();
$o = order($y1, 'stripe', 'p250');
$done = $holder([ // a refund that came before the payment's event: it holds the order, then closes it
	"SELECT `id` FROM `lunaris_payments` WHERE `id` = {$o['id']} FOR UPDATE",
	"UPDATE `lunaris_payments` SET `status` = 'refunded', `refunded_cents` = `amount_cents`, `note` = 'refunded before it was credited' WHERE `id` = {$o['id']}",
]);
Payments::handleReturn($y1, $o['order_ref'], ['order' => $o['order_ref'], 'cancel' => '1']);
$statusAfter = payment((int)$o['id'])['status'];
[, $result] = $completed($o, 'pi_p5_a25_' . bin2hex(random_bytes(6)));
check($done() && $statusAfter === 'refunded' && $result === 'ignored' && coins($y1) === 0,
	"the buyer cancels while a refund before the payment is being saved: the order stays refunded ({$statusAfter}), and the late payment event credits nothing (it became cancelled, then credited 250)");
$o = order($y1, 'stripe', 'p250');
$db->prepare("UPDATE `lunaris_payments` SET `status` = 'cancelled', `refunded_cents` = `amount_cents` WHERE `id` = ?")->execute([$o['id']]);
[, $result] = $completed($o, 'pi_p5_a25b_' . bin2hex(random_bytes(6)));
check($result === 'ignored' && coins($y1) === 0, 'a payment event for an order whose refunds cover it credits nothing, whatever its status says');

echo "Astra 02 A-26: a refund while a held payment is disputed is recorded\n";
$y2 = account();
paidStripe($y2, 'f_crescent');
$held = order($y2, 'stripe', 'f_crescent');
$completed($held, 'pi_p5_a26_' . bin2hex(random_bytes(6))); // a second copy: held for review
$dispute(payment((int)$held['id']), 'dp_p5_70');
[, $result] = $stripeRefund(payment((int)$held['id']), (int)$held['amount_cents']);
$afterRefund = payment((int)$held['id']);
check($result === 'refunded' && $afterRefund['status'] === 'chargeback' && (int)$afterRefund['refunded_cents'] === (int)$held['amount_cents'],
	'held for review, disputed, then refunded in full: the refund is recorded, the dispute kept (it was "ignored" and lost)');
$close(payment((int)$held['id']), 'dp_p5_70', 'won');
$heldAfter = payment((int)$held['id']);
check($heldAfter['status'] === 'refunded' && !Payments::canAdminRefund($heldAfter), 'the dispute won: refunded, so the panel offers no second refund (it went back to review)');
$held2 = order($y2, 'stripe', 'f_crescent');
$completed($held2, 'pi_p5_a26b_' . bin2hex(random_bytes(6)));
$dispute(payment((int)$held2['id']), 'dp_p5_71');
$stripeRefund(payment((int)$held2['id']), 999);
$close(payment((int)$held2['id']), 'dp_p5_71', 'won');
$held2 = payment((int)$held2['id']);
check($held2['status'] === 'review' && (int)$held2['refunded_cents'] === 999 && Payments::canAdminRefund($held2), 'part refunded instead: back in review with the $9.99 counted, the rest refundable');

echo "Astra 02 A-27: an unlock also forgives a refund's shortfall still inside a dispute\n";
$y3 = account();
$p27 = paidStripe($y3, 'p250');
setCoins($y3, 0); // all 250 spent
$dispute(payment((int)$p27['id']), 'dp_p5_72');
$stripeRefund(payment((int)$p27['id']), 500); // $5 while disputed: nothing to take yet
check(locked($y3) && (int)payment((int)$p27['id'])['refund_coins'] === 0, "Astra's case: all spent, disputed, \$5 refunded during the dispute: locked, the refund not counted yet");
Payments::adminUnlock($y3, ADMIN);
check(!locked($y3) && str_contains((string)one("SELECT `note` FROM `lunaris_coin_ledger` WHERE `account_id` = ? AND `reason` = 'unlock' ORDER BY `id` DESC LIMIT 1", [$y3]), '126 coins of refunds made during open disputes forgiven'),
	'an admin unlocks: the ledger says the 126 of that refund are forgiven too');
[, $result] = $close(payment((int)$p27['id']), 'dp_p5_72', 'won');
check($result === 'dispute_won' && !locked($y3) && coins($y3) === 0, 'the dispute won: still unlocked (it locked again for 126), nothing given back');
$y3b = account();
$p27b = paidStripe($y3b, 'p250');
setCoins($y3b, 150); // 100 spent: the dispute recovers 150
$dispute(payment((int)$p27b['id']), 'dp_p5_73');
$stripeRefund(payment((int)$p27b['id']), 500);
Payments::adminUnlock($y3b, ADMIN);
$close(payment((int)$p27b['id']), 'dp_p5_73', 'won');
check(!locked($y3b) && coins($y3b) === 24, sprintf('when the dispute recovered 150: the refund keeps its 126 of them and 24 come back (%d), no refunded money returned as Lunari', coins($y3b)));

echo "Astra 02 A-28: a held pack stays refundable after a part refund\n";
$y4 = account();
$q1 = paidStripe($y4, 'f_halfmoon');
$dispute($q1, 'dp_p5_74');
$q2 = paidStripe($y4, 'f_halfmoon');
$close(payment((int)$q1['id']), 'dp_p5_74', 'won'); // held: the account bought it again
$stripeRefund(payment((int)$q1['id']), 2000);
$q1 = payment((int)$q1['id']);
$refusal = '';
try {
	Payments::adminRefund((int)$q1['id'], ADMIN, true);
} catch (UserError $ex) {
	$refusal = $ex->getMessage();
}
check($q1['status'] === 'review' && $refusal === '' && payment((int)$q1['id'])['status'] === 'refunded' && $activePacks($y4) === 1 && $packRevoked((int)$q2['id']) === 0,
	"the held copy part refunded, then the rest in the panel: refunded, the other copy's pack stays (it became part refunded and the panel refused: \"{$refusal}\")");

echo "Astra 02, round 3's question: whichever copy is refunded, the account keeps one pack\n";
$y5 = account();
$r1 = paidStripe($y5, 'f_crescent');
$dispute($r1, 'dp_p5_75');
$r2 = paidStripe($y5, 'f_crescent');
$close(payment((int)$r1['id']), 'dp_p5_75', 'won');
check(str_contains(payment((int)$r1['id'])['note'], 'refund this one'), 'the held copy says which to refund');
$stripeRefund(payment((int)$r2['id']), (int)$r2['amount_cents']); // the other copy refunded instead (the panel, or the buyer's provider)
$r1 = payment((int)$r1['id']);
check($r1['status'] === 'paid' && $packRevoked((int)$r1['id']) === 0 && $packRevoked((int)$r2['id']) === 1 && $activePacks($y5) === 1,
	'the other copy refunded instead: the held one comes back (paid, its pack active), one pack (it had none)');

echo "Astra 02 B-10: two lifecycle chains, every step checked\n";
// the game's delivery at the launch, as founder.lua's deliverAccountPart does it (one statement, the refunded share held back)
$deliver = static function (int $paymentId) use ($db): void {
	$now = time();
	$share = 'LEAST(f.`coins`, CEIL(f.`coins` * COALESCE(p.`refunded_cents`, 0) / GREATEST(1, COALESCE(p.`amount_cents`, 1))))';
	$db->exec("UPDATE `lunaris_founders` f JOIN `accounts` a ON a.`id` = f.`account_id` LEFT JOIN `lunaris_payments` p ON p.`id` = f.`payment_id`
		SET f.`delivered_at` = {$now}, p.`coins_credited` = f.`coins`, p.`refund_coins` = {$share}, a.`coins` = a.`coins` + f.`coins` - {$share},
			a.`vip_until` = GREATEST(a.`vip_until`, {$now}) + f.`vip_days` * 86400, a.`vip_days_bought` = a.`vip_days_bought` + f.`vip_days`
		WHERE f.`payment_id` = {$paymentId} AND f.`delivered_at` = 0 AND f.`revoked` = 0");
};
$bought = static fn(int $a): int => (int)one('SELECT `vip_days_bought` FROM `accounts` WHERE `id` = ?', [$a]);
$near = static fn(int $seconds, int $days): bool => abs($seconds - $days * 86400) <= 5;
$state = static function (int $a, array $p, array $want) use ($vipLeft, $bought, $packRevoked, $near): bool {
	$p = payment((int)$p['id']);
	return coins($a) === $want['coins'] && $p['status'] === $want['status'] && (int)$p['refunded_cents'] === $want['refunded'] && (int)$p['refund_coins'] === $want['refund_coins']
		&& (int)$p['refund_short'] === 0 && locked($a) === false && $packRevoked((int)$p['id']) === $want['revoked'] && $near($vipLeft($a), $want['vip']) && $bought($a) === $want['bought'];
};
$c1 = account();
$fm = paidStripe($c1, 'f_fullmoon'); // $99.99: 2,700 Lunari and 30 days of VIP, not delivered before the launch
$dispute($fm, 'dp_p5_76');
$s1 = $state($c1, $fm, ['coins' => 0, 'status' => 'chargeback', 'refunded' => 0, 'refund_coins' => 0, 'revoked' => 1, 'vip' => 0, 'bought' => 0]);
$stripeRefund(payment((int)$fm['id']), 5000);
$s2 = $state($c1, $fm, ['coins' => 0, 'status' => 'chargeback', 'refunded' => 5000, 'refund_coins' => 0, 'revoked' => 1, 'vip' => 0, 'bought' => 0]);
$close(payment((int)$fm['id']), 'dp_p5_76', 'won');
$s3 = $state($c1, $fm, ['coins' => 0, 'status' => 'part_refunded', 'refunded' => 5000, 'refund_coins' => 0, 'revoked' => 0, 'vip' => 0, 'bought' => 0]);
$deliver((int)$fm['id']); // 1,351 of the 2,700 held back (the refunded $50)
$s4 = $state($c1, $fm, ['coins' => 1349, 'status' => 'part_refunded', 'refunded' => 5000, 'refund_coins' => 1351, 'revoked' => 0, 'vip' => 30, 'bought' => 30]);
$stripeRefund(payment((int)$fm['id']), 9999);
$s5 = $state($c1, $fm, ['coins' => 0, 'status' => 'refunded', 'refunded' => 9999, 'refund_coins' => 2700, 'revoked' => 1, 'vip' => 0, 'bought' => 0]);
check($s1 && $s2 && $s3 && $s4 && $s5, sprintf('an undelivered Full Moon: dispute (%s), \$50 refunded (%s), won (%s), delivered at the launch (%s), refunded in full (%s)',
	...array_map(static fn(bool $ok): string => $ok ? 'ok' : 'WRONG', [$s1, $s2, $s3, $s4, $s5])));
[$c2, $dp] = $deliveredWithVip(10 * 86400); // delivered, 2,700 Lunari there, 10 days of VIP left
$dispute($dp, 'dp_p5_77');
$t1 = $state($c2, $dp, ['coins' => 0, 'status' => 'chargeback', 'refunded' => 0, 'refund_coins' => 0, 'revoked' => 1, 'vip' => 0, 'bought' => 0]);
$stripeRefund(payment((int)$dp['id']), 5000);
$t2 = $state($c2, $dp, ['coins' => 0, 'status' => 'chargeback', 'refunded' => 5000, 'refund_coins' => 0, 'revoked' => 1, 'vip' => 0, 'bought' => 0]);
$close(payment((int)$dp['id']), 'dp_p5_77', 'won');
$t3 = $state($c2, $dp, ['coins' => 1349, 'status' => 'part_refunded', 'refunded' => 5000, 'refund_coins' => 1351, 'revoked' => 0, 'vip' => 10, 'bought' => 30]);
$stripeRefund(payment((int)$dp['id']), 9999);
$t4 = $state($c2, $dp, ['coins' => 0, 'status' => 'refunded', 'refunded' => 9999, 'refund_coins' => 2700, 'revoked' => 1, 'vip' => 0, 'bought' => 0]);
check($t1 && $t2 && $t3 && $t4, sprintf('a delivered Full Moon with 10 VIP days left: dispute (%s), \$50 refunded (%s), won: 1,349 back and the 10 days (%s), refunded in full (%s)',
	...array_map(static fn(bool $ok): string => $ok ? 'ok' : 'WRONG', [$t1, $t2, $t3, $t4])));

// ================================================================================================
echo "{$passed} passed, {$failed} failed\n";
if ($failed > 0) {
	echo "Plugin log:\n  " . implode("\n  ", array_slice($paymentLog, -15)) . "\n";
}
exit($failed > 0 ? 1 : 0);
