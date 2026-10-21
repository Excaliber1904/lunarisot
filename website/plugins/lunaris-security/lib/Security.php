<?php
/**
 * Security headers on every answer MyAAC gives (the site, the admin panel and its tools), and the collector for
 * Content-Security-Policy reports. The policy is report-only until a crawl of every page (and the admin panel)
 * shows no violation; set $config['lunaris_csp_enforce'] = true in config.local.php to enforce it.
 * nginx (deploy/linux/install.sh) hides PHP's copies of the basic headers and sends its own on every answer, static
 * files included, plus HSTS on HTTPS; the CSP comes only from here, so it is the same locally and on the VPS.
 */

namespace LunarisSecurity;

defined('MYAAC') or die('Direct access not allowed!');

final class Security
{
	public const REPORT_PATH = 'csp-report';
	private const REPORT_LOG_MAX = 1048576; // the log starts again after 1 MB
	private const REPORT_BODY_MAX = 16384;

	/** $withSettings false: without reading MyAAC's settings (an error page before they loaded). */
	public static function sendHeaders(bool $withSettings = true): void
	{
		header_remove('X-Powered-By');
		header('X-Content-Type-Options: nosniff');
		header('X-Frame-Options: SAMEORIGIN');
		header('Referrer-Policy: strict-origin-when-cross-origin');
		header('Permissions-Policy: camera=(), microphone=(), geolocation=(), usb=(), payment=()');
		$name = config('lunaris_csp_enforce') ? 'Content-Security-Policy' : 'Content-Security-Policy-Report-Only';
		header($name . ': ' . self::policy($withSettings));
	}

	/** The policy. MyAAC and its admin panel use inline scripts and styles, so those stay allowed; everything else
	 * (other sites' scripts, frames, plugins, framing us, <base> changes) is limited to this site. */
	public static function policy(bool $withSettings = true): string
	{
		$images = ["'self'", 'data:'];
		foreach ($withSettings ? ['core.outfit_images_url', 'core.item_images_url'] : [] as $key) {
			$origin = self::origin((string)setting($key));
			if ($origin !== '' && !in_array($origin, $images, true)) {
				$images[] = $origin; // the outfit pictures come from the outfit service (disclosed on the Privacy page)
			}
		}
		$directives = [
			'default-src' => ["'self'"],
			'script-src' => ["'self'", "'unsafe-inline'"],
			'style-src' => ["'self'", "'unsafe-inline'"],
			'img-src' => $images,
			'font-src' => ["'self'", 'data:'],
			'connect-src' => ["'self'"],
			'worker-src' => ["'self'"],
			'frame-src' => ["'self'"],
			'frame-ancestors' => ["'self'"],
			// the coin, VIP and Founder pages post to us and we redirect to the provider's checkout, which browsers
			// check against form-action too
			'form-action' => array_merge(["'self'"], self::checkoutOrigins()),
			'base-uri' => ["'self'"],
			'object-src' => ["'none'"],
		];
		$parts = [];
		foreach ($directives as $name => $sources) {
			$parts[] = $name . ' ' . implode(' ', $sources);
		}
		if (function_exists('isHttps') && isHttps()) {
			$parts[] = 'upgrade-insecure-requests';
		}
		$parts[] = 'report-uri ' . (string)parse_url(BASE_URL, PHP_URL_PATH) . self::REPORT_PATH;
		return implode('; ', $parts);
	}

	/** Where the payment providers' checkout pages are; in sandbox mode also the local mock's (api_base). */
	public static function checkoutOrigins(): array
	{
		$origins = ['https://checkout.stripe.com', 'https://www.paypal.com', 'https://www.sandbox.paypal.com', 'https://nowpayments.io', 'https://sandbox.nowpayments.io'];
		// the payments plugin's key file, found the way it finds it (Payments::configPath), read without loading
		// the plugin on every request
		global $config;
		$file = ($config['lunaris_payments_config'] ?? '') !== '' ? $config['lunaris_payments_config'] : dirname(BASE) . '/payments.local.php';
		// LunarisOT (the website stability 2 chat, 2026-10-21; cloud T4's improvement 8): a key file that does not load (a
		// syntax error) leaves the providers' fixed origins; it was a ParseError on every page, the admin panel included
		try {
			$keys = is_file($file) ? (static fn(string $f) => require $f)($file) : [];
		} catch (\Throwable $e) {
			error_log('LunarisOT security headers: the payments key file does not load (' . $e->getMessage() . ')');
			$keys = [];
		}
		if (is_array($keys) && ($keys['mode'] ?? 'sandbox') !== 'live') {
			foreach ((array)($keys['api_base'] ?? []) as $url) {
				$origin = self::origin((string)$url);
				if ($origin !== '' && !in_array($origin, $origins, true)) {
					$origins[] = $origin;
				}
			}
		}
		return $origins;
	}

	/** "https://host[:port]" of an absolute http(s) URL, '' for anything else (relative paths are 'self'). */
	public static function origin(string $url): string
	{
		$parts = parse_url($url);
		if (!$parts || !isset($parts['scheme'], $parts['host']) || !in_array(strtolower($parts['scheme']), ['http', 'https'], true)) {
			return '';
		}
		return strtolower($parts['scheme']) . '://' . strtolower($parts['host']) . (isset($parts['port']) ? ':' . (int)$parts['port'] : '');
	}

	/** POST /csp-report: one line per report in system/logs/csp-report.log (no IP, no cookies), then 204. */
	public static function collectReport(): never
	{
		$body = (string)file_get_contents('php://input', false, null, 0, self::REPORT_BODY_MAX);
		$report = json_decode($body, true);
		if (is_array($report)) {
			$file = LOGS . 'csp-report.log';
			if (is_file($file) && filesize($file) > self::REPORT_LOG_MAX) {
				@rename($file, $file . '.old');
			}
			$entry = ['time' => date('c'), 'report' => $report['csp-report'] ?? $report];
			// anyone can send a report: <, > and & are written as JSON escapes, so no tag ever stands in the log (Astra
			// review 03, A-01: the admin's log viewer showed it as HTML; the viewer now escapes too)
			@file_put_contents($file, json_encode($entry, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE | JSON_HEX_TAG | JSON_HEX_AMP) . "\n", FILE_APPEND | LOCK_EX);
		}
		http_response_code(204);
		exit;
	}
}
