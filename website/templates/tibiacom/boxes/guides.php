<?php
/**
 * LunarisOT "Guides" box: picture tiles to the Library pages players look for most (Server Info, Creatures, Moon Hunts,
 * Event Schedule, Spells, Commands), like a big server's wiki box. Not on the home page (its landing links the same
 * pages) and the tile of the page you are on is left out.
 */
defined('MYAAC') or die('Direct access not allowed!');

if (!empty($lxHome)) {
	return;
}

(static function (): void {
	$guides = [
		['server-info', 2822, 'Server Info'],
		['monsters', 3420, 'Creatures'],
		['moonhunts', 25975, 'Moon Hunts'],
		['events', 6578, 'Event Schedule'],
		['spells', 3059, 'Spells'],
		['commands', 2850, 'Commands'],
	];
	$here = explode('/', PAGE)[0];
	$tiles = '';
	foreach ($guides as [$page, $icon, $label]) {
		if ($page === $here) {
			continue;
		}
		$tiles .= '<a href="' . htmlspecialchars(getLink($page), ENT_QUOTES) . '"><img src="images/items/' . $icon . '.png" width="32" height="32" alt="" loading="lazy" />' . htmlspecialchars($label) . '</a>';
	}
	echo '<section class="lx-sbox lx-guides-box" id="GuidesBox"><h2 class="lx-sbox__head"><img class="lx-sbox__icon" src="images/items/2850.png" width="32" height="32" alt="" />Guides</h2>'
		. '<div class="lx-guides">' . $tiles . '</div></section>';
})();
