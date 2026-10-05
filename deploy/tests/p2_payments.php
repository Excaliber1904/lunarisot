<?php
/**
 * Phase 2 coins pipeline test (website side). Drives the real website (http://127.0.0.1:8080) like a player, with
 * the payment mock (deploy/tests/payments-mock, http://127.0.0.1:8099) as Stripe, PayPal and NOWPayments, and
 * checks the database after every step. Needs payments.local.php in sandbox mode pointing at the mock.
 *
 *   php deploy/tests/p2_payments.php reset            coins, VIP and locks of the test accounts back to zero
 *   php deploy/tests/p2_payments.php pay <provider>   one full purchase for @bot10 (used between the game rounds)
 *   php deploy/tests/p2_payments.php vip              @bot10 buys 30 days of VIP on the website
 *   php deploy/tests/p2_payments.php all              every case: success per provider, duplicate webhooks, bad
 *                                                     signatures, amount mismatch, unknown order, refunds (partial,
 *                                                     full, admin), chargebacks (coins there / already spent + lock,
 *                                                     dispute won + unlock), VIP purchase, admin coin changes, and
 *                                                     the security pass: an underpaid crypto deposit, two chargebacks
 *                                                     (one won: still locked), a refund during a dispute, a reused
 *                                                     PayPal transmission and an old one, a Stripe event of the
 *                                                     other mode, an admin refund of a chargeback
 * Run everything (with the in-game purchases) through deploy\tests\p2_payments.ps1. The payment logic alone (no
 * website, game or mock) is tested by deploy/tests/p5_payments_logic.php on a scratch database.
 */

require __DIR__ . '/payments-mock/lib.php';

const SITE = 'http://localhost:8080'; // the site_url: providers send the buyer back there, so the login cookie must match
const BUYER = 110;   // @bot10, "Bot Tester 10" (also used in the game rounds)
const SPENDER = 109; // @bot9, spends its coins and gets charged back (lock test)
const LOCK_REASON = 'Payment reversed or refunded. Contact support on the website.';
const LOCK_REASON_OLD = 'Payment reversed (chargeback). Contact support on the website.'; // locks made before 2026-10-04

$root = dirname(__DIR__, 2);
$passed = 0;
$failed = 0;

function check(bool $ok, string $what): bool
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? '  ok   ' : '  FAIL ') . $what . PHP_EOL;
	return $ok;
}

function db(): PDO
{
	static $pdo;
	if ($pdo === null) {
		$lua = file_get_contents(dirname(__DIR__, 2) . '/server/config.lua');
		preg_match('/^mysqlPass\s*=\s*"([^"]*)"/m', $lua, $m);
		$pdo = new PDO('mysql:host=127.0.0.1;dbname=canary;charset=utf8mb4', 'canary', $m[1] ?? '', [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);
	}
	return $pdo;
}

function one(string $sql, array $args = []): mixed
{
	$stmt = db()->prepare($sql);
	$stmt->execute($args);
	return $stmt->fetchColumn();
}

function row(string $sql, array $args = []): ?array
{
	$stmt = db()->prepare($sql);
	$stmt->execute($args);
	return $stmt->fetch() ?: null;
}

function coins(int $account): int
{
	return (int)one('SELECT coins FROM accounts WHERE id = ?', [$account]);
}

function secret(string $file, string $pattern): string
{
	preg_match($pattern, file_get_contents(dirname(__DIR__, 2) . '/setup/' . $file), $m);
	return $m[1] ?? '';
}

/** A browser: cookies kept per name. */
final class Browser
{
	private string $jar;

	public function __construct(string $name)
	{
		$this->jar = mock_state_dir() . "/cookies-{$name}.txt";
		@unlink($this->jar);
	}

	/** @return array{status: int, location: string, body: string} */
	public function request(string $method, string $url, ?array $form = null): array
	{
		$ch = curl_init($url);
		curl_setopt_array($ch, [CURLOPT_CUSTOMREQUEST => $method, CURLOPT_RETURNTRANSFER => true, CURLOPT_HEADER => true, CURLOPT_FOLLOWLOCATION => false,
			CURLOPT_COOKIEJAR => $this->jar, CURLOPT_COOKIEFILE => $this->jar, CURLOPT_TIMEOUT => 60]);
		if ($form !== null) {
			curl_setopt($ch, CURLOPT_POSTFIELDS, http_build_query($form));
		}
		$raw = (string)curl_exec($ch);
		$status = (int)curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
		$headerSize = (int)curl_getinfo($ch, CURLINFO_HEADER_SIZE);
		curl_close($ch);
		preg_match('/^Location:\s*(\S+)/mi', substr($raw, 0, $headerSize), $m);
		return ['status' => $status, 'location' => $m[1] ?? '', 'body' => substr($raw, $headerSize)];
	}

	public function get(string $url): array
	{
		return $this->request('GET', $url);
	}

	public function post(string $url, array $form): array
	{
		return $this->request('POST', $url, $form);
	}

	public function csrf(string $url): string
	{
		preg_match('/name="csrf_token" value="([a-f0-9]+)"/', $this->get($url)['body'], $m);
		return $m[1] ?? '';
	}

	public function login(string $email, string $password): bool
	{
		$token = $this->csrf(SITE . '/account/manage');
		$this->post(SITE . '/account/manage', ['account_login' => $email, 'password_login' => $password, 'csrf_token' => $token]);
		return str_contains($this->get(SITE . '/account/manage')['body'], 'Lunari and VIP');
	}
}

function buyer(): Browser
{
	static $b;
	if ($b === null) {
		$b = new Browser('buyer');
		check($b->login('@bot10', secret('bot-accounts.local.sql', '/password: (\S+)/')), 'the test buyer logs in on the website');
	}
	return $b;
}

/** Starts an order on /coins (or /founder); returns [order row, provider URL, page when refused]. */
function order(Browser $b, int $account, string $package, string $provider, string $page = '/coins'): array
{
	// an account may start 10 checkouts an hour (Astra 02 B-04; the cap's own test is p5_payments_logic): this run
	// starts more for one account, so its finished orders count as older than an hour
	db()->prepare("UPDATE lunaris_payments SET created_at = created_at - 3600 WHERE account_id = ? AND status <> 'pending' AND created_at > ?")->execute([$account, time() - 3600]);
	$token = $b->csrf(SITE . $page);
	$r = $b->post(SITE . $page, ['package' => $package, 'provider' => $provider, 'csrf_token' => $token]);
	$payment = row('SELECT * FROM lunaris_payments WHERE account_id = ? ORDER BY id DESC LIMIT 1', [$account]);
	return [$payment, $r['status'] === 302 ? $r['location'] : '', $r['body']];
}

/** The buyer pays on the mock checkout page and comes back to the site; returns the return page. */
function payOnMock(Browser $b, string $checkoutUrl): array
{
	$r = $b->post($checkoutUrl . '/pay', []);
	return $r['location'] !== '' ? $b->get($r['location']) : $r;
}

/** One full purchase; returns the payment row after it. */
function purchase(Browser $b, int $account, string $provider, string $package = 'p750'): array
{
	$founder = str_starts_with($package, 'f_');
	[$payment, $url] = order($b, $account, $package, $provider, $founder ? '/founder' : '/coins');
	check($url !== '' && str_starts_with($url, MOCK_BASE . '/checkout/' . $provider . '/'), "{$provider}: " . ($founder ? '/founder' : '/coins') . " sends the buyer to the provider's checkout");
	$page = payOnMock($b, $url);
	check(str_contains($page['body'], $founder ? 'Thank you, Founder!' : 'Thank you!'), "{$provider}: the return page thanks the buyer");
	return row('SELECT * FROM lunaris_payments WHERE id = ?', [$payment['id']]);
}

function founderRow(int $paymentId): ?array
{
	return row('SELECT * FROM lunaris_founders WHERE payment_id = ?', [$paymentId]);
}

function lastEvent(string $provider): ?array
{
	return row('SELECT * FROM lunaris_payment_events WHERE provider = ? ORDER BY id DESC LIMIT 1', [$provider]);
}

function reset_accounts(): void
{
	db()->exec('UPDATE accounts SET coins = 0, coins_transferable = 0, vip_until = 0 WHERE id IN (' . BUYER . ', ' . SPENDER . ')');
	db()->prepare('DELETE FROM account_bans WHERE account_id IN (' . BUYER . ', ' . SPENDER . ') AND reason IN (?, ?)')->execute([LOCK_REASON, LOCK_REASON_OLD]);
	db()->exec("UPDATE lunaris_payments SET status = 'expired', note = 'closed by the test reset' WHERE account_id IN (" . BUYER . ', ' . SPENDER . ") AND status = 'pending'");
	db()->exec('UPDATE lunaris_payments SET locked = 0 WHERE account_id IN (' . BUYER . ', ' . SPENDER . ')');
	// Founder packs: test packs gone, and their payments no longer count as "already bought"
	if (one("SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = 'lunaris_founders'")) {
		db()->exec('DELETE FROM lunaris_founders WHERE account_id IN (' . BUYER . ', ' . SPENDER . ')');
	}
	db()->exec("UPDATE lunaris_payments SET status = 'refunded', note = 'closed by the test reset' WHERE account_id IN (" . BUYER . ', ' . SPENDER . ") AND package_id LIKE 'f\\_%' AND status IN ('paid', 'review')");
	echo "Test accounts reset (coins, VIP, payment locks, Founder packs).\n";
}

// ------------------------------------------------------------------------------------------------------------------
$mode = $argv[1] ?? 'all';
$cfg = mock_config();
$onMock = ($cfg['mode'] ?? '') === 'sandbox';
foreach (['stripe', 'paypal', 'nowpayments'] as $p) {
	$onMock = $onMock && str_starts_with($cfg['api_base'][$p] ?? '', MOCK_BASE);
}
if (!check($onMock, 'payments.local.php is in sandbox mode and points every provider at the mock')) {
	echo "  The local website may be on the providers' real sandboxes: powershell -ExecutionPolicy Bypass -File scripts\\payments-config.ps1 mock\n";
	exit(1);
}

if ($mode === 'reset') {
	reset_accounts();
	exit(0);
}

if ($mode === 'pay') {
	$provider = $argv[2] ?? 'stripe';
	$before = coins(BUYER);
	$p = purchase(buyer(), BUYER, $provider);
	check($p['status'] === 'paid' && (int)$p['coins_credited'] === 790 && coins(BUYER) === $before + 790, "{$provider}: {$p['order_ref']} paid, +790 coins (now " . coins(BUYER) . ')');
	echo "{$passed} passed, {$failed} failed\n";
	exit($failed > 0 ? 1 : 0);
}

if ($mode === 'vip') {
	$b = buyer();
	$before = coins(BUYER);
	preg_match('/name="nonce" value="([a-f0-9]+)"/', $page = $b->get(SITE . '/vip')['body'], $m);
	preg_match('/name="csrf_token" value="([a-f0-9]+)"/', $page, $c);
	$r = $b->post(SITE . '/vip', ['days' => 30, 'nonce' => $m[1] ?? '', 'csrf_token' => $c[1] ?? '']);
	$until = (int)one('SELECT vip_until FROM accounts WHERE id = ?', [BUYER]);
	check(str_contains($r['body'], 'You bought 30 days of VIP') && coins(BUYER) === $before - 300 && abs($until - (time() + 30 * 86400)) < 120, 'website VIP: 30 days for 300 coins');
	echo "{$passed} passed, {$failed} failed\n";
	exit($failed > 0 ? 1 : 0);
}

if ($mode === 'founder-buy') {
	// the Full Moon pack for @bot10; the game delivers it (p2_founder.lua moves deliver_after to "after the launch")
	$before = coins(BUYER);
	$p = purchase(buyer(), BUYER, 'stripe', 'f_fullmoon');
	$f = founderRow((int)$p['id']);
	check($p['status'] === 'paid' && $f !== null && (int)$f['coins'] === 2700 && (int)$f['vip_days'] === 30 && $f['mounts'] === '145,146' && $f['outfits'] === '1206/1207',
		'Full Moon Founder pack recorded: 2700 Lunari, 30 days VIP, mounts 145/146, outfit 1206/1207');
	check(coins(BUYER) === $before && (int)$p['coins_credited'] === 0 && (int)$f['delivered_at'] === 0 && (int)$f['deliver_after'] === strtotime('2026-12-12 00:00'),
		'nothing delivered before the launch (coins unchanged, deliver_after = launch)');
	echo "{$passed} passed, {$failed} failed\n";
	exit($failed > 0 ? 1 : 0);
}

if ($mode === 'founder-refund') {
	// the whole Full Moon pack refunded after the game delivered it: coins back, pack revoked (the game removes the items)
	$p = row("SELECT * FROM lunaris_payments WHERE account_id = ? AND package_id = 'f_fullmoon' AND status = 'paid' ORDER BY id DESC LIMIT 1", [BUYER]);
	$before = coins(BUYER);
	$vipBefore = (int)one('SELECT vip_until FROM accounts WHERE id = ?', [BUYER]);
	check($p !== null && (int)$p['coins_credited'] === 2700, 'the game recorded the delivered coins on the payment (coins_credited 2700)');
	send_stripe_event('charge.refunded', ['id' => 'ch_f', 'payment_intent' => $p['provider_payment_id'], 'amount' => 9999, 'amount_refunded' => 9999, 'currency' => 'usd']);
	$f = founderRow((int)$p['id']);
	check((int)$f['revoked'] === 1 && coins(BUYER) === max(0, $before - 2700), 'full refund: the 2700 Lunari are taken back and the pack is revoked');
	check($vipBefore - (int)one('SELECT vip_until FROM accounts WHERE id = ?', [BUYER]) === 30 * 86400, "and the pack's 30 days of VIP");
	echo "{$passed} passed, {$failed} failed\n";
	exit($failed > 0 ? 1 : 0);
}

// ------------------------------------------------------------------------------------------------------------------ all
echo "Offers\n";
$offers = (function () {
	return require dirname(__DIR__, 2) . '/website/plugins/lunaris-payments/lib/offers.php';
})();
preg_match('/prices = \{ (\d+), (\d+), (\d+), (\d+) \}\s*end/', file_get_contents($root . '/server/data/modules/scripts/gamestore/catalog/premium_time.lua'), $lua);
check(array_values($offers['vip']) === array_map('intval', array_slice($lua, 1)), 'website VIP prices match the in-game VIP Shop (' . implode('/', $offers['vip']) . ')');
$ladder = true;
foreach ($offers['coins'] as $package) {
	$ladder = $ladder && $package['cents'] === $package['coins'] * 4 - 1; // $0.04 per coin, .99 prices (D15)
}
check($ladder && $offers['currency'] === 'USD', 'coin ladder is $0.04 per coin: ' . implode(', ', array_map(fn($p) => ($p['coins'] + $p['bonus']) . ' = $' . number_format($p['cents'] / 100, 2), $offers['coins'])));

reset_accounts();
$b = buyer();

echo "Stripe\n";
$p = purchase($b, BUYER, 'stripe');
check($p['status'] === 'paid' && (int)$p['coins_credited'] === 790 && coins(BUYER) === 790, 'paid: status paid, 790 coins credited');
check((int)one("SELECT COUNT(*) FROM lunaris_coin_ledger WHERE payment_id = ? AND reason = 'purchase' AND coins = 790", [$p['id']]) === 1, 'ledger row +790');
check((int)one('SELECT coin_amount FROM store_history WHERE account_id = ? AND description LIKE ? ORDER BY id DESC LIMIT 1', [BUYER, '%' . $p['order_ref'] . '%']) === 790, 'in-game store history row +790');
check((int)one("SELECT COUNT(*) FROM coins_transactions WHERE account_id = ? AND type = 1 AND amount = 790 AND description LIKE ?", [BUYER, '%' . $p['order_ref'] . '%']) === 1, "Canary's coins_transactions row");
check($p['receipt'] === 'logged' && $p['provider_payment_id'] !== null, 'receipt recorded (mail is off locally) and payment intent kept');
$ev = row("SELECT * FROM lunaris_payment_events WHERE payment_id = ? AND event_type = 'checkout.session.completed'", [$p['id']]);
$session = ['id' => $p['provider_ref'], 'object' => 'checkout.session', 'client_reference_id' => $p['order_ref'], 'payment_status' => 'paid',
	'amount_total' => (int)$p['amount_cents'], 'currency' => 'usd', 'payment_intent' => $p['provider_payment_id'], 'metadata' => ['order' => $p['order_ref']]];
[$status, $body] = send_stripe_event('checkout.session.completed', $session, $ev['event_id']);
check($status === 200 && str_contains($body, 'duplicate') && coins(BUYER) === 790, 'the same webhook again: "duplicate", no second credit');
[$status, $body] = send_stripe_event('checkout.session.async_payment_succeeded', $session);
check($status === 200 && str_contains($body, 'already_credited') && coins(BUYER) === 790, 'another "paid" event for the same order: no second credit');
[$status] = send_stripe_event('checkout.session.completed', $session, null, 'whsec_wrong');
check($status === 400 && lastEvent('stripe')['result'] === 'bad_signature' && coins(BUYER) === 790, 'wrong signing secret: refused (400), logged as bad_signature');
[$status] = send_stripe_event('checkout.session.async_payment_succeeded', $session, null, null, true);
check($status === 400 && lastEvent('stripe')['result'] === 'bad_signature' && coins(BUYER) === 790, 'a live-mode event while the site is in sandbox mode: refused (400)');
$bodyJson = json_encode(['id' => 'evt_old', 'type' => 'checkout.session.completed', 'livemode' => false, 'data' => ['object' => $session]]);
[$status] = http_post(SITE . '/payments/webhook/stripe', $bodyJson, ['Stripe-Signature' => stripe_signature($bodyJson, $cfg['providers']['stripe']['webhook_secret'], time() - 3600)]);
check($status === 400, 'signature from an hour ago: refused (replay)');
[$status] = http_post(SITE . '/payments/webhook/stripe', $bodyJson, []);
check($status === 400, 'no signature header: refused');

// amount mismatch: the provider reports less than the order
[$p2, $url] = order($b, BUYER, 'p1500', 'stripe');
[$status, $body] = send_stripe_event('checkout.session.completed', ['id' => $p2['provider_ref'], 'client_reference_id' => $p2['order_ref'], 'payment_status' => 'paid',
	'amount_total' => 999, 'currency' => 'usd', 'payment_intent' => 'pi_mismatch_' . bin2hex(random_bytes(4))]);
$p2 = row('SELECT * FROM lunaris_payments WHERE id = ?', [$p2['id']]);
check(str_contains($body, 'amount_mismatch') && $p2['status'] === 'review' && (int)$p2['coins_credited'] === 0 && coins(BUYER) === 790, 'paid amount differs from the order: no coins, sent to review');
[$status, $body] = send_stripe_event('checkout.session.completed', ['id' => 'cs_test_unknown', 'client_reference_id' => 'LN-0000000000000000', 'payment_status' => 'paid', 'amount_total' => 999, 'currency' => 'usd']);
check($status === 200 && str_contains($body, 'unknown_order'), 'event for an order we never made: answered 200, logged as unknown_order');

// refunds: half, then the rest
[$status, $body] = send_stripe_event('charge.refunded', ['id' => 'ch_1', 'payment_intent' => $p['provider_payment_id'], 'amount' => 2999, 'amount_refunded' => 1500, 'currency' => 'usd']);
$p = row('SELECT * FROM lunaris_payments WHERE id = ?', [$p['id']]);
check($p['status'] === 'part_refunded' && (int)$p['refund_coins'] === 396 && coins(BUYER) === 394, 'half refunded: status part_refunded, 396 of 790 coins taken back');
[$status, $body] = send_stripe_event('charge.refunded', ['id' => 'ch_1', 'payment_intent' => $p['provider_payment_id'], 'amount' => 2999, 'amount_refunded' => 2999, 'currency' => 'usd']);
$p = row('SELECT * FROM lunaris_payments WHERE id = ?', [$p['id']]);
check($p['status'] === 'refunded' && (int)$p['refund_coins'] === 790 && coins(BUYER) === 0, 'fully refunded: all 790 coins taken back');

echo "PayPal\n";
$before = coins(BUYER);
$p = purchase($b, BUYER, 'paypal');
check($p['status'] === 'paid' && coins(BUYER) === $before + 790 && str_starts_with((string)$p['provider_payment_id'], 'CAP'), 'captured on return: paid, +790 coins, capture id kept');
$capture = ['id' => $p['provider_payment_id'], 'status' => 'COMPLETED', 'amount' => ['currency_code' => 'USD', 'value' => '29.99'], 'custom_id' => $p['order_ref'],
	'supplementary_data' => ['related_ids' => ['order_id' => $p['provider_ref']]]];
[$status, $body] = send_paypal_event('PAYMENT.CAPTURE.COMPLETED', $capture);
check($status === 200 && str_contains($body, 'already_credited') && coins(BUYER) === $before + 790, 'PAYMENT.CAPTURE.COMPLETED after the return: no second credit');
$transmission = 'dup-' . bin2hex(random_bytes(6));
$dupBody = json_encode(['id' => 'WH-DUP-' . strtoupper(bin2hex(random_bytes(6))), 'event_type' => 'PAYMENT.CAPTURE.COMPLETED', 'resource' => $capture], JSON_UNESCAPED_SLASHES);
http_post(SITE . '/payments/webhook/paypal', $dupBody, paypal_headers($dupBody, $cfg['providers']['paypal']['webhook_id'], $transmission));
[$status, $body] = http_post(SITE . '/payments/webhook/paypal', $dupBody, paypal_headers($dupBody, $cfg['providers']['paypal']['webhook_id']));
check($status === 200 && str_contains($body, 'duplicate'), 'the same PayPal event delivered twice: "duplicate"');
// PayPal signs only a CRC32 of the body: a delivery's transmission id serves one event, within a time window
$replayBody = json_encode(['id' => 'WH-REPLAY-' . strtoupper(bin2hex(random_bytes(6))), 'event_type' => 'PAYMENT.CAPTURE.COMPLETED', 'resource' => $capture], JSON_UNESCAPED_SLASHES);
[$status, $body] = http_post(SITE . '/payments/webhook/paypal', $replayBody, paypal_headers($replayBody, $cfg['providers']['paypal']['webhook_id'], $transmission));
check($status === 400 && str_contains($body, 'replayed') && lastEvent('paypal')['result'] === 'bad_signature', 'the transmission id of a processed delivery with another event: refused (400)');
[$status] = http_post(SITE . '/payments/webhook/paypal', $replayBody, paypal_headers($replayBody, $cfg['providers']['paypal']['webhook_id'], null, time() - 5 * 86400));
check($status === 400 && lastEvent('paypal')['result'] === 'bad_signature', 'a delivery sent 5 days ago: refused (PayPal retries for 3 days)');
[$status] = send_paypal_event('PAYMENT.CAPTURE.COMPLETED', $capture, null, 'WRONG-WEBHOOK-ID');
check($status === 400 && lastEvent('paypal')['result'] === 'bad_signature', 'signed for another webhook id: refused (400)');
$forged = paypal_headers($dupBody, $cfg['providers']['paypal']['webhook_id']);
$forged['PAYPAL-CERT-URL'] = 'https://evil.example.com/cert.pem';
[$status] = http_post(SITE . '/payments/webhook/paypal', $dupBody, $forged);
check($status === 400, 'certificate from a non-PayPal host: refused (400)');

// the buyer approves on PayPal but never comes back: the webhook captures
[$p3, $url] = order($b, BUYER, 'p250', 'paypal');
$b->post($url . '/pay', []); // approve, but do not follow the redirect back to the site
[$status, $body] = send_paypal_event('CHECKOUT.ORDER.APPROVED', ['id' => $p3['provider_ref'], 'status' => 'APPROVED', 'purchase_units' => [['custom_id' => $p3['order_ref']]]]);
$p3 = row('SELECT * FROM lunaris_payments WHERE id = ?', [$p3['id']]);
check(str_contains($body, 'credited') && $p3['status'] === 'paid' && (int)$p3['coins_credited'] === 250, 'buyer never came back: CHECKOUT.ORDER.APPROVED captures and credits 250');

// refund from the admin page (PayPal refund API)
$admin = new Browser('admin');
check($admin->login('@admin', secret('accounts.local.sql', '/email: @admin\s+password: (\S+)/')), 'admin logs in');
$before = coins(BUYER);
$token = $admin->csrf(SITE . '/admin/?p=payments&id=' . $p3['id']);
$r = $admin->post(SITE . '/admin/?p=payments', ['action' => 'refund', 'payment' => $p3['id'], 'csrf_token' => $token]);
$p3 = row('SELECT * FROM lunaris_payments WHERE id = ?', [$p3['id']]);
check(str_contains($r['body'], 'PayPal refund') && $p3['status'] === 'refunded' && coins(BUYER) === $before - 250, 'admin page "Refund through paypal": refunded, 250 coins taken back');
[$status, $body] = send_paypal_event('PAYMENT.CAPTURE.REFUNDED', ['id' => 'RFMOCK', 'amount' => ['currency_code' => 'USD', 'value' => '9.99'], 'custom_id' => $p3['order_ref'],
	'seller_payable_breakdown' => ['total_refunded_amount' => ['currency_code' => 'USD', 'value' => '9.99']],
	'links' => [['rel' => 'up', 'href' => 'https://api-m.sandbox.paypal.com/v2/payments/captures/' . $p3['provider_payment_id']]]]);
check(str_contains($body, 'refunded') && coins(BUYER) === $before - 250, "PayPal's own refund webhook afterwards: nothing taken twice");

echo "NOWPayments (crypto)\n";
$before = coins(BUYER);
$p = purchase($b, BUYER, 'nowpayments');
check($p['status'] === 'paid' && coins(BUYER) === $before + 790, 'IPN "confirming" ignored, "finished" credits +790');
$ipn = ['payment_id' => (int)$p['provider_payment_id'], 'invoice_id' => (int)$p['provider_ref'], 'payment_status' => 'finished', 'price_amount' => 29.99,
	'price_currency' => 'usd', 'pay_amount' => 0.00012345, 'actually_paid' => 0.00012345, 'pay_currency' => 'btc', 'order_id' => $p['order_ref']];
[$status, $body] = send_nowpayments_ipn($ipn);
check($status === 200 && str_contains($body, 'duplicate') && coins(BUYER) === $before + 790, 'the same IPN again: "duplicate"');
[$status] = send_nowpayments_ipn($ipn, 'wrong-secret');
check($status === 400, 'wrong IPN secret: refused (400)');
$raw = '{"payment_id":' . $ipn['payment_id'] . ',"payment_status":"finished","pay_amount":1.2e-5,"order_id":"' . $p['order_ref'] . '","price_amount":29.99,"price_currency":"usd"}';
[$status, $body] = http_post(SITE . '/payments/webhook/nowpayments', $raw, ['x-nowpayments-sig' => hash_hmac('sha512', \LunarisPayments\Json::sortedRaw($raw), $cfg['providers']['nowpayments']['ipn_secret'])]);
check($status === 200 && str_contains($body, 'duplicate'), 'a number written as 1.2e-5 keeps its spelling for the signature (accepted, already processed)');
// a deposit too small: "confirmed" and "sending" come for it too, and the dashboard can mark it "finished" (S3)
[$np] = order($b, BUYER, 'p6000', 'nowpayments');
$before = coins(BUYER);
$ipn = ['payment_id' => random_int(5000000000, 5999999999), 'invoice_id' => (int)$np['provider_ref'], 'payment_status' => 'confirmed', 'price_amount' => 239.99,
	'price_currency' => 'usd', 'pay_amount' => 0.0024, 'actually_paid' => 0.00012, 'pay_currency' => 'btc', 'order_id' => $np['order_ref']];
[, $body] = send_nowpayments_ipn($ipn);
[, $body2] = send_nowpayments_ipn(['payment_status' => 'sending'] + $ipn);
check(str_contains($body, 'ignored') && str_contains($body2, 'ignored') && coins(BUYER) === $before && row('SELECT status FROM lunaris_payments WHERE id = ?', [$np['id']])['status'] === 'pending',
	'"confirmed" and "sending" for 5% of the price: ignored, no coins');
[, $body] = send_nowpayments_ipn(['payment_status' => 'finished'] + $ipn);
$np = row('SELECT * FROM lunaris_payments WHERE id = ?', [$np['id']]);
check(str_contains($body, 'review') && $np['status'] === 'review' && (int)$np['coins_credited'] === 0 && coins(BUYER) === $before, '"finished" with less than asked: sent to review, no coins');

echo "Chargebacks\n";
// coins still there: all taken back, no lock
$before = coins(BUYER);
[$status, $body] = send_stripe_event('charge.dispute.created', ['id' => 'dp_1', 'payment_intent' => null, 'charge' => 'ch_x', 'reason' => 'fraudulent']);
// (Astra 02 A-04) a dispute that matches no payment may be one whose payment is not credited yet: it is not used up
check($status === 503 && str_contains($body, 'retry'), 'dispute for an unknown payment: answered "retry later" (503), nothing changes');
$pp = purchase($b, BUYER, 'stripe');
[$status, $body] = send_stripe_event('charge.dispute.created', ['id' => 'dp_2', 'payment_intent' => $pp['provider_payment_id'], 'reason' => 'fraudulent']);
$pp = row('SELECT * FROM lunaris_payments WHERE id = ?', [$pp['id']]);
check($pp['status'] === 'chargeback' && (int)$pp['locked'] === 0 && coins(BUYER) === $before && (int)one('SELECT COUNT(*) FROM account_bans WHERE account_id = ?', [BUYER]) === 0, 'coins still there: all 790 taken back, account not locked');
$token = $admin->csrf(SITE . '/admin/?p=payments&id=' . $pp['id']);
$r = $admin->post(SITE . '/admin/?p=payments', ['action' => 'refund', 'payment' => $pp['id'], 'by_hand' => 1, 'csrf_token' => $token]);
$after = row('SELECT status, refunded_cents FROM lunaris_payments WHERE id = ?', [$pp['id']]);
check(str_contains($r['body'], 'is in a dispute (chargeback)') && $after['status'] === 'chargeback' && (int)$after['refunded_cents'] === 0,
	'an admin refund posted for a charged-back payment (its button is hidden): refused');

// coins already spent (on VIP): what is left is taken, the account is locked, a won dispute undoes it
$spender = new Browser('spender');
check($spender->login('@bot9', secret('bot-accounts.local.sql', '/password: (\S+)/')), 'second test account logs in');
$sp = purchase($spender, SPENDER, 'stripe');
preg_match('/name="nonce" value="([a-f0-9]+)"/', $page = $spender->get(SITE . '/vip')['body'], $m);
preg_match('/name="csrf_token" value="([a-f0-9]+)"/', $page, $c);
$r = $spender->post(SITE . '/vip', ['days' => 90, 'nonce' => $m[1], 'csrf_token' => $c[1]]);
check(str_contains($r['body'], 'You need 850 Lunari') && coins(SPENDER) === 790 && (int)one('SELECT vip_until FROM accounts WHERE id = ?', [SPENDER]) === 0, 'VIP 90 days costs 850: refused with 790 coins');
$r = $spender->post(SITE . '/vip', ['days' => 90, 'nonce' => $m[1], 'csrf_token' => $c[1]]);
check(str_contains($r['body'], 'already sent'), 'the same VIP form sent twice: refused the second time');
preg_match('/name="nonce" value="([a-f0-9]+)"/', $page = $spender->get(SITE . '/vip')['body'], $m);
preg_match('/name="csrf_token" value="([a-f0-9]+)"/', $page, $c);
$r = $spender->post(SITE . '/vip', ['days' => 30, 'nonce' => $m[1], 'csrf_token' => $c[1]]);
check(str_contains($r['body'], 'You bought 30 days of VIP') && coins(SPENDER) === 490, 'spends 300 of the 790 coins on 30 days of VIP');
[$status, $body] = send_stripe_event('charge.dispute.created', ['id' => 'dp_3', 'payment_intent' => $sp['provider_payment_id'], 'reason' => 'fraudulent']);
$sp = row('SELECT * FROM lunaris_payments WHERE id = ?', [$sp['id']]);
check($sp['status'] === 'chargeback' && (int)$sp['dispute_coins'] === 790 && (int)$sp['dispute_short'] === 300 && coins(SPENDER) === 0, 'charged back: the 490 left are taken, 300 were already spent');
check((int)$sp['locked'] === 1 && one('SELECT reason FROM account_bans WHERE account_id = ?', [SPENDER]) === LOCK_REASON, 'the account is locked (Canary ban, permanent until unlocked)');
[$order2] = order($spender, SPENDER, 'p250', 'stripe');
check((int)$order2['id'] === (int)$sp['id'], 'a locked account cannot start a new payment');
check(str_contains($spender->get(SITE . '/account/manage')['body'], 'account is locked'), 'account page tells the player it is locked');
[$status, $body] = send_stripe_event('charge.dispute.closed', ['id' => 'dp_3', 'payment_intent' => $sp['provider_payment_id'], 'status' => 'won']);
$sp = row('SELECT * FROM lunaris_payments WHERE id = ?', [$sp['id']]);
check($sp['status'] === 'paid' && (int)$sp['locked'] === 0 && coins(SPENDER) === 490 && (int)one('SELECT COUNT(*) FROM account_bans WHERE account_id = ?', [SPENDER]) === 0, 'dispute won: the 490 coins come back and the lock is lifted');

// two chargebacks with the coins spent: one ban; winning the first dispute keeps it while the second misses coins (S4)
$sp1 = purchase($spender, SPENDER, 'stripe', 'p250');
$sp2 = purchase($spender, SPENDER, 'stripe');
db()->prepare('UPDATE accounts SET coins = 0 WHERE id = ?')->execute([SPENDER]); // spent in the game
send_stripe_event('charge.dispute.created', ['id' => 'dp_4', 'payment_intent' => $sp1['provider_payment_id'], 'reason' => 'fraudulent']);
send_stripe_event('charge.dispute.created', ['id' => 'dp_5', 'payment_intent' => $sp2['provider_payment_id'], 'reason' => 'fraudulent']);
$sp1 = row('SELECT * FROM lunaris_payments WHERE id = ?', [$sp1['id']]);
$sp2 = row('SELECT * FROM lunaris_payments WHERE id = ?', [$sp2['id']]);
check((int)$sp1['locked'] === 1 && (int)$sp2['locked'] === 1 && (int)$sp2['dispute_short'] === 790 && one('SELECT reason FROM account_bans WHERE account_id = ?', [SPENDER]) === LOCK_REASON
	&& (int)one('SELECT COUNT(*) FROM account_bans WHERE account_id = ?', [SPENDER]) === 1, 'two chargebacks with the coins spent: one ban, held by both payments');
send_stripe_event('charge.dispute.closed', ['id' => 'dp_4', 'payment_intent' => $sp1['provider_payment_id'], 'status' => 'won']);
check((int)one('SELECT COUNT(*) FROM account_bans WHERE account_id = ?', [SPENDER]) === 1 && (int)row('SELECT locked FROM lunaris_payments WHERE id = ?', [$sp2['id']])['locked'] === 1,
	'the first dispute won: still locked, the second chargeback holds the lock now');
send_stripe_event('charge.dispute.closed', ['id' => 'dp_5', 'payment_intent' => $sp2['provider_payment_id'], 'status' => 'won']);
check((int)one('SELECT COUNT(*) FROM account_bans WHERE account_id = ?', [SPENDER]) === 0, 'the second dispute won too: the lock is lifted');

// a refund that takes back Lunari already spent locks the account as a chargeback does (owner, 2026-10-04; Stripe may refund on
// its own); the admin page's Unlock lifts it
$sp3 = purchase($spender, SPENDER, 'stripe');
db()->prepare('UPDATE accounts SET coins = 100 WHERE id = ?')->execute([SPENDER]); // 690 spent in the game
[$status, $body] = send_stripe_event('charge.refunded', ['id' => 'ch_sp3', 'payment_intent' => $sp3['provider_payment_id'], 'amount' => 2999, 'amount_refunded' => 2999, 'currency' => 'usd']);
$sp3 = row('SELECT * FROM lunaris_payments WHERE id = ?', [$sp3['id']]);
check($status === 200 && $sp3['status'] === 'refunded' && (int)$sp3['refund_short'] === 690 && (int)$sp3['locked'] === 1 && coins(SPENDER) === 0
	&& one('SELECT reason FROM account_bans WHERE account_id = ?', [SPENDER]) === LOCK_REASON, 'Stripe refunds a purchase whose Lunari were mostly spent: the 100 left are taken, the account is locked');
check(str_contains($spender->get(SITE . '/account/manage')['body'], 'A payment was reversed or refunded after its Lunari were spent, so the account is locked.'), 'the account page says why');
$page = $admin->get(SITE . '/admin/?p=payments&account=' . SPENDER)['body'];
check(str_contains($page, 'locked by a reversed or refunded payment whose Lunari were already spent'), 'Admin > Payments shows the account locked');
$token = $admin->csrf(SITE . '/admin/?p=payments&account=' . SPENDER);
$admin->post(SITE . '/admin/?p=payments', ['action' => 'unlock', 'account' => SPENDER, 'csrf_token' => $token]);
check((int)one('SELECT COUNT(*) FROM account_bans WHERE account_id = ?', [SPENDER]) === 0 && (int)row('SELECT locked FROM lunaris_payments WHERE id = ?', [$sp3['id']])['locked'] === 0,
	'an admin unlocks it on the account page: no ban, the payment no longer holds it');

// PayPal reversal (chargeback) and a dispute resolved for us
$pp = purchase($b, BUYER, 'paypal');
$before = coins(BUYER);
[$status, $body] = send_paypal_event('CUSTOMER.DISPUTE.CREATED', ['dispute_id' => 'PP-D-1', 'reason' => 'UNAUTHORISED', 'disputed_transactions' => [['seller_transaction_id' => $pp['provider_payment_id']]]]);
check(str_contains($body, 'charged_back') && coins(BUYER) === $before - 790, 'PayPal dispute: 790 coins taken back');
[$status, $body] = send_paypal_event('PAYMENT.CAPTURE.REVERSED', ['id' => 'RV1', 'custom_id' => $pp['order_ref'], 'links' => [['rel' => 'up', 'href' => 'https://api-m.paypal.com/v2/payments/captures/' . $pp['provider_payment_id']]]]);
check(str_contains($body, 'already_disputed') && coins(BUYER) === $before - 790, 'the reversal after the dispute: nothing taken twice');
[$status, $body] = send_paypal_event('CUSTOMER.DISPUTE.RESOLVED', ['dispute_id' => 'PP-D-1', 'dispute_outcome' => ['outcome_code' => 'RESOLVED_SELLER_FAVOUR'], 'disputed_transactions' => [['seller_transaction_id' => $pp['provider_payment_id']]]]);
check(str_contains($body, 'dispute_won') && coins(BUYER) === $before, 'PayPal dispute resolved for us: coins back');

// a refund made while a dispute is open: when the dispute closes for us, the refunded coins stay taken (S5)
$rd = purchase($b, BUYER, 'stripe');
$before = coins(BUYER);
send_stripe_event('charge.dispute.created', ['id' => 'dp_6', 'payment_intent' => $rd['provider_payment_id'], 'reason' => 'general']);
send_stripe_event('charge.refunded', ['id' => 'ch_rd', 'payment_intent' => $rd['provider_payment_id'], 'amount' => 2999, 'amount_refunded' => 2999, 'currency' => 'usd']);
[$status, $body] = send_stripe_event('charge.dispute.closed', ['id' => 'dp_6', 'payment_intent' => $rd['provider_payment_id'], 'status' => 'warning_closed']);
$rd = row('SELECT * FROM lunaris_payments WHERE id = ?', [$rd['id']]);
check(str_contains($body, 'dispute_won') && $rd['status'] === 'refunded' && (int)$rd['refund_coins'] === 790 && coins(BUYER) === $before - 790,
	'dispute, full refund while it is open, inquiry closed for us: the 790 coins stay taken (status refunded)');

echo "Admin\n";
$before = coins(BUYER);
$token = $admin->csrf(SITE . '/admin/?p=payments');
$r = $admin->post(SITE . '/admin/?p=payments', ['action' => 'adjust', 'account' => '@bot10', 'coins' => 25, 'reason' => 'test: lost coins after a crash', 'csrf_token' => $token]);
check(str_contains($r['body'], 'Added 25 coins') && coins(BUYER) === $before + 25, 'manual credit +25 with a reason');
$token = $admin->csrf(SITE . '/admin/?p=payments');
$admin->post(SITE . '/admin/?p=payments', ['action' => 'adjust', 'account' => (string)BUYER, 'coins' => -25, 'reason' => 'test: undo', 'csrf_token' => $token]);
check(coins(BUYER) === $before, 'manual debit -25');
$ledger = db()->query("SELECT reason, note, admin_account_id FROM lunaris_coin_ledger WHERE account_id = " . BUYER . " AND reason LIKE 'manual%' ORDER BY id DESC LIMIT 2")->fetchAll();
check(count($ledger) === 2 && (int)$ledger[0]['admin_account_id'] === 1 && $ledger[1]['note'] === 'test: lost coins after a crash', 'both in the ledger with the admin and the reason');
$r = $admin->post(SITE . '/admin/?p=payments', ['action' => 'adjust', 'account' => '@bot10', 'coins' => 25, 'reason' => 'no token']);
check(!str_contains($r['body'], 'Added 25 coins') && coins(BUYER) === $before, 'without the CSRF token: refused');
$r = $b->get(SITE . '/admin/?p=payments');
check(!str_contains($r['body'], 'Add or remove coins by hand'), 'a player cannot open the admin page');
$page = $admin->get(SITE . '/admin/?p=payments')['body'];
check(str_contains($page, 'Sandbox mode') && str_contains($page, 'Webhook problems'), 'admin page shows the mode and the webhook problems');

echo "Founder packs\n";
check($offers['founder']['until'] === '2026-12-12 00:00', 'Founder packs are sold until the launch (D8: 2026-12-12)');
$packs = array_map(fn($p) => [$p['name'], $p['cents'], $p['coins']], $offers['founder']['packs']);
check($packs === ['f_crescent' => ['Crescent', 1999, 500], 'f_halfmoon' => ['Half Moon', 4999, 1300], 'f_fullmoon' => ['Full Moon', 9999, 2700]], 'the three moon packs of D17');
$page = $b->get(SITE . '/founder')['body'];
// reward labels in Title Case like every label on the site (tibiaot_title, owner 2026-10-02; 754948c8)
check(str_contains($page, 'Become a Founder') && str_contains($page, 'The Cerberus Champion Mount') && str_contains($page, '$99.99'), '/founder lists the packs and what they contain');
$before = coins(BUYER);
$hm = purchase($b, BUYER, 'nowpayments', 'f_halfmoon');
$f = founderRow((int)$hm['id']);
check($f !== null && $f['name'] === 'Half Moon' && coins(BUYER) === $before && (int)$f['delivered_at'] === 0, 'Half Moon bought with crypto: recorded, nothing delivered before the launch');
$ipn = ['payment_id' => (int)$hm['provider_payment_id'], 'invoice_id' => (int)$hm['provider_ref'], 'payment_status' => 'finished', 'price_amount' => 49.99, 'price_currency' => 'usd', 'order_id' => $hm['order_ref']];
[$status, $body] = send_nowpayments_ipn(['payment_status' => 'sending'] + $ipn);
check(str_contains($body, 'ignored') && (int)one('SELECT COUNT(*) FROM lunaris_founders WHERE payment_id = ?', [$hm['id']]) === 1, 'a "sending" IPN afterwards: ignored, still one pack');
[, $url, $refusal] = order($b, BUYER, 'f_halfmoon', 'stripe', '/founder');
check($url === '' && str_contains($refusal, 'already has the Half Moon Founder pack'), 'the same pack twice: refused');
check(str_contains($b->get(SITE . '/characters/Bot+Tester+10')['body'], 'Half Moon Founder'), 'character page shows "Half Moon Founder"');
$cr = purchase($b, BUYER, 'stripe', 'f_crescent');
[$status, $body] = send_stripe_event('charge.refunded', ['id' => 'ch_c', 'payment_intent' => $cr['provider_payment_id'], 'amount' => 1999, 'amount_refunded' => 1999, 'currency' => 'usd']);
$cr = row('SELECT * FROM lunaris_payments WHERE id = ?', [$cr['id']]);
check($cr['status'] === 'refunded' && (int)founderRow((int)$cr['id'])['revoked'] === 1 && coins(BUYER) === $before, 'refunded before the launch: pack cancelled, no coins touched');
[$status, $body] = send_nowpayments_ipn(['payment_status' => 'refunded'] + $ipn);
check((int)founderRow((int)$hm['id'])['revoked'] === 1 && coins(BUYER) === $before, 'crypto refund before the launch: pack cancelled');
$fm = purchase($spender, SPENDER, 'paypal', 'f_fullmoon');
[$status, $body] = send_paypal_event('CUSTOMER.DISPUTE.CREATED', ['dispute_id' => 'PP-F-1', 'reason' => 'UNAUTHORISED', 'disputed_transactions' => [['seller_transaction_id' => $fm['provider_payment_id']]]]);
$fm = row('SELECT * FROM lunaris_payments WHERE id = ?', [$fm['id']]);
check($fm['status'] === 'chargeback' && (int)founderRow((int)$fm['id'])['revoked'] === 1 && (int)one('SELECT COUNT(*) FROM account_bans WHERE account_id = ?', [SPENDER]) === 0, 'charged back before the launch: pack cancelled, no lock (nothing was delivered)');
[$status, $body] = send_paypal_event('CUSTOMER.DISPUTE.RESOLVED', ['dispute_id' => 'PP-F-1', 'dispute_outcome' => ['outcome_code' => 'RESOLVED_SELLER_FAVOUR'], 'disputed_transactions' => [['seller_transaction_id' => $fm['provider_payment_id']]]]);
check((int)founderRow((int)$fm['id'])['revoked'] === 0 && row('SELECT status FROM lunaris_payments WHERE id = ?', [$fm['id']])['status'] === 'paid', 'dispute won: the pack is theirs again');
check(str_contains($b->get(SITE . '/characters/Bot+Tester+9')['body'], 'Full Moon Founder'), 'character page of the other account shows "Full Moon Founder"');

echo "Pages\n";
$page = $b->get(SITE . '/coins/return?order=' . $p['order_ref'])['body'];
check(str_contains($page, 'Receipt ' . $p['order_ref']) && str_contains($page, '$29.99'), 'the buyer sees the receipt of an own order');
$page = $spender->get(SITE . '/coins/return?order=' . $p['order_ref'])['body'];
check(str_contains($page, 'could not find that order'), "another account cannot see someone else's order");
$page = (new Browser('guest'))->get(SITE . '/coins')['body'];
check(str_contains($page, 'account_login') && !str_contains($page, 'Pay With'), 'logged out: /coins asks to log in');
$r = (new Browser('guest2'))->get(SITE . '/payments/webhook/stripe');
check($r['status'] === 405, 'webhook URL answers GET with 405');

reset_accounts();
echo "{$passed} passed, {$failed} failed\n";
exit($failed > 0 ? 1 : 0);
