<?php
/**
 * /highscores (replaces MyAAC's page; its /highscores/{list}/{vocation}/{page} links keep working): tibia.com's
 * layout (a category and a vocation, 50 a page, the top 1,000), the lists of lunaris-rankings/lib/Highscores.php,
 * "Your Characters" for a logged-in account, and when the list was last updated.
 * (Pages run in MyAAC's global scope: the body is a closure so its variables can't overwrite the template's.)
 */
defined('MYAAC') or die('Direct access not allowed!');

use LunarisEvents\Ui;
use LunarisRankings\Highscores;

require_once PLUGINS . 'lunaris-rankings/lib/bootstrap.php';

$title = 'Highscores';

echo (static function (): string {
	global $logged, $account_logged;
	$now = time();
	// strings only: ?list[]=x made listKey() throw a TypeError (a 500 page)
	$list = Highscores::listKey(is_string($_GET['list'] ?? null) ? $_GET['list'] : null);
	$vocation = Highscores::vocationKey(is_string($_GET['vocation'] ?? null) ? $_GET['vocation'] : null);
	$base = Highscores::VOCATIONS[$vocation][1];
	$page = max(1, min((int)($_GET['page'] ?? 1), (int)ceil(Highscores::MAX_RANKS / Highscores::PER_PAGE)));
	[$listTitle, , $clientCategory, $what, $valueLabel] = Highscores::LISTS[$list];
	$link = static fn(string $l, string $v, int $p = 1): string => getLink('highscores') . '/' . rawurlencode($l) . '/' . rawurlencode($v) . ($p > 1 ? '/' . $p : '');

	$meta = Highscores::meta($list, $now);
	$total = Highscores::count($list, $base);
	$rows = Highscores::page($list, $base, $page);
	$vocations = config('vocations') ?? [];
	$mine = [];
	if ($logged && $account_logged) {
		foreach (Highscores::accountRanks($list, (int)$account_logged->getId()) as $r) {
			$mine[(int)$r['id']] = $r;
		}
	}

	// the site's colours (templates/tibiacom/lunaris.css), with fallbacks
	$html = '<style>
.lunaris-hs-filter { display: flex; flex-wrap: wrap; gap: 8px 14px; align-items: flex-end; margin-bottom: 10px; }
.lunaris-hs-filter label { display: block; margin-bottom: 3px; color: var(--lx-ink-soft, #5c4a33); font-size: 11.5px; font-weight: 700; letter-spacing: .5px; text-transform: uppercase; }
.lunaris-hs-filter select { min-width: 220px; }
.lunaris-hs-chips { display: flex; flex-wrap: wrap; gap: 6px; margin: 0 0 12px; }
.lunaris-hs-chips a { display: inline-flex; align-items: center; gap: 4px; min-height: 32px; padding: 2px 12px 2px 6px; box-sizing: border-box; border: 1px solid rgba(120, 88, 36, .35); border-radius: 999px; background: var(--lx-paper-4, #f8eedb); color: var(--lx-ink, #2b2115); font-size: 13px; font-weight: 600; text-decoration: none; transition: background-color .15s ease, border-color .15s ease; }
.lunaris-hs-chips a.no-pic { padding-left: 12px; }
.lunaris-hs-chips a:hover { border-color: var(--lx-gold, #d9b45a); text-decoration: none; }
.lunaris-hs-chips a.is-on { border-color: var(--lx-gold, #d9b45a); background: linear-gradient(180deg, var(--lx-band-top, #2e3a6b), var(--lx-band-bottom, #1b2340)); color: var(--lx-cream, #f3eedb); }
.lunaris-hs-chips img { width: 24px; height: 24px; image-rendering: pixelated; }
.lunaris-hs-wrap { overflow-x: auto; }
.lunaris-hs .lx-hs__place { width: 52px; color: var(--lx-ink-soft, #5c4a33); font-weight: 700; font-variant-numeric: tabular-nums; }
.lunaris-hs .lx-hs__name a { font-weight: 700; }
.lunaris-hs td.num, .lunaris-hs th.num { text-align: right; white-space: nowrap; font-variant-numeric: tabular-nums; }
.lunaris-hs tr.mine td { font-weight: bold; box-shadow: inset 3px 0 0 var(--lx-gold, #d9b45a); }
.lunaris-hs .voc { display: none; color: var(--lx-ink-soft, #5c4a33); font-size: 12px; }
.lunaris-hs-pages { display: flex; flex-wrap: wrap; gap: 4px; margin: 10px 0 4px; }
.lunaris-hs-pages a, .lunaris-hs-pages b { display: inline-flex; align-items: center; justify-content: center; min-width: 32px; min-height: 32px; box-sizing: border-box; border: 1px solid rgba(120, 88, 36, .3); border-radius: 6px; background: var(--lx-paper-4, #f8eedb); font-size: 13px; text-decoration: none; }
.lunaris-hs-pages b { border-color: var(--lx-gold, #d9b45a); background: var(--lx-band-bottom, #1b2340); color: var(--lx-cream, #f3eedb); }
.lunaris-muted { color: var(--lx-ink-soft, #5c4a33); font-size: 12.5px; }
.lunaris-local { color: var(--lx-ink-soft, #5c4a33); font-size: 12.5px; }
/* the top three on a podium: second, first and third side by side, the first one higher */
.lx-podium { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); align-items: end; gap: 10px; margin: 0 0 14px; padding: 0; list-style: none; }
.lx-podium__step { display: flex; flex-direction: column; align-items: center; gap: 3px; min-width: 0; padding: 12px 8px 10px; border: 1px solid rgba(120, 88, 36, .3); border-radius: 8px; background: linear-gradient(180deg, var(--lx-paper-4, #f8eedb), var(--lx-paper-3, #e7d6b8)); text-align: center; }
.lx-podium__step--1 { order: 2; padding-top: 18px; border: 2px solid var(--lx-gold, #d9b45a); background: linear-gradient(180deg, #fbf0d0, var(--lx-paper-3, #e7d6b8)); box-shadow: 0 4px 14px rgba(120, 88, 36, .25); }
.lx-podium__step--2 { order: 1; }
.lx-podium__step--3 { order: 3; }
.lx-podium__medal { display: inline-flex; align-items: center; justify-content: center; width: 30px; height: 30px; border-radius: 50%; color: #2b2115; font-weight: 800; font-size: 15px; box-shadow: inset 0 -2px 0 rgba(0, 0, 0, .2), 0 1px 2px rgba(0, 0, 0, .3); }
.lx-podium__step--1 .lx-podium__medal { background: radial-gradient(circle at 35% 30%, #fff3c4, #e9c86f 45%, #a8822e); }
.lx-podium__step--2 .lx-podium__medal { background: radial-gradient(circle at 35% 30%, #ffffff, #cfd6e4 45%, #8d98ad); }
.lx-podium__step--3 .lx-podium__medal { background: radial-gradient(circle at 35% 30%, #ffe1c4, #d18b55 45%, #8a4f22); }
.lx-podium__figure { display: flex; align-items: flex-end; justify-content: center; width: 96px; height: 96px; margin: 2px 0; border: 1px solid var(--lx-frame, #a8822e); border-radius: 8px; background: radial-gradient(circle at 50% 38%, #2c3d7c, #16204a 70%, #0f1634); }
.lx-podium__step--1 .lx-podium__figure { width: 116px; height: 116px; }
.lx-podium__figure img { width: 80%; height: 80%; margin-bottom: 6%; object-fit: contain; object-position: center bottom; image-rendering: pixelated; }
.lx-podium__name { max-width: 100%; overflow: hidden; font-size: 15px; font-weight: 700; text-overflow: ellipsis; white-space: nowrap; }
.lx-podium__voc { color: var(--lx-ink-soft, #5c4a33); font-size: 12.5px; }
.lx-podium__value { font-size: 14px; font-weight: 700; font-variant-numeric: tabular-nums; }
.lx-podium__value small { display: block; color: var(--lx-ink-soft, #5c4a33); font-size: 11.5px; font-weight: 600; letter-spacing: .4px; text-transform: uppercase; }
@media (max-width: 520px) {
	.lunaris-hs td.voc-col, .lunaris-hs th.voc-col { display: none; }
	.lunaris-hs .voc { display: block; }
	.lunaris-hs-filter select { min-width: 0; width: 100%; }
	.lunaris-hs-filter div { flex: 1 1 100%; }
	.lx-podium { gap: 6px; }
	.lx-podium__figure { width: 72px; height: 72px; }
	.lx-podium__step--1 .lx-podium__figure { width: 84px; height: 84px; }
	.lx-podium__name { font-size: 13px; }
}
</style><div class="lunaris-hs">';

	// the filters: the category menu (a plain form that works without scripts; changing it shows the list at once)
	// and the vocations as chips
	$options = '';
	$group = null;
	foreach (Highscores::LISTS as $key => [$label, $groupName]) {
		if ($groupName !== $group) {
			$options .= ($group !== null ? '</optgroup>' : '') . '<optgroup label="' . Ui::e($groupName) . '">';
			$group = $groupName;
		}
		$options .= '<option value="' . Ui::e($key) . '"' . ($key === $list ? ' selected' : '') . '>' . Ui::e($label) . '</option>';
	}
	$options .= '</optgroup>';
	$filter = '<form class="lunaris-hs-filter" method="get" action="' . Ui::e(getLink('highscores')) . '">'
		. '<div><label for="hs-list">Category</label><select id="hs-list" name="list" onchange="this.form.submit()">' . $options . '</select></div>'
		. '<input type="hidden" name="vocation" value="' . Ui::e($vocation) . '"/>'
		. '<div><noscript><input type="submit" value="Show"/></noscript></div></form>';
	$vocationPictures = ['knights' => 3264, 'paladins' => 3350, 'sorcerers' => 3074, 'druids' => 3066, 'monks' => 17828];
	$chips = '<nav class="lunaris-hs-chips" aria-label="Vocation">';
	$chipOrder = array_merge(array_diff(array_keys(Highscores::VOCATIONS), ['none']), ['none']); // "No Vocation" last
	foreach ($chipOrder as $key) {
		[$label] = Highscores::VOCATIONS[$key];
		$on = $key === $vocation;
		$picture = isset($vocationPictures[$key]) ? '<img src="images/items/' . $vocationPictures[$key] . '.png" width="24" height="24" alt=""/>' : '';
		$chips .= '<a class="' . trim(($on ? 'is-on ' : '') . ($picture === '' ? 'no-pic' : '')) . '" href="' . Ui::e($link($list, $key)) . '"' . ($on ? ' aria-current="page"' : '') . '>'
			. $picture . Ui::e($key === 'all' ? 'All' : ($key === 'none' ? 'No Vocation' : $label)) . '</a>';
	}
	$chips .= '</nav>';

	// the top three on a podium (the first page), with their outfits
	$rankColumn = $base === null ? 'position' : 'position_voc';
	$podium = '';
	if ($page === 1 && $rows) {
		global $db;
		$top = array_slice($rows, 0, 3);
		$ids = implode(',', array_map(static fn($r) => (int)$r['player_id'], $top));
		$looks = [];
		foreach ($db->query('SELECT `id`, `looktype`, `lookaddons`, `lookhead`, `lookbody`, `looklegs`, `lookfeet` FROM `players` WHERE `id` IN (' . $ids . ')')->fetchAll(\PDO::FETCH_ASSOC) as $look) {
			$looks[(int)$look['id']] = $look;
		}
		$podium = '<ol class="lx-podium" aria-label="The top three">';
		foreach ($top as $i => $r) {
			$look = $looks[(int)$r['player_id']] ?? null;
			$figure = $look ? '<img src="' . Ui::e(tibiaot_outfit_url((int)$look['looktype'], (int)$look['lookaddons'], (int)$look['lookhead'], (int)$look['lookbody'], (int)$look['looklegs'], (int)$look['lookfeet'], true)) . '" alt=""/>' : '';
			$place = $i + 1;
			$podium .= '<li class="lx-podium__step lx-podium__step--' . $place . '"><span class="lx-podium__medal" aria-label="Place ' . (int)$r[$rankColumn] . '">' . (int)$r[$rankColumn] . '</span>'
				. '<span class="lx-podium__figure">' . $figure . '</span>'
				. '<a class="lx-podium__name" href="' . Ui::e(getPlayerLink($r['name'], false)) . '">' . Ui::e($r['name']) . '</a>'
				. '<span class="lx-podium__voc">Level ' . number_format((int)$r['level']) . ' ' . Ui::e($vocations[(int)$r['vocation']] ?? '') . '</span>'
				. '<span class="lx-podium__value"><small>' . Ui::e($valueLabel) . '</small>' . number_format((int)$r['value']) . '</span>'
				. '</li>';
		}
		$podium .= '</ol>';
	}

	// the table
	$table = [];
	foreach ($rows as $r) {
		$vocationName = $vocations[(int)$r['vocation']] ?? '';
		$name = '<a href="' . Ui::e(getPlayerLink($r['name'], false)) . '">' . Ui::e($r['name']) . '</a><span class="voc">' . Ui::e($vocationName) . '</span>';
		$cells = [(int)$r[$rankColumn], $name, Ui::e($vocationName), number_format((int)$r['level']), number_format((int)$r['value'])];
		$table[] = ['mine' => isset($mine[(int)$r['player_id']]), 'cells' => $cells];
	}
	$body = $filter . $chips . $podium;
	if ($table) {
		$body .= '<div class="lunaris-hs-wrap"><table class="lx-table lx-hs"><thead><tr><th>Place</th><th>Name</th><th class="voc-col">Vocation</th><th class="num">Level</th><th class="num">' . Ui::e($valueLabel) . '</th></tr></thead><tbody>';
		foreach ($table as $row) {
			[$rank, $name, $voc, $level, $value] = $row['cells'];
			$body .= '<tr' . ($row['mine'] ? ' class="mine"' : '') . '><td class="lx-hs__place">' . $rank . '</td><td class="lx-hs__name">' . $name . '</td><td class="voc-col">' . $voc . '</td><td class="num">' . $level . '</td><td class="num">' . $value . '</td></tr>';
		}
		$body .= '</tbody></table></div>';
	} else {
		$body .= '<div class="lx-empty"><img src="images/items/24390.png" width="32" height="32" alt=""/><p>' . ($total === 0 ? 'Nobody is on this list yet.' : 'This page is past the last place.') . '</p></div>';
	}
	// pages: 50 a page, the top 1,000
	$shown = min($total, Highscores::MAX_RANKS);
	$pages = max(1, (int)ceil($shown / Highscores::PER_PAGE));
	if ($pages > 1) {
		$body .= '<nav class="lunaris-hs-pages" aria-label="Pages">';
		if ($page > 1) {
			$body .= '<a href="' . Ui::e($link($list, $vocation, $page - 1)) . '" aria-label="Previous page">&lsaquo;</a>';
		}
		for ($p = 1; $p <= $pages; $p++) {
			$body .= $p === $page ? '<b aria-current="page">' . $p . '</b>' : '<a href="' . Ui::e($link($list, $vocation, $p)) . '">' . $p . '</a>';
		}
		if ($page < $pages) {
			$body .= '<a href="' . Ui::e($link($list, $vocation, $page + 1)) . '" aria-label="Next page">&rsaquo;</a>';
		}
		$body .= '</nav>';
	}
	$minutes = max(0, intdiv($now - (int)$meta['built_at'], 60));
	$body .= '<p class="lunaris-muted">Results: ' . number_format($total) . ' character' . ($total === 1 ? '' : 's') . ($total > Highscores::MAX_RANKS ? ' (the top ' . number_format(Highscores::MAX_RANKS) . ' are shown)' : '')
		. ' &middot; Last update: ' . ($minutes === 0 ? 'less than a minute ago' : $minutes . ' minute' . ($minutes === 1 ? '' : 's') . ' ago') . ' (' . Ui::time((int)$meta['built_at']) . ' US Eastern)</p>'; // the zone named like every page (wording review S-3), not "EDT"
	$html .= Ui::box('Highscores: ' . $listTitle . ($base !== null ? ' (' . Highscores::VOCATIONS[$vocation][0] . ')' : ''), $body, 'highscores');

	// your characters
	if ($mine) {
		$yours = [];
		foreach ($mine as $r) {
			$place = $r['position'] === null ? 'Not on this list' . ($clientCategory === null ? ' (no points yet)' : '') : (int)$r['position'] . '.' . ((int)$r['position'] > Highscores::MAX_RANKS ? ' <span class="lunaris-muted">(below the top 1,000)</span>' : '');
			$yours[] = ['<a href="' . Ui::e(getPlayerLink($r['name'], false)) . '">' . Ui::e($r['name']) . '</a>', Ui::e($vocations[(int)$r['vocation']] ?? ''), $place, $r['position'] === null ? '-' : (int)$r['position_voc'] . '.', $r['value'] === null ? '-' : number_format((int)$r['value'])];
		}
		$html .= Ui::box('Your Characters', Ui::table($yours, ['Name', 'Vocation', 'Place', 'In Vocation', Ui::e($valueLabel)]));
	}

	// what the list is, in plain words
	$about = [
		['<b style="white-space: nowrap;">What It Counts</b>', Ui::e($what)],
		['<b style="white-space: nowrap;">Places</b>', 'Every character has its own place. When two have the same number, the character that was created first is placed higher.'],
		['<b style="white-space: nowrap;">In the Game</b>', $clientCategory !== null ? 'The same list is in the client: <b>Cyclopedia &gt; Highscores</b>. The client gives characters with the same number the same place, so its places can differ a little from these.' : 'This list is only on the website.'],
		['<b style="white-space: nowrap;">Updated</b>', in_array($list, ['today', 'week'], true)
			? 'Every ' . intdiv(Highscores::TTL, 60) . ' minutes. The game adds the experience of players online every 15 minutes.'
			: 'Every ' . intdiv(Highscores::TTL, 60) . ' minutes. Players who are online count as of their last save: the game saves every hour and at every level up.'],
		['<b style="white-space: nowrap;">Not Listed</b>', 'Staff characters' . ($clientCategory === null ? ', and characters with 0.' : '.')],
	];
	$html .= Ui::box('About This List', Ui::table($about, null, ['24%']));

	return $html . '</div>' . Ui::localTimeScript();
})();
