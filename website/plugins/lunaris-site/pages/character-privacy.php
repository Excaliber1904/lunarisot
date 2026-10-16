<?php
/**
 * /character-privacy: the Account Management setting "hide the equipment / outfits / mounts / skills of my characters"
 * (D50, three separate switches since 2026-10-03, skills since 2026-10-07 (D96); lib/Privacy.php). A POST with the
 * form's token saves only the switches the player changed on the form they saw (two tabs never undo each other), notes
 * it in the account's logs and goes back to Account Management; a GET shows the setting on its own and changes nothing.
 * Logged-in accounts only, and only their own account's setting (the session's account; nothing posted names one).
 * (Pages run in MyAAC's global scope.)
 */
defined('MYAAC') or die('Direct access not allowed!');

require_once PLUGINS . 'lunaris-site/lib/bootstrap.php';
require_once PLUGINS . 'lunaris-site/lib/Privacy.php';

$title = 'Character Page Privacy';

if (empty($logged) || !isset($account_logged) || !$account_logged->isLoaded()) {
	header('Location: ' . getLink('account/manage'), true, 303);
	exit;
}
if (isRequestMethod('post')) {
	csrfProtect();
	// LunarisOT (2026-10-07, L02): only what the player changed on the form they saw, never the whole row: a second tab
	// with an older form, or a save landing in between, keeps the other switches as they are
	$lunarisChanges = \LunarisSite\Privacy::changesFrom($_POST);
	if ($lunarisChanges) {
		if (!\LunarisSite\Privacy::setHidden((int)$account_logged->getId(), $lunarisChanges)) {
			// the installer has not made the setting's table yet (lib/Privacy.php): say so instead of a blank error
			echo \LunarisSite\Site::box(\LunarisSite\Site::picture('item', 4100, 24) . 'Character Page',
				'<div class="lx-alert lx-alert--error">Your setting could not be saved right now: this part of the website is being updated. Please try again in a few minutes.</div>', 'character-page');
			echo '<p><a class="lx-btn" href="' . \LunarisSite\Site::e(getLink('account/manage')) . '">Back to Account Management</a></p>';
			return;
		}
		// what is hidden now, as stored (another save may have changed a switch this form left alone)
		$lunarisList = \LunarisSite\Privacy::listOf(\LunarisSite\Privacy::hidden((int)$account_logged->getId()));
		tibiaot_log_action($account_logged, 'Character pages: ' . ($lunarisList === '' ? 'everything shown to everyone.' : $lunarisList . ' hidden from others.')); // LunarisOT: a failed history line never stops the page (the quality backlog chat, 2026-10-15; Astra review 04, round 3, (3))
	}
	header('Location: ' . getLink('account/manage') . '#Character+Page', true, 303);
	exit;
}
echo \LunarisSite\Site::box(\LunarisSite\Site::picture('item', 4100, 24) . 'Character Page', \LunarisSite\Privacy::form((int)$account_logged->getId()), 'character-page');
echo '<p><a class="lx-btn" href="' . \LunarisSite\Site::e(getLink('account/manage')) . '">Back to Account Management</a></p>';
