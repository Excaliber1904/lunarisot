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
 *                                                     dispute won + unlock), VIP purchase, admin coin changes
 * Run everything (with the in-game purchases) through deploy\tests\p2_payments.ps1.
 */

require __DIR__ . '/payments-mock/lib.php';

const SITE = 'http://localhost:8080'; // the site_url: providers send the buyer back there, so the login cookie must match
const BUYER = 110;   // @bot10, "Bot Tester 10" (also used in the game rounds)
const SPENDER = 109; // @bot9, spends its coins and gets charged back (lock test)
const LOCK_REASON = 'Payment reversed (chargeback). Contact support on the website.';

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

/** Starts an order on /coins; returns [order row, provider URL]. */
function order(Browser $b, int $account, string $package, string $provider): array
{
	$token = $b->csrf(SITE . '/coins');
	$r = $b->post(SITE . '/coins', ['package' => $package, 'provider' => $provider, 'csrf_token' => $token]);
	$payment = row('SELECT * FROM lunaris_payments WHERE account_id = ? ORDER BY id DESC LIMIT 1', [$account]);
	return [$payment, $r['status'] === 302 ? $r['location'] : ''];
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
	[$payment, $url] = order($b, $account, $package, $provider);
	check($url !== '' && str_starts_with($url, MOCK_BASE . '/checkout/' . $provider . '/'), "{$provider}: /coins sends the buyer to the provider's checkout");
	$page = payOnMock($b, $url);
	check(str_contains($page['body'], 'Thank you!'), "{$provider}: the return page says the coins were added");
	return row('SELECT * FROM lunaris_payments WHERE id = ?', [$payment['id']]);
}

function lastEvent(string $provider): ?array
{
	return row('SELECT * FROM lunaris_payment_events WHERE provider = ? ORDER BY id DESC LIMIT 1', [$provider]);
}

function reset_accounts(): void
{
	db()->exec('UPDATE accounts SET coins = 0, coins_transferable = 0, vip_until = 0 WHERE id IN (' . BUYER . ', ' . SPENDER . ')');
	db()->prepare('DELETE FROM account_bans WHERE account_id IN (' . BUYER . ', ' . SPENDER . ') AND reason = ?')->execute([LOCK_REASON]);
	db()->exec("UPDATE lunaris_payments SET status = 'expired', note = 'closed by the test reset' WHERE account_id IN (" . BUYER . ', ' . SPENDER . ") AND status = 'pending'");
	db()->exec('UPDATE lunaris_payments SET locked = 0 WHERE account_id IN (' . BUYER . ', ' . SPENDER . ')');
	echo "Test accounts reset (coins, VIP, payment locks).\n";
}

// ------------------------------------------------------------------------------------------------------------------
$mode = $argv[1] ?? 'all';
$cfg = mock_config();
if (!check(($cfg['mode'] ?? '') === 'sandbox' && str_starts_with($cfg['api_base']['stripe'] ?? '', MOCK_BASE), 'payments.local.php is in sandbox mode and points at the mock')) {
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
$bodyJson = json_encode(['id' => 'evt_old', 'type' => 'checkout.session.completed', 'data' => ['object' => $session]]);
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

echo "Chargebacks\n";
// coins still there: all taken back, no lock
$before = coins(BUYER);
[$status, $body] = send_stripe_event('charge.dispute.created', ['id' => 'dp_1', 'payment_intent' => null, 'charge' => 'ch_x', 'reason' => 'fraudulent']);
check(str_contains($body, 'unknown_order'), 'dispute for an unknown payment: logged, nothing changes');
$pp = purchase($b, BUYER, 'stripe');
[$status, $body] = send_stripe_event('charge.dispute.created', ['id' => 'dp_2', 'payment_intent' => $pp['provider_payment_id'], 'reason' => 'fraudulent']);
$pp = row('SELECT * FROM lunaris_payments WHERE id = ?', [$pp['id']]);
check($pp['status'] === 'chargeback' && (int)$pp['locked'] === 0 && coins(BUYER) === $before && (int)one('SELECT COUNT(*) FROM account_bans WHERE account_id = ?', [BUYER]) === 0, 'coins still there: all 790 taken back, account not locked');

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

// PayPal reversal (chargeback) and a dispute resolved for us
$pp = purchase($b, BUYER, 'paypal');
$before = coins(BUYER);
[$status, $body] = send_paypal_event('CUSTOMER.DISPUTE.CREATED', ['dispute_id' => 'PP-D-1', 'reason' => 'UNAUTHORISED', 'disputed_transactions' => [['seller_transaction_id' => $pp['provider_payment_id']]]]);
check(str_contains($body, 'charged_back') && coins(BUYER) === $before - 790, 'PayPal dispute: 790 coins taken back');
[$status, $body] = send_paypal_event('PAYMENT.CAPTURE.REVERSED', ['id' => 'RV1', 'custom_id' => $pp['order_ref'], 'links' => [['rel' => 'up', 'href' => 'https://api-m.paypal.com/v2/payments/captures/' . $pp['provider_payment_id']]]]);
check(str_contains($body, 'already_disputed') && coins(BUYER) === $before - 790, 'the reversal after the dispute: nothing taken twice');
[$status, $body] = send_paypal_event('CUSTOMER.DISPUTE.RESOLVED', ['dispute_id' => 'PP-D-1', 'dispute_outcome' => ['outcome_code' => 'RESOLVED_SELLER_FAVOUR'], 'disputed_transactions' => [['seller_transaction_id' => $pp['provider_payment_id']]]]);
check(str_contains($body, 'dispute_won') && coins(BUYER) === $before, 'PayPal dispute resolved for us: coins back');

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

echo "Pages\n";
$page = $b->get(SITE . '/coins/return?order=' . $p['order_ref'])['body'];
check(str_contains($page, 'Receipt ' . $p['order_ref']) && str_contains($page, '$29.99'), 'the buyer sees the receipt of an own order');
$page = $spender->get(SITE . '/coins/return?order=' . $p['order_ref'])['body'];
check(str_contains($page, 'could not find that order'), "another account cannot see someone else's order");
$page = (new Browser('guest'))->get(SITE . '/coins')['body'];
check(str_contains($page, 'account_login') && !str_contains($page, 'Pay with'), 'logged out: /coins asks to log in');
$r = (new Browser('guest2'))->get(SITE . '/payments/webhook/stripe');
check($r['status'] === 405, 'webhook URL answers GET with 405');

reset_accounts();
echo "{$passed} passed, {$failed} failed\n";
exit($failed > 0 ? 1 : 0);
