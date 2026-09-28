<?php
/**
 * /vip: what VIP gives, and buying VIP days with Lunari (the same prices as the in-game VIP Shop).
 * VIP bought here reaches a character that is online within two minutes (data/scripts/globalevents/tibiaot_vip_sync.lua).
 * (Pages run in MyAAC's global scope: the body is a closure so its variables can't overwrite the template's.)
 */
defined('MYAAC') or die('Direct access not allowed!');

use LunarisPayments\Payments;
use LunarisPayments\Ui;
use LunarisPayments\UserError;

require_once PLUGINS . 'lunaris-payments/lib/bootstrap.php';

$title = 'VIP';

(static function (?OTS_Account $account): void {
	Payments::ensureSchema();
	$perks = [
		'10% more experience',
		'Exercise weapons train 10% faster',
		'+10 health and +20 mana every 3 seconds',
		'Keep your house for 10 days offline (instead of 7)',
		'The Celestial Avenger outfit with both addons',
		'The Dawnbringer, Wrathfire and Skybreaker Pegasus mounts',
		'"VIP" when other players look at you',
	];
	$errors = [];
	$success = null;

	if ($account !== null && $_SERVER['REQUEST_METHOD'] === 'POST' && isset($_POST['days'])) {
		csrfProtect();
		$expected = (string)getSession('lunaris_vip_nonce');
		if ($expected === '' || !hash_equals($expected, (string)($_POST['nonce'] ?? ''))) {
			$errors[] = 'This form was already sent. Check your VIP time below before buying again.';
		} else {
			unsetSession('lunaris_vip_nonce');
			try {
				$days = (int)$_POST['days'];
				$result = Payments::buyVip((int)$account->getId(), $days);
				$success = sprintf('You bought %d days of VIP. It lasts until %s (server time). If you are online, the VIP outfit, mounts and bonuses arrive within two minutes.',
					$days, Ui::date($result['vip_until']));
			} catch (UserError $e) {
				$errors[] = $e->getMessage();
			}
		}
	}

	foreach ($errors as $error) {
		echo Ui::notice(Ui::e($error), 'error');
	}
	if ($success !== null) {
		echo Ui::notice(Ui::e($success));
	}

	$perkRows = array_map(fn($perk) => ['&#8226; ' . Ui::e($perk)], $perks);
	$perkRows[] = ['<i>Everyone on ' . Ui::e(Payments::serverName()) . ' is premium for free. VIP is for the whole account: every character gets it. The outfit and mounts are yours while VIP lasts.</i>'];
	echo Ui::box('What VIP gives', Ui::table($perkRows));

	if ($account === null) {
		$rows = [];
		foreach (Payments::offers()['vip'] as $days => $price) {
			$rows[] = [$days . ' days', number_format($price) . ' Lunari'];
		}
		echo Ui::box('Prices', Ui::table($rows, ['VIP', 'Price']) . '<p style="text-align: center;"><a href="' . getLink('account/manage') . '">Log in</a> to buy VIP.</p>');
		return;
	}

	$accountId = (int)$account->getId();
	$balance = Payments::balance($accountId);
	$vipUntil = Payments::vipUntil($accountId);
	$nonce = bin2hex(random_bytes(16));
	setSession('lunaris_vip_nonce', $nonce);

	$rows = [];
	foreach (Payments::offers()['vip'] as $days => $price) {
		$button = $balance >= $price
			? '<form method="post" action="' . getLink('vip') . '" style="margin: 0;">' . csrf(true)
				. '<input type="hidden" name="nonce" value="' . $nonce . '"/><input type="hidden" name="days" value="' . (int)$days . '"/>'
				. '<button type="submit" style="font-weight: bold; cursor: pointer;" onclick="return confirm(' . Ui::e(json_encode("Buy {$days} days of VIP for " . number_format($price) . ' Lunari?')) . ');">Buy</button></form>'
			: '<a href="' . getLink('coins') . '">Buy Lunari</a>';
		$rows[] = [$days . ' days', number_format($price) . ' Lunari', $button];
	}
	$vipText = $vipUntil > time()
		? 'Your VIP lasts until <b>' . Ui::date($vipUntil) . '</b> (server time). Buying more adds the days after that.'
		: 'Your account has no VIP right now.';
	echo Ui::box('Buy VIP', '<p>' . $vipText . ' You have <b>' . number_format($balance) . ' Lunari</b>.</p>'
		. Ui::table($rows, ['VIP', 'Price', ''])
		. '<p>You can also buy VIP in the store in the game (VIP Shop), for the same price. VIP time that has started can\'t be refunded (<a href="' . getLink('refunds') . '">refund policy</a>).</p>');
})($logged ? $account_logged : null);
