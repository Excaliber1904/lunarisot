<?php
/**
 * HOOK_ACCOUNT_MANAGE_BEFORE_ACCOUNT_LOGS: on Account Management, the box "Character Page" with the four switches that
 * hide the account's characters' equipment, outfits, mounts or skills on the website (D50, D96; lib/Privacy.php). Runs
 * inside MyAAC's Hook::execute (not the global scope).
 */
defined('MYAAC') or die('Direct access not allowed!');

if (!empty($GLOBALS['logged']) && isset($GLOBALS['account_logged']) && is_object($GLOBALS['account_logged'])) {
	try {
		require_once PLUGINS . 'lunaris-site/lib/bootstrap.php';
		require_once PLUGINS . 'lunaris-site/lib/Privacy.php';
		echo '<a name="Character+Page"></a>' . \LunarisSite\Site::box(\LunarisSite\Site::picture('item', 4100, 24) . 'Character Page',
			\LunarisSite\Privacy::form((int)$GLOBALS['account_logged']->getId()), 'character-page');
	} catch (\Throwable $lunarisError) {
		log_append('lunaris-site.log', 'account privacy: ' . $lunarisError->getMessage());
	}
}

return true;
