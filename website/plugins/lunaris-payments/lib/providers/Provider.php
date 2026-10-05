<?php
/**
 * A payment provider: starts a checkout, turns verified webhooks into events, refunds.
 *
 * Events are arrays:
 *   id            provider's unique event id (idempotency key, stored in lunaris_payment_events)
 *   type          provider's event type, for the log
 *   action        paid | refund | dispute | dispute_won | failed | expired | partial | approved | ignore
 *   order         our order reference (LN-...), when the provider sends it back
 *   provider_ref  the provider's checkout id (Stripe session, PayPal order, NOWPayments invoice)
 *   payment_id    the provider's payment id (Stripe payment intent, PayPal capture, NOWPayments payment)
 *   amount_cents, currency   what the provider says was paid (checked against the order)
 *   refunded_cents           total refunded so far (refund events)
 *   note          short text for the log
 * (Payments::adminRefund adds 'approved' => true to its own refund events: a refund the admin chose never locks the
 * account. Providers never set it.)
 */

namespace LunarisPayments\Providers;

use LunarisPayments\ProviderException;

defined('MYAAC') or die('Direct access not allowed!');

abstract class Provider
{
	/** @param array $cfg this provider's settings; $global the whole payments config */
	public function __construct(protected array $cfg, protected array $global)
	{
	}

	abstract public function name(): string;

	/** What the player sees on the button. */
	abstract public function label(): string;

	abstract public function isConfigured(): bool;

	/**
	 * Starts a checkout for a pending payment row.
	 * @param array{success: string, cancel: string, webhook: string} $urls
	 * @return array{ref: string, url: string}
	 */
	abstract public function createCheckout(array $payment, array $package, array $urls): array;

	/**
	 * Verifies the signature and returns the events in the body.
	 * @param array<string, string> $headers lower-case header names
	 * @throws SignatureException
	 */
	abstract public function parseWebhook(array $headers, string $body): array;

	/** Called when the buyer comes back to /coins/return (PayPal captures here). Returns events. */
	public function onReturn(array $payment, array $query): array
	{
		return [];
	}

	/**
	 * Refunds what is left of the payment through the provider's API. refunded_cents: this refund's amount; pending: the
	 * provider has not completed it yet (it can still fail).
	 * @return array{ok: bool, refunded_cents: int, pending?: bool, message: string}
	 */
	public function refund(array $payment): array
	{
		return ['ok' => false, 'refunded_cents' => 0, 'message' => 'This provider has no refund API: refund it in the provider\'s dashboard or wallet, then mark it refunded here.'];
	}

	public function isSandbox(): bool
	{
		return ($this->global['mode'] ?? 'sandbox') !== 'live';
	}

	/** API base URL. The payments config may point it at a local mock, but only in sandbox mode. */
	protected function apiBase(string $live, string $sandbox): string
	{
		if ($this->isSandbox()) {
			$override = $this->global['api_base'][$this->name()] ?? '';
			return rtrim($override !== '' ? $override : $sandbox, '/');
		}
		return rtrim($live, '/');
	}

	protected function fail(string $what, array $response): never
	{
		$detail = is_array($response['json']) ? json_encode($response['json'], JSON_UNESCAPED_SLASHES) : substr($response['raw'], 0, 300);
		throw new ProviderException($what . ' failed (HTTP ' . $response['status'] . '): ' . substr((string)$detail, 0, 500));
	}

	public static function cents(string|int|float|null $amount): ?int
	{
		if ($amount === null || $amount === '') {
			return null;
		}
		return (int)round(((float)$amount) * 100);
	}

	public static function money(int $cents): string
	{
		return number_format($cents / 100, 2, '.', '');
	}

	/**
	 * Compares two decimal numbers written as text ("0.00012345", "1.2e-5", "155"): -1, 0 or 1, exactly (no floats,
	 * so an amount a hair short never rounds up to equal). Null when either is not such a number.
	 */
	public static function compareDecimals(mixed $a, mixed $b): ?int
	{
		$x = self::decimalParts($a);
		$y = self::decimalParts($b);
		if ($x === null || $y === null) {
			return null;
		}
		if ($x[0] !== $y[0] || $x[0] === 0) {
			return $x[0] <=> $y[0]; // different signs, or both zero
		}
		$cmp = $x[2] <=> $y[2]; // the position of the first digit decides first
		if ($cmp === 0) {
			$len = max(strlen($x[1]), strlen($y[1]));
			$cmp = strcmp(str_pad($x[1], $len, '0'), str_pad($y[1], $len, '0')) <=> 0;
		}
		return $x[0] * $cmp;
	}

	/** @return array{0: int, 1: string, 2: int}|null sign (-1, 0, 1), digits without outer zeros, position of the first digit */
	private static function decimalParts(mixed $value): ?array
	{
		if (!is_string($value) || !preg_match('/^([+-]?)(\d*)(?:\.(\d*))?(?:[eE]([+-]?\d{1,6}))?$/', $value, $m) || ($m[2] . ($m[3] ?? '')) === '') {
			return null;
		}
		$digits = ltrim($m[2] . ($m[3] ?? ''), '0');
		if ($digits === '') {
			return [0, '', 0];
		}
		// value = digits * 10^(exponent - fraction length), so its first digit sits at strlen(digits) + that power
		return [$m[1] === '-' ? -1 : 1, rtrim($digits, '0'), strlen($digits) + (int)($m[4] ?? 0) - strlen($m[3] ?? '')];
	}
}

class SignatureException extends \RuntimeException
{
}
