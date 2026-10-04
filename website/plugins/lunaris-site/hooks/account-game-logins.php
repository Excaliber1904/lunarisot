<?php
/**
 * HOOK_ACCOUNT_MANAGE_BEFORE_PUBLIC_INFORMATION: on Account Management, right after the account's own information, the
 * box "Game Logins": the remembered devices, the open game login sessions and Log Out Everywhere (lib/GameLogins.php,
 * pages/game-logins.php). Runs inside MyAAC's Hook::execute (not the global scope).
 */
defined('MYAAC') or die('Direct access not allowed!');

if (!empty($GLOBALS['logged']) && isset($GLOBALS['account_logged']) && is_object($GLOBALS['account_logged'])) {
	try {
		require_once PLUGINS . 'lunaris-site/lib/bootstrap.php';
		require_once PLUGINS . 'lunaris-site/lib/GameLogins.php';
		echo '<a name="Game+Logins"></a>' . \LunarisSite\GameLogins::box((int)$GLOBALS['account_logged']->getId());
	} catch (\Throwable $lunarisError) {
		log_append('lunaris-site.log', 'account game logins: ' . $lunarisError->getMessage());
	}
}

return true;
