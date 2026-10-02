<?php
// Answered before the page router: POST /csp-report (the browser's Content-Security-Policy reports).
defined('MYAAC') or die('Direct access not allowed!');

$lunarisPath = (string)(parse_url($_SERVER['REQUEST_URI'] ?? '', PHP_URL_PATH) ?? '');
$lunarisBase = rtrim((string)parse_url(BASE_URL, PHP_URL_PATH), '/');
if ($lunarisPath === $lunarisBase . '/csp-report' && ($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
	require_once PLUGINS . 'lunaris-security/lib/Security.php';
	\LunarisSecurity\Security::collectReport();
}
unset($lunarisPath, $lunarisBase);

return true;
