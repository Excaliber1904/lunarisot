<?php
/**
 * Shared by the payment provider mock (router.php) and the payments test (deploy/tests/p2_payments.php): reads the
 * payments key file and signs webhooks exactly the way Stripe, PayPal and NOWPayments do, with the keys in that file.
 * PayPal signs with its own certificate; the mock makes a self-signed one (logs/payments-mock/) and serves it, which
 * the website accepts only in sandbox mode with api_base.paypal pointing at the mock.
 */

if (!defined('MYAAC')) {
	define('MYAAC', true); // lets us load the plugin's Json.php
}
require_once dirname(__DIR__, 3) . '/website/plugins/lunaris-payments/lib/Json.php';

const MOCK_BASE = 'http://127.0.0.1:8099';

function mock_root(): string
{
	return dirname(__DIR__, 3);
}

function mock_state_dir(): string
{
	$dir = mock_root() . '/logs/payments-mock';
	if (!is_dir($dir)) {
		mkdir($dir, 0777, true);
	}
	return $dir;
}

function mock_config(): array
{
	$file = getenv('LUNARIS_PAYMENTS_CONFIG') ?: mock_root() . '/payments.local.php';
	$cfg = is_file($file) ? require $file : [];
	return is_array($cfg) ? $cfg : [];
}

function mock_website(): string
{
	return rtrim(getenv('LUNARIS_WEBSITE') ?: 'http://127.0.0.1:8080', '/');
}

function stripe_signature(string $body, string $secret, ?int $time = null): string
{
	$time ??= time();
	return 't=' . $time . ',v1=' . hash_hmac('sha256', $time . '.' . $body, $secret);
}

function nowpayments_signature(string $body, string $secret): string
{
	return hash_hmac('sha512', \LunarisPayments\Json::sortedRaw($body), trim($secret));
}

function openssl_config(): array
{
	$cnf = getenv('OPENSSL_CONF') ?: dirname(PHP_BINARY) . '/extras/ssl/openssl.cnf';
	return is_file($cnf) ? ['config' => $cnf] : [];
}

/** @return array{0: string, 1: string} private key PEM, certificate PEM */
function paypal_mock_keys(): array
{
	$keyFile = mock_state_dir() . '/paypal-mock.key';
	$certFile = mock_state_dir() . '/paypal-mock.pem';
	if (!is_file($keyFile) || !is_file($certFile)) {
		$options = openssl_config() + ['private_key_bits' => 2048, 'private_key_type' => OPENSSL_KEYTYPE_RSA, 'digest_alg' => 'sha256'];
		$key = openssl_pkey_new($options);
		$csr = openssl_csr_new(['commonName' => 'messageverificationcerts.sandbox.paypal.mock'], $key, $options);
		$cert = openssl_csr_sign($csr, null, $key, 365, $options);
		if ($key === false || $cert === false) {
			throw new RuntimeException('OpenSSL could not make the mock PayPal certificate: ' . openssl_error_string());
		}
		openssl_pkey_export($key, $keyPem, null, $options);
		openssl_x509_export($cert, $certPem);
		file_put_contents($keyFile, $keyPem);
		file_put_contents($certFile, $certPem);
	}
	return [file_get_contents($keyFile), file_get_contents($certFile)];
}

/** PayPal's webhook headers for $body, signed with the mock certificate ($time: another transmission time). */
function paypal_headers(string $body, string $webhookId, ?string $transmissionId = null, ?int $time = null): array
{
	[$keyPem] = paypal_mock_keys();
	$transmissionId ??= bin2hex(random_bytes(16));
	$time = gmdate('Y-m-d\TH:i:s\Z', $time ?? time());
	$signed = $transmissionId . '|' . $time . '|' . $webhookId . '|' . sprintf('%u', crc32($body));
	openssl_sign($signed, $signature, $keyPem, OPENSSL_ALGO_SHA256);
	return [
		'PAYPAL-TRANSMISSION-ID' => $transmissionId,
		'PAYPAL-TRANSMISSION-TIME' => $time,
		'PAYPAL-TRANSMISSION-SIG' => base64_encode($signature),
		'PAYPAL-CERT-URL' => MOCK_BASE . '/paypal/v1/notifications/certs/CERT-mock',
		'PAYPAL-AUTH-ALGO' => 'SHA256withRSA',
	];
}

/** @return array{0: int, 1: string} HTTP status and body */
function http_post(string $url, string $body, array $headers): array
{
	$lines = ['Content-Type: application/json'];
	foreach ($headers as $name => $value) {
		$lines[] = $name . ': ' . $value;
	}
	$ch = curl_init($url);
	curl_setopt_array($ch, [CURLOPT_POST => true, CURLOPT_POSTFIELDS => $body, CURLOPT_HTTPHEADER => $lines, CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 30]);
	$response = curl_exec($ch);
	$status = (int)curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
	curl_close($ch);
	return [$status, (string)$response];
}

// ---- the three providers' webhooks, signed with the key file's secrets ----

function send_stripe_event(string $type, array $object, ?string $eventId = null, ?string $secret = null, bool $livemode = false): array
{
	// livemode: the website takes only events of its own mode (the mock is sandbox only)
	$body = json_encode(['id' => $eventId ?? 'evt_' . bin2hex(random_bytes(12)), 'object' => 'event', 'type' => $type, 'livemode' => $livemode, 'created' => time(),
		'data' => ['object' => $object]], JSON_UNESCAPED_SLASHES);
	$secret ??= mock_config()['providers']['stripe']['webhook_secret'] ?? '';
	return http_post(mock_website() . '/payments/webhook/stripe', $body, ['Stripe-Signature' => stripe_signature($body, $secret)]);
}

function send_paypal_event(string $type, array $resource, ?string $eventId = null, ?string $webhookId = null): array
{
	$body = json_encode(['id' => $eventId ?? 'WH-' . strtoupper(bin2hex(random_bytes(10))), 'event_version' => '1.0', 'create_time' => gmdate('Y-m-d\TH:i:s\Z'),
		'resource_type' => 'mock', 'event_type' => $type, 'resource' => $resource], JSON_UNESCAPED_SLASHES);
	$webhookId ??= mock_config()['providers']['paypal']['webhook_id'] ?? '';
	return http_post(mock_website() . '/payments/webhook/paypal', $body, paypal_headers($body, $webhookId));
}

function send_nowpayments_ipn(array $ipn, ?string $secret = null): array
{
	$body = json_encode($ipn, JSON_UNESCAPED_SLASHES);
	$secret ??= mock_config()['providers']['nowpayments']['ipn_secret'] ?? '';
	return http_post(mock_website() . '/payments/webhook/nowpayments', $body, ['x-nowpayments-sig' => nowpayments_signature($body, $secret)]);
}
