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
}
unset($lunarisPlayer);

return true;
