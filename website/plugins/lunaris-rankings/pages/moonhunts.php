<?php
/**
 * /moonhunts: LunarisOT's own task system (Phase 3 #5, D27). How it works, the hunter ranks, Orion's shop, the six
 * lists with every hunt and its creatures, the top hunters and, for a logged-in visitor, their characters' Marks and
 * running hunts. Everything comes from what the game wrote at its last start (lunaris-rankings/lib/MoonHunts.php).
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
	$marks = static fn(int $n): string => number_format($n) . ' Moon Mark' . ($n === 1 ? '' : 's');
	$hunts = 0;
	foreach ($lists as $list) {
		$hunts += count($list);
	}

	$html = '<style>
.lunaris-mh p { margin: 4px 0 8px; }
.lunaris-mh ul { margin: 4px 0 8px 18px; padding: 0; }
.lunaris-mh li { margin: 2px 0; }
.lunaris-mh .wrap { overflow-x: auto; }
.lunaris-mh .lunaris-muted { color: #6b5a3e; font-size: 10px; }
.lunaris-mh .tabs { display: flex; flex-wrap: wrap; gap: 4px; margin-bottom: 8px; }
.lunaris-mh .tabs a { padding: 3px 8px; background: #E2D2B4; border-radius: 3px; }
.lunaris-mh .creatures { display: flex; flex-wrap: wrap; gap: 2px 8px; }
.lunaris-mh .creature { display: inline-flex; align-items: center; gap: 3px; white-space: nowrap; }
.lunaris-mh .creature img { width: 32px; height: 32px; object-fit: scale-down; image-rendering: pixelated; }
.lunaris-mh .offer { display: flex; align-items: center; gap: 6px; }
.lunaris-mh .offer img { width: 64px; height: 64px; object-fit: scale-down; image-rendering: pixelated; flex: none; }
.lunaris-mh .offer img.small { width: 32px; height: 32px; }
.lunaris-mh .bar { display: inline-block; width: 120px; height: 8px; background: #E2D2B4; border-radius: 4px; vertical-align: middle; overflow: hidden; }
.lunaris-mh .bar span { display: block; height: 100%; background: #3f6b8f; }
</style><div class="lunaris-mh">';

	// ---------------------------------------------------------------------------------------- how it works
	$levels = [];
	foreach ($lists as $list) {
		$levels[] = number_format($list[0]['level']);
	}
	$last = array_pop($levels);
	$levelText = $levels ? implode(', ', $levels) . ' and ' . $last : (string)$last;
	$how = '<p>Orion the Moonhunter gives hunts: kill a number of creatures on one hunting ground, then come back to him for experience and Moon Marks. Moon Marks raise your hunter rank for life and buy outfits and mounts you can only earn here.</p>'
		. '<ul>'
		. '<li><b>Where:</b> Orion stands in the hall of the Adventurers\' Guild. Use the Adventurer\'s Stone in the temple of any big city to get there (every temple NPC gives you one for free); the guild\'s teleport takes you back to that temple.</li>'
		. '<li><b>Which hunts:</b> ' . $hunts . ' hunts in ' . count($lists) . ' lists, from level ' . $levelText . ' (below). You can take the hunts of your level\'s list and of every list below it, up to ' . $slots . ' at once.</li>'
		. '<li><b>What counts:</b> every creature of the hunt that you hit before it dies, also the ones your summons kill. When your party shares experience, a kill counts for the whole party. The same kill also counts for Grizzly Adams\' tasks, prey and the bestiary.</li>'
		. '<li><b>Your reward:</b> ' . $shareText . ' of the hunt\'s experience (the creatures\' base experience) times your experience stage, and Moon Marks. The first time you finish a hunt it pays double Moon Marks. No gold: the loot from the kills is the gold.</li>'
		. '<li><b>Then:</b> a hunt you finished rests for ' . $rest . ' hours before you can take it again. You can drop a hunt at any time; its kills are kept for when you take it again.</li>'
		. '<li><b>Your progress:</b> in the game\'s Quest Log ("Moon Hunts", also in the quest tracker), with <b>!hunt</b>, and below for your own characters.</li>'
		. '</ul>';
	$html .= Ui::box('Moon Hunts', $how, 'how');

	// ---------------------------------------------------------------------------------------- ranks
	$byRank = [];
	foreach ($offers as $offer) {
		$byRank[(int)$offer['rank']][] = (string)$offer['name'];
	}
	$rows = [];
	foreach ($ranks as $rank) {
		$opens = $byRank[$rank['position']] ?? [];
		$rows[] = ['<b>' . Ui::e($rank['name']) . '</b>', $rank['earned'] === 0 ? 'Start' : number_format($rank['earned']), $opens ? Ui::e(implode(', ', $opens)) : '<span class="lunaris-muted">-</span>'];
	}
	$html .= Ui::box('Hunter Ranks', Ui::table($rows, ['Rank', 'Moon Marks earned', 'Opens in the shop'], ['22%', '22%'])
		. '<p class="lunaris-muted">The rank counts every Moon Mark you have earned, also the ones you spent: buying never lowers it. From Tracker up it shows when someone looks at you, and the first player to become a Moonhunter, Night Warden and Lunar Legend goes into the <a href="' . getLink('halloffame') . '#hunting">Hall of Fame</a>.</p>', 'ranks');

	// ---------------------------------------------------------------------------------------- shop
	$rankName = [];
	foreach ($ranks as $rank) {
		$rankName[$rank['position']] = $rank['name'];
	}
	$rows = [];
	$total = 0;
	foreach ($offers as $offer) {
		$picture = MoonHunts::offerPicture($offer);
		$small = (string)$offer['kind'] === 'item';
		$name = '<div class="offer">' . ($picture ? '<img' . ($small ? ' class="small"' : '') . ' src="' . Ui::e($picture) . '" alt="" loading="lazy"/>' : '') . '<b>' . Ui::e($offer['name']) . '</b></div>';
		$kind = ['outfit' => 'Outfit', 'addon' => 'Addon', 'mount' => 'Mount', 'item' => 'Backpack', 'wildcards' => 'Prey wildcards'][(string)$offer['kind']] ?? '';
		$rows[] = [$name, Ui::e($kind), number_format((int)$offer['price']), Ui::e($rankName[(int)$offer['rank']] ?? '')];
		if ((string)$offer['kind'] !== 'wildcards') {
			$total += (int)$offer['price'];
		}
	}
	$html .= Ui::box("Orion's Shop", '<div class="wrap">' . Ui::table($rows, ['Offer', 'Kind', 'Moon Marks', 'Rank needed'], ['46%', '18%', '16%']) . '</div>'
		. '<p class="lunaris-muted">Earned only: none of these is sold for Lunari. Outfits and mounts go to the character that buys them. The Moon Backpack arrives in the Store inbox and stays yours (it cannot be traded or sold). Prey wildcards: at most ' . $wildcards . ' a week, and never more than 50 held. Every outfit, addon, mount and the backpack together cost ' . number_format($total) . ' Moon Marks.</p>', 'shop');

	// ---------------------------------------------------------------------------------------- the lists
	$tabs = [];
	foreach ($lists as $number => $list) {
		$tabs[] = '<a href="#list' . $number . '">List ' . $number . ' (level ' . number_format($list[0]['level']) . '+)</a>';
	}
	$html .= '<div class="tabs">' . implode('', $tabs) . '</div>';
	foreach ($lists as $number => $list) {
		$rows = [];
		foreach ($list as $hunt) {
			$creatures = [];
			foreach ($hunt['creatures'] as $creature) {
				$picture = HallOfFame::picture($creature);
				$creatures[] = '<span class="creature">' . ($picture ? '<img src="' . Ui::e($picture) . '" alt="" loading="lazy"/>' : '') . Ui::e($creature) . '</span>';
			}
			$rows[] = ['<b>' . Ui::e($hunt['name']) . '</b>', '<div class="creatures">' . implode('', $creatures) . '</div>', number_format($hunt['kills'])];
		}
		$first = $list[0];
		$intro = '<p>From level ' . number_format($first['level']) . '. Each hunt pays <b>' . $marks($first['marks']) . '</b>, ' . $marks($first['marks'] * 2) . ' the first time.</p>';
		$html .= Ui::box('List ' . $number, $intro . '<div class="wrap">' . Ui::table($rows, ['Hunt', 'Creatures (any of them counts)', 'Kills'], ['20%', '68%']) . '</div>', 'list' . $number);
	}

	// ---------------------------------------------------------------------------------------- top hunters
	$rows = [];
	foreach (MoonHunts::top(10) as $i => $r) {
		$rank = MoonHunts::rankOf((int)$r['earned'], $ranks);
		$rows[] = [(string)($i + 1), '<a href="' . Ui::e(getPlayerLink((string)$r['name'], false)) . '">' . Ui::e($r['name']) . '</a>', Ui::e($vocations[(int)$r['vocation']] ?? ''), number_format((int)$r['level']), Ui::e($rank['name']), number_format((int)$r['earned']), number_format((int)$r['finished'])];
	}
	$html .= Ui::box('Top Hunters', $rows
		? '<div class="wrap">' . Ui::table($rows, ['#', 'Name', 'Vocation', 'Level', 'Rank', 'Moon Marks earned', 'Hunts finished']) . '</div><p class="lunaris-muted">The full list: <a href="' . getLink('highscores') . '/moonmarks">Highscores, Moon Marks</a>. The same Moon Marks: the character created first is higher.</p>'
		: '<p><b>No hunter yet.</b> The first hunt finished opens the list.</p>', 'top');

	// ---------------------------------------------------------------------------------------- your characters
	if ($logged && $account_logged) {
		$rows = [];
		foreach (MoonHunts::accountCharacters((int)$account_logged->getId()) as $character) {
			$data = MoonHunts::ofCharacter($character['id']);
			if ($data === null) {
				$rows[] = [Ui::e($character['name']), '<span class="lunaris-muted">No hunt yet</span>', '', '', ''];
				continue;
			}
			$rank = MoonHunts::rankOf($data['earned'], $ranks);
			$running = [];
			foreach ($data['running'] as $hunt) {
				$percent = $hunt['needed'] > 0 ? (int)floor($hunt['kills'] * 100 / $hunt['needed']) : 0;
				$running[] = Ui::e($hunt['name']) . ': ' . number_format($hunt['kills']) . ' of ' . number_format($hunt['needed']) . ' <span class="bar"><span style="width: ' . $percent . '%"></span></span>' . ($hunt['kills'] >= $hunt['needed'] ? ' <b>done</b>' : '');
			}
			$rows[] = [Ui::e($character['name']), '<b>' . Ui::e($rank['name']) . '</b>', number_format($data['marks']) . ' <span class="lunaris-muted">(' . number_format($data['earned']) . ' earned = ' . number_format($data['marks']) . ' + ' . number_format($data['spent']) . ' spent)</span>', number_format($data['finished']), $running ? implode('<br/>', $running) : '<span class="lunaris-muted">none</span>'];
		}
		if ($rows) {
			$html .= Ui::box('Your Characters', '<div class="wrap">' . Ui::table($rows, ['Name', 'Rank', 'Moon Marks to spend', 'Hunts finished', 'Running hunts']) . '</div><p class="lunaris-muted">Moon Marks change the moment you claim or buy. Kills are saved at least every minute while you play, so a running hunt here can be up to a minute behind the game.</p>', 'yours');
		}
	}

	return $html . '</div>';
})();
