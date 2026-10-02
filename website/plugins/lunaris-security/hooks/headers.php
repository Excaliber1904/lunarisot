<?php
// Security headers on every answer (site, admin panel, its tools): lib/Security.php. INIT comes before MyAAC loads
// its settings, so the headers are worked out just before PHP sends them (the outfit service's address is a setting).
defined('MYAAC') or die('Direct access not allowed!');

if (!IS_CLI) {
	require_once PLUGINS . 'lunaris-security/lib/Security.php';
	header_register_callback(static function (): void {
		try {
			\LunarisSecurity\Security::sendHeaders();
		} catch (\Throwable $e) {
			\LunarisSecurity\Security::sendHeaders(false); // an early error page still gets the basic headers
		}
	});
}

return true;
