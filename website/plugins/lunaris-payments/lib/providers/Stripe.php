<?php
/**
 * Stripe Checkout: cards, Apple Pay, Google Pay.
 * Settings: secret_key (sk_test_... / sk_live_...), webhook_secret (whsec_..., from the webhook endpoint).
 * Webhook endpoint in the Stripe dashboard: https://<site>/payments/webhook/stripe with the events
 * checkout.session.completed, checkout.session.async_payment_succeeded, checkout.session.async_payment_failed,
 * checkout.session.expired, charge.refunded, charge.dispute.created, charge.dispute.closed.
 */

namespace LunarisPayments\Providers;

use LunarisPayments\Http;

defined('MYAAC') or die('Direct access not allowed!');

class Stripe extends Provider
{
	private const TOLERANCE = 300; // seconds a signed webhook stays valid (Stripe's default)

	public function name(): string
	{
		return 'stripe';
	}

	public function label(): string
	{
		return 'Card, Google Pay'; // Apple Pay stays off in the Stripe dashboard until Apple approves (D-W11)
	}

	public function isConfigured(): bool
	{
		return ($this->cfg['secret_key'] ?? '') !== '' && ($this->cfg['webhook_secret'] ?? '') !== '';
	}

	private function base(): string
	{
		// Stripe uses the same host for test and live keys
		return $this->apiBase('https://api.stripe.com', 'https://api.stripe.com');
	}

	private function call(string $method, string $path, array $form, string $idempotencyKey): array
	{
		return Http::request($method, $this->base() . $path, [
			'Authorization' => 'Bearer ' . $this->cfg['secret_key'],
			'Content-Type' => 'application/x-www-form-urlencoded',
			'Idempotency-Key' => $idempotencyKey,
		], http_build_query($form, '', '&'));
	}

	public function createCheckout(array $payment, array $package, array $urls): array
	{
		$ref = $payment['order_ref'];
		$form = [
			'mode' => 'payment',
			'client_reference_id' => $ref,
			'success_url' => $urls['success'],
			'cancel_url' => $urls['cancel'],
			'metadata' => ['order' => $ref],
			'payment_intent_data' => ['metadata' => ['order' => $ref], 'description' => 'LunarisOT order ' . $ref],
			'line_items' => [[
				'quantity' => 1,
				'price_data' => [
					'currency' => strtolower($payment['currency']),
					'unit_amount' => (int)$payment['amount_cents'],
					'product_data' => [
						'name' => \LunarisPayments\Payments::itemName($payment),
						'description' => 'LunarisOT store coins',
					],
				],
			]],
		];
		if (($payment['email'] ?? '') !== '' && filter_var($payment['email'], FILTER_VALIDATE_EMAIL)) {
			$form['customer_email'] = $payment['email'];
		}
		$response = $this->call('POST', '/v1/checkout/sessions', $form, 'checkout-' . $ref);
		if ($response['status'] !== 200 || empty($response['json']['url'])) {
			$this->fail('Stripe checkout', $response);
		}
		return ['ref' => $response['json']['id'], 'url' => $response['json']['url']];
	}

	public function parseWebhook(array $headers, string $body): array
	{
		$header = $headers['stripe-signature'] ?? '';
		$timestamp = null;
		$signatures = [];
		foreach (explode(',', $header) as $part) {
			[$key, $value] = array_pad(explode('=', trim($part), 2), 2, '');
			if ($key === 't') {
				$timestamp = ctype_digit($value) ? (int)$value : null;
			} elseif ($key === 'v1') {
				$signatures[] = $value;
			}
		}
		if ($timestamp === null || !$signatures) {
			throw new SignatureException('Missing Stripe-Signature');
		}
		$expected = hash_hmac('sha256', $timestamp . '.' . $body, $this->cfg['webhook_secret']);
		$valid = false;
		foreach ($signatures as $signature) {
			$valid = $valid || hash_equals($expected, $signature);
		}
		if (!$valid) {
			throw new SignatureException('Stripe signature does not match');
		}
		if (abs(time() - $timestamp) > self::TOLERANCE) {
			throw new SignatureException('Stripe signature is too old');
		}

		$event = json_decode($body, true);
		if (!is_array($event) || !isset($event['id'], $event['type'])) {
			throw new SignatureException('Stripe event is not JSON');
		}
		// test and live endpoints have their own signing secrets, but a key file with the other mode's secret left in
		// would take that mode's events: test payments must never credit a live site (nor live ones a test setup)
		if (($event['livemode'] ?? null) !== !$this->isSandbox()) {
			throw new SignatureException('Stripe event livemode ' . json_encode($event['livemode'] ?? null) . ' does not match the payments mode (' . ($this->isSandbox() ? 'sandbox' : 'live') . ')');
		}
		$object = $event['data']['object'] ?? [];
		$e = ['id' => $event['id'], 'type' => $event['type'], 'action' => 'ignore', 'order' => null, 'provider_ref' => null,
			'payment_id' => null, 'amount_cents' => null, 'currency' => null, 'refunded_cents' => null, 'note' => ''];

		switch ($event['type']) {
			case 'checkout.session.completed':
			case 'checkout.session.async_payment_succeeded':
				$e['order'] = $object['client_reference_id'] ?? ($object['metadata']['order'] ?? null);
				$e['provider_ref'] = $object['id'] ?? null;
				$e['payment_id'] = $object['payment_intent'] ?? null;
				$e['amount_cents'] = isset($object['amount_total']) ? (int)$object['amount_total'] : null;
				$e['currency'] = isset($object['currency']) ? strtoupper($object['currency']) : null;
				// bank debits and other delayed methods complete the session before the money arrives
				$e['action'] = ($object['payment_status'] ?? '') === 'paid' ? 'paid' : 'ignore';
				$e['note'] = 'payment_status ' . ($object['payment_status'] ?? '?');
				break;
			case 'checkout.session.async_payment_failed':
				$e['order'] = $object['client_reference_id'] ?? null;
				$e['provider_ref'] = $object['id'] ?? null;
				$e['action'] = 'failed';
				break;
			case 'checkout.session.expired':
				$e['order'] = $object['client_reference_id'] ?? null;
				$e['provider_ref'] = $object['id'] ?? null;
				$e['action'] = 'expired';
				break;
			case 'charge.refunded':
				$e['order'] = $object['metadata']['order'] ?? null;
				$e['payment_id'] = $object['payment_intent'] ?? null;
				$e['refunded_cents'] = (int)($object['amount_refunded'] ?? 0);
				$e['currency'] = isset($object['currency']) ? strtoupper($object['currency']) : null;
				$e['action'] = 'refund';
				break;
			case 'charge.dispute.created':
				$e['payment_id'] = $object['payment_intent'] ?? null;
				$e['action'] = 'dispute';
				$e['note'] = 'dispute ' . ($object['id'] ?? '?') . ', reason ' . ($object['reason'] ?? '?');
				break;
			case 'charge.dispute.closed':
				$e['payment_id'] = $object['payment_intent'] ?? null;
				$status = $object['status'] ?? '';
				// won, or an inquiry closed without a chargeback: the money stays with us
				$e['action'] = in_array($status, ['won', 'warning_closed'], true) ? 'dispute_won' : 'ignore';
				$e['note'] = 'dispute ' . ($object['id'] ?? '?') . ' closed: ' . $status;
				break;
		}
		return [$e];
	}

	public function refund(array $payment): array
	{
		if (empty($payment['provider_payment_id'])) {
			return ['ok' => false, 'refunded_cents' => 0, 'message' => 'No Stripe payment intent on this payment.'];
		}
		$response = $this->call('POST', '/v1/refunds', ['payment_intent' => $payment['provider_payment_id']], 'refund-' . $payment['order_ref']);
		$status = $response['json']['status'] ?? '';
		if ($response['status'] !== 200 || !in_array($status, ['succeeded', 'pending'], true)) {
			return ['ok' => false, 'refunded_cents' => 0, 'message' => 'Stripe refused the refund: ' . ($response['json']['error']['message'] ?? ('HTTP ' . $response['status']))];
		}
		return ['ok' => true, 'refunded_cents' => (int)($response['json']['amount'] ?? $payment['amount_cents']), 'message' => 'Stripe refund ' . ($response['json']['id'] ?? '') . ' ' . $status];
	}
}
