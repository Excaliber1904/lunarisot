<?php
/**
 * /server-info: the world's rates and rules, read from deploy/SERVER-INFO.md (D-W9: the one file the owner edits;
 * on the VPS the bundle's copy in plugins/lunaris-site/data). Replaces MyAAC's Server Info page (this file has the
 * same name, so it takes over the route); MyAAC's /ots-info and /exp-stages redirect here (lunaris-site.json).
 * A one-line intro with the file's date, a jump bar to every section, then each section as a box (lib/ServerInfo.php).
 * (Pages run in MyAAC's global scope: the body is a closure so its variables can't overwrite the template's.)
 */
defined('MYAAC') or die('Direct access not allowed!');

use LunarisSite\ServerInfo;
use LunarisSite\Site;

require_once PLUGINS . 'lunaris-site/lib/bootstrap.php';

$title = 'Server Info';

echo (static function (): string {
	$loaded = ServerInfo::load();
	if ($loaded === null) {
		return Site::styles() . '<div class="srv">' . Site::box('Server Info', '<p>The rates and rules can\'t be shown right now. Please try again later.</p>') . '</div>';
	}
	$html = ServerInfo::render($loaded['doc'], [
		'here' => Site::here('server-info'),
		'server' => Site::serverName(),
		'updated' => $loaded['updated'],
		'picture' => [Site::class, 'picture'],
		'box' => [Site::class, 'box'],
	]);
	// phones (website chat 2, Part 5; owner D-W17, 2026-10-03): the sections fold, a drop-down list to jump, Back to Top
	return Site::styles() . '<div class="srv" id="srv">' . $html . '</div>' . ServerInfo::script();
})();
