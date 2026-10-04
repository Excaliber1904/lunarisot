<?php
/**
 * /coins: buy Lunari (store coins). Picks a package and a payment method, then sends the buyer to the provider.
 * Package cards with the exact amount, bonus and price (lib/offers.php), our own payment buttons (lib/Ui.php,
 * D-W11), a short "good to know" list with one "Important" note, and the buyer's own payments. Visitors who are not
 * logged in see the packages and the login form.
 * (Pages run in MyAAC's global scope: the body is a closure so its variables can't overwrite the template's.)
 */
defined('MYAAC') or die('Direct access not allowed!');

use LunarisPayments\Payments;
use LunarisPayments\Ui;
use LunarisPayments\UserError;

require_once PLUGINS . 'lunaris-payments/lib/bootstrap.php';

$title = 'Buy Lunari';

/** The package cards: radio cards inside the buy form, or plain cards for visitors ($selected null). */
$lunarisPackages = static function (?string $selected): string {
	$packages = Payments::packages();
	// the best value: the most Lunari per dollar
	$bestId = null;
	$bestRate = 0.0;
	foreach ($packages as $id => $package) {
		$rate = $package['total'] / max(1, $package['cents']);
		if ($rate > $bestRate) {
			[$bestId, $bestRate] = [$id, $rate];
		}
	}
	$html = '<div class="shop-pkgs">';
	foreach ($packages as $id => $package) {
		$split = $package['bonus'] > 0
			? number_format($package['coins']) . ' + ' . number_format($package['bonus']) . ' bonus (' . Ui::fraction($package['bonus'] * 100, $package['coins']) . '%)'
			: 'No bonus';
		$body = '<span class="shop-pkg__body">' . Ui::coin(32)
			. '<b class="shop-pkg__total">' . number_format($package['total']) . ' Lunari</b>'
			. '<span class="shop-pkg__split">' . $split . '</span>'
			. '<b class="shop-pkg__price">' . Ui::price($package['cents'], Payments::currency()) . '</b>'
			. ($id === $bestId ? '<span class="lx-badge lx-badge--gold">Best Value</span>' : '') . '</span>';
		$html .= $selected === null
			? '<div class="shop-pkg">' . $body . '</div>'
			: '<label class="shop-pkg"><input class="shop-pkg__radio" type="radio" name="package" value="' . Ui::e($id) . '"' . ($id === $selected ? ' checked' : '') . '/>' . $body . '</label>';
	}
	return $html . '</div>';
};

if (!$logged) {
	echo (static function (callable $packages): string {
		$intro = '<p class="shop-lead">Lunari are the store coins of ' . Ui::e(Payments::serverName()) . ': spend them in the store in the game (the coin button) or on <a href="' . Ui::e(getLink('vip')) . '">VIP</a>.</p>'
			. $packages(null)
			. Ui::payMarks(Payments::enabledProviders())
			. '<p class="shop-muted">Log in below to buy. <a href="' . Ui::e(getLink('where-your-money-goes')) . '">Where Your Money Goes</a></p>';
		return Ui::styles() . '<div class="shop shop--coins">' . Ui::box('Lunari Packages', $intro) . '</div>';
	})($lunarisPackages);
	// the login form (account/base.php shows it to visitors and sets the title to "Login")
	require SYSTEM . 'pages/account/base.php';
	$title = 'Buy Lunari';
	unset($lunarisPackages);
	return;
}

(static function (OTS_Account $account, callable $packages): void {
	if (!Payments::schemaReady()) { // a page view never migrates: the installer does (Payments::migrate)
		echo Ui::updating('Buy Lunari');
		return;
	}
	$accountId = (int)$account->getId();
	$providers = Payments::enabledProviders();
	$errors = [];

	$package = $_POST['package'] ?? null;
	$provider = $_POST['provider'] ?? '';
	if ($_SERVER['REQUEST_METHOD'] === 'POST' && is_string($package)) {
		csrfProtect();
		try {
			$url = Payments::createOrder($accountId, (string)$account->getEMail(), $package, is_string($provider) ? $provider : '', Payments::clientIp());
			header('Location: ' . $url);
			exit;
		} catch (UserError $e) {
			$errors[] = $e->getMessage();
		}
	}

	$e = static fn($text): string => Ui::e($text);
	$html = Ui::styles() . '<div class="shop shop--coins">';
	foreach ($errors as $error) {
		$html .= Ui::notice($e($error), 'error');
	}
	if (Payments::isSandbox()) {
		$html .= Ui::notice('<b>Test mode.</b> Payments go to the providers\' test systems. No real money is charged, and the Lunari are only for testing.');
	}
	if (Payments::founderOnSale()) {
		$html .= Ui::notice('<b>Founder packs</b> are on sale until the launch on ' . $e(Ui::eastern(Payments::founderUntil(), 'j F Y', false)) . ', with outfits and mounts that never come back. <a href="' . $e(getLink('founder')) . '">See the Founder Packs</a>');
	}

	// ------------------------------------------------------------------------------------------------- buy
	$selected = is_string($package) ? $package : 'p750';
	$pay = $providers !== []
		? '<div class="shop-paybox"><p class="shop-paybox__label">Pay With</p>' . Ui::payButtons($providers) . '</div>'
		: '<p><b>Buying Lunari opens soon.</b> Check the news for the date.</p>';
	$html .= Ui::box('Lunari Packages', '<form method="post" action="' . $e(getLink('coins')) . '">' . csrf(true)
		. '<p class="shop-lead">Lunari are the store coins of ' . $e(Payments::serverName()) . ': spend them in the store in the game (the coin button) or on <a href="' . $e(getLink('vip')) . '">VIP</a>.</p>'
		. '<div class="shop-status"><span>You have ' . Ui::lunari(Payments::balance($accountId)) . '</span><span>Pick a package, then how to pay.</span></div>'
		. $packages($selected)
		. $pay
		. '</form><p class="shop-muted">Prices in US dollars. <a href="' . $e(getLink('where-your-money-goes')) . '">Where Your Money Goes</a></p>', 'buy');

	// ------------------------------------------------------------------------------------------------- good to know
	$html .= Ui::box('Good to Know', Ui::check([
		'The Lunari are added to this account (' . $e($account->getEMail()) . ') as soon as the payment is confirmed. Cards and PayPal take a few seconds' . (isset($providers['nowpayments']) ? ', crypto takes as long as the blockchain needs' : '') . '.',
		'Every character on this account can use them. Lunari bought here can\'t be sent to other accounts.',
		// the e-mail only once mail is on (wording review W-45; Payments::sendReceipt mails only then)
		'You get a receipt on this site' . (setting('core.mail_enabled') ? ' and by e-mail' : '') . '. Keep the order number (it starts with LN-) if you need support.',
		'Unspent Lunari can be refunded within 14 days (<a href="' . $e(getLink('refunds')) . '">refund policy</a>). By buying you accept the <a href="' . $e(getLink('terms')) . '">Terms of Service</a>.',
	]) . Ui::important('a payment that is charged back or refunded takes its Lunari back. If they were already spent, the account is locked until it is sorted out with support.'), 'good');

	// ------------------------------------------------------------------------------------------------- the buyer's payments
	$history = [];
	foreach (Payments::paymentsOfAccount($accountId, 20) as $payment) {
		$history[] = [
			'<span class="shop-nowrap">' . Ui::date($payment['created_at']) . '</span>',
			'<a class="shop-nowrap" href="' . $e(getLink('coins/return') . '?order=' . $payment['order_ref']) . '">' . $e($payment['order_ref']) . '</a>',
			$e(Payments::itemName($payment)),
			Ui::price((int)$payment['amount_cents'], $payment['currency']),
			$e(Ui::methodName((string)$payment['provider'])),
			$e(Payments::statusText($payment['status'], Payments::package((string)$payment['package_id'])['founder'] ?? false)) . ($payment['sandbox'] ? ' (test)' : ''),
		];
	}
	if ($history) {
		$html .= Ui::box('Your Payments', '<div class="lx-scroll">' . Ui::table($history, ['Date (US Eastern)', 'Order', 'Bought', 'Price', 'Paid With', 'Status']) . '</div>', 'history');
	}

	echo $html . '</div>';
})($account_logged, $lunarisPackages);
unset($lunarisPackages);
