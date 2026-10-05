<?php
/**
 * Stripe Checkout: cards, Apple Pay, Google Pay.
 * Settings: secret_key (sk_test_... / sk_live_...), webhook_secret (whsec_..., from the webhook endpoint);
 * managed_payments (true: Stripe's Managed Payments, the owner's choice 2026-10-04: Stripe is the merchant of record and
 * calculates, collects and pays sales tax and VAT; 3.5% more per sale) and tax_code (default TAX_CODE).
 * Webhook endpoint in the Stripe dashboard: https://<site>/payments/webhook/stripe with the events
 * checkout.session.completed, checkout.session.async_payment_succeeded, checkout.session.async_payment_failed,
 * checkout.session.expired, charge.refunded, charge.dispute.created, charge.dispute.closed.
 *
 * Amounts: since API version 2025-03-31 a Checkout Session, its PaymentIntent and charges stay in our currency even when
 * Adaptive Pricing (always on with Managed Payments) lets the buyer pay in theirs (presentment_details), so the amount
 * checks below compare like with like. The account and the webhook endpoint use 2026-08-26.dahlia.
 */

namespace LunarisPayments\Providers;

use LunarisPayments\Http;

defined('MYAAC') or die('Direct access not allowed!');

class Stripe extends Provider
{
	private const TOLERANCE = 300; // seconds a signed webhook stays valid (Stripe's default)
	// Managed Payments needs an eligible product tax code; Lunari, VIP time and packs for an online game are an
	// electronically supplied service ("General - Electronically Supplied Services")
	public const TAX_CODE = 'txcd_10000000';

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

	public function managedPayments(): bool
	{
		return !empty($this->cfg['managed_payments']);
	}

	public function createCheckout(array $payment, array $package, array $urls): array
	{
		$ref = $payment['order_ref'];
		$price = [
			'currency' => strtolower($payment['currency']),
			'unit_amount' => (int)$payment['amount_cents'],
			'product_data' => [
				'name' => \LunarisPayments\Payments::itemName($payment),
				'description' => 'LunarisOT store coins',
			],
		];
		if ($this->managedPayments()) {
			// tax included: players pay the price our pages show; Stripe takes the tax out of it and pays it
			$price['tax_behavior'] = 'inclusive';
			$price['product_data']['tax_code'] = (string)($this->cfg['tax_code'] ?? '') !== '' ? (string)$this->cfg['tax_code'] : self::TAX_CODE;
		}
		$form = [
			'mode' => 'payment',
			'client_reference_id' => $ref,
			// Stripe fills in {CHECKOUT_SESSION_ID}: the return page asks Stripe about that session (onReturn)
			'success_url' => $urls['success'] . (str_contains($urls['success'], '?') ? '&' : '?') . 'session_id={CHECKOUT_SESSION_ID}',
			'cancel_url' => $urls['cancel'],
			'metadata' => ['order' => $ref],
			'payment_intent_data' => ['metadata' => ['order' => $ref], 'description' => 'LunarisOT order ' . $ref],
			'line_items' => [[
				'quantity' => 1,
				'price_data' => $price,
			]],
		];
		if ($this->managedPayments()) {
			$form['managed_payments'] = ['enabled' => 'true'];
		}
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
				$e = array_replace($e, self::sessionFields($object));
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

	/** A Checkout Session's order, ids and amount; "paid" only when its money is there. */
	private static function sessionFields(array $session): array
	{
		return [
			'order' => $session['client_reference_id'] ?? ($session['metadata']['order'] ?? null),
			'provider_ref' => $session['id'] ?? null,
			'payment_id' => is_string($session['payment_intent'] ?? null) ? $session['payment_intent'] : null,
			'amount_cents' => isset($session['amount_total']) ? (int)$session['amount_total'] : null,
			'currency' => isset($session['currency']) ? strtoupper($session['currency']) : null,
			// bank debits and other delayed methods complete the session before the money arrives
			'action' => ($session['payment_status'] ?? '') === 'paid' ? 'paid' : 'ignore',
			'note' => 'payment_status ' . ($session['payment_status'] ?? '?'),
		];
	}

	/**
	 * The buyer is back on /coins/return?order=...&session_id=...: asks Stripe about that session, as Stripe's
	 * fulfilment guide recommends next to the webhook, so the coins arrive at once (also where no webhook can reach
	 * the site, e.g. a test PC). A paid session gives the same event as checkout.session.completed; whichever comes
	 * second finds the order credited already (Payments::apply).
	 */
	public function onReturn(array $payment, array $query): array
	{
		$sessionId = is_string($query['session_id'] ?? null) ? $query['session_id'] : '';
		if ($sessionId === '' || $sessionId !== (string)$payment['provider_ref']) {
			return []; // only the session this order started: the address is the buyer's to change
		}
		$response = Http::request('GET', $this->base() . '/v1/checkout/sessions/' . rawurlencode($sessionId),
			['Authorization' => 'Bearer ' . $this->cfg['secret_key']]);
		if ($response['status'] !== 200 || !is_array($response['json'])) {
			$this->fail('Stripe session', $response);
		}
		$session = $response['json'];
		// the same guard as the webhook: test sessions never credit a live site, nor live ones a test setup
		if (($session['id'] ?? null) !== $sessionId || ($session['livemode'] ?? null) !== !$this->isSandbox()) {
			return [];
		}
		$e = self::sessionFields($session);
		if ($e['action'] !== 'paid') {
			return []; // not paid yet: the page checks again, the webhook finishes it otherwise
		}
		return [['id' => 'return-session-' . $sessionId . '-paid', 'type' => 'return-session', 'refunded_cents' => null] + $e];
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
		return ['ok' => true, 'refunded_cents' => (int)($response['json']['amount'] ?? $payment['amount_cents']), 'pending' => $status === 'pending',
			'message' => 'Stripe refund ' . ($response['json']['id'] ?? '') . ' ' . $status];
	}
}
