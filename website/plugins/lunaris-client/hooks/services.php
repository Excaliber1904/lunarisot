<?php
// Services the game client asks the website for (config.ini hintsUrl -> /client/hints). Answered here, before the page
// router, so they never render a page and also work while the site is closed for maintenance.
defined('MYAAC') or die('Direct access not allowed!');

$lunarisClientPath = parse_url($_SERVER['REQUEST_URI'] ?? '', PHP_URL_PATH) ?? '';
if (preg_match('#^/+client/hints/?$#', $lunarisClientPath)) {
	require_once PLUGINS . 'lunaris-client/lib/Hints.php';
	\LunarisClient\Hints::serve(rtrim((string)($config['server_path'] ?? ''), '/\\') . '/data/json/eventscheduler/events.json');
}
unset($lunarisClientPath);

return true;
