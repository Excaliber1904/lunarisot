<?php
/**
 * /livestreams: who is streaming right now and how to watch (Part D, 2026-10-01). Canary's !livestream writes
 * `active_livestream_casters` (data/scripts/talkactions/player/livestream_system.lua: status 1 open, 3 with a password,
 * the viewer count every 10 seconds) and LunarisOT records the streamer's client in KV livestream-system.client
 * ("official" or "lunaris"): the engine copies the streamer's own packets, so viewers need the same client. Viewers log
 * in with the e-mail @livestream (any word as password, or the stream's password). Staff are never listed. The bonus,
 * level and viewer limits come from config.lua. Read to be scanned (owner: icon cards, steps, a check list).
 * (Pages run in MyAAC's global scope: the body is a closure so its variables can't overwrite the template's.)
 */
defined('MYAAC') or die('Direct access not allowed!');

use LunarisEvents\Ui;
use LunarisRankings\Kv;

require_once PLUGINS . 'lunaris-rankings/lib/bootstrap.php';

$title = 'Livestreams';

echo (static function (): string {
	global $db;
	$e = static fn($text): string => Ui::e($text);
	$item = static fn(int $id): string => '<img class="ls-sprite" src="' . Ui::e(setting('core.item_images_url') . $id . setting('core.item_images_extension')) . '" alt=""/>';
	$vocations = config('vocations') ?? [];
	$bonus = (int)round(((float)(configLua('livestreamExperienceMultiplier') ?? 1.0) - 1.0) * 100);
	$minLevel = (int)(configLua('livestreamCasterMinLevel') ?? 200);
	$freePremium = in_array(strtolower((string)(configLua('freePremium') ?? 'false')), ['true', '1', 'yes'], true) || configLua('freePremium') === true;
	$viewers = (int)($freePremium ? (configLua('livestreamPremiumMaximumViewers') ?? 20) : (configLua('livestreamMaximumViewers') ?? 10));
	$perIp = (int)(configLua('livestreamMaximumViewersPerIP') ?? 2);

	// who is live: online, streaming (status 1 or 3), not staff; most watched first
	$live = [];
	if ($db && $db->hasTable('active_livestream_casters')) {
		$query = $db->query('SELECT p.`id`, p.`name`, p.`level`, p.`vocation`, c.`livestream_status` AS `status`, c.`livestream_viewers` AS `viewers`, k.`value` AS `client`'
			. ' FROM `active_livestream_casters` c'
			. ' JOIN `players` p ON p.`id` = c.`caster_id`'
			. ' JOIN `accounts` a ON a.`id` = p.`account_id`'
			. ' JOIN `players_online` o ON o.`player_id` = p.`id`'
			. " LEFT JOIN `kv_store` k ON k.`key_name` = CONCAT('player.', p.`id`, '.livestream-system.client')"
			. ' WHERE c.`livestream_status` >= 1 AND ' . tibiaot_public_player_sql('p', 'a')
			. ' ORDER BY c.`livestream_viewers` DESC, p.`name`');
		$live = $query ? $query->fetchAll(PDO::FETCH_ASSOC) : [];
	}

	$html = '<style>
.ls { color: #5A2800; }
.ls .InnerTableContainer { padding: 8px 10px; box-sizing: border-box; }
.ls p { margin: 4px 0 8px; line-height: 1.45; }
.ls .wrap { overflow-x: auto; }
.ls .muted { color: #6b5a3e; font-size: 11px; }
.ls .ls-sprite { width: 32px; height: 32px; image-rendering: pixelated; flex: none; }
.ls-cards { display: grid; grid-template-columns: repeat(auto-fill, minmax(170px, 1fr)); gap: 8px; }
.ls-card { display: flex; align-items: center; gap: 8px; background: #F1E0C6; border: 1px solid #C9AE82; border-radius: 6px; padding: 8px; }
.ls-card > div { min-width: 0; }
.ls-card b { display: block; font-size: 13px; }
.ls-card span { display: block; font-size: 11px; color: #6b5a3e; line-height: 1.35; }
.ls-steps { display: grid; grid-template-columns: repeat(auto-fill, minmax(165px, 1fr)); gap: 8px; margin-bottom: 10px; }
.ls-step { position: relative; background: #F1E0C6; border: 1px solid #C9AE82; border-radius: 6px; padding: 10px 8px 8px; text-align: center; }
.ls-step .n { position: absolute; top: 6px; left: 6px; width: 20px; height: 20px; line-height: 20px; border-radius: 50%; background: #505050; color: #fff; font-size: 11px; font-weight: bold; }
.ls-step .ls-sprite { width: 48px; height: 48px; }
.ls-step b { display: block; margin: 4px 0 2px; font-size: 13px; }
.ls-step span { display: block; font-size: 11px; line-height: 1.4; }
.ls-step code, .ls code { background: #E2D2B4; padding: 0 4px; border-radius: 3px; font-size: 12px; white-space: nowrap; }
.ls-good { margin: 0; padding: 0; list-style: none; columns: 2 300px; column-gap: 18px; }
.ls-good li { padding: 2px 0 2px 20px; position: relative; break-inside: avoid; font-size: 12px; }
.ls-good li::before { content: "\2713"; position: absolute; left: 2px; color: #2e7d32; font-weight: bold; }
.ls-badge { display: inline-block; padding: 0 6px; border-radius: 3px; background: #505050; color: #fff; font-size: 10px; white-space: nowrap; }
.ls-badge.free { background: #2e7d32; }
.ls-badge.lunaris { background: #3f6b8f; }
.ls .num { text-align: right; white-space: nowrap; }
.ls td { vertical-align: middle; }
</style><div class="ls">';

	// ---------------------------------------------------------------------------------------- the top
	$facts = [
		[3076, count($live) . ' Live Now', count($live) === 1 ? 'Player Streaming Right Now' : 'Players Streaming Right Now'],
		[3484, 'Free to Watch', 'No Account Needed'],
		[5805, $bonus > 0 ? '+' . $bonus . '% Experience' : 'Show Your Hunt', $bonus > 0 ? 'When You Stream Without a Password' : 'Stream for Fun'],
		[3059, 'Level ' . number_format($minLevel) . '+', 'To Stream Yourself'],
	];
	$cards = '';
	foreach ($facts as [$icon, $head, $line]) {
		$cards .= '<div class="ls-card">' . $item($icon) . '<div><b>' . $e($head) . '</b><span>' . $e($line) . '</span></div></div>';
	}
	$html .= Ui::box('Livestreams', '<p>Watch other players hunt, live, with the game client. Pick a stream below and follow the steps.</p><div class="ls-cards">' . $cards . '</div>', 'top-of-page');

	// ---------------------------------------------------------------------------------------- live now
	if ($live) {
		$rows = [];
		foreach ($live as $row) {
			$client = Kv::text($row['client'] ?? null) === 'lunaris' ? '<span class="ls-badge lunaris">Lunaris Client</span>' : '<span class="ls-badge">Standard Client</span>'; // the 15.11 client's name (D32, 2026-10-03); kept after D104 (playtest chat B, 2026-10-14): CipSoft's client still logs in, and a viewer needs the streamer's client, so a stream from it says so
			$access = (int)$row['status'] === 3 ? '<span class="ls-badge">Password</span>' : '<span class="ls-badge free">Free to Watch</span>';
			$rows[] = [
				'<b><a href="' . $e(getPlayerLink($row['name'], false)) . '">' . $e($row['name']) . '</a></b><br/><span class="muted">Level ' . number_format((int)$row['level']) . ' ' . $e($vocations[(int)$row['vocation']] ?? '') . '</span>',
				$client,
				$access,
				'<span class="num">' . number_format((int)$row['viewers']) . '</span>',
			];
		}
		$body = '<div class="wrap">' . Ui::table($rows, ['Streamer', 'Watch With', 'Access', 'Viewers'], ['40%', '22%', '20%']) . '</div>';
	} else {
		$body = '<p><b>Nobody is streaming right now.</b> Players of level ' . number_format($minLevel) . ' or higher start a stream in the game with <code>!livestream on</code>.</p>';
	}
	$html .= Ui::box('Live Now', $body . '<p class="muted">This list shows who was live when you opened the page. The game updates the viewer counts every 10 seconds.</p>', 'live');

	// ---------------------------------------------------------------------------------------- how to watch
	$steps = [
		[3463, 'Same Client', 'Open the client the streamer uses (see "Watch With" above).'],
		[3505, 'Log In', 'E-mail <code>@livestream</code>, password: any word (or the stream\'s password).'],
		[3076, 'Pick a Stream', 'Choose the streamer from the character list.'],
		[3507, 'Watch and Chat', 'Talk in the Livestream channel. <code>/name</code> sets your viewer name.'],
	];
	$stepHtml = '';
	foreach ($steps as $i => [$icon, $head, $line]) {
		$stepHtml .= '<div class="ls-step"><span class="n">' . ($i + 1) . '</span>' . $item($icon) . '<b>' . $e($head) . '</b><span>' . $line . '</span></div>';
	}
	$html .= Ui::box('How to Watch', '<div class="ls-steps">' . $stepHtml . '</div>', 'watch');

	// ---------------------------------------------------------------------------------------- streaming yourself
	$good = [
		'Say <code>!livestream on</code> in the game (level ' . number_format($minLevel) . ' or higher), <code>!livestream off</code> to stop.',
		$bonus > 0 ? '<b>+' . $bonus . '% experience</b> while you stream without a password.' : 'Streaming gives no experience bonus.',
		'Viewers see your screen: the map, your backpacks and your friends list (VIP list). <b>Private messages stay private.</b>',
		'Up to ' . number_format($viewers) . ' viewers a stream, ' . number_format($perIp) . ' from one internet address.',
		'Set a password (<code>!livestream password, word</code>), kick, ban or mute a viewer.',
		'<code>!livestream help</code> lists every command.',
	];
	$html .= Ui::box('Stream Yourself', '<ul class="ls-good"><li>' . implode('</li><li>', $good) . '</li></ul>', 'stream');

	return $html . '</div>';
})();
