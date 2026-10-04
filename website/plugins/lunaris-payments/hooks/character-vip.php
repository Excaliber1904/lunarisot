<?php
// Character page: "VIP Account" while the account has VIP (the VIP marker) and "Founder" for accounts with a Founder
// pack that was not refunded: rows of the General tab's table (system/templates/characters.html.twig places
// HOOK_CHARACTERS_AFTER_INFORMATIONS inside it, so this prints table rows only).
defined('MYAAC') or die('Direct access not allowed!');

require_once PLUGINS . 'lunaris-payments/lib/bootstrap.php';

$lunarisAccount = $context['account'] ?? null;
// (while the payment tables wait for the installer the two rows are left out: a page view never migrates)
if (is_object($lunarisAccount) && method_exists($lunarisAccount, 'getId') && $lunarisAccount->getId() > 0 && \LunarisPayments\Payments::schemaReady()) {
	if (\LunarisPayments\Payments::vipUntil((int)$lunarisAccount->getId()) > time()) {
		echo '<tr><th scope="row">VIP</th><td><span class="lx-badge lx-badge--gold">VIP Account</span> <a href="' . htmlspecialchars(getLink('vip'), ENT_QUOTES) . '">What Is VIP?</a></td></tr>';
	}
	$lunarisFounder = \LunarisPayments\Payments::founderName((int)$lunarisAccount->getId());
	if ($lunarisFounder !== null) {
		echo '<tr><th scope="row">Founder</th><td><b>' . htmlspecialchars($lunarisFounder) . ' Founder</b> of ' . htmlspecialchars(\LunarisPayments\Payments::serverName()) . '</td></tr>';
	}
	unset($lunarisFounder);
}
unset($lunarisAccount);

return true;
