<?php
// Character page: the character's Hall of Fame firsts (overall, of its vocation, first boss kills) under the
// character information, oldest first, with a link to the Hall of Fame.
defined('MYAAC') or die('Direct access not allowed!');

require_once PLUGINS . 'lunaris-rankings/lib/bootstrap.php';

$lunarisPlayer = $context['player'] ?? null;
if (is_object($lunarisPlayer) && method_exists($lunarisPlayer, 'getId') && $lunarisPlayer->getId() > 0) {
	$lunarisFirsts = \LunarisRankings\HallOfFame::ofCharacter((int)$lunarisPlayer->getId());
	if ($lunarisFirsts) {
		global $config;
		$lunarisShow = 8;
		echo '<br/><table border="0" cellspacing="1" cellpadding="4" width="100%"><tr bgcolor="' . ($config['vdarkborder'] ?? '#505050') . '"><td colspan="2" class="white"><b>Hall of Fame</b></td></tr>';
		foreach (array_slice($lunarisFirsts, 0, $lunarisShow) as $i => $lunarisFirst) {
			echo '<tr style="background-color: ' . ($i % 2 ? ($config['darkborder'] ?? '#D4C0A1') : ($config['lightborder'] ?? '#F1E0C6')) . ';"><td width="20%" style="white-space: nowrap;">' . htmlspecialchars(date('j M Y', $lunarisFirst['time'])) . '</td><td><b>' . htmlspecialchars($lunarisFirst['text']) . '</b>'
				. ($lunarisFirst['beta'] ? ' <small>(beta)</small>' : '') . '</td></tr>';
		}
		$lunarisMore = count($lunarisFirsts) - $lunarisShow;
		echo '<tr style="background-color: ' . ($config['lightborder'] ?? '#F1E0C6') . ';"><td colspan="2">' . ($lunarisMore > 0 ? 'And ' . $lunarisMore . ' more. ' : '') . count($lunarisFirsts) . ' Hall of Fame first' . (count($lunarisFirsts) === 1 ? '' : 's') . ' in all: <a href="' . getLink('halloffame') . '">see the Hall of Fame</a>.</td></tr></table>';
		unset($lunarisShow, $lunarisMore, $lunarisFirst, $i);
	}
	unset($lunarisFirsts);

	// Moon Hunts: the hunter rank, Moon Marks earned and hunts finished (data/libs/systems/moon_hunts.lua)
	if (\LunarisRankings\MoonHunts::ready()) {
		$lunarisHunts = \LunarisRankings\MoonHunts::ofCharacter((int)$lunarisPlayer->getId());
		if ($lunarisHunts !== null && $lunarisHunts['earned'] > 0) {
			global $config;
			$lunarisRank = \LunarisRankings\MoonHunts::rankOf($lunarisHunts['earned'], \LunarisRankings\MoonHunts::ranks());
			$lunarisLight = $config['lightborder'] ?? '#F1E0C6';
			$lunarisDark = $config['darkborder'] ?? '#D4C0A1';
			echo '<br/><table border="0" cellspacing="1" cellpadding="4" width="100%"><tr bgcolor="' . ($config['vdarkborder'] ?? '#505050') . '"><td colspan="2" class="white"><b>Moon Hunts</b></td></tr>'
				. '<tr style="background-color: ' . $lunarisLight . ';"><td width="20%">Hunter rank:</td><td><b>' . htmlspecialchars($lunarisRank['name']) . '</b></td></tr>'
				. '<tr style="background-color: ' . $lunarisDark . ';"><td>Moon Marks:</td><td>' . number_format($lunarisHunts['earned']) . ' earned</td></tr>'
				. '<tr style="background-color: ' . $lunarisLight . ';"><td>Hunts finished:</td><td>' . number_format($lunarisHunts['finished']) . ' (<a href="' . getLink('moonhunts') . '">Moon Hunts</a>)</td></tr></table>';
			unset($lunarisRank, $lunarisLight, $lunarisDark);
		}
		unset($lunarisHunts);
	}
}
unset($lunarisPlayer);

return true;
