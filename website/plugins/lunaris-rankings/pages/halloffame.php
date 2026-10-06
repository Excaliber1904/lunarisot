<?php
/**
 * /halloffame: who did something first on LunarisOT (recorded by the game the moment it happens, see
 * lunaris-rankings/lib/HallOfFame.php). Character, level and vocation at the time, the date in server time and the
 * visitor's own, the team for a boss, the next two in line, and how many got there since.
 * (Pages run in MyAAC's global scope: the body is a closure so its variables can't overwrite the template's.)
 */
defined('MYAAC') or die('Direct access not allowed!');

use LunarisEvents\Ui;
use LunarisRankings\HallOfFame;

require_once PLUGINS . 'lunaris-rankings/lib/bootstrap.php';

$title = 'Hall of Fame';

echo (static function (): string {
	if (!HallOfFame::ready()) {
		return Ui::box('Hall of Fame', '<p>The Hall of Fame opens when the game server starts with it.</p>');
	}
	$load = static fn() => ['marks' => HallOfFame::marks(), 'bosses' => HallOfFame::bosses(), 'titles' => HallOfFame::titles()];
	$data = class_exists('\MyAAC\Cache\Cache') ? \MyAAC\Cache\Cache::remember('lunaris_hof_page', 60, $load) : $load();
	['marks' => $marks, 'bosses' => $bosses, 'titles' => $titles] = $data;
	$vocations = config('vocations') ?? [];
	$zone = 'US Eastern'; // the site's zone (MyAAC date_timezone), named like every page (wording review W-48, S-3), not "EDT"

	$who = static function (array $row) use ($vocations): string {
		$name = (string)$row['name'];
		$current = $row['current_name'] ?? null;
		$link = $current !== null ? '<a href="' . Ui::e(getPlayerLink($current, false)) . '">' . Ui::e($name) . '</a>' . ($current !== $name ? ' <span class="lunaris-muted">(now ' . Ui::e($current) . ')</span>' : '') : Ui::e($name);
		return $link . '<br/><span class="lunaris-muted">Level ' . number_format((int)$row['level']) . ' ' . Ui::e($vocations[(int)$row['vocation']] ?? '') . '</span>';
	};
	$short = static function (array $row): string {
		$current = $row['current_name'] ?? null;
		return $current !== null ? '<a href="' . Ui::e(getPlayerLink($current, false)) . '">' . Ui::e($row['name']) . '</a>' : Ui::e($row['name']);
	};
	$beta = static fn(int $isBeta): string => $isBeta ? ' <span class="hof-beta" title="Recorded during the beta: the Hall of Fame starts again at the launch">beta</span>' : '';
	$when = static fn(int $time): string => Ui::time($time);
	$then = static function (array $podium) use ($short): string {
		$rest = array_slice($podium, 1);
		if (!$rest) {
			return '<span class="lunaris-muted">-</span>';
		}
		$out = [];
		foreach ($rest as $i => $row) {
			$out[] = ($i + 2) . '. ' . $short($row);
		}
		return implode('<br/>', $out);
	};

	$html = '<style>
.lunaris-hof p { margin: 4px 0 8px; }
.lunaris-hof ul { margin: 4px 0 4px 18px; padding: 0; }
.lunaris-hof .wrap { overflow-x: auto; }
.lunaris-hof .lunaris-muted { color: var(--lx-ink-soft, #5c4a33); font-size: 12.5px; }
.lunaris-local { color: var(--lx-ink-soft, #5c4a33); font-size: 12px; }
.lunaris-hof .open td { color: var(--lx-ink-soft, #5c4a33); font-style: italic; }
.lunaris-hof .hof-beta { background: var(--lx-ink-soft, #5c4a33); color: #fff; font-size: 11px; font-weight: 600; padding: 0 6px; border-radius: 999px; vertical-align: 1px; cursor: help; }
.lunaris-hof .tabs { display: flex; flex-wrap: wrap; gap: 6px; margin-bottom: 10px; }
.lunaris-hof .tabs a, .lunaris-hof .tabs b { display: inline-flex; align-items: center; min-height: 32px; padding: 2px 14px; box-sizing: border-box; border: 1px solid rgba(120, 88, 36, .35); border-radius: 999px; background: var(--lx-paper-4, #f8eedb); font-size: 13px; font-weight: 600; text-decoration: none; }
.lunaris-hof .tabs b { border-color: var(--lx-gold, #d9b45a); background: linear-gradient(180deg, var(--lx-band-top, #2e3a6b), var(--lx-band-bottom, #1b2340)); color: var(--lx-cream, #f3eedb); }
.lunaris-hof .boss { display: flex; align-items: center; gap: 6px; }
.lunaris-hof .boss img { width: 32px; height: 32px; flex: none; object-fit: scale-down; image-rendering: pixelated; }
.lunaris-hof .notyet-box { margin: 10px 0; border: 1px solid rgba(120, 88, 36, .25); border-radius: 8px; background: var(--lx-paper-4, #f8eedb); }
.lunaris-hof .notyet span { display: inline-block; padding: 2px 9px; border: 1px solid rgba(120, 88, 36, .25); border-radius: 999px; background: #fffaf0; color: var(--lx-ink, #2b2115); font-size: 12px; }
</style><div class="lunaris-hof">';

	// ---------------------------------------------------------------------------------------- latest
	$rows = [];
	foreach (HallOfFame::latest($marks, $bosses, $titles, 10) as $item) {
		$names = array_map($short, array_slice($item['who'], 0, 3));
		$team = count($item['who']) > 3 ? ' and ' . (count($item['who']) - 3) . ' more' : '';
		$rows[] = [$when($item['time']), implode(', ', $names) . $team, '<b>' . Ui::e(ucfirst($item['text'])) . '</b>' . $beta($item['beta'])];
	}
	$intro = '<p>The first player on LunarisOT to reach a level or a skill, defeat a boss or finish a classic quest stays here for good. The game records it the moment it happens, and everyone online sees it in the Server Log.</p>';
	$html .= Ui::box('Latest Firsts', $intro . ($rows ? '<div class="wrap">' . Ui::table($rows, ['When (' . Ui::e($zone) . ')', 'Who', 'What'], ['24%', '30%']) . '</div>' : '<p><b>No firsts yet.</b> The first to reach level 100 or defeat a boss will open the list.</p>'), 'latest');

	// ---------------------------------------------------------------------------------------- levels
	$levels = array_filter($marks, static fn($m) => $m['kind'] === 'level');
	uksort($levels, static fn($a, $b) => (int)substr($a, 6) <=> (int)substr($b, 6));
	$rows = [];
	foreach ($levels as $subject => $m) {
		$first = $m['podium'][0];
		$rows[] = ['<b>' . Ui::e(HallOfFame::title($subject, $titles)) . '</b>', $who($first) . $beta((int)$first['beta']), $when((int)$first['achieved_at']), $then($m['podium']), number_format($m['reached'])];
	}
	$next = HallOfFame::nextLevelMark($marks);
	$html .= Ui::box('Level Marks', ($rows ? '<div class="wrap">' . Ui::table($rows, ['Mark', 'First', 'When (' . Ui::e($zone) . ')', '2nd and 3rd', 'Reached by'], ['14%', '28%', '22%', '24%']) . '</div>' : '')
		. '<p>' . ($rows ? 'Next: ' : 'Nobody has reached the first mark yet: ') . '<b>level ' . number_format($next) . '</b>. Marks: level 100, 150, 200, 250, 300, 350, 400, 450, 500, then every 100.</p>', 'levels');

	// the first of each vocation (every 100 levels)
	$grid = [];
	foreach ($levels as $subject => $m) {
		$level = (int)substr($subject, 6);
		if ($level % 100 !== 0) {
			continue;
		}
		$row = ['<b>' . number_format($level) . '</b>'];
		foreach (HallOfFame::VOCATIONS as $base => $name) {
			$v = $m['vocations'][$base] ?? null;
			$row[] = $v ? $short($v) . $beta((int)$v['beta']) . '<br/><span class="lunaris-muted">' . Ui::e(date('j M Y', (int)$v['achieved_at'])) . '</span>' : '<span class="lunaris-muted">-</span>';
		}
		$grid[] = $row;
	}
	if ($grid) {
		$html .= Ui::box('First of Each Vocation', '<div class="wrap">' . Ui::table($grid, array_merge(['Level'], array_values(HallOfFame::VOCATIONS)), ['12%']) . '</div><p class="lunaris-muted">Every 100 levels, the first knight, paladin, sorcerer, druid and monk.</p>', 'vocations');
	}

	// ---------------------------------------------------------------------------------------- skills
	$skills = array_filter($marks, static fn($m) => $m['kind'] === 'skill');
	$order = array_flip(array_keys(HallOfFame::SKILLS));
	uksort($skills, static function ($a, $b) use ($order) {
		[$ka, $va] = explode(':', $a);
		[$kb, $vb] = explode(':', $b);
		return [$order[$ka] ?? 99, (int)$va] <=> [$order[$kb] ?? 99, (int)$vb];
	});
	$rows = [];
	foreach ($skills as $subject => $m) {
		$first = $m['podium'][0];
		$rows[] = ['<b>' . Ui::e(HallOfFame::title($subject, $titles)) . '</b>', $who($first) . $beta((int)$first['beta']), $when((int)$first['achieved_at']), $then($m['podium']), number_format($m['reached'])];
	}
	$html .= Ui::box('Skill Marks', ($rows ? '<div class="wrap">' . Ui::table($rows, ['Mark', 'First', 'When (' . Ui::e($zone) . ')', '2nd and 3rd', 'Reached by'], ['22%', '26%', '20%', '20%']) . '</div>' : '<p>No skill mark reached yet.</p>')
		. '<p class="lunaris-muted">Marks: magic level 50, 70, 90, 100, then every 10; sword, axe, club, fist, distance and shielding 80, 90, 100, then every 10.</p>', 'skills');

	// ---------------------------------------------------------------------------------------- bosses
	$class = strtolower(is_string($_GET['class'] ?? null) ? $_GET['class'] : 'nemesis');
	$class = isset(HallOfFame::CLASSES[$class]) ? $class : 'nemesis';
	$tabs = '<div class="tabs">';
	$counts = [];
	foreach (HallOfFame::CLASSES as $key => $label) {
		$all = array_filter($bosses, static fn($b) => strtolower($b['class']) === $key);
		$done = count(array_filter($all, static fn($b) => $b['kills'] !== []));
		$counts[$key] = [$done, count($all)];
		$text = Ui::e($label) . ' ' . $done . '/' . count($all);
		$tabs .= $key === $class ? '<b>' . $text . '</b>' : '<a href="' . Ui::e(getLink('halloffame') . '?class=' . $key . '#bosses') . '">' . $text . '</a>';
	}
	$tabs .= '</div>';
	$inClass = array_filter($bosses, static fn($b) => strtolower($b['class']) === $class);
	$defeated = array_filter($inClass, static fn($b) => $b['kills'] !== []);
	uasort($defeated, static fn($a, $b) => (int)$a['kills'][0]['killed_at'] <=> (int)$b['kills'][0]['killed_at']);
	$rows = [];
	foreach ($defeated as $boss) {
		$kill = $boss['kills'][0];
		$picture = HallOfFame::picture($boss['name']);
		$solo = count($kill['team']) === 1;
		$team = array_map(static fn($m) => $short($m) . ($solo ? '' : ' <span class="lunaris-muted">' . (int)$m['share'] . '%</span>'), $kill['team']);
		$others = [];
		foreach (array_slice($boss['kills'], 1) as $i => $k) {
			$lead = $k['team'][0] ?? null;
			$others[] = ($i + 2) . '. ' . ($lead ? $short($lead) : '?') . (count($k['team']) > 1 ? ' +' . (count($k['team']) - 1) : '');
		}
		$rows[] = ['<span class="boss">' . ($picture ? '<img src="' . Ui::e($picture) . '" alt=""/>' : '') . '<b>' . Ui::e($boss['name']) . '</b></span>', implode(', ', $team) . $beta((int)$kill['beta']), $when((int)$kill['killed_at']), $others ? implode('<br/>', $others) : '<span class="lunaris-muted">-</span>'];
	}
	$notYet = array_filter($inClass, static fn($b) => $b['kills'] === []);
	$body = $tabs . ($rows ? '<div class="wrap">' . Ui::table($rows, ['Boss', 'First team (share of the fight)', 'When (' . Ui::e($zone) . ')', '2nd and 3rd'], ['26%', '36%', '20%']) . '</div>' : '<p>No ' . Ui::e(strtolower(HallOfFame::CLASSES[$class])) . ' defeated yet.</p>');
	if ($notYet) {
		// a list that opens on a click: 83 names were a wall of text under the table
		$body .= '<details class="notyet-box"><summary><b>Not Defeated Yet</b> (' . count($notYet) . '): show them</summary><div class="notyet">' . implode(' ', array_map(static fn($b) => '<span>' . Ui::e($b['name']) . '</span>', $notYet)) . '</div></details>';
	}
	$body .= '<p class="lunaris-muted">Every boss of the Bosstiary. The team is everyone who took part in the kill: who dealt damage, took damage from the boss or healed a teammate (the same players who get loot). The one who did the most is listed first.</p>';
	$html .= Ui::box('Bosses', $body, 'bosses');

	// ---------------------------------------------------------------------------------------- quests and hunting
	foreach (['quest' => ['Quests', 'Completed by'], 'hunt' => ['Hunting', 'Reached by']] as $kind => [$boxTitle, $countLabel]) {
		$rows = [];
		foreach ($titles as $subject => $info) {
			if ($info['kind'] !== $kind) {
				continue;
			}
			$m = $marks[$subject] ?? null;
			if ($m) {
				$first = $m['podium'][0];
				$rows[] = ['<b>' . Ui::e($info['title']) . '</b>', $who($first) . $beta((int)$first['beta']), $when((int)$first['achieved_at']), $then($m['podium']), number_format($m['reached'])];
			} else {
				$rows[] = ['<b>' . Ui::e($info['title']) . '</b>', '<span class="lunaris-muted">Nobody yet</span>', '<span class="lunaris-muted">-</span>', '<span class="lunaris-muted">-</span>', '0'];
			}
		}
		if ($rows) {
			$note = $kind === 'quest'
				? 'A quest counts when its last step is done: the reward, or the last mission. Grand Postman is the last rank of the Postman Missions; Warlord is the hardest mode of the Svargrond Arena.'
				: 'Elite Hunter is Grizzly Adams\' highest rank. The Moon Hunts ranks come from Orion\'s hunts in the Adventurers\' Guild (<a href="' . getLink('moonhunts') . '">Moon Hunts</a>). Bestiary goals are checked every 10 minutes and when you log out, so their time can be up to 10 minutes late.';
			$html .= Ui::box($boxTitle, '<div class="wrap">' . Ui::table($rows, [$kind === 'quest' ? 'Quest' : 'Goal', 'First', 'When (' . Ui::e($zone) . ')', '2nd and 3rd', $countLabel], ['24%', '26%', '20%', '18%']) . '</div><p class="lunaris-muted">' . $note . '</p>', $kind === 'quest' ? 'quests' : 'hunting');
		}
	}

	// ---------------------------------------------------------------------------------------- how
	$html .= Ui::box('How the Hall of Fame Works', '<ul>'
		. '<li>A first is written down by the game the moment it happens, once per character: level and skill marks, every Bosstiary boss, ten classic quests, our own The Almanac of the Dark Orders, Grizzly Adams\' Elite Hunter rank and bestiary goals.</li>'
		. '<li>Every mark also shows who came second and third, and how many characters got there since. Levels have a first for every vocation too.</li>'
		. '<li>It is recognition only: no item and no power. In the game, looking at a character shows how many firsts it holds.</li>'
		. '<li>Staff characters never count. The team removes a first that came from a bug or from breaking the <a href="' . Ui::e(getLink('rules')) . '">rules</a>; the next player in line moves up.</li>'
		. '<li>Firsts from the beta are marked <span class="hof-beta">beta</span> and the Hall of Fame starts again at the launch.</li>'
		. '<li>This page may be up to a minute behind the game. Rankings: <a href="' . Ui::e(getLink('highscores')) . '">Highscores</a>.</li>'
		. '</ul>');

	return $html . '</div>' . Ui::localTimeScript();
})();
