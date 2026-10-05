<?php
/**
 * PayPal Checkout (Orders v2): PayPal balance and cards through PayPal.
 * Settings: client_id, client_secret (REST app), webhook_id (from the app's webhook for
 * https://<site>/payments/webhook/paypal with the events CHECKOUT.ORDER.APPROVED, PAYMENT.CAPTURE.COMPLETED,
 * PAYMENT.CAPTURE.DENIED, PAYMENT.CAPTURE.REFUNDED, PAYMENT.CAPTURE.REVERSED, CUSTOMER.DISPUTE.CREATED,
 * CUSTOMER.DISPUTE.RESOLVED).
 *
 * The buyer approves on paypal.com and comes back to /coins/return, where the server captures the order. If the
 * buyer never comes back, CHECKOUT.ORDER.APPROVED captures it from the webhook instead.
 * Webhooks are verified offline: PayPal signs "transmission id|time|webhook id|crc32(body)" with the certificate at
 * PAYPAL-CERT-URL, which must be on a PayPal API host.
 *
 * Replays: CRC32 can be forged, so one signed delivery that leaked could carry any other body. So each transmission
 * id serves one event only (Payments::processEvent stores it with the event in the same transaction: the same event
 * again is a normal duplicate, another body under that id is refused), and a delivery is taken only within a window
 * around its PAYPAL-TRANSMISSION-TIME. PayPal retries a failed delivery up to 25 times over 3 days
 * (developer.paypal.com/api/rest/webhooks/rest); its docs (read 2026-10-02: that page, the webhooks API reference,
 * the invoicing webhooks page) do not say whether a retry gets a new transmission id and time or repeats the first
 * ones, so the window takes the whole retry period and more: up to 4 days old. A failed (rolled back) delivery does
 * not use up its transmission id, so its retry is taken either way.
 */

namespace LunarisPayments\Providers;

use LunarisPayments\Http;

defined('MYAAC') or die('Direct access not allowed!');

class PayPal extends Provider
{
	private const MAX_AGE = 4 * 86400; // how old a delivery's transmission time may be: PayPal retries for 3 days
	private const MAX_AHEAD = 900;     // how far ahead of our clock it may be

	private ?string $token = null;

	public function name(): string
	{
		return 'paypal';
	}

	public function label(): string
	{
		return 'PayPal';
	}

	public function isConfigured(): bool
	{
		return ($this->cfg['client_id'] ?? '') !== '' && ($this->cfg['client_secret'] ?? '') !== '' && ($this->cfg['webhook_id'] ?? '') !== '';
	}

	private function base(): string
	{
		return $this->apiBase('https://api-m.paypal.com', 'https://api-m.sandbox.paypal.com');
	}

	private function accessToken(): string
	{
		if ($this->token === null) {
			$response = Http::request('POST', $this->base() . '/v1/oauth2/token', ['Content-Type' => 'application/x-www-form-urlencoded'],
				'grant_type=client_credentials', $this->cfg['client_id'] . ':' . $this->cfg['client_secret']);
			if ($response['status'] !== 200 || empty($response['json']['access_token'])) {
				$this->fail('PayPal login', $response);
			}
			$this->token = $response['json']['access_token'];
		}
		return $this->token;
	}

	private function call(string $method, string $path, ?array $body, ?string $requestId = null): array
	{
		$headers = ['Authorization' => 'Bearer ' . $this->accessToken(), 'Prefer' => 'return=representation'];
		if ($requestId !== null) {
			$headers['PayPal-Request-Id'] = $requestId;
		}
		if ($body === null && $method !== 'GET') {
			$body = new \stdClass();
		}
		if ($body !== null) {
			$headers['Content-Type'] = 'application/json';
		}
		return Http::request($method, $this->base() . $path, $headers, $body === null ? null : json_encode($body, JSON_UNESCAPED_SLASHES));
	}

	public function createCheckout(array $payment, array $package, array $urls): array
	{
		$ref = $payment['order_ref'];
		$response = $this->call('POST', '/v2/checkout/orders', [
			'intent' => 'CAPTURE',
			'purchase_units' => [[
				'reference_id' => $ref,
				'custom_id' => $ref,
				'invoice_id' => $ref, // PayPal refuses a second payment with the same invoice id
				'description' => \LunarisPayments\Payments::itemName($payment) . ' (LunarisOT)',
				'amount' => ['currency_code' => $payment['currency'], 'value' => self::money((int)$payment['amount_cents'])],
			]],
			'payment_source' => ['paypal' => ['experience_context' => [
				'brand_name' => 'LunarisOT',
				'shipping_preference' => 'NO_SHIPPING',
				'user_action' => 'PAY_NOW',
				'return_url' => $urls['success'],
				'cancel_url' => $urls['cancel'],
			]]],
		], 'create-' . $ref);
		$url = null;
		foreach ($response['json']['links'] ?? [] as $link) {
			if (in_array($link['rel'] ?? '', ['payer-action', 'approve'], true)) {
				$url = $link['href'];
			}
		}
		if (!in_array($response['status'], [200, 201], true) || $url === null) {
			$this->fail('PayPal order', $response);
		}
		return ['ref' => $response['json']['id'], 'url' => $url];
	}

	/** Captures an approved order; returns the capture (or null when it is not completed). */
	private function capture(string $orderId, string $ref): ?array
	{
		$response = $this->call('POST', '/v2/checkout/orders/' . rawurlencode($orderId) . '/capture', null, 'capture-' . $ref);
		$order = $response['json'];
		if ($response['status'] === 422 && str_contains($response['raw'], 'ORDER_ALREADY_CAPTURED')) {
			$order = $this->call('GET', '/v2/checkout/orders/' . rawurlencode($orderId), null)['json'];
		} elseif (!in_array($response['status'], [200, 201], true)) {
			$this->fail('PayPal capture', $response);
		}
		return $order['purchase_units'][0]['payments']['captures'][0] ?? null;
	}

	private function captureEvent(array $capture, string $source, ?string $order): array
	{
		$completed = ($capture['status'] ?? '') === 'COMPLETED';
		return ['id' => $source . '-' . ($capture['id'] ?? '?') . '-' . ($capture['status'] ?? '?'), 'type' => $source, 'action' => $completed ? 'paid' : 'ignore',
			'order' => $capture['custom_id'] ?? $order, 'provider_ref' => $capture['supplementary_data']['related_ids']['order_id'] ?? null,
			'payment_id' => $capture['id'] ?? null, 'amount_cents' => self::cents($capture['amount']['value'] ?? null),
			'currency' => $capture['amount']['currency_code'] ?? null, 'refunded_cents' => null,
			'note' => 'capture ' . ($capture['status'] ?? '?') . (isset($capture['status_details']['reason']) ? ' (' . $capture['status_details']['reason'] . ')' : '')];
	}

	public function onReturn(array $payment, array $query): array
	{
		$orderId = (string)($query['token'] ?? '');
		if ($orderId === '' || $orderId !== (string)$payment['provider_ref']) {
			return [];
		}
		$capture = $this->capture($orderId, $payment['order_ref']);
		return $capture ? [$this->captureEvent($capture, 'return-capture', $payment['order_ref'])] : [];
	}

	public function parseWebhook(array $headers, string $body): array
	{
		$transmission = $this->verify($headers, $body);
		// every event carries the delivery's transmission id: Payments::processEvent accepts an id for one event only
		return array_map(static fn(array $event) => $event + ['transmission' => $transmission], $this->events($body));
	}

	/** The events in a verified webhook body (an approved order is captured here). */
	private function events(string $body): array
	{
		$event = json_decode($body, true);
		if (!is_array($event) || !isset($event['id'], $event['event_type'])) {
			throw new SignatureException('PayPal event is not JSON');
		}
		$r = $event['resource'] ?? [];
		$e = ['id' => $event['id'], 'type' => $event['event_type'], 'action' => 'ignore', 'order' => null, 'provider_ref' => null,
			'payment_id' => null, 'amount_cents' => null, 'currency' => null, 'refunded_cents' => null, 'note' => ''];

		switch ($event['event_type']) {
			case 'CHECKOUT.ORDER.APPROVED':
				// the buyer approved but may never come back to the site: capture here
				$ref = $r['purchase_units'][0]['custom_id'] ?? null;
				$capture = isset($r['id'], $ref) ? $this->capture($r['id'], $ref) : null;
				if ($capture) {
					$paid = $this->captureEvent($capture, 'webhook-capture', $ref);
					$paid['id'] = $event['id'];
					$paid['type'] = $event['event_type'];
					return [$paid];
				}
				$e['order'] = $ref;
				$e['note'] = 'approved, capture not completed yet';
				break;
			case 'PAYMENT.CAPTURE.COMPLETED':
				$paid = $this->captureEvent($r, 'webhook', null);
				$paid['id'] = $event['id'];
				$paid['type'] = $event['event_type'];
				return [$paid];
			case 'PAYMENT.CAPTURE.DENIED':
			case 'PAYMENT.CAPTURE.DECLINED':
				$e['order'] = $r['custom_id'] ?? null;
				$e['payment_id'] = $r['id'] ?? null;
				$e['action'] = 'failed';
				break;
			case 'PAYMENT.CAPTURE.REFUNDED':
				$e['order'] = $r['custom_id'] ?? null;
				$e['payment_id'] = self::captureIdFromLinks($r);
				$total = $r['seller_payable_breakdown']['total_refunded_amount']['value'] ?? null;
				$e['refunded_cents'] = self::cents($total ?? ($r['amount']['value'] ?? null));
				$e['refund_increment'] = $total === null; // only this refund's amount: add it to what was refunded before
				$e['currency'] = $r['amount']['currency_code'] ?? null;
				$e['action'] = 'refund';
				$e['note'] = 'refund ' . ($r['id'] ?? '?') . ($total === null ? ' (amount of this refund only)' : '');
				break;
			case 'PAYMENT.CAPTURE.REVERSED':
				// the buyer's bank or PayPal pulled the money back (chargeback)
				$e['order'] = $r['custom_id'] ?? null;
				$e['payment_id'] = self::captureIdFromLinks($r) ?? ($r['id'] ?? null);
				$e['action'] = 'dispute';
				$e['note'] = 'capture reversed';
				break;
			case 'CUSTOMER.DISPUTE.CREATED':
				$e['payment_id'] = $r['disputed_transactions'][0]['seller_transaction_id'] ?? null;
				$e['action'] = 'dispute';
				$e['note'] = 'dispute ' . ($r['dispute_id'] ?? '?') . ', reason ' . ($r['reason'] ?? '?');
				break;
			case 'CUSTOMER.DISPUTE.RESOLVED':
				$e['payment_id'] = $r['disputed_transactions'][0]['seller_transaction_id'] ?? null;
				$outcome = $r['dispute_outcome']['outcome_code'] ?? '';
				$e['action'] = in_array($outcome, ['RESOLVED_SELLER_FAVOUR', 'CANCELED_BY_BUYER', 'DENIED'], true) ? 'dispute_won' : 'ignore';
				$e['note'] = 'dispute ' . ($r['dispute_id'] ?? '?') . ' resolved: ' . $outcome;
				break;
		}
		return [$e];
	}

	private static function captureIdFromLinks(array $resource): ?string
	{
		foreach ($resource['links'] ?? [] as $link) {
			if (($link['rel'] ?? '') === 'up' && preg_match('#/captures/([A-Za-z0-9-]+)$#', $link['href'] ?? '', $m)) {
				return $m[1];
			}
		}
		return null;
	}

	/** Checks the signature and the transmission time (see the top of this file); returns the transmission id. */
	private function verify(array $headers, string $body): string
	{
		$id = $headers['paypal-transmission-id'] ?? '';
		$time = $headers['paypal-transmission-time'] ?? '';
		$signature = base64_decode($headers['paypal-transmission-sig'] ?? '', true);
		$certUrl = $headers['paypal-cert-url'] ?? '';
		$algo = $headers['paypal-auth-algo'] ?? '';
		if ($id === '' || $time === '' || $signature === false || $signature === '' || $certUrl === '') {
			throw new SignatureException('Missing PayPal signature headers');
		}
		if ($algo !== 'SHA256withRSA') {
			throw new SignatureException('Unexpected PayPal auth algorithm');
		}
		$sent = strtotime($time);
		if ($sent === false || $sent < time() - self::MAX_AGE || $sent > time() + self::MAX_AHEAD) {
			throw new SignatureException('PayPal transmission time ' . substr($time, 0, 40) . ' is outside the accepted window');
		}
		$pem = $this->certificate($certUrl);
		$key = openssl_pkey_get_public($pem);
		if ($key === false) {
			throw new SignatureException('PayPal certificate has no public key');
		}
		$signed = $id . '|' . $time . '|' . $this->cfg['webhook_id'] . '|' . sprintf('%u', crc32($body));
		if (openssl_verify($signed, $signature, $key, OPENSSL_ALGO_SHA256) !== 1) {
			throw new SignatureException('PayPal signature does not match');
		}
		return $id;
	}

	/** Downloads (and caches) the signing certificate; only from PayPal's own API hosts. */
	private function certificate(string $url): string
	{
		$parts = parse_url($url);
		$hosts = $this->isSandbox()
			? ['api.sandbox.paypal.com', 'api-m.sandbox.paypal.com']
			: ['api.paypal.com', 'api-m.paypal.com'];
		$scheme = 'https';
		$override = $this->isSandbox() ? ($this->global['api_base']['paypal'] ?? '') : '';
		if ($override !== '' && ($parts['host'] ?? '') === parse_url($override, PHP_URL_HOST)) {
			$hosts[] = $parts['host']; // local mock (sandbox only)
			$scheme = parse_url($override, PHP_URL_SCHEME);
		}
		if (($parts['scheme'] ?? '') !== $scheme || !in_array($parts['host'] ?? '', $hosts, true)) {
			throw new SignatureException('PayPal certificate URL is not on a PayPal host');
		}
		$dir = CACHE . 'paypal-certs/';
		$file = $dir . hash('sha256', $url) . '.pem';
		if (is_file($file) && filemtime($file) > time() - 7 * 86400) {
			$pem = file_get_contents($file);
		} else {
			$response = Http::request('GET', $url);
			$pem = $response['raw'];
			if ($response['status'] !== 200 || !str_contains($pem, 'BEGIN CERTIFICATE')) {
				throw new SignatureException('Could not download the PayPal certificate');
			}
			if (!is_dir($dir)) {
				@mkdir($dir, 0770, true);
			}
			@file_put_contents($file, $pem);
		}
		$info = openssl_x509_parse($pem);
		if ($info === false || ($info['validTo_time_t'] ?? 0) < time() || ($info['validFrom_time_t'] ?? PHP_INT_MAX) > time()) {
			throw new SignatureException('PayPal certificate is not valid now');
		}
		return $pem;
	}

	public function refund(array $payment): array
	{
		if (empty($payment['provider_payment_id'])) {
			return ['ok' => false, 'refunded_cents' => 0, 'message' => 'No PayPal capture on this payment.'];
		}
		$response = $this->call('POST', '/v2/payments/captures/' . rawurlencode($payment['provider_payment_id']) . '/refund', null, 'refund-' . $payment['order_ref']);
		$status = $response['json']['status'] ?? '';
		if (!in_array($response['status'], [200, 201], true) || !in_array($status, ['COMPLETED', 'PENDING'], true)) {
			return ['ok' => false, 'refunded_cents' => 0, 'message' => 'PayPal refused the refund: ' . ($response['json']['message'] ?? ('HTTP ' . $response['status']))];
		}
		$cents = self::cents($response['json']['amount']['value'] ?? null) ?? (int)$payment['amount_cents'];
		return ['ok' => true, 'refunded_cents' => $cents, 'pending' => $status === 'PENDING', 'message' => 'PayPal refund ' . ($response['json']['id'] ?? '') . ' ' . $status];
	}
}
