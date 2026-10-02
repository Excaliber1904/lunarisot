<?php
// Two small endpoints answered before the page router: POST /csp-report (the browser's Content-Security-Policy
// reports) and GET /captcha/challenge (a new sign-up captcha challenge, JSON).
defined('MYAAC') or die('Direct access not allowed!');

$lunarisPath = (string)(parse_url($_SERVER['REQUEST_URI'] ?? '', PHP_URL_PATH) ?? '');
$lunarisBase = rtrim((string)parse_url(BASE_URL, PHP_URL_PATH), '/');
if ($lunarisPath === $lunarisBase . '/csp-report' && ($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
	require_once PLUGINS . 'lunaris-security/lib/Security.php';
	\LunarisSecurity\Security::collectReport();
}
if ($lunarisPath === $lunarisBase . '/captcha/challenge') {
	require_once PLUGINS . 'lunaris-security/lib/Captcha.php';
	header('Content-Type: application/json; charset=utf-8');
	header('Cache-Control: no-store');
	echo json_encode(\LunarisSecurity\Captcha::challenge(), JSON_UNESCAPED_SLASHES);
	exit;
}
unset($lunarisPath, $lunarisBase);

return true;
