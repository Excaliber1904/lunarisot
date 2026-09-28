<?php
// Character page: "VIP account" while the account has VIP (the VIP marker) and "Founder" for accounts with a Founder
// pack that was not refunded, under the character information.
defined('MYAAC') or die('Direct access not allowed!');

require_once PLUGINS . 'lunaris-payments/lib/bootstrap.php';

$lunarisAccount = $context['account'] ?? null;
if (is_object($lunarisAccount) && method_exists($lunarisAccount, 'getId') && $lunarisAccount->getId() > 0) {
	\LunarisPayments\Payments::ensureSchema();
	global $config;
	$lunarisRows = [];
	if (\LunarisPayments\Payments::vipUntil((int)$lunarisAccount->getId()) > time()) {
		$lunarisRows[] = ['VIP:', '<b>VIP account</b> (<a href="' . getLink('vip') . '">what is VIP?</a>)'];
	}
	$lunarisFounder = \LunarisPayments\Payments::founderName((int)$lunarisAccount->getId());
	if ($lunarisFounder !== null) {
		$lunarisRows[] = ['Founder:', '<b>' . htmlspecialchars($lunarisFounder) . ' Founder</b> of ' . htmlspecialchars(\LunarisPayments\Payments::serverName())];
	}
	if ($lunarisRows) {
		echo '<table border="0" cellspacing="1" cellpadding="4" width="100%">';
		foreach ($lunarisRows as $i => [$lunarisLabel, $lunarisValue]) {
			echo '<tr style="background-color: ' . ($i % 2 ? ($config['lightborder'] ?? '#F1E0C6') : ($config['darkborder'] ?? '#D4C0A1')) . ';"><td width="20%">' . $lunarisLabel . '</td><td>' . $lunarisValue . '</td></tr>';
		}
		echo '</table>';
	}
	unset($lunarisRows, $lunarisFounder, $lunarisLabel, $lunarisValue, $i);
}
unset($lunarisAccount);

return true;
