<?php
// Payment provider webhooks (/payments/webhook/<provider>) are answered here, before the page router, so they also
// arrive while the site is closed for maintenance and never render a page.
defined('MYAAC') or die('Direct access not allowed!');

$lunarisPath = parse_url($_SERVER['REQUEST_URI'] ?? '', PHP_URL_PATH) ?? '';
if (preg_match('#/payments/webhook/([a-z]+)/?$#', $lunarisPath, $lunarisMatch)) {
	require_once PLUGINS . 'lunaris-payments/lib/bootstrap.php';
	\LunarisPayments\Payments::serveWebhook($lunarisMatch[1]);
}
unset($lunarisPath, $lunarisMatch);

return true;
