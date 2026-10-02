<?php
/**
 * LunarisOT Founder Packs box (replaces the template's premium box): the three packs and their prices from
 * plugins/lunaris-payments/lib/offers.php (read only), "sold until the launch, N days left" and a link to /founder.
 * The packs are sold until the launch at 00:00 US Eastern (offers.php 'until', server time = New York); the box goes
 * away after that.
 */
defined('MYAAC') or die('Direct access not allowed!');

$lxOffersFile = PLUGINS . 'lunaris-payments/lib/offers.php';
if (!is_file($lxOffersFile)) {
	return;
}

(static function (string $offersFile): void {
	global $twig;
	$offers = require $offersFile;
	$founder = $offers['founder'] ?? null;
	if (!is_array($founder) || empty($founder['packs']) || empty($founder['until'])) {
		return;
	}
	try {
		$until = new DateTimeImmutable((string)$founder['until'], new DateTimeZone('America/New_York'));
	} catch (Exception) {
		return;
	}
	$left = $until->getTimestamp() - time();
	if ($left <= 0) {
		return;
	}
	$days = (int)ceil($left / 86400);
	$currency = (string)($offers['currency'] ?? 'USD');
	$phases = ['f_crescent' => 'crescent', 'f_halfmoon' => 'half', 'f_fullmoon' => 'full'];
	$packs = [];
	foreach ($founder['packs'] as $id => $pack) {
		$packs[] = [
			'name' => (string)$pack['name'],
			'price' => ($currency === 'USD' ? '$' : '') . number_format(((int)$pack['cents']) / 100, 2) . ($currency === 'USD' ? '' : ' ' . $currency),
			'phase' => $phases[$id] ?? 'full',
		];
	}
	$twig->display('founder.html.twig', [
		'packs' => $packs,
		'days' => $days,
		'link' => getLink('founder'),
		// the home page's landing has the packs in the middle: on a phone, where the boxes come after it, this one hides
		'home' => PAGE === 'news' && !isset($_GET['archive']),
	]);
})($lxOffersFile);
