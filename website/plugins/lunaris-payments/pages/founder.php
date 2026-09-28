<?php
/**
 * /founder: the launch supporter packs (owner decision D17), sold until the launch and delivered by the game from then
 * on (server/data/libs/systems/founder.lua). Their exclusive items never come back.
 * (Pages run in MyAAC's global scope: the body is a closure so its variables can't overwrite the template's.)
 */
defined('MYAAC') or die('Direct access not allowed!');

use LunarisPayments\Payments;
use LunarisPayments\Ui;
use LunarisPayments\UserError;

require_once PLUGINS . 'lunaris-payments/lib/bootstrap.php';

$title = 'Founder Packs';

(static function (?OTS_Account $account): void {
	Payments::ensureSchema();
	$onSale = Payments::founderOnSale();
	$launch = Payments::founderUntil();
	$errors = [];

	if ($account !== null && $_SERVER['REQUEST_METHOD'] === 'POST' && isset($_POST['package'])) {
		csrfProtect();
		try {
			$url = Payments::createOrder((int)$account->getId(), (string)$account->getEMail(), (string)$_POST['package'], (string)($_POST['provider'] ?? ''), Payments::clientIp());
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
		echo Ui::notice('<b>Test mode.</b> Payments go to the providers\' test systems. No real money is charged.');
	}

	$days = max(0, (int)ceil(($launch - time()) / 86400));
	echo Ui::box('Become a Founder', Ui::table([
		[$onSale
			? 'Support ' . Ui::e(Payments::serverName()) . ' before it opens. Founder packs are sold only until the launch on <b>' . date('F j, Y', $launch) . '</b> (' . $days . ' ' . ($days === 1 ? 'day' : 'days') . ' left).'
			: '<b>Founder packs are no longer sold.</b> They were sold only until the launch on ' . date('F j, Y', $launch) . '.'],
		['<b>Founder items never come back:</b> the outfits and mounts in these packs are never sold or given again.'],
		['From the launch on, every character on your account gets the outfits, mounts and the Founder mark at its first login. The Lunari (and VIP days) arrive once, at the account\'s first login.'],
		['Founder packs can be refunded until the launch (<a href="' . getLink('refunds') . '">refund policy</a>). By buying you accept the <a href="' . getLink('terms') . '">Terms of Service</a>.'],
	]));

	$providers = $onSale && $account !== null ? Payments::enabledProviders() : [];
	$rows = [];
	foreach (Payments::founderPacks() as $id => $pack) {
		$buy = '';
		if ($onSale && $account === null) {
			$buy = '<a href="' . getLink('account/manage') . '">Log in</a> to buy';
		} elseif ($onSale && $providers === []) {
			$buy = 'Opens soon';
		} elseif ($onSale) {
			$buy = '<form method="post" action="' . getLink('founder') . '" style="margin: 0;">' . csrf(true) . '<input type="hidden" name="package" value="' . Ui::e($id) . '"/>';
			foreach ($providers as $name => $provider) {
				$buy .= '<button type="submit" name="provider" value="' . Ui::e($name) . '" style="margin: 2px; cursor: pointer;">' . Ui::e($provider->label()) . '</button><br/>';
			}
			$buy .= '</form>';
		}
		$rows[] = [
			'<b>' . Ui::e($pack['name']) . '</b>',
			implode('<br/>', array_map(fn($item) => '&#8226; ' . Ui::e($item), Payments::founderContents($pack))),
			'<b>' . Ui::price($pack['cents'], Payments::currency()) . '</b>',
			$buy,
		];
	}
	echo Ui::box('Founder packs', Ui::table($rows, ['Pack', 'Contains', 'Price', $onSale ? 'Buy' : '']));

	if ($account !== null) {
		$mine = [];
		foreach (Payments::foundersOfAccount((int)$account->getId()) as $row) {
			$state = (int)$row['revoked'] ? 'Cancelled (refunded or charged back)'
				: ((int)$row['delivered_at'] > 0 ? 'Delivered ' . Ui::date($row['delivered_at']) : 'Waiting for the launch');
			$mine[] = [Ui::e($row['name']), Ui::date($row['created_at']), Ui::e($state)];
		}
		if ($mine) {
			echo Ui::box('Your Founder packs', Ui::table($mine, ['Pack', 'Bought', 'Status']));
		}
	}
})($logged ? $account_logged : null);
