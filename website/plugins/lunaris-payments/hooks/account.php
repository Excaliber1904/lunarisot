<?php
// Account management: the Lunari balance and VIP status, with links to buy either.
defined('MYAAC') or die('Direct access not allowed!');

use LunarisPayments\Payments;
use LunarisPayments\Ui;

require_once PLUGINS . 'lunaris-payments/lib/bootstrap.php';

global $account_logged;
if (isset($account_logged) && $account_logged->isLoaded() && !Payments::schemaReady()) {
	echo Ui::updating('Lunari and VIP'); // a page view never migrates: the installer does (Payments::migrate)
} elseif (isset($account_logged) && $account_logged->isLoaded()) {
	$lunarisId = (int)$account_logged->getId();
	$lunarisVip = Payments::vipUntil($lunarisId);
	$lunarisVipText = $lunarisVip > time()
		? '<b>Active</b> until ' . Ui::date($lunarisVip) . ' (server time)'
		: 'Not active';
	$lunarisRows = [
		['<b>Lunari:</b>', number_format(Payments::balance($lunarisId)) . ' &nbsp; <a href="' . getLink('coins') . '">Buy Lunari</a>'],
		['<b>VIP:</b>', $lunarisVipText . ' &nbsp; <a href="' . getLink('vip') . '">' . ($lunarisVip > time() ? 'Extend VIP' : 'Get VIP') . '</a>'],
	];
	$lunarisFounder = Payments::founderName($lunarisId);
	if ($lunarisFounder !== null || Payments::founderOnSale()) {
		$lunarisRows[] = ['<b>Founder:</b>', $lunarisFounder !== null
			? Ui::e($lunarisFounder) . ' Founder &nbsp; <a href="' . getLink('founder') . '">Your Founder Packs</a>'
			: 'None yet &nbsp; <a href="' . getLink('founder') . '">See the Founder Packs</a> (sold until the launch)'];
	}
	unset($lunarisFounder);
	if (Payments::isLocked($lunarisId)) {
		// the support e-mail from its one place (plugins/lunaris-site/lib/Contact.php; D-W14 fallback while it is empty)
		$lunarisContact = class_exists(\LunarisSite\Contact::class) ? \LunarisSite\Contact::emailHtml() : 'our support e-mail';
		$lunarisRows[] = ['<b>Locked:</b>', '<span style="color: #b00;">A payment was reversed or refunded after its Lunari were spent, so the account is locked.</span> Write to ' . $lunarisContact
			. ' with your order number (it starts with <code>LN-</code>): <a href="' . getLink('support') . '">Support</a>.'];
		unset($lunarisContact);
	}
	echo Ui::box('Lunari and VIP', Ui::table($lunarisRows));
	unset($lunarisRows);
	unset($lunarisId, $lunarisVip, $lunarisVipText);
}

return true;
