<?php
/**
 * LunarisOT Founder Packs box (replaces the template's premium box): the three packs and their prices from
 * plugins/lunaris-payments/lib/offers.php (read only), "sold until the launch, N days left" and a link to /founder.
 * The packs are sold until the launch at 00:00 US Eastern (offers.php 'until', server time = New York); the box goes
 * away after that. Not on the home page (its landing shows the packs) or on /founder itself.
 */
defined('MYAAC') or die('Direct access not allowed!');

$lxOffersFile = PLUGINS . 'lunaris-payments/lib/offers.php';
if (!is_file($lxOffersFile) || !empty($lxHome) || PAGE === 'founder') {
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
	$left = $until->getTimestamp() - (function_exists('tibiaot_now') ? tibiaot_now() : time());
	if ($left <= 0) {
		return;
	}
	// whole days, like the home page's countdown (70 days and 12 hours = "70 days left"); the last day in hours
	$wait = $left >= 86400 ? intdiv($left, 86400) . (intdiv($left, 86400) === 1 ? ' day' : ' days')
		: (int)ceil($left / 3600) . ((int)ceil($left / 3600) === 1 ? ' hour' : ' hours');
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
		'wait' => $wait,
		'link' => getLink('founder'),
	]);
})($lxOffersFile);
