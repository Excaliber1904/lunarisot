<?php
/**
 * Small curl wrapper for the payment provider APIs.
 */

namespace LunarisPayments;

defined('MYAAC') or die('Direct access not allowed!');

final class Http
{
	/**
	 * @param array<string, string> $headers
	 * @param string|array|null $body array = JSON body, string = sent as it is
	 * @return array{status: int, json: mixed, raw: string}
	 */
	public static function request(string $method, string $url, array $headers = [], string|array|null $body = null, ?string $basicAuth = null): array
	{
		$ch = curl_init($url);
		$lines = [];
		if (is_array($body)) {
			$body = json_encode($body, JSON_UNESCAPED_SLASHES);
			$headers['Content-Type'] = 'application/json';
		}
		foreach ($headers as $name => $value) {
			$lines[] = $name . ': ' . $value;
		}
		curl_setopt_array($ch, [
			CURLOPT_CUSTOMREQUEST => $method,
			CURLOPT_RETURNTRANSFER => true,
			CURLOPT_HTTPHEADER => $lines,
			CURLOPT_CONNECTTIMEOUT => 10,
			CURLOPT_TIMEOUT => 25,
			CURLOPT_FOLLOWLOCATION => false,
			CURLOPT_PROTOCOLS => CURLPROTO_HTTPS | CURLPROTO_HTTP,
			CURLOPT_USERAGENT => 'LunarisOT-payments/1.0',
		]);
		if ($body !== null) {
			curl_setopt($ch, CURLOPT_POSTFIELDS, $body);
		}
		if ($basicAuth !== null) {
			curl_setopt($ch, CURLOPT_USERPWD, $basicAuth);
		}
		$raw = curl_exec($ch);
		if ($raw === false) {
			$error = curl_error($ch);
			curl_close($ch);
			throw new ProviderException('Could not reach the payment provider: ' . $error);
		}
		$status = (int)curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
		curl_close($ch);
		return ['status' => $status, 'json' => json_decode($raw, true), 'raw' => $raw];
	}
}
