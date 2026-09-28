<?php
/**
 * A local stand-in for the Stripe, PayPal and NOWPayments APIs and checkout pages, for sandbox testing without any
 * provider account. TEST TOOL ONLY: the website uses it only in sandbox mode with api_base pointing here
 * (payments.local.php). Start:
 *   tools\php\php.exe -S 127.0.0.1:8099 deploy\tests\payments-mock\router.php
 * Checkout pages (/checkout/<provider>/<id>) have Pay and Cancel buttons: Pay sends the provider's signed webhook
 * to the website (like the real provider would) and returns the buyer to the site.
 */

require __DIR__ . '/lib.php';

$method = $_SERVER['REQUEST_METHOD'];
$path = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
$cfg = mock_config();

function state(?callable $change = null): array
{
	$file = mock_state_dir() . '/state.json';
	$fh = fopen($file, 'c+');
	flock($fh, LOCK_EX);
	$state = json_decode(stream_get_contents($fh) ?: '{}', true) ?: [];
	if ($change !== null) {
		$change($state);
		ftruncate($fh, 0);
		rewind($fh);
		fwrite($fh, json_encode($state, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES));
	}
	flock($fh, LOCK_UN);
	fclose($fh);
	return $state;
}

function json_out(int $status, array $data): never
{
	http_response_code($status);
	header('Content-Type: application/json');
	echo json_encode($data, JSON_UNESCAPED_SLASHES);
	exit;
}

function redirect(string $url): never
{
	header('Location: ' . $url, true, 303);
	exit;
}

function page(string $title, string $lines, string $action): never
{
	header('Content-Type: text/html; charset=utf-8');
	echo '<!doctype html><html><head><title>' . htmlspecialchars($title) . '</title></head><body style="font-family: sans-serif; max-width: 520px; margin: 40px auto;">'
		. '<p style="background: #fff3cd; padding: 8px;">Local payment mock (sandbox test tool). No real money.</p>'
		. '<h2>' . htmlspecialchars($title) . '</h2>' . $lines
		. '<form method="post" action="' . $action . '/pay" style="display: inline;"><button style="padding: 8px 20px;">Pay</button></form> '
		. '<form method="post" action="' . $action . '/cancel" style="display: inline;"><button style="padding: 8px 20px;">Cancel</button></form>'
		. '</body></html>';
	exit;
}

function headers_lower(): array
{
	$out = [];
	foreach ($_SERVER as $k => $v) {
		if (str_starts_with($k, 'HTTP_')) {
			$out[strtolower(str_replace('_', '-', substr($k, 5)))] = $v;
		}
	}
	return $out;
}

$h = headers_lower();
$body = file_get_contents('php://input');

// ------------------------------------------------------------------------------------------------ Stripe
if ($method === 'POST' && $path === '/stripe/v1/checkout/sessions') {
	if (($h['authorization'] ?? '') !== 'Bearer ' . ($cfg['providers']['stripe']['secret_key'] ?? '-')) {
		json_out(401, ['error' => ['message' => 'Invalid API Key provided']]);
	}
	parse_str($body, $form);
	$key = $h['idempotency-key'] ?? '';
	$session = null;
	state(function (&$s) use ($form, $key, &$session) {
		if ($key !== '' && isset($s['stripe_keys'][$key])) {
			$session = $s['stripe'][$s['stripe_keys'][$key]];
			return;
		}
		$id = 'cs_test_' . bin2hex(random_bytes(12));
		$session = ['id' => $id, 'object' => 'checkout.session', 'client_reference_id' => $form['client_reference_id'] ?? null,
			'metadata' => $form['metadata'] ?? [], 'amount_total' => (int)($form['line_items'][0]['price_data']['unit_amount'] ?? 0),
			'currency' => $form['line_items'][0]['price_data']['currency'] ?? 'usd', 'payment_status' => 'unpaid', 'status' => 'open',
			'payment_intent' => null, 'success_url' => $form['success_url'] ?? '', 'cancel_url' => $form['cancel_url'] ?? '',
			'url' => MOCK_BASE . '/checkout/stripe/' . $id];
		$s['stripe'][$id] = $session;
		$s['stripe_keys'][$key] = $id;
	});
	json_out(200, $session);
}
if ($method === 'POST' && $path === '/stripe/v1/refunds') {
	parse_str($body, $form);
	$intent = $form['payment_intent'] ?? '';
	$found = null;
	foreach (state()['stripe'] ?? [] as $session) {
		if ($session['payment_intent'] === $intent) {
			$found = $session;
		}
	}
	if ($found === null) {
		json_out(404, ['error' => ['message' => 'No such payment_intent']]);
	}
	json_out(200, ['id' => 're_' . bin2hex(random_bytes(8)), 'object' => 'refund', 'status' => 'succeeded', 'amount' => $found['amount_total'], 'payment_intent' => $intent]);
}
if (preg_match('#^/checkout/stripe/(cs_test_[a-f0-9]+)(?:/(pay|cancel))?$#', $path, $m)) {
	$session = state()['stripe'][$m[1]] ?? null;
	if ($session === null) {
		http_response_code(404);
		exit('No such session');
	}
	if (($m[2] ?? '') === 'cancel') {
		redirect($session['cancel_url']);
	}
	if (($m[2] ?? '') === 'pay' && $method === 'POST') {
		$session['payment_status'] = 'paid';
		$session['status'] = 'complete';
		$session['payment_intent'] ??= 'pi_' . bin2hex(random_bytes(12));
		state(function (&$s) use ($session) {
			$s['stripe'][$session['id']] = $session;
		});
		$public = $session;
		unset($public['success_url'], $public['cancel_url'], $public['url']);
		send_stripe_event('checkout.session.completed', $public);
		redirect($session['success_url']);
	}
	page('Stripe checkout (mock)', '<p>' . htmlspecialchars(($session['client_reference_id'] ?? '')) . '<br/><b>' . number_format($session['amount_total'] / 100, 2) . ' ' . strtoupper($session['currency']) . '</b></p>', '/checkout/stripe/' . $m[1]);
}

// ------------------------------------------------------------------------------------------------ PayPal
if ($method === 'POST' && $path === '/paypal/v1/oauth2/token') {
	$expected = ($cfg['providers']['paypal']['client_id'] ?? '-') . ':' . ($cfg['providers']['paypal']['client_secret'] ?? '-');
	if (($h['authorization'] ?? '') !== 'Basic ' . base64_encode($expected)) {
		json_out(401, ['error' => 'invalid_client']);
	}
	json_out(200, ['access_token' => 'mock-token', 'token_type' => 'Bearer', 'expires_in' => 32400]);
}
if (str_starts_with($path, '/paypal/v2/') && ($h['authorization'] ?? '') !== 'Bearer mock-token') {
	json_out(401, ['name' => 'AUTHENTICATION_FAILURE']);
}
if ($method === 'POST' && $path === '/paypal/v2/checkout/orders') {
	$req = json_decode($body, true);
	$requestId = $h['paypal-request-id'] ?? '';
	$order = null;
	state(function (&$s) use ($req, $requestId, &$order) {
		if ($requestId !== '' && isset($s['paypal_requests'][$requestId])) {
			$order = $s['paypal'][$s['paypal_requests'][$requestId]];
			return;
		}
		$id = strtoupper(bin2hex(random_bytes(8)));
		$order = ['id' => $id, 'status' => 'PAYER_ACTION_REQUIRED', 'purchase_units' => $req['purchase_units'],
			'return_url' => $req['payment_source']['paypal']['experience_context']['return_url'] ?? '',
			'cancel_url' => $req['payment_source']['paypal']['experience_context']['cancel_url'] ?? '',
			'links' => [['rel' => 'payer-action', 'href' => MOCK_BASE . '/checkout/paypal/' . $id, 'method' => 'GET']]];
		$s['paypal'][$id] = $order;
		$s['paypal_requests'][$requestId] = $id;
	});
	json_out(200, $order);
}
if (preg_match('#^/paypal/v2/checkout/orders/([A-F0-9]+)(/capture)?$#', $path, $m)) {
	$order = state()['paypal'][$m[1]] ?? null;
	if ($order === null) {
		json_out(404, ['name' => 'RESOURCE_NOT_FOUND']);
	}
	if (($m[2] ?? '') === '/capture' && $method === 'POST') {
		if ($order['status'] === 'COMPLETED') {
			json_out(422, ['name' => 'UNPROCESSABLE_ENTITY', 'details' => [['issue' => 'ORDER_ALREADY_CAPTURED']]]);
		}
		if ($order['status'] !== 'APPROVED') {
			json_out(422, ['name' => 'UNPROCESSABLE_ENTITY', 'details' => [['issue' => 'ORDER_NOT_APPROVED']]]);
		}
		$unit = $order['purchase_units'][0];
		$order['status'] = 'COMPLETED';
		$order['purchase_units'][0]['payments']['captures'][0] = ['id' => 'CAP' . strtoupper(bin2hex(random_bytes(7))), 'status' => 'COMPLETED',
			'amount' => $unit['amount'], 'custom_id' => $unit['custom_id'], 'invoice_id' => $unit['invoice_id'],
			'supplementary_data' => ['related_ids' => ['order_id' => $order['id']]]];
		state(function (&$s) use ($order) {
			$s['paypal'][$order['id']] = $order;
		});
	}
	json_out(200, $order);
}
if ($method === 'POST' && preg_match('#^/paypal/v2/payments/captures/([A-Z0-9]+)/refund$#', $path, $m)) {
	foreach (state()['paypal'] ?? [] as $order) {
		$capture = $order['purchase_units'][0]['payments']['captures'][0] ?? null;
		if ($capture && $capture['id'] === $m[1]) {
			json_out(201, ['id' => 'RF' . strtoupper(bin2hex(random_bytes(7))), 'status' => 'COMPLETED', 'amount' => $capture['amount']]);
		}
	}
	json_out(404, ['name' => 'RESOURCE_NOT_FOUND', 'message' => 'No such capture']);
}
if ($path === '/paypal/v1/notifications/certs/CERT-mock') {
	header('Content-Type: application/x-pem-file');
	echo paypal_mock_keys()[1];
	exit;
}
if (preg_match('#^/checkout/paypal/([A-F0-9]+)(?:/(pay|cancel))?$#', $path, $m)) {
	$order = state()['paypal'][$m[1]] ?? null;
	if ($order === null) {
		http_response_code(404);
		exit('No such order');
	}
	$sep = static fn(string $url) => str_contains($url, '?') ? '&' : '?';
	if (($m[2] ?? '') === 'cancel') {
		redirect($order['cancel_url'] . $sep($order['cancel_url']) . 'token=' . $order['id']);
	}
	if (($m[2] ?? '') === 'pay' && $method === 'POST') {
		state(function (&$s) use ($order) {
			if ($s['paypal'][$order['id']]['status'] === 'PAYER_ACTION_REQUIRED') {
				$s['paypal'][$order['id']]['status'] = 'APPROVED';
			}
		});
		redirect($order['return_url'] . $sep($order['return_url']) . 'token=' . $order['id'] . '&PayerID=MOCKPAYER');
	}
	$unit = $order['purchase_units'][0];
	page('PayPal checkout (mock)', '<p>' . htmlspecialchars($unit['description'] ?? '') . '<br/><b>' . htmlspecialchars($unit['amount']['value'] . ' ' . $unit['amount']['currency_code']) . '</b></p>', '/checkout/paypal/' . $m[1]);
}

// ------------------------------------------------------------------------------------------------ NOWPayments
if ($method === 'POST' && $path === '/nowpayments/v1/invoice') {
	if (($h['x-api-key'] ?? '') !== ($cfg['providers']['nowpayments']['api_key'] ?? '-')) {
		json_out(403, ['statusCode' => 403, 'message' => 'Invalid api key']);
	}
	$req = json_decode($body, true);
	$invoice = null;
	state(function (&$s) use ($req, &$invoice) {
		$id = (string)random_int(4000000000, 4999999999);
		$invoice = $req + ['id' => $id, 'invoice_url' => MOCK_BASE . '/checkout/nowpayments/' . $id, 'created_at' => gmdate('c')];
		$s['nowpayments'][$id] = $invoice;
	});
	json_out(200, $invoice);
}
if (preg_match('#^/checkout/nowpayments/(\d+)(?:/(pay|cancel))?$#', $path, $m)) {
	$invoice = state()['nowpayments'][$m[1]] ?? null;
	if ($invoice === null) {
		http_response_code(404);
		exit('No such invoice');
	}
	if (($m[2] ?? '') === 'cancel') {
		redirect($invoice['cancel_url']);
	}
	if (($m[2] ?? '') === 'pay' && $method === 'POST') {
		$paymentId = random_int(5000000000, 5999999999);
		foreach (['confirming', 'finished'] as $status) {
			send_nowpayments_ipn(['payment_id' => $paymentId, 'invoice_id' => (int)$invoice['id'], 'payment_status' => $status, 'pay_address' => 'mock-address',
				'price_amount' => $invoice['price_amount'], 'price_currency' => $invoice['price_currency'], 'pay_amount' => 0.00012345, 'actually_paid' => $status === 'finished' ? 0.00012345 : 0,
				'pay_currency' => 'btc', 'order_id' => $invoice['order_id'], 'order_description' => $invoice['order_description'], 'purchase_id' => (string)$paymentId,
				'outcome_amount' => 0.0001201, 'outcome_currency' => 'btc', 'updated_at' => (int)(microtime(true) * 1000)]);
		}
		redirect($invoice['success_url']);
	}
	page('NOWPayments invoice (mock)', '<p>' . htmlspecialchars($invoice['order_description'] ?? '') . '<br/><b>' . htmlspecialchars($invoice['price_amount'] . ' ' . strtoupper($invoice['price_currency'])) . '</b> in crypto</p>', '/checkout/nowpayments/' . $m[1]);
}

http_response_code(404);
header('Content-Type: text/plain');
echo 'payments mock: no route for ' . $method . ' ' . $path;
