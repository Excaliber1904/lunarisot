<?php
// Character page: "VIP account" under the character information while the account has VIP (the VIP marker).
defined('MYAAC') or die('Direct access not allowed!');

require_once PLUGINS . 'lunaris-payments/lib/bootstrap.php';

$lunarisAccount = $context['account'] ?? null;
if (is_object($lunarisAccount) && method_exists($lunarisAccount, 'getId') && $lunarisAccount->getId() > 0) {
	\LunarisPayments\Payments::ensureSchema();
	if (\LunarisPayments\Payments::vipUntil((int)$lunarisAccount->getId()) > time()) {
		global $config;
		echo '<table border="0" cellspacing="1" cellpadding="4" width="100%"><tr style="background-color: ' . ($config['darkborder'] ?? '#D4C0A1') . ';">'
			. '<td width="20%">VIP:</td><td><b>VIP account</b> (<a href="' . getLink('vip') . '">what is VIP?</a>)</td></tr></table>';
	}
}
unset($lunarisAccount);

return true;
