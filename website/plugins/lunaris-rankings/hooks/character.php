<?php
// Character page, the Records tab (system/templates/characters.html.twig places HOOK_CHARACTERS_AFTER_EQUIPMENT there):
// the character's Hall of Fame firsts (overall, of its vocation, first boss kills; oldest first, 8 shown, a link to the
// Hall of Fame) and its Moon Hunts rank, Moon Marks earned and hunts finished. Nothing is printed for a character
// without any, and the tab then says so itself.
defined('MYAAC') or die('Direct access not allowed!');

require_once PLUGINS . 'lunaris-rankings/lib/bootstrap.php';

$lunarisPlayer = $context['player'] ?? null;
if (is_object($lunarisPlayer) && method_exists($lunarisPlayer, 'getId') && $lunarisPlayer->getId() > 0) {
	$lunarisE = static fn($text): string => htmlspecialchars((string)$text, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
	$lunarisFirsts = \LunarisRankings\HallOfFame::ofCharacter((int)$lunarisPlayer->getId());
	if ($lunarisFirsts) {
		$lunarisShow = 8;
		echo '<section class="lx-char__record lx-char__fame"><h4 class="lx-char__subtitle"><img src="images/items/3011.png" width="32" height="32" alt=""/>Hall of Fame</h4><ul class="lx-char__firsts">';
		foreach (array_slice($lunarisFirsts, 0, $lunarisShow) as $lunarisFirst) {
			echo '<li><time datetime="' . date('c', $lunarisFirst['time']) . '">' . $lunarisE(date('j M Y', $lunarisFirst['time'])) . '</time><b>' . $lunarisE($lunarisFirst['text']) . '</b>'
				. ($lunarisFirst['beta'] ? ' <span class="lx-badge">Beta</span>' : '') . '</li>';
		}
		$lunarisCount = count($lunarisFirsts);
		echo '</ul><p class="lx-char__more">' . $lunarisCount . ' Hall of Fame ' . ($lunarisCount === 1 ? 'first' : 'firsts') . ' in all'
			. ($lunarisCount > $lunarisShow ? ', the oldest ' . $lunarisShow . ' shown' : '') . '. <a href="' . $lunarisE(getLink('halloffame')) . '">See the Hall of Fame &raquo;</a></p></section>';
		unset($lunarisShow, $lunarisCount, $lunarisFirst);
	}
	unset($lunarisFirsts);

	// Moon Hunts: the hunter rank, Moon Marks earned and hunts finished (data/libs/systems/moon_hunts.lua)
	if (\LunarisRankings\MoonHunts::ready()) {
		$lunarisHunts = \LunarisRankings\MoonHunts::ofCharacter((int)$lunarisPlayer->getId());
		if ($lunarisHunts !== null && $lunarisHunts['earned'] > 0) {
			$lunarisRank = \LunarisRankings\MoonHunts::rankOf($lunarisHunts['earned'], \LunarisRankings\MoonHunts::ranks());
			echo '<section class="lx-char__record lx-char__hunts"><h4 class="lx-char__subtitle"><img src="images/items/25975.png" width="32" height="32" alt=""/>Moon Hunts</h4>'
				. '<dl class="lx-char__stats">'
				. '<div><dt>Hunter Rank</dt><dd><b>' . $lunarisE($lunarisRank['name']) . '</b></dd></div>'
				. '<div><dt>Moon Marks</dt><dd>' . number_format($lunarisHunts['earned']) . ' earned</dd></div>'
				. '<div><dt>Hunts Finished</dt><dd>' . number_format($lunarisHunts['finished']) . '</dd></div>'
				. '</dl><p class="lx-char__more"><a href="' . $lunarisE(getLink('moonhunts')) . '">About Moon Hunts &raquo;</a></p></section>';
			unset($lunarisRank);
		}
		unset($lunarisHunts);
	}
	unset($lunarisE);
}
unset($lunarisPlayer);

return true;
