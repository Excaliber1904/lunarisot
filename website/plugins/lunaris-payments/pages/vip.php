<?php
/**
 * /vip: what VIP gives, and buying VIP days with Lunari (the same prices as the in-game VIP Shop).
 * VIP bought here reaches a character that is online within two minutes (data/scripts/globalevents/tibiaot_vip_sync.lua).
 * Built to be read in seconds (owner, 2026-10-02): the perks as picture cards, the VIP outfit and mounts pictured,
 * price cards with the price per 30 days and the saving (exact), then how it works with one "Important" note.
 * The perks are those of deploy/SERVER-INFO.md (section VIP) and data/libs/systems/vip.lua; prices from lib/offers.php.
 * (Pages run in MyAAC's global scope: the body is a closure so its variables can't overwrite the template's.)
 */
defined('MYAAC') or die('Direct access not allowed!');

use LunarisPayments\Payments;
use LunarisPayments\Ui;
use LunarisPayments\UserError;

require_once PLUGINS . 'lunaris-payments/lib/bootstrap.php';

$title = 'VIP';

(static function (?OTS_Account $account): void {
	if (!Payments::schemaReady()) { // a page view never migrates: the installer does (Payments::migrate)
		echo Ui::updating('VIP');
		return;
	}
	$errors = [];
	$success = null;

	if ($account !== null && $_SERVER['REQUEST_METHOD'] === 'POST' && isset($_POST['days']) && is_scalar($_POST['days'])) {
		csrfProtect();
		$expected = (string)getSession('lunaris_vip_nonce');
		$sent = $_POST['nonce'] ?? '';
		if ($expected === '' || !is_string($sent) || !hash_equals($expected, $sent)) {
			$errors[] = 'This form was already sent. Check your VIP time below before buying again.';
		} else {
			unsetSession('lunaris_vip_nonce');
			try {
				$days = (int)$_POST['days'];
				$result = Payments::buyVip((int)$account->getId(), $days);
				$success = sprintf('You bought %d days of VIP. It lasts until %s. If you are online, the VIP outfit, mounts and bonuses arrive within two minutes.',
					$days, Ui::date($result['vip_until'], true));
			} catch (UserError $e) {
				$errors[] = $e->getMessage();
			}
		}
	}

	$e = static fn($text): string => Ui::e($text);
	$here = Ui::here('vip');
	$server = Payments::serverName();
	$prices = Payments::offers()['vip'];

	$html = Ui::styles() . '<div class="shop shop--vip">';
	foreach ($errors as $error) {
		$html .= Ui::notice($e($error), 'error');
	}
	if ($success !== null) {
		$html .= Ui::notice($e($success));
	}

	// ------------------------------------------------------------------------------------------------- the perks
	$big = 'lx-sprite lx-sprite--lg';
	$perks = [
		[Ui::store('XP_Boost', $big, 64), '+10% Experience', 'From monsters, shown in your experience rate'],
		[Ui::store('Exercise_Sword', $big, 64), 'Exercise 10% Faster', 'Exercise weapons train 10% faster'],
		['<span class="shop-perk__pair">' . Ui::item(266) . Ui::item(268) . '</span>', '+10 Health, +20 Mana', 'Every 3 seconds, outside protection zones'],
		[Ui::item(2972, $big, 64), 'Keep Your House 10 Days', 'Offline, instead of 7'],
		[Ui::item(3011, $big, 64), '"VIP" When Others Look', 'Others see "He is VIP."; <b>!checkvip</b> shows your time'],
	];
	$cards = '';
	foreach ($perks as [$picture, $name, $line]) {
		$cards .= '<div class="lx-card lx-card--icon shop-perk"><span class="shop-perk__pic">' . $picture . '</span><div><b class="shop-perk__title">' . $e($name) . '</b><span class="shop-perk__line">' . $line . '</span></div></div>';
	}
	// VIP's +10% experience is named (owner, wording review W-08: the same words on every page and in the marketing)
	$intro = '<p class="shop-lead">Everyone on ' . $e($server) . ' is premium for free. <b>VIP is optional and paid:</b> comfort, looks and +10% experience, nothing you can\'t earn in the game. It counts for every character on your account.</p>'
		. '<div class="shop-perks">' . $cards . '</div>'
		. Ui::jump($here, ['looks' => 'Outfit and Mounts', 'prices' => 'Prices', 'how' => 'How It Works']);
	$html .= Ui::box('What VIP Gives', $intro, 'perks');

	// ------------------------------------------------------------------------------------------------- outfit and mounts
	$looks = '';
	foreach ([['outfit', 'Celestial Avenger', 'Outfit with Both Addons'], ['mount', 'Dawnbringer Pegasus', 'Mount'], ['mount', 'Wrathfire Pegasus', 'Mount'], ['mount', 'Skybreaker Pegasus', 'Mount']] as [$kind, $name, $what]) {
		$looks .= '<div class="lx-card shop-look"><div class="shop-look__pics">' . Ui::rewardImages($kind, $name) . '</div><b>' . $e($name) . '</b><span>' . $e($what) . '</span></div>';
	}
	$html .= Ui::box('Outfit and Mounts', '<div class="shop-looks">' . $looks . '</div><p class="shop-muted">Yours while VIP lasts, on every character of the account.</p>', 'looks');

	// ------------------------------------------------------------------------------------------------- prices
	$status = '';
	$balance = 0;
	$nonce = '';
	if ($account !== null) {
		$accountId = (int)$account->getId();
		$balance = Payments::balance($accountId);
		$vipUntil = Payments::vipUntil($accountId);
		$nonce = bin2hex(random_bytes(16));
		setSession('lunaris_vip_nonce', $nonce);
		$status = '<div class="shop-status"><span>' . ($vipUntil > time()
				? 'Your VIP lasts until <b>' . Ui::date($vipUntil, true) . '</b>. Buying more adds the days after that.'
				: 'Your account has no VIP right now.')
			. '</span><span>You have ' . Ui::lunari($balance) . '</span></div>';
	}
	$baseDays = (int)min(array_keys($prices));
	$basePrice = (int)$prices[$baseDays];
	$cards = '';
	foreach ($prices as $days => $price) {
		$days = (int)$days;
		$price = (int)$price;
		$picture = is_file(BASE . 'images/store/64/Premium_Time_' . $days . '.png') ? 'Premium_Time_' . $days : 'Premium_Time_30';
		// the price per 30 days and the saving against buying the shortest time again and again: exact (283⅓)
		$per30 = Ui::fraction($price * 30, $days);
		$saving = $basePrice * $days - $price * $baseDays; // in Lunari * $baseDays
		$save = $saving > 0 ? '<span class="lx-badge lx-badge--good">Save ' . Ui::fraction($saving, $baseDays) . ' Lunari</span>' : '';
		if ($account === null) {
			$buy = '<a class="lx-btn lx-btn--block" href="' . $e(getLink('account/manage')) . '">Log In to Buy</a>';
		} elseif ($balance >= $price) {
			$buy = '<form method="post" action="' . $e(getLink('vip')) . '">' . csrf(true)
				. '<input type="hidden" name="nonce" value="' . $nonce . '"/><input type="hidden" name="days" value="' . $days . '"/>'
				. '<button type="submit" class="lx-btn lx-btn--gold lx-btn--block" onclick="return confirm(' . $e(json_encode("Buy {$days} days of VIP for " . number_format($price) . ' Lunari?')) . ');">Buy</button></form>';
		} else {
			$buy = '<a class="lx-btn lx-btn--block" href="' . $e(getLink('coins')) . '">Buy Lunari</a><span class="shop-muted">' . number_format($price - $balance) . ' more needed</span>';
		}
		$cards .= '<div class="shop-price">' . Ui::store($picture, 'lx-sprite lx-sprite--lg', 64)
			. '<b class="shop-price__days">' . $days . ' Days</b>'
			. '<span class="shop-price__cost">' . Ui::coin(20) . number_format($price) . ' Lunari</span>'
			. '<span class="shop-price__per">' . $per30 . ' per 30 days</span>'
			. '<span class="shop-price__save">' . $save . '</span>'
			. '<div class="shop-price__buy">' . $buy . '</div></div>';
	}
	$html .= Ui::box('Prices', $status . '<div class="shop-prices">' . $cards . '</div><p class="shop-muted">The same prices as the store in the game (VIP Shop). Lunari: <a href="' . $e(getLink('coins')) . '">Buy Lunari</a>.</p>', 'prices');

	// ------------------------------------------------------------------------------------------------- how it works
	$how = Ui::steps([
		[Ui::coin(32), 'Get Lunari', 'The store coins: buy them here.', '<a class="lx-btn" href="' . $e(getLink('coins')) . '">Buy Lunari</a>'],
		[Ui::store('Premium_Time_30', 'lx-sprite', 32), 'Pick Your Days', 'Here or in the game\'s Store (VIP Shop).', '<a class="lx-btn" href="' . $e($here . '#prices') . '">Prices</a>'],
		[Ui::item(3264), 'Play', 'Online? VIP starts within two minutes. <b>!checkvip</b> shows it.', ''],
	]) . Ui::check([
		// only what the page has not said yet (wording review W-43): the whole account, free premium, the outfit and the
		// mounts are in the intro and the Outfit and Mounts box, the same prices under the price cards
		'Buying more adds the days after your current VIP.',
		// D78 (2026-10-04): VIP bought counts for loyalty (server/data/libs/systems/loyalty.lua)
		'Every 30 days of VIP bought also add 1 loyalty point (<a href="' . $e(getLink('server-info') . '#loyalty') . '">Loyalty</a>).',
	]) . Ui::important('VIP time that has started can\'t be refunded (<a href="' . $e(getLink('refunds')) . '">refund policy</a>).');
	$html .= Ui::box('How It Works', $how, 'how');

	echo $html . '</div>';
})($logged ? $account_logged : null);
