<?php
/**
 * NOWPayments: crypto (Bitcoin, USDT, Litecoin, ...). No chargebacks.
 * Settings: api_key, ipn_secret (Store settings > IPN). The IPN URL is sent with every invoice
 * (https://<site>/payments/webhook/nowpayments), nothing to set in their dashboard.
 * Sandbox keys come from https://account-sandbox.nowpayments.io and only work with the sandbox API.
 */

namespace LunarisPayments\Providers;

use LunarisPayments\Http;
use LunarisPayments\Json;

defined('MYAAC') or die('Direct access not allowed!');

class NowPayments extends Provider
{
	public function name(): string
	{
		return 'nowpayments';
	}

	public function label(): string
	{
		return 'Crypto (Bitcoin, USDT, Litecoin, ...)';
	}

	public function isConfigured(): bool
	{
		return ($this->cfg['api_key'] ?? '') !== '' && ($this->cfg['ipn_secret'] ?? '') !== '';
	}

	private function base(): string
	{
		return $this->apiBase('https://api.nowpayments.io', 'https://api-sandbox.nowpayments.io');
	}

	public function createCheckout(array $payment, array $package, array $urls): array
	{
		$response = Http::request('POST', $this->base() . '/v1/invoice', ['x-api-key' => $this->cfg['api_key']], [
			'price_amount' => (float)self::money((int)$payment['amount_cents']),
			'price_currency' => strtolower($payment['currency']),
			'order_id' => $payment['order_ref'],
			'order_description' => \LunarisPayments\Payments::itemName($payment) . ' (LunarisOT)',
			'ipn_callback_url' => $urls['webhook'],
			'success_url' => $urls['success'],
			'cancel_url' => $urls['cancel'],
			'is_fixed_rate' => true,
			'is_fee_paid_by_user' => false,
		]);
		if (!in_array($response['status'], [200, 201], true) || empty($response['json']['invoice_url'])) {
			$this->fail('NOWPayments invoice', $response);
		}
		return ['ref' => (string)$response['json']['id'], 'url' => $response['json']['invoice_url']];
	}

	public function parseWebhook(array $headers, string $body): array
	{
		$signature = strtolower($headers['x-nowpayments-sig'] ?? '');
		if ($signature === '') {
			throw new SignatureException('Missing x-nowpayments-sig');
		}
		// HMAC-SHA512 of the body with sorted keys (their docs); two spellings of the same JSON are accepted
		$valid = false;
		foreach ([fn() => Json::sortedRaw($body), fn() => Json::sortedDecoded($body)] as $canonical) {
			try {
				$valid = $valid || hash_equals(hash_hmac('sha512', $canonical(), trim($this->cfg['ipn_secret'])), $signature);
			} catch (\Throwable) {
			}
		}
		if (!$valid) {
			throw new SignatureException('NOWPayments signature does not match');
		}
		$ipn = json_decode($body, true);
		if (!is_array($ipn) || !isset($ipn['payment_id'], $ipn['payment_status'])) {
			throw new SignatureException('NOWPayments IPN is not JSON');
		}
		$status = (string)$ipn['payment_status'];
		$e = ['id' => $ipn['payment_id'] . ':' . $status, 'type' => 'ipn ' . $status, 'action' => 'ignore',
			'order' => $ipn['order_id'] ?? null, 'provider_ref' => isset($ipn['invoice_id']) ? (string)$ipn['invoice_id'] : null,
			'payment_id' => (string)$ipn['payment_id'], 'amount_cents' => self::cents($ipn['price_amount'] ?? null),
			'currency' => isset($ipn['price_currency']) ? strtoupper($ipn['price_currency']) : null, 'refunded_cents' => null,
			'note' => sprintf('%s %s paid of %s %s', $ipn['actually_paid'] ?? '?', $ipn['pay_currency'] ?? '', $ipn['pay_amount'] ?? '?', $ipn['pay_currency'] ?? '')];
		switch ($status) {
			case 'confirmed': // confirmed on the blockchain
			case 'sending':   // being forwarded to our wallet
				// not used: these come for every deposit, also one that is too small (it turns "partially_paid" later)
				break;
			case 'finished':  // arrived in our wallet
				// the dashboard can mark an underpaid deposit "finished" too: credit only when what arrived covers what
				// was asked, compared exactly as written in the IPN; anything less goes to review like "partially_paid"
				if (self::paidInFull($body)) {
					$e['action'] = 'paid';
				} else {
					$e['action'] = 'partial';
					$e['note'] = 'finished with ' . $e['note'];
				}
				break;
			case 'partially_paid':
				$e['action'] = 'partial';
				break;
			case 'failed':
				$e['action'] = 'failed';
				break;
			case 'expired':
				$e['action'] = 'expired';
				break;
			case 'refunded':
				$e['action'] = 'refund';
				$e['refunded_cents'] = $e['amount_cents'];
				break;
		}
		return [$e];
	}

	/** Did the IPN's actually_paid reach its pay_amount? Compared as the decimals in the body, never as floats. */
	public static function paidInFull(string $body): bool
	{
		try {
			$ipn = Json::decodeExact($body);
		} catch (\Throwable) {
			return false;
		}
		return is_array($ipn) && (self::compareDecimals($ipn['actually_paid'] ?? null, $ipn['pay_amount'] ?? null) ?? -1) >= 0;
	}
}
