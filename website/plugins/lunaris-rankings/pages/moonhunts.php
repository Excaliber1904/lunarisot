<?php
/**
 * /moonhunts: LunarisOT's own task system (Phase 3 #5, D27). Built to be read in seconds (owner, 2026-10-01: pictures,
 * short steps, no walls of text; RubinOT's wiki and guide as the model): Orion and four facts with Tibia sprites, a
 * jump bar, the four steps, a short "good to know" list, the rank ladder, the shop as picture cards, the six lists
 * behind buttons (one list shown at a time; without JavaScript all of them), the top hunters, and for a logged-in
 * visitor their characters right after the top. Everything comes from what the game wrote at its last start
 * (lunaris-rankings/lib/MoonHunts.php). The icons are item sprites we host (images/items, images/monsters) and the
 * outfit service the site already uses.
 * (Pages run in MyAAC's global scope: the body is a closure so its variables can't overwrite the template's.)
 */
defined('MYAAC') or die('Direct access not allowed!');

use LunarisEvents\Ui;
use LunarisRankings\HallOfFame;
use LunarisRankings\MoonHunts;

require_once PLUGINS . 'lunaris-rankings/lib/bootstrap.php';

$title = 'Moon Hunts';

echo (static function (): string {
	global $logged, $account_logged;
	if (!MoonHunts::ready()) {
		return Ui::box('Moon Hunts', '<p>The Moon Hunts open when the game server starts with them.</p>');
	}
	$meta = MoonHunts::meta();
	$ranks = MoonHunts::ranks();
	$offers = MoonHunts::offers();
	$lists = MoonHunts::lists();
	$vocations = config('vocations') ?? [];
	$slots = (int)($meta['slots'] ?? 3);
	$rest = (int)($meta['rest_hours'] ?? 20);
	$share = (float)($meta['exp_share'] ?? 0.25);
	$wildcards = (int)($meta['wildcards_per_week'] ?? 10);
	$shareText = abs($share - 0.25) < 0.001 ? 'a quarter' : ((int)round($share * 100)) . '%';
	$hunts = array_sum(array_map('count', $lists));
	$firstLevel = $lists ? reset($lists)[0]['level'] : 8;
	$lastLevel = $lists ? end($lists)[0]['level'] : 500;
	$e = static fn($text): string => Ui::e($text);
	// MyAAC sets <base href> to the site root, so a bare "#how" would open the home page: anchors carry this page's path.
	// Only this page's own path: MyAAC also serves the page under any path with ?subtopic=moonhunts, and a request for
	// "//other.site/?subtopic=moonhunts" made every jump link point at the other site.
	$here = (string)strtok((string)($_SERVER['REQUEST_URI'] ?? ''), '?#');
	$here = preg_match('#^/(index\.php/)?moonhunts/?$#', $here) ? rtrim($here, '/') : '/moonhunts';
	$item = static fn(int $id, string $class = ''): string => '<img class="mh-sprite' . ($class !== '' ? ' ' . $class : '') . '" src="' . Ui::e(setting('core.item_images_url') . $id . setting('core.item_images_extension')) . '" alt=""/>';
	$mark = $item(25975, 'mh-mark'); // the moon mirror: the Moon Mark symbol everywhere on the page
	$rankName = [];
	foreach ($ranks as $rank) {
		$rankName[$rank['position']] = $rank['name'];
	}
	// the page's picture: a werewolf (moon and hunt in one; our hosted creature pictures are drawn whole, the outfit
	// service cuts Orion's hunter outfit at the edges)
	$orion = HallOfFame::picture('werewolf') ?? '';

	// the site's colours (templates/tibiacom/lunaris.css: parchment, ink, navy bands, gold), with fallbacks
	$html = '<style>
.mh { color: var(--lx-ink, #2b2115); }
.mh .InnerTableContainer { padding: 8px 10px; box-sizing: border-box; }
.mh p { margin: 4px 0 8px; line-height: 1.5; }
.mh .wrap { overflow-x: auto; }
.mh .muted { color: var(--lx-ink-soft, #5c4a33); font-size: 12.5px; }
.mh .mh-sprite { width: 32px; height: 32px; image-rendering: pixelated; vertical-align: middle; flex: none; }
.mh .mh-mark { width: 18px; height: 18px; margin: -3px 1px 0 0; }
.mh-hero { display: flex; align-items: center; gap: 14px; margin-bottom: 10px; }
.mh-hero .orion { width: 96px; height: 96px; flex: none; background: var(--lx-paper-3, #e7d6b8); border: 1px solid rgba(120, 88, 36, .35); border-radius: 6px; overflow: hidden; }
.mh-hero .orion img { display: block; width: 96px; height: 96px; object-fit: contain; image-rendering: pixelated; }
.mh-hero .pitch { font-size: 14.5px; line-height: 1.55; }
.mh-cards { display: grid; grid-template-columns: repeat(auto-fill, minmax(150px, 1fr)); gap: 8px; }
.mh-card > div { min-width: 0; }
.mh-card { display: flex; align-items: center; gap: 8px; background: var(--lx-paper-2, #f1e0c6); border: 1px solid rgba(120, 88, 36, .3); border-radius: 6px; padding: 8px; box-shadow: 0 1px 0 rgba(90, 40, 0, .1); }
.mh-card b { display: block; font-size: 14px; }
.mh-card span { display: block; font-size: 12.5px; color: var(--lx-ink-soft, #5c4a33); line-height: 1.35; }
.mh-jump { display: flex; flex-wrap: wrap; gap: 6px; margin: 10px 0 2px; }
.mh-jump a { display: inline-flex; align-items: center; min-height: 30px; padding: 2px 12px; box-sizing: border-box; background: var(--lx-paper-3, #e7d6b8); border: 1px solid rgba(120, 88, 36, .35); border-radius: 999px; font-size: 13px; font-weight: 600; text-decoration: none; transition: background-color .15s ease, color .15s ease; }
.mh-jump a:hover { background: var(--lx-band-bottom, #1b2340); border-color: var(--lx-gold, #d9b45a); color: var(--lx-cream, #f3eedb); text-decoration: none; }
.mh-steps { display: grid; grid-template-columns: repeat(auto-fill, minmax(150px, 1fr)); gap: 8px; margin-bottom: 10px; }
.mh-step { position: relative; background: var(--lx-paper-2, #f1e0c6); border: 1px solid rgba(120, 88, 36, .3); border-radius: 6px; padding: 10px 8px 8px; text-align: center; }
.mh-step .n { position: absolute; top: 6px; left: 6px; width: 22px; height: 22px; line-height: 22px; border-radius: 50%; background: var(--lx-band-bottom, #1b2340); box-shadow: 0 0 0 1px var(--lx-gold, #d9b45a); color: var(--lx-cream, #f3eedb); font-size: 12px; font-weight: bold; }
.mh-step .mh-sprite { width: 48px; height: 48px; }
.mh-step b { display: block; margin: 4px 0 2px; font-size: 14px; }
.mh-step span { display: block; font-size: 12.5px; line-height: 1.45; }
.mh-good { margin: 0; padding: 0; list-style: none; columns: 2 300px; column-gap: 18px; }
.mh-good li { padding: 2px 0 2px 20px; position: relative; break-inside: avoid; font-size: 13px; }
.mh-good li::before { content: "\2713"; position: absolute; left: 2px; color: #2e7d32; font-weight: bold; }
.mh-ladder { display: grid; grid-template-columns: repeat(auto-fill, minmax(104px, 1fr)); gap: 6px; }
.mh-rank { background: var(--lx-paper-2, #f1e0c6); border: 1px solid rgba(120, 88, 36, .3); border-radius: 6px; padding: 6px; text-align: center; }
.mh-rank b { display: block; font-size: 13px; }
.mh-rank .need { font-size: 12.5px; margin: 2px 0 4px; white-space: nowrap; }
.mh-rank .opens { display: flex; flex-wrap: wrap; justify-content: center; align-items: flex-end; gap: 4px; min-height: 48px; }
.mh-rank .opens img { max-width: 48px; max-height: 48px; image-rendering: pixelated; }
.mh-rank.top { background: linear-gradient(180deg, var(--lx-band-top, #2e3a6b), var(--lx-band-bottom, #1b2340)); color: var(--lx-cream, #f3eedb); border-color: var(--lx-gold, #d9b45a); }
.mh-rank.top .need { color: var(--lx-gold-light, #f0d68a); }
.mh-rank { position: relative; }
.mh-rank.you { outline: 2px solid #2e7d32; outline-offset: -1px; }
.mh-rank .mh-badge.first { position: absolute; top: -8px; right: 4px; }
.mh-shop h3 { margin: 12px 0 6px; padding-bottom: 3px; border-bottom: 1px solid rgba(120, 88, 36, .35); font-family: var(--lx-title, Georgia, serif); font-size: 16px; font-weight: normal; letter-spacing: .3px; }
.mh-shop h3:first-child { margin-top: 2px; }
.mh-offers { display: grid; grid-template-columns: repeat(auto-fill, minmax(180px, 1fr)); gap: 8px; }
.mh-offer { display: flex; align-items: center; gap: 8px; background: var(--lx-paper-2, #f1e0c6); border: 1px solid rgba(120, 88, 36, .3); border-radius: 6px; padding: 6px; }
.mh-offer .pic { width: 64px; height: 64px; flex: none; display: flex; align-items: center; justify-content: center; background: var(--lx-paper-3, #e7d6b8); border-radius: 4px; }
.mh-offer .pic img { max-width: 64px; max-height: 64px; image-rendering: pixelated; }
.mh-offer b { display: block; font-size: 13px; line-height: 1.3; }
.mh-offer > div:last-child { min-width: 0; }
.mh-offer .price { font-size: 13px; line-height: 1.6; }
.mh-offer.wide { grid-column: span 2; }
.mh-offer .lines { display: grid; grid-template-columns: auto auto 1fr; gap: 2px 8px; align-items: center; font-size: 12.5px; margin-top: 2px; }
.mh-offer .lines .p { white-space: nowrap; }
.mh-badge { display: inline-block; padding: 0 7px; border-radius: 999px; background: var(--lx-band-bottom, #1b2340); color: var(--lx-cream, #f3eedb); font-size: 11.5px; font-weight: 600; line-height: 1.7; white-space: nowrap; }
.mh .mh-badge.first { background: #2e7d32; color: #fff; }
.mh-lists { display: grid; grid-template-columns: repeat(auto-fill, minmax(104px, 1fr)); gap: 6px; margin-bottom: 8px; }
.mh-lists a { display: block; text-align: center; padding: 7px 4px; background: var(--lx-paper-2, #f1e0c6); border: 1px solid rgba(120, 88, 36, .3); border-radius: 6px; text-decoration: none; line-height: 1.3; transition: background-color .15s ease, border-color .15s ease; }
.mh-lists a:hover { border-color: var(--lx-gold, #d9b45a); text-decoration: none; }
.mh-lists a b { display: block; font-size: 14px; }
.mh-lists a span { font-size: 12.5px; color: var(--lx-ink-soft, #5c4a33); }
.mh-lists a span.mine { display: block; margin-top: 2px; color: #2e7d32; font-weight: bold; }
.mh-lists a.on span.mine { color: #9be29f; }
.mh-lists a.on { background: linear-gradient(180deg, var(--lx-band-top, #2e3a6b), var(--lx-band-bottom, #1b2340)); border-color: var(--lx-gold, #d9b45a); }
.mh-lists a.on b { color: var(--lx-cream, #f3eedb); }
.mh-lists a.on span { color: var(--lx-gold-light, #f0d68a); }
.mh-js .mh-list { display: none; }
.mh-js .mh-list.on { display: block; }
.mh-list h3 { margin: 6px 0; font-family: var(--lx-title, Georgia, serif); font-size: 16px; font-weight: normal; }
.mh .mh-list td, .mh #yours td, .mh #top td { vertical-align: middle; }
.mh-hunt { display: flex; align-items: center; gap: 8px; }
.mh-hunt .pic { width: 48px; height: 48px; flex: none; display: flex; align-items: center; justify-content: center; }
.mh-hunt .pic img { max-width: 48px; max-height: 48px; image-rendering: pixelated; }
.mh-hunt b { font-size: 14px; }
.mh-hunt .who { font-size: 12.5px; color: var(--lx-ink-soft, #5c4a33); line-height: 1.4; }
.mh .num { text-align: right; white-space: nowrap; }
.mh .bar { display: inline-block; width: 90px; height: 8px; background: #E2D2B4; border-radius: 4px; vertical-align: middle; overflow: hidden; }
.mh .bar span { display: block; height: 100%; background: #3f6b8f; }
.mh .bar.done span { background: #2e7d32; }
</style><div class="mh" id="mh" data-url="' . $e($here) . '">';

	// ---------------------------------------------------------------------------------------- the top
	$facts = [
		[16277, "Adventurers' Guild", 'Reach it from any temple'],
		[2815, $hunts . ' hunts', count($lists) . ' lists, level ' . number_format($firstLevel) . '-' . number_format($lastLevel) . '+'],
		[12260, $slots . ' at once', 'Your party\'s kills count too'],
		[2906, $rest . ' h rest', 'before you can take the same hunt again'], // per hunt (wording review W-47)
	];
	$cards = '';
	foreach ($facts as [$icon, $title, $line]) {
		$cards .= '<div class="mh-card">' . $item($icon) . '<div><b>' . $e($title) . '</b><span>' . $e($line) . '</span></div></div>';
	}
	$jump = ['how' => 'How It Works', 'ranks' => 'Ranks', 'shop' => 'Shop', 'hunts' => 'The Hunts', 'top' => 'Top Hunters'];
	$yours = [];
	$bestEarned = -1; // the visitor's best character (logged in): its rank is marked on the ladder
	$bestLevel = 0; // and the list its level reaches opens first
	if ($logged && $account_logged) {
		foreach (MoonHunts::accountCharacters((int)$account_logged->getId()) as $character) {
			$yours[] = ['character' => $character, 'data' => MoonHunts::ofCharacter($character['id'])];
		}
		if ($yours) {
			$jump = ['yours' => 'Your characters'] + $jump;
		}
		foreach ($yours as ['character' => $character, 'data' => $data]) {
			$bestEarned = max($bestEarned, $data['earned'] ?? 0);
			$bestLevel = max($bestLevel, $character['level']);
		}
	}
	$top = '<div class="mh-hero">' . ($orion !== '' ? '<div class="orion"><img src="' . $e($orion) . '" alt=""/></div>' : '')
		. '<div class="pitch">Orion the Moonhunter sends you on hunts. Finish one for <b>experience</b> and <b>' . $mark . 'Moon Marks</b>. Marks raise your hunter rank and buy outfits and mounts that no coins can buy.</div></div>'
		. '<div class="mh-cards">' . $cards . '</div>'
		. '<div class="mh-jump">' . implode('', array_map(static fn($id, $label) => '<a href="' . Ui::e($here) . '#' . $id . '">' . Ui::e($label) . '</a>', array_keys($jump), $jump)) . '</div>';
	$html .= Ui::box('Orion the Moonhunter', $top, 'top-of-page'); // not "Moon Hunts" again: the page's own title says that

	// ---------------------------------------------------------------------------------------- your characters
	if ($yours) {
		$rows = [];
		foreach ($yours as ['character' => $character, 'data' => $data]) {
			if ($data === null) {
				$rows[] = [$e($character['name']), '<span class="muted">No hunt yet</span>', '', ''];
				continue;
			}
			$rank = MoonHunts::rankOf($data['earned'], $ranks);
			$running = [];
			foreach ($data['running'] as $hunt) {
				$done = $hunt['kills'] >= $hunt['needed'];
				$percent = $hunt['needed'] > 0 ? (int)floor($hunt['kills'] * 100 / $hunt['needed']) : 0;
				$running[] = $e($hunt['name']) . ' <span class="bar' . ($done ? ' done' : '') . '"><span style="width: ' . $percent . '%"></span></span> ' . number_format($hunt['kills']) . ' of ' . number_format($hunt['needed']) . ($done ? ' <span class="mh-badge first">claim</span>' : '');
			}
			$rows[] = ['<b>' . $e($character['name']) . '</b><br/><span class="mh-badge">' . $e($rank['name']) . '</span>', $running ? implode('<br/>', $running) : '<span class="muted">none running</span>',
				'<span class="num">' . $mark . number_format($data['marks']) . '</span><br/><span class="muted">' . number_format($data['earned']) . ' earned = ' . number_format($data['marks']) . ' + ' . number_format($data['spent']) . ' spent</span>', number_format($data['finished'])];
		}
		$html .= Ui::box('Your Characters', '<div class="wrap">' . Ui::table($rows, ['Character', 'Running Hunts', 'Moon Marks', 'Finished'], ['24%', '42%', '22%']) . '</div><p class="muted">Marks change the moment you claim or buy. Kills are saved at least every minute while you play.</p>', 'yours');
	}

	// ---------------------------------------------------------------------------------------- how it works
	$steps = [
		[16277, 'Go to Orion', 'Use the Adventurer\'s Stone in a temple. Orion is in the guild hall.'],
		[2815, 'Pick a hunt', 'Say "hi", then "hunt". Any list up to your level.'],
		[12260, 'Hunt', 'Kill the creatures shown. Your summons and a sharing party count too.'],
		[22083, 'Claim', 'Back at Orion, say "claim": experience and Moon Marks.'],
	];
	$stepHtml = '';
	foreach ($steps as $i => [$icon, $title, $line]) {
		$stepHtml .= '<div class="mh-step"><span class="n">' . ($i + 1) . '</span>' . $item($icon) . '<b>' . $e($title) . '</b><span>' . $e($line) . '</span></div>';
	}
	$good = [
		'The first time you finish a hunt: <b>double</b> Moon Marks.',
		'Experience: ' . $e($shareText) . ' of the hunt\'s base experience, times your stage.',
		'No gold reward: the loot from the kills is your gold.',
		'Drop a hunt any time: its kills are kept.',
		'Track it in the Quest Log or with <b>!hunt</b>.',
		'Kills also count for Grizzly Adams, prey and the bestiary.',
	];
	$html .= Ui::box('How It Works', '<div class="mh-steps">' . $stepHtml . '</div><ul class="mh-good"><li>' . implode('</li><li>', $good) . '</li></ul>', 'how');

	// ---------------------------------------------------------------------------------------- ranks
	$opens = [];
	foreach ($offers as $offer) {
		if ((string)$offer['kind'] === 'addon') {
			continue; // the outfit's picture stands for its addons
		}
		$picture = MoonHunts::offerPicture($offer);
		if ($picture !== null) {
			$opens[(int)$offer['rank']][] = '<img src="' . $e($picture) . '" alt="" title="' . $e($offer['name']) . '"/>';
		}
	}
	$ladder = '';
	$youRank = $bestEarned >= 0 ? MoonHunts::rankOf($bestEarned, $ranks)['position'] : 0;
	foreach ($ranks as $i => $rank) {
		$isTop = $i === count($ranks) - 1;
		$isYou = $rank['position'] === $youRank;
		$ladder .= '<div class="mh-rank' . ($isTop ? ' top' : '') . ($isYou ? ' you' : '') . '">' . ($isYou ? '<span class="mh-badge first">You</span>' : '') . '<b>' . $e($rank['name']) . '</b><div class="need">' . ($rank['earned'] === 0 ? 'Start' : $mark . number_format($rank['earned'])) . '</div><div class="opens">' . implode('', $opens[$rank['position']] ?? []) . '</div></div>';
	}
	$html .= Ui::box('Hunter Ranks', '<div class="mh-ladder">' . $ladder . '</div><p class="muted">Your rank counts every Moon Mark you ever earned: spending never lowers it. The pictures show what each rank opens in the shop. The first to become a Moonhunter, Night Warden and Lunar Legend enter the <a href="' . getLink('halloffame') . '#hunting">Hall of Fame</a>.</p>', 'ranks');

	// ---------------------------------------------------------------------------------------- shop
	$groups = ['mount' => [], 'outfit' => [], 'extra' => []];
	$total = 0;
	$outfits = [];
	foreach ($offers as $offer) {
		$kind = (string)$offer['kind'];
		if ($kind !== 'wildcards') {
			$total += (int)$offer['price'];
		}
		if ($kind === 'outfit' || $kind === 'addon') {
			$outfits[(int)$offer['look_male']][] = $offer;
		} elseif ($kind === 'mount') {
			$groups['mount'][] = $offer;
		} else {
			$groups['extra'][] = $offer;
		}
	}
	$priceLine = static fn(array $offer): string => '<div class="price">' . $mark . number_format((int)$offer['price']) . ' <span class="mh-badge">' . Ui::e($rankName[(int)$offer['rank']] ?? '') . '</span></div>';
	$card = static function (array $offer, string $body, ?int $addons = null, bool $wide = false) use ($e): string {
		$picture = MoonHunts::offerPicture($offer, $addons);
		return '<div class="mh-offer' . ($wide ? ' wide' : '') . '"><div class="pic">' . ($picture ? '<img src="' . $e($picture) . '" alt=""/>' : '<img src="' . $e(setting('core.item_images_url') . '25975' . setting('core.item_images_extension')) . '" alt=""/>') . '</div><div>' . $body . '</div></div>';
	};
	$shop = '<h3>Mounts</h3><div class="mh-offers">';
	foreach ($groups['mount'] as $offer) {
		$shop .= $card($offer, '<b>' . $e($offer['name']) . '</b>' . $priceLine($offer));
	}
	$shop .= '</div><h3>Outfits</h3><div class="mh-offers">';
	foreach ($outfits as $set) {
		$base = $set[0];
		$lines = [];
		foreach ($set as $offer) {
			$label = (string)$offer['kind'] === 'addon' ? 'Addon ' . (int)$offer['addon'] : 'Outfit';
			$lines[] = '<span>' . $e($label) . '</span><span class="p">' . $mark . number_format((int)$offer['price']) . '</span><span><span class="mh-badge">' . $e($rankName[(int)$offer['rank']] ?? '') . '</span></span>';
		}
		$shop .= $card($base, '<b>' . $e($base['name']) . '</b><div class="lines">' . implode('', $lines) . '</div>', 3, true); // pictured with both addons
	}
	$shop .= '</div><h3>Extras</h3><div class="mh-offers">';
	foreach ($groups['extra'] as $offer) {
		$note = (string)$offer['kind'] === 'wildcards' ? 'At most ' . $wildcards . ' a week' : 'Bound to you, in the Store inbox';
		$shop .= $card($offer, '<b>' . $e($offer['name']) . '</b>' . $priceLine($offer) . '<span class="muted">' . $e($note) . '</span>');
	}
	$shop .= '</div><p class="muted">Earned only: none of this is sold for Lunari. Everything together: ' . $mark . number_format($total) . ' Moon Marks.</p>';
	$html .= Ui::box("Orion's Shop", '<div class="mh-shop">' . $shop . '</div>', 'shop');

	// ---------------------------------------------------------------------------------------- the hunts
	$buttons = '';
	$sections = '';
	foreach ($lists as $number => $list) {
		$first = $list[0];
		$mine = $bestLevel >= $first['level'] && ($lists[$number + 1][0]['level'] ?? PHP_INT_MAX) > $bestLevel;
		$buttons .= '<a href="' . $e($here) . '#list' . $number . '" data-list="' . $number . '"' . ($mine ? ' data-mine="1"' : '') . '><b>List ' . $number . '</b><span>Level ' . number_format($first['level']) . '+ &middot; ' . count($list) . ' hunts</span>' . ($mine ? '<span class="mine">Your Level</span>' : '') . '</a>';
		$rows = [];
		foreach ($list as $hunt) {
			$pictures = array_values(array_filter(array_map([HallOfFame::class, 'picture'], $hunt['creatures'])));
			$picture = $pictures ? '<img src="' . $e($pictures[0]) . '" alt=""/>' : '';
			$rows[] = ['<div class="mh-hunt"><div class="pic">' . $picture . '</div><div><b>' . $e($hunt['name']) . '</b><div class="who">' . $e(implode(', ', $hunt['creatures'])) . '</div></div></div>',
				'<span class="num">' . number_format($hunt['kills']) . '</span>',
				'<span class="num">' . $mark . $hunt['marks'] . '</span> <span class="mh-badge first" title="The first time you finish it">First time: ' . ($hunt['marks'] * 2) . '</span>'];
		}
		$sections .= '<div class="mh-list" id="list' . $number . '"><h3>List ' . $number . ': From Level ' . number_format($first['level']) . '</h3><div class="wrap">' . Ui::table($rows, ['Hunt (Any of These Creatures)', 'Kills', 'Moon Marks'], ['62%', '10%']) . '</div></div>';
	}
	$html .= Ui::box('The Hunts', '<p class="muted">Pick a list. You can take the hunts of your level\'s list and of every list below it.</p><div class="mh-lists">' . $buttons . '</div>' . $sections, 'hunts');

	// ---------------------------------------------------------------------------------------- top hunters
	$rows = [];
	foreach (MoonHunts::top(10) as $i => $r) {
		$rank = MoonHunts::rankOf((int)$r['earned'], $ranks);
		$rows[] = [(string)($i + 1), '<a href="' . $e(getPlayerLink((string)$r['name'], false)) . '">' . $e($r['name']) . '</a><br/><span class="muted">Level ' . number_format((int)$r['level']) . ' ' . $e($vocations[(int)$r['vocation']] ?? '') . '</span>', '<span class="mh-badge">' . $e($rank['name']) . '</span>', '<span class="num">' . $mark . number_format((int)$r['earned']) . '</span>', '<span class="num">' . number_format((int)$r['finished']) . '</span>'];
	}
	$html .= Ui::box('Top Hunters', $rows
		? '<div class="wrap">' . Ui::table($rows, ['#', 'Name', 'Rank', 'Moon Marks Earned', 'Hunts Finished'], ['6%', '40%']) . '</div><p class="muted">All of them: <a href="' . getLink('highscores') . '/moonmarks">Highscores, Moon Marks</a>. The same Moon Marks: the character created first is higher.</p>'
		: '<div class="lx-empty"><img src="images/items/25975.png" width="32" height="32" alt=""/><p><b>No hunter yet.</b> The first hunt finished opens the list.</p></div>', 'top');

	// one list at a time (RubinOT's room buttons); without JavaScript every list stays open
	$html .= '<script>
(function () {
	var root = document.getElementById("mh");
	if (!root) { return; }
	var buttons = root.querySelectorAll(".mh-lists a"), lists = root.querySelectorAll(".mh-list");
	function show(n, scroll) {
		var shown = false;
		lists.forEach(function (l) { var on = l.id === "list" + n; l.classList.toggle("on", on); shown = shown || on; });
		if (!shown) { return false; }
		buttons.forEach(function (b) { b.classList.toggle("on", b.getAttribute("data-list") === String(n)); });
		if (scroll) { document.getElementById("hunts").scrollIntoView({ behavior: "smooth" }); }
		return true;
	}
	root.classList.add("mh-js");
	buttons.forEach(function (b) {
		b.addEventListener("click", function (ev) {
			ev.preventDefault();
			show(b.getAttribute("data-list"), false);
			if (history.replaceState) { history.replaceState(null, "", root.getAttribute("data-url") + "#list" + b.getAttribute("data-list")); }
		});
	});
	var m = /^#list(\d+)$/.exec(location.hash);
	var mine = root.querySelector(".mh-lists a[data-mine]");
	if (!(m && show(m[1], true))) { show(mine ? mine.getAttribute("data-list") : (buttons.length ? buttons[0].getAttribute("data-list") : 1), false); }
})();
</script>';

	return $html . '</div>';
})();
