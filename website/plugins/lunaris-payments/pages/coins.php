<?php
/**
 * /coins: buy Lunari (store coins). Picks a package and a payment method, then sends the buyer to the provider.
 * (Pages run in MyAAC's global scope: the body is a closure so its variables can't overwrite the template's.)
 */
defined('MYAAC') or die('Direct access not allowed!');

use LunarisPayments\Payments;
use LunarisPayments\Ui;
use LunarisPayments\UserError;

require_once PLUGINS . 'lunaris-payments/lib/bootstrap.php';

$title = 'Buy Lunari';

require SYSTEM . 'pages/account/base.php';
if (!$logged) {
	return;
}

(static function (OTS_Account $account): void {
	Payments::ensureSchema();
	$accountId = (int)$account->getId();
	$providers = Payments::enabledProviders();
	$errors = [];

	if ($_SERVER['REQUEST_METHOD'] === 'POST' && isset($_POST['package'])) {
		csrfProtect();
		try {
			$url = Payments::createOrder($accountId, (string)$account->getEMail(), (string)$_POST['package'], (string)($_POST['provider'] ?? ''), Payments::clientIp());
			header('Location: ' . $url);
			exit;
		} catch (UserError $e) {
			$errors[] = $e->getMessage();
		}
	}

	foreach ($errors as $error) {
		echo Ui::notice(Ui::e($error), 'error');
	}
	if (Payments::isSandbox()) {
		echo Ui::notice('<b>Test mode.</b> Payments go to the providers\' test systems. No real money is charged, and the coins are only for testing.');
	}
	if (Payments::founderOnSale()) {
		echo Ui::notice('<b>Founder packs</b> are on sale until the launch on ' . date('F j, Y', Payments::founderUntil()) . ', with outfits and mounts that never come back. <a href="' . getLink('founder') . '">See the Founder packs</a>');
	}

	// packages
	$selected = (string)($_POST['package'] ?? 'p750');
	$rows = [];
	foreach (Payments::packages() as $id => $package) {
		$rows[] = [
			'<label><input type="radio" name="package" value="' . Ui::e($id) . '"' . ($id === $selected ? ' checked' : '') . '/> <b>' . number_format($package['total']) . ' Lunari</b></label>',
			$package['bonus'] > 0 ? '+' . number_format($package['bonus']) . ' bonus (' . round($package['bonus'] * 100 / $package['coins']) . '%)' : '',
			'<b>' . Ui::price($package['cents'], Payments::currency()) . '</b>',
		];
	}

	$buttons = '';
	foreach ($providers as $name => $provider) {
		$buttons .= '<button type="submit" name="provider" value="' . Ui::e($name) . '" style="margin: 4px; padding: 6px 14px; font-weight: bold; cursor: pointer;">Pay with ' . Ui::e($provider->label()) . '</button> ';
	}
	if ($buttons === '') {
		$buttons = '<p><b>Buying Lunari opens soon.</b> Check the news for the date.</p>';
	}

	echo Ui::box('Buy Lunari', '<form method="post" action="' . getLink('coins') . '">' . csrf(true)
		. '<p>You have <b>' . number_format(Payments::balance($accountId)) . ' Lunari</b>. Lunari are the store coins of ' . Ui::e(Payments::serverName())
		. ': spend them in the store in the game (the coin button) or on <a href="' . getLink('vip') . '">VIP</a>.</p>'
		. Ui::table($rows, ['Package', 'Bonus', 'Price'])
		. '<div style="text-align: center; margin-top: 10px;">' . $buttons . '</div>'
		. '</form>');

	echo Ui::box('Good to know', Ui::table([
		['The Lunari are added to this account (' . Ui::e($account->getEMail()) . ') as soon as the payment is confirmed. Cards and PayPal take a few seconds, crypto takes as long as the blockchain needs.'],
		['Every character on this account can use them. Lunari bought here cannot be sent to other accounts.'],
		['You get a receipt on this site (and by e-mail when e-mail is set up). Keep the order number (it starts with LN-) if you need support.'],
		['A payment that is charged back through the bank takes the Lunari back. If they were already spent, the account is locked until it is sorted out with support.'],
		['By buying you accept the <a href="' . getLink('terms') . '">Terms of Service</a> and the <a href="' . getLink('refunds') . '">refund policy</a> (unspent Lunari: 14 days). <a href="' . getLink('where-your-money-goes') . '">Where your money goes</a>'],
	]));

	// the buyer's own payments
	$history = [];
	foreach (Payments::paymentsOfAccount($accountId, 20) as $payment) {
		$history[] = [
			Ui::date($payment['created_at']),
			'<a href="' . getLink('coins/return') . '?order=' . Ui::e($payment['order_ref']) . '">' . Ui::e($payment['order_ref']) . '</a>',
			Ui::e(Payments::itemName($payment)),
			Ui::price((int)$payment['amount_cents'], $payment['currency']),
			Ui::e(Payments::provider($payment['provider'])?->label() ?? $payment['provider']),
			Ui::e(Payments::statusText($payment['status'])) . ($payment['sandbox'] ? ' (test)' : ''),
		];
	}
	if ($history) {
		echo Ui::box('Your payments', Ui::table($history, ['Date', 'Order', 'Bought', 'Price', 'Paid with', 'Status']));
	}
})($account_logged);
