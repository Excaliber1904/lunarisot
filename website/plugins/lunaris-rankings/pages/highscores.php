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

	$html = '<style>
.lunaris-hs-filter { display: flex; flex-wrap: wrap; gap: 6px 14px; align-items: flex-end; margin-bottom: 8px; }
.lunaris-hs-filter label { display: block; font-weight: bold; font-size: 11px; }
.lunaris-hs-filter select { min-width: 150px; }
.lunaris-hs-wrap { overflow-x: auto; }
.lunaris-hs td.num { text-align: right; white-space: nowrap; font-variant-numeric: tabular-nums; }
.lunaris-hs tr.mine td { font-weight: bold; box-shadow: inset 3px 0 0 #7a1f1f; }
.lunaris-hs .voc { color: #6b5a3e; font-size: 10px; display: none; }
.lunaris-hs-pages { margin: 8px 0 2px; }
.lunaris-hs-pages a, .lunaris-hs-pages b { display: inline-block; min-width: 18px; padding: 1px 4px; text-align: center; }
.lunaris-muted { color: #6b5a3e; font-size: 10px; }
.lunaris-local { color: #6b5a3e; font-size: 10px; }
@media (max-width: 520px) { .lunaris-hs td.voc-col { display: none; } .lunaris-hs .voc { display: inline; } }
</style><div class="lunaris-hs">';

	// the filters: a plain form (works without scripts), changing a menu shows the list at once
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
	$vocationOptions = '';
	foreach (Highscores::VOCATIONS as $key => [$label]) {
		$vocationOptions .= '<option value="' . Ui::e($key) . '"' . ($key === $vocation ? ' selected' : '') . '>' . Ui::e($label) . '</option>';
	}
	$filter = '<form class="lunaris-hs-filter" method="get" action="' . Ui::e(getLink('highscores')) . '">'
		. '<div><label for="hs-list">Category</label><select id="hs-list" name="list" onchange="this.form.submit()">' . $options . '</select></div>'
		. '<div><label for="hs-vocation">Vocation</label><select id="hs-vocation" name="vocation" onchange="this.form.submit()">' . $vocationOptions . '</select></div>'
		. '<div><noscript><input type="submit" value="Show"/></noscript></div></form>';

	// the table
	$table = [];
	$rankColumn = $base === null ? 'position' : 'position_voc';
	foreach ($rows as $r) {
		$vocationName = $vocations[(int)$r['vocation']] ?? '';
		$name = '<a href="' . Ui::e(getPlayerLink($r['name'], false)) . '">' . Ui::e($r['name']) . '</a><br/><span class="voc">' . Ui::e($vocationName) . '</span>';
		$cells = [(int)$r[$rankColumn] . '.', $name, Ui::e($vocationName), number_format((int)$r['level']), number_format((int)$r['value'])];
		$table[] = ['mine' => isset($mine[(int)$r['player_id']]), 'cells' => $cells];
	}
	$body = $filter;
	if ($table) {
		global $config;
		$body .= '<div class="lunaris-hs-wrap"><table class="TableContent" width="100%" cellspacing="1" cellpadding="4"><tr class="LabelH"><td width="8%"><b>Rank</b></td><td><b>Name</b></td><td class="voc-col"><b>Vocation</b></td><td width="10%" style="text-align:right"><b>Level</b></td><td width="20%" style="text-align:right"><b>' . Ui::e($valueLabel) . '</b></td></tr>';
		foreach ($table as $i => $row) {
			$color = $i % 2 === 0 ? ($config['lightborder'] ?? '#F1E0C6') : ($config['darkborder'] ?? '#D4C0A1');
			[$rank, $name, $voc, $level, $value] = $row['cells'];
			$body .= '<tr' . ($row['mine'] ? ' class="mine"' : '') . ' style="background-color: ' . $color . ';"><td class="num" style="text-align:left">' . $rank . '</td><td>' . $name . '</td><td class="voc-col">' . $voc . '</td><td class="num">' . $level . '</td><td class="num">' . $value . '</td></tr>';
		}
		$body .= '</table></div>';
	} else {
		$body .= '<p>' . ($total === 0 ? 'Nobody is on this list yet.' : 'This page is past the last rank.') . '</p>';
	}
	// pages: 50 a page, the top 1,000
	$shown = min($total, Highscores::MAX_RANKS);
	$pages = max(1, (int)ceil($shown / Highscores::PER_PAGE));
	if ($pages > 1) {
		$body .= '<div class="lunaris-hs-pages">Pages: ';
		if ($page > 1) {
			$body .= '<a href="' . Ui::e($link($list, $vocation, $page - 1)) . '">&laquo;</a>';
		}
		for ($p = 1; $p <= $pages; $p++) {
			$body .= $p === $page ? '<b>' . $p . '</b>' : '<a href="' . Ui::e($link($list, $vocation, $p)) . '">' . $p . '</a>';
		}
		if ($page < $pages) {
			$body .= '<a href="' . Ui::e($link($list, $vocation, $page + 1)) . '">&raquo;</a>';
		}
		$body .= '</div>';
	}
	$minutes = max(0, intdiv($now - (int)$meta['built_at'], 60));
	$body .= '<p class="lunaris-muted">Results: ' . number_format($total) . ' character' . ($total === 1 ? '' : 's') . ($total > Highscores::MAX_RANKS ? ' (the top ' . number_format(Highscores::MAX_RANKS) . ' are shown)' : '')
		. ' &middot; Last update: ' . ($minutes === 0 ? 'less than a minute ago' : $minutes . ' minute' . ($minutes === 1 ? '' : 's') . ' ago') . ' (' . Ui::time((int)$meta['built_at']) . ' ' . Ui::e(date('T', (int)$meta['built_at'])) . ')</p>';
	$html .= Ui::box('Highscores: ' . $listTitle . ($base !== null ? ' (' . Highscores::VOCATIONS[$vocation][0] . ')' : ''), $body, 'highscores');

	// your characters
	if ($mine) {
		$yours = [];
		foreach ($mine as $r) {
			$place = $r['position'] === null ? 'Not on this list' . ($clientCategory === null ? ' (no points yet)' : '') : (int)$r['position'] . '.' . ((int)$r['position'] > Highscores::MAX_RANKS ? ' <span class="lunaris-muted">(below the top 1,000)</span>' : '');
			$yours[] = ['<a href="' . Ui::e(getPlayerLink($r['name'], false)) . '">' . Ui::e($r['name']) . '</a>', Ui::e($vocations[(int)$r['vocation']] ?? ''), $place, $r['position'] === null ? '-' : (int)$r['position_voc'] . '.', $r['value'] === null ? '-' : number_format((int)$r['value'])];
		}
		$html .= Ui::box('Your Characters', Ui::table($yours, ['Name', 'Vocation', 'Rank', 'In vocation', Ui::e($valueLabel)]));
	}

	// what the list is, in plain words
	$about = [
		['<b style="white-space: nowrap;">What it counts</b>', Ui::e($what)],
		['<b style="white-space: nowrap;">Places</b>', 'Every character has its own place. When two have the same number, the character that was created first is placed higher.'],
		['<b style="white-space: nowrap;">In the game</b>', $clientCategory !== null ? 'The same list is in the client: <b>Cyclopedia &gt; Highscores</b>. The client gives characters with the same number the same place, so its places can differ a little from these.' : 'This list is only on the website.'],
		['<b style="white-space: nowrap;">Updated</b>', in_array($list, ['today', 'week'], true)
			? 'Every ' . intdiv(Highscores::TTL, 60) . ' minutes. The game adds the experience of players online every 15 minutes.'
			: 'Every ' . intdiv(Highscores::TTL, 60) . ' minutes. Players who are online count as of their last save: the game saves every hour and at every level up.'],
		['<b style="white-space: nowrap;">Not listed</b>', 'Staff characters' . ($clientCategory === null ? ', and characters with 0.' : '.')],
	];
	$html .= Ui::box('About This List', Ui::table($about, null, ['24%']));

	return $html . '</div>' . Ui::localTimeScript();
})();
