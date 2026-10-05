<?php
/**
 * /vip: VIP & Loyalty, the two ways an account grows on LunarisOT, on one page (D78, owner 2026-10-04: "they have vip and
 * loyalty benefits together in one page ... provide as much detail about the benefits we offer ... page must be well
 * understood, and accurate to what we offer"). Built to be read in seconds (owner, 2026-10-02): the two paths side by side,
 * the perks as picture cards, the VIP outfit and mounts pictured, price cards with the price per 30 days and the saving
 * (exact), how it works with one "Important" note, the loyalty ladder with what each title takes by time alone and with
 * VIP, the account's own loyalty when logged in, and short answers.
 * The numbers: the perks are those of data/libs/systems/vip.lua and the VIP section of deploy/SERVER-INFO.md, the prices
 * from lib/offers.php, the ladder from lib/Loyalty.php; deploy/tests/p5_vip_loyalty_page.php checks every number against
 * the game's code. VIP bought here reaches a character that is online within two minutes, its loyalty title too
 * (data/scripts/globalevents/tibiaot_vip_sync.lua). The four perks of D78's engine step (deploy/canary/fixes g02-g05) are
 * listed since that step passed (2026-10-05, deploy/tests/p2_vip_engine*.ps1).
 * (Pages run in MyAAC's global scope: the body is a closure so its variables can't overwrite the template's.)
 */
defined('MYAAC') or die('Direct access not allowed!');

use LunarisPayments\Loyalty;
use LunarisPayments\Payments;
use LunarisPayments\Ui;
use LunarisPayments\UserError;

require_once PLUGINS . 'lunaris-payments/lib/bootstrap.php';

$title = 'VIP & Loyalty';

(static function (?OTS_Account $account): void {
	if (!Payments::schemaReady()) { // a page view never migrates: the installer does (Payments::migrate)
		echo Ui::updating('VIP & Loyalty');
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
				$points = intdiv($days, Loyalty::DAYS_PER_POINT);
				$success = sprintf('You bought %d days of VIP and %d loyalty %s. It lasts until %s. If you are online, the VIP outfit, mounts and bonuses and your loyalty title arrive within two minutes.',
					$days, $points, $points === 1 ? 'point' : 'points', Ui::date($result['vip_until'], true));
			} catch (UserError $e) {
				$errors[] = $e->getMessage();
			}
		}
	}

	$e = static fn($text): string => Ui::e($text);
	$here = Ui::here('vip');
	$server = Payments::serverName();
	$prices = Payments::offers()['vip'];
	$big = 'lx-sprite lx-sprite--lg';
	$top = Loyalty::TITLES[count(Loyalty::TITLES) - 1];
	$mine = $account !== null ? Loyalty::account((int)$account->getId()) : null;
	$loyalty = $mine !== null ? Loyalty::compute($mine['creation'], $mine['vipDaysBought'], time()) : null;

	$html = Ui::styles() . '<div class="shop shop--vip">';
	foreach ($errors as $error) {
		$html .= Ui::notice($e($error), 'error');
	}
	if ($success !== null) {
		$html .= Ui::notice($e($success));
	}

	// ------------------------------------------------------------------------------------------------- the two paths
	$jump = ['perks' => 'What VIP Gives', 'looks' => 'Outfit and Mounts', 'prices' => 'Prices', 'how' => 'How It Works', 'loyalty' => 'Loyalty'];
	if ($loyalty !== null) {
		$jump['mine'] = 'Your Loyalty';
	}
	$jump['know'] = 'Good to Know';
	$paths = '<p class="shop-lead">Everyone on ' . $e($server) . ' is premium for free. Two things grow with your account:</p>'
		. '<div class="shop-paths">'
		. '<div class="lx-card shop-path">' . Ui::item(3011, $big, 64) . '<b class="shop-path__title">VIP</b>'
		. '<span class="shop-path__line">Optional and paid, for your whole account: more experience, a little extra power and comfort, and its own outfit and mounts.</span>'
		. '<span class="shop-path__buttons"><a class="lx-btn" href="' . $e($here . '#perks') . '">What VIP Gives</a><a class="lx-btn lx-btn--gold" href="' . $e($here . '#prices') . '">Prices</a></span></div>'
		. '<div class="lx-card shop-path">' . Ui::item(5785, $big, 64) . '<b class="shop-path__title">Loyalty</b>'
		. '<span class="shop-path__line">Comes with time: 1 point every ' . Loyalty::DAYS_PER_POINT . ' days, and 1 more for every ' . Loyalty::DAYS_PER_POINT . ' days of VIP bought. ' . count(Loyalty::TITLES) . ' titles raise all your skills, up to +' . $top[2] . '%.</span>'
		. '<span class="shop-path__buttons"><a class="lx-btn" href="' . $e($here . '#loyalty') . '">Loyalty</a>'
		. ($loyalty !== null ? '<a class="lx-btn" href="' . $e($here . '#mine') . '">Your Loyalty</a>' : '') . '</span></div>'
		. '</div>'
		. Ui::jump($here, $jump);
	$html .= Ui::box('VIP & Loyalty', $paths, 'paths');

	// ------------------------------------------------------------------------------------------------- the perks
	$perks = [
		[Ui::store('XP_Boost', $big, 64), '+10% Experience', 'From monsters, shown in your experience rate'],
		[Ui::store('Exercise_Sword', $big, 64), 'Exercise 10% Faster', 'Exercise weapons train 10% faster'],
		['<span class="shop-perk__pair">' . Ui::item(266) . Ui::item(268) . '</span>', '+10 Health, +20 Mana', 'Every 3 seconds, outside protection zones'],
		[Ui::item(36724, $big, 64), '+2.5% Critical Hit Chance', 'On top of everything else, shown in your skills'],
		[Ui::store('Witchcraft_Summoning_Circle', $big, 64), 'Familiar +25% Damage', 'The familiar you summon hits 25% harder'],
		[Ui::store('All_PvE_Blessings', $big, 64), 'Full Protection', 'All 7 blessings from Henricus, without the 10% surcharge, once you finish The Inquisition Quest'],
		[Ui::item(3264, $big, 64), '+8% Weapon Proficiency', 'Your weapons gain proficiency 8% faster'],
		[Ui::item(44603, $big, 64), 'Wheel Cooldowns -20%', 'Gift of Life and the Avatar spells come back 20% sooner'],
		[Ui::store('Imbuing_Shrine', $big, 64), 'Imbuements Pause in Protection Zones', 'All your imbuements stop counting down there, not only the damage ones'],
		[Ui::item(17722, $big, 64), 'VIP First in the Login Queue', 'When the server is full, you wait ahead of everyone without VIP'],
		[Ui::item(5785, $big, 64), 'Loyalty, Faster', 'Every ' . Loyalty::DAYS_PER_POINT . ' days of VIP bought add 1 loyalty point'],
		[Ui::item(2972, $big, 64), 'Keep Your House 10 Days', 'Offline, instead of 7'],
	];
	$cards = '';
	foreach ($perks as [$picture, $name, $line]) {
		$cards .= '<div class="lx-card lx-card--icon shop-perk"><span class="shop-perk__pic">' . $picture . '</span><div><b class="shop-perk__title">' . $e($name) . '</b><span class="shop-perk__line">' . $line . '</span></div></div>';
	}
	// (12 cards: whole rows of 3 and of 2; the look text sits in the line below)
	$html .= Ui::box('What VIP Gives', '<div class="shop-perks">' . $cards . '</div><p class="shop-muted">VIP counts for every character on your account. Others see "He is VIP." when they look at you; <b>!checkvip</b> shows your time.</p>', 'perks');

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
		$points = intdiv($days, Loyalty::DAYS_PER_POINT);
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
			. '<span class="shop-price__points">+' . $points . ' loyalty ' . ($points === 1 ? 'point' : 'points') . '</span>'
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
	]) . Ui::important('VIP time that has started can\'t be refunded (<a href="' . $e(getLink('refunds')) . '">refund policy</a>).');
	$html .= Ui::box('How It Works', $how, 'how');

	// ------------------------------------------------------------------------------------------------- loyalty
	$rows = '';
	foreach (Loyalty::TITLES as [$name, $points, $bonus]) {
		$isMine = $loyalty !== null && $loyalty['title'] !== null && $loyalty['title'][0] === $name;
		// (data-label: on phones each row is a small card, the labels shown before the values)
		$rows .= '<tr' . ($isMine ? ' class="shop-ladder__mine"' : '') . '><td><b>' . $e($name) . '</b>' . ($isMine ? ' <span class="lx-badge lx-badge--gold">You</span>' : '') . '</td>'
			. '<td class="shop-num" data-label="Points">' . $points . '</td><td data-label="Time Only">' . Loyalty::months(Loyalty::monthsByTime($points)) . '</td>'
			. '<td data-label="With VIP Every Month">' . Loyalty::months(Loyalty::monthsWithVip($points)) . '</td><td class="shop-num shop-ladder__bonus">+' . $bonus . '%</td></tr>';
	}
	$loyaltyHtml = '<p class="shop-lead">Loyalty points come with your account\'s age: <b>1 point for every ' . Loyalty::DAYS_PER_POINT . ' days</b>. Every <b>' . Loyalty::DAYS_PER_POINT . ' days of VIP bought</b> add <b>1 more point</b>, counted when you buy them: 360 days at once give 12 points at once. The points belong to your account, so all its characters share its title.</p>'
		. Ui::facts([
			[Ui::item(5785), 'Time', '1 point every ' . Loyalty::DAYS_PER_POINT . ' days'],
			[Ui::store('Premium_Time_30', 'lx-sprite', 32), 'VIP Bought', '1 point for every ' . Loyalty::DAYS_PER_POINT . ' days, at once'],
			[Ui::item(3264), 'Bonus', 'Up to +' . $top[2] . '% on all skills at ' . $top[1] . ' points'],
		])
		. '<div class="lx-scroll"><table class="lx-table shop-ladder"><thead><tr><th scope="col">Title</th><th scope="col" class="shop-num">Points</th><th scope="col">Time Only</th><th scope="col">With VIP Every Month</th><th scope="col" class="shop-num">Bonus</th></tr></thead><tbody>' . $rows . '</tbody></table></div>'
		. '<p class="shop-muted">Time only: from the day the account was made. With VIP every month: 30 days of VIP bought at the start of every month.</p>'
		. '<h3 class="shop-h3">What the Bonus Means</h3>'
		. '<p>The bonus adds that share of all the progress you have made in each skill and in magic level. A knight with sword fighting 100 shows <b>104</b> at +50%, 103 at +35% and 102 at +25%; a sorcerer at magic level 100 the same. Smaller bonuses fill the bar toward your next level. Your trained skill stays as it is, and the bonus counts in every fight.</p>'
		. '<h3 class="shop-h3">Where Your Title Shows</h3>'
		. Ui::check([
			'In the Cyclopedia and when others look at you ("He is a Silver Sentinel.")',
			'On your characters\' pages on this website',
			'In the game with <b>!serverinfo</b>, with your points',
		])
		. ($loyalty === null ? '<p class="shop-muted"><a href="' . $e(getLink('account/manage')) . '">Log in</a> to see your own points and title here.</p>' : '');
	$html .= Ui::box('Loyalty', $loyaltyHtml, 'loyalty');

	// ------------------------------------------------------------------------------------------------- your loyalty
	if ($loyalty !== null) {
		$title = $loyalty['title'];
		$facts = '<dl class="lx-facts shop-mine">'
			. '<div><dt>Points</dt><dd><b>' . $loyalty['points'] . '</b></dd></div>'
			. '<div><dt>From Time</dt><dd>' . $loyalty['timePoints'] . ' (' . number_format($loyalty['ageDays']) . ($loyalty['ageDays'] === 1 ? ' day' : ' days') . ')</dd></div>'
			. '<div><dt>From VIP Bought</dt><dd>' . $loyalty['vipPoints'] . ' (' . number_format($mine['vipDaysBought']) . ($mine['vipDaysBought'] === 1 ? ' day' : ' days') . ')</dd></div>'
			// (four tiles: one even row on a wide screen, two by two on a phone)
			. '<div><dt>Title</dt><dd>' . ($title !== null ? '<b>' . $e($title[0]) . '</b> (+' . $title[2] . '% on all skills)' : 'None yet') . '</dd></div>'
			. '</dl>';
		$next = $loyalty['next'];
		if ($next !== null) {
			$need = $next[1] - $loyalty['points'];
			$facts .= '<p class="shop-mine__next">Next: <b>' . $e($next[0]) . '</b> (+' . $next[2] . '%) at ' . $next[1] . ' points, ' . $need . ' more. By time alone on <b>'
				. Ui::date((int)Loyalty::nextByTime($mine['creation'], $loyalty), true) . '</b>; VIP bought gets you there sooner.</p>'
				. '<div class="shop-progress" role="progressbar" aria-label="Points toward ' . $e($next[0]) . '" aria-valuemin="0" aria-valuemax="' . $next[1] . '" aria-valuenow="' . $loyalty['points'] . '">'
				. '<span style="--shop-progress: ' . intdiv(100 * $loyalty['points'], $next[1]) . '%;"></span></div>'
				. '<p class="shop-muted shop-progress__label">' . $loyalty['points'] . ' of ' . $next[1] . ' points</p>';
		} else {
			$facts .= '<p class="shop-mine__next">You have the highest title.</p>';
		}
		$html .= Ui::box('Your Loyalty', $facts, 'mine');
	}

	// ------------------------------------------------------------------------------------------------- good to know
	$html .= Ui::box('Good to Know', Ui::questions('vip-loyalty', [
		['Can I reach every title without VIP?', 'Yes. Time alone reaches every title, the highest in about ' . intdiv(Loyalty::monthsByTime($top[1]), 12) . ' years; VIP bought only gets you there faster.'],
		['Does loyalty count for all my characters?', 'Yes. The points belong to your account, so every character on it has the same title and bonus.'],
		['Can my points go down?', 'No. Only one thing takes points away: a refunded Founder pack\'s VIP points come off again.'],
		['Does VIP from the team count?', 'No. VIP the team gives (gifts, compensation) adds no loyalty points. VIP bought in the game\'s Store, here or with a Founder pack counts.'],
		// the launch moment from lib/offers.php (the Founder packs' end; deploy/marketing/FACTS.md checks every place)
		['When does loyalty start?', 'At the launch, ' . Ui::eastern(Payments::founderUntil(), 'l j F Y', false) . ': time and VIP from the beta don\'t count.'],
	]), 'know');

	echo $html . '</div>';
})($logged ? $account_logged : null);
