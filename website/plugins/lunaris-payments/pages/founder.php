<?php
/**
 * /founder: the launch supporter packs (owner decision D17), sold until the launch and delivered by the game from then
 * on (server/data/libs/systems/founder.lua). Their exclusive items never come back.
 * Built to be read in seconds (owner, 2026-10-02: "more aesthetic ... very bland"; RubinOT's pages as the model): a
 * short hero with three facts and a jump bar, the three moon-phase packs side by side with every reward pictured and a
 * buy button each, how delivery works (steps, a checkmark list, one "Important" note), questions behind clickable
 * cards, and the buyer's own packs. Prices and contents come from lib/offers.php; the pictures from images/lunaris.
 * (Pages run in MyAAC's global scope: the body is a closure so its variables can't overwrite the template's.)
 */
defined('MYAAC') or die('Direct access not allowed!');

use LunarisPayments\Payments;
use LunarisPayments\Ui;
use LunarisPayments\UserError;

require_once PLUGINS . 'lunaris-payments/lib/bootstrap.php';

$title = 'Founder Packs';

(static function (?OTS_Account $account): void {
	if (!Payments::schemaReady()) { // a page view never migrates: the installer does (Payments::migrate)
		echo Ui::updating('Founder Packs');
		return;
	}
	$onSale = Payments::founderOnSale();
	$launch = Payments::founderUntil();
	$errors = [];

	$package = $_POST['package'] ?? null;
	$provider = $_POST['provider'] ?? '';
	if ($account !== null && $_SERVER['REQUEST_METHOD'] === 'POST' && is_string($package)) {
		csrfProtect();
		try {
			$url = Payments::createOrder((int)$account->getId(), (string)$account->getEMail(), $package, is_string($provider) ? $provider : '', Payments::clientIp());
			header('Location: ' . $url);
			exit;
		} catch (UserError $e) {
			$errors[] = $e->getMessage();
		}
	}

	$e = static fn($text): string => Ui::e($text);
	$here = Ui::here('founder');
	$server = Payments::serverName();
	$providers = Payments::enabledProviders();
	// day first, like every date on the site (wording review S-3): "Sat 12 Dec 2026, 00:00 US Eastern", "12 December 2026"
	$launchText = Ui::eastern($launch, 'D j M Y, H:i');
	$launchDay = Ui::eastern($launch, 'j F Y', false);

	// the visitor's packs: bought and not refunded = "yours" on the pack's card
	$owned = [];
	$mine = [];
	if ($account !== null) {
		foreach (Payments::foundersOfAccount((int)$account->getId()) as $row) {
			$revoked = (bool)(int)$row['revoked'];
			$delivered = (int)$row['delivered_at'] > 0;
			if (!$revoked) {
				$owned[(string)$row['pack']] = $delivered;
			}
			$state = $revoked ? 'Canceled (refunded or charged back)' : ($delivered ? 'Delivered ' . Ui::eastern((int)$row['delivered_at'], 'j M Y', false) : 'Waiting for the launch');
			$mine[] = [$e($row['name']), Ui::date($row['created_at']), $e($state)];
		}
	}

	$html = Ui::styles() . '<div class="shop shop--founder">';
	foreach ($errors as $error) {
		$html .= Ui::notice($e($error), 'error');
	}
	if (Payments::isSandbox()) {
		$html .= Ui::notice('<b>Test mode.</b> Payments go to the providers\' test systems. No real money is charged.');
	}

	// ------------------------------------------------------------------------------------------------- the hero
	$jump = ['packs' => 'The Packs', 'how' => 'How It Works', 'questions' => 'Questions'];
	if ($mine) {
		$jump['yours'] = 'Your Packs';
	}
	if ($onSale) {
		$hero = '<p class="shop-lead">Support ' . $e($server) . ' before it opens. Each pack holds Lunari, a mount and more, and its outfits and mounts are <b>never sold again</b>.</p>'
			. Ui::facts([
				[Ui::moon('full', 32), 'Sold Until the Launch', Ui::localTime($launch, $launchText) . ' &middot; ' . $e(Ui::timeLeft($launch - time())) . ' left'],
				[Ui::item(2854), 'Delivered at Your First Login', 'After the launch, on every character of your account'],
				[Ui::item(2815), 'Refundable Until the Launch', 'See the <a href="' . $e(getLink('refunds')) . '">refund policy</a>'],
			]);
	} else {
		$hero = '<p class="shop-lead"><b>Founder packs are no longer sold.</b> They were sold only until the launch on ' . $e($launchDay) . ', and their outfits and mounts never come back.</p>';
	}
	$html .= Ui::box('Become a Founder', $hero . Ui::jump($here, $jump));

	// ------------------------------------------------------------------------------------------------- the packs
	$cards = '';
	foreach (Payments::founderPacks() as $id => $pack) {
		$best = $id === 'f_fullmoon';
		$rewards = '';
		foreach (Ui::packRewards($pack) as [$pictures, $label]) {
			$rewards .= '<li><span class="shop-reward__pics">' . $pictures . '</span><span class="shop-reward__name">' . $e(tibiaot_title($label)) . '</span></li>';
		}
		if (!$onSale) {
			$buy = '<p class="shop-pack__state">Sold until ' . $e($launchDay) . '</p>';
		} elseif ($account === null) {
			$buy = '<a class="lx-btn lx-btn--gold lx-btn--block" href="' . $e(getLink('account/manage')) . '">Log In to Buy</a>';
		} elseif (isset($owned[$id])) {
			$buy = '<p class="shop-pack__state"><span class="lx-badge lx-badge--good">&#10003; Yours</span>' . ($owned[$id] ? 'Delivered in the game' : 'Delivered at the launch') . '</p>';
		} elseif ($providers === []) {
			$buy = '<p class="shop-pack__state">Opens Soon</p>';
		} else {
			$buy = '<form method="post" action="' . $e(getLink('founder')) . '" style="margin: 0;">' . csrf(true) . '<input type="hidden" name="package" value="' . $e($id) . '"/>'
				. Ui::payButtons($providers) . '</form>';
		}
		$cards .= '<article class="shop-pack' . ($best ? ' shop-pack--best' : '') . '" id="pack-' . $e($id) . '">'
			. ($best ? '<span class="lx-badge lx-badge--gold shop-pack__ribbon">Best Value</span>' : '')
			. '<header class="shop-pack__head">' . Ui::moon(Ui::packPhase((string)$id), 56) . '<h3 class="shop-pack__name">' . $e($pack['name']) . '</h3>'
			. '<p class="shop-pack__price">' . Ui::price((int)$pack['cents'], Payments::currency()) . '</p></header>'
			. '<ul class="shop-rewards">' . $rewards . '</ul>'
			. '<div class="shop-pack__buy">' . $buy . '</div></article>';
	}
	$foot = Ui::payMarks($providers)
		. '<p class="shop-muted shop-packs-foot">Prices in US dollars. By buying you accept the <a href="' . $e(getLink('terms')) . '">Terms of Service</a> and the <a href="' . $e(getLink('refunds')) . '">refund policy</a>. <a href="' . $e(getLink('where-your-money-goes')) . '">Where Your Money Goes</a></p>';
	$html .= Ui::box('The Packs', '<div class="shop-packs">' . $cards . '</div>' . $foot, 'packs');

	// ------------------------------------------------------------------------------------------------- how it works
	$steps = [
		[Ui::item(3505), 'Log In', $account === null ? 'No account yet? Making one takes a minute.' : 'You are logged in.',
			$account === null ? '<a class="lx-btn" href="' . $e(getLink('account/manage')) . '">Log In</a>' : ''],
		[Ui::coin(32), 'Pick a Pack and Pay', 'PayPal or card. Each pack once per account.', '<a class="lx-btn" href="' . $e($here . '#packs') . '">See the Packs</a>'],
		[Ui::item(9604), 'Log In After the Launch', 'From ' . $e(Ui::eastern($launch, 'j F', false)) . ' your pack waits at your first login.', '<a class="lx-btn" href="' . $e(getLink('downloads')) . '">Download</a>'],
	];
	// wording review W-44: who gets what and when is in the facts at the top and the questions below, "each pack once
	// per account" in step 2; the promise stays whole here (Where Your Money Goes and FACTS.md: "never sold or given again")
	$how = Ui::steps($steps) . Ui::check([
		'The outfits and mounts are never sold or given again.',
		'Every pack you buy is delivered in full.',
	]) . Ui::important('a pack can be refunded only until the launch. Once it is delivered in the game, it can\'t be (<a href="' . $e(getLink('refunds')) . '">refund policy</a>).');
	$html .= Ui::box('How It Works', $how, 'how');

	// ------------------------------------------------------------------------------------------------- questions
	$html .= Ui::box('Questions', Ui::questions('founder-faq', [
		['What is the Founder mark?', 'Other players see <b>"He is a Full Moon Founder."</b> (or Crescent, Half Moon) when they look at you, and your character page shows it too. With several packs, the biggest one shows.'],
		['Which characters get the items?', 'Every character on your account, also the ones you make later: each gets the outfits, mounts and the mark at its first login. The Lunari and VIP days come once per account.'],
		['What happens after the launch?', 'The packs are gone for good. They are never sold again, and their outfits and mounts never come back to the store.'],
		['Can I get my money back?', 'Until the launch, yes (<a href="' . $e(getLink('refunds')) . '">refund policy</a>). A refunded pack\'s outfits, mounts and mark are taken away again.'],
	]), 'questions');

	// ------------------------------------------------------------------------------------------------- yours
	if ($mine) {
		$html .= Ui::box('Your Founder Packs', Ui::table($mine, ['Pack', 'Bought (US Eastern)', 'Status']), 'yours');
	}

	echo $html . '</div>' . Ui::localTimeScript();
})($logged ? $account_logged : null);
