<?php
// Character page: "VIP Account" while the account has VIP (the VIP marker), "Founder" for accounts with a Founder
// pack that was not refunded, and the account's loyalty (D78): rows of the General tab's table
// (system/templates/characters.html.twig places HOOK_CHARACTERS_AFTER_INFORMATIONS inside it, so this prints table rows
// only).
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
	// D78 (owner, 2026-10-04): the account's loyalty title, points and bonus, as the game counts them (lib/Loyalty.php)
	$lunarisLoyaltyRow = \LunarisPayments\Loyalty::account((int)$lunarisAccount->getId());
	if ($lunarisLoyaltyRow !== null) {
		$lunarisLoyalty = \LunarisPayments\Loyalty::compute($lunarisLoyaltyRow['creation'], $lunarisLoyaltyRow['vipDaysBought'], time());
		$lunarisPoints = $lunarisLoyalty['points'] . ($lunarisLoyalty['points'] === 1 ? ' point' : ' points');
		echo '<tr><th scope="row">Loyalty</th><td>' . ($lunarisLoyalty['title'] !== null
				? '<b>' . htmlspecialchars($lunarisLoyalty['title'][0]) . '</b> (' . $lunarisPoints . ', +' . $lunarisLoyalty['title'][2] . '% on all skills)'
				: 'None yet (' . $lunarisPoints . ')')
			. ' <a href="' . htmlspecialchars(getLink('vip') . '#loyalty', ENT_QUOTES) . '">What Is Loyalty?</a></td></tr>';
	}
	unset($lunarisLoyaltyRow, $lunarisLoyalty, $lunarisPoints);
}
unset($lunarisAccount);

return true;
