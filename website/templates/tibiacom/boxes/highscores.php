<?php
// LunarisOT: the top 5 come from the highscores snapshot (plugin lunaris-rankings), the same list and ranks as the
// Highscores page and the client's Cyclopedia (staff left out, equal points share a rank). MyAAC's own query is the
// fallback when the plugin is missing. Not on the Highscores page itself (it is the same list).
if (str_starts_with(PAGE, 'highscores')) {
	return;
}
if (is_file(PLUGINS . 'lunaris-rankings/lib/bootstrap.php')) {
	require_once PLUGINS . 'lunaris-rankings/lib/bootstrap.php';
	$topPlayers = \LunarisRankings\Highscores::box(5);
} else {
	$topPlayers = Cache::remember('tibiacom_highscores_top_players', 10 * 60, function() {
		$topPlayers = getTopPlayers(5);
		foreach($topPlayers as &$player) {
			$player['outfit'] = $player['outfit_url'];
			$player['link'] = getPlayerLink($player['id'], false);
		}

		return $topPlayers;
	});
}

$twig->display('highscores.html.twig', array(
	'topPlayers' => $topPlayers
));
