<?php
/**
 * What the website sells (owner decisions, deploy/LAUNCH-PLAN.md).
 *   coins: D15 coin price ladder, $0.04 per coin, bonus coins on the bigger packs (USD cents)
 *   vip:   D12 VIP prices in coins per number of days, the same as the in-game VIP Shop
 *          (server/data/modules/scripts/gamestore/catalog/premium_time.lua; deploy/tests/p2_payments.php checks both match)
 *   founder: D17 launch supporter packs, sold on the website until the launch (D8, server time) and delivered by the
 *          game from then on (server/data/libs/systems/founder.lua). Their outfits and mounts (tournament exclusives,
 *          out of the store per D11) are never sold or given again. Outfits are [male, female] look types.
 */

defined('MYAAC') or die('Direct access not allowed!');

return [
	'currency' => 'USD',
	'coins' => [
		'p250' => ['coins' => 250, 'bonus' => 0, 'cents' => 999],
		'p750' => ['coins' => 750, 'bonus' => 40, 'cents' => 2999],
		'p1500' => ['coins' => 1500, 'bonus' => 150, 'cents' => 5999],
		'p3000' => ['coins' => 3000, 'bonus' => 450, 'cents' => 11999],
		'p6000' => ['coins' => 6000, 'bonus' => 1200, 'cents' => 23999],
	],
	'vip' => [
		30 => 300,
		90 => 850,
		180 => 1600,
		360 => 3000,
	],
	'founder' => [
		'until' => '2026-12-12 00:00',
		'packs' => [
			'f_crescent' => ['name' => 'Crescent', 'cents' => 1999, 'coins' => 500, 'vip_days' => 0,
				'mounts' => ['Jousting Eagle' => 145], 'outfits' => []],
			'f_halfmoon' => ['name' => 'Half Moon', 'cents' => 4999, 'coins' => 1300, 'vip_days' => 0,
				'mounts' => ['Jousting Eagle' => 145], 'outfits' => ['Lion of War' => [1206, 1207]]],
			'f_fullmoon' => ['name' => 'Full Moon', 'cents' => 9999, 'coins' => 2700, 'vip_days' => 30,
				'mounts' => ['Jousting Eagle' => 145, 'Cerberus Champion' => 146], 'outfits' => ['Lion of War' => [1206, 1207]]],
		],
	],
];
