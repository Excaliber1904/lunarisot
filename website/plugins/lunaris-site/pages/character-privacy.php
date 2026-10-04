<?php
/**
 * /character-privacy: the Account Management setting "hide the equipment / outfits / mounts of my characters" (D50, three
 * separate switches since 2026-10-03, lib/Privacy.php). A POST with the form's token saves it, notes it in the account's
 * logs and goes back to Account Management; a GET shows the setting on its own. Logged-in accounts only.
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
	$lunarisHide = [];
	foreach (array_keys(\LunarisSite\Privacy::PARTS) as $lunarisPart) {
		$lunarisHide[$lunarisPart] = !empty($_POST['hide_' . $lunarisPart]);
	}
	if ($lunarisHide !== \LunarisSite\Privacy::hidden((int)$account_logged->getId())) {
		if (!\LunarisSite\Privacy::setHidden((int)$account_logged->getId(), $lunarisHide)) {
			// the installer has not made the setting's table yet (lib/Privacy.php): say so instead of a blank error
			echo \LunarisSite\Site::box(\LunarisSite\Site::picture('item', 4100, 24) . 'Character Page',
				'<div class="lx-alert lx-alert--error">Your setting could not be saved right now: this part of the website is being updated. Please try again in a few minutes.</div>', 'character-page');
			echo '<p><a class="lx-btn" href="' . \LunarisSite\Site::e(getLink('account/manage')) . '">Back to Account Management</a></p>';
			return;
		}
		$lunarisList = \LunarisSite\Privacy::listOf($lunarisHide);
		$account_logged->logAction('Character pages: ' . ($lunarisList === '' ? 'equipment, outfits and mounts shown to everyone.' : $lunarisList . ' hidden from others.'));
	}
	header('Location: ' . getLink('account/manage') . '#Character+Page', true, 303);
	exit;
}
echo \LunarisSite\Site::box(\LunarisSite\Site::picture('item', 4100, 24) . 'Character Page', \LunarisSite\Privacy::form((int)$account_logged->getId()), 'character-page');
echo '<p><a class="lx-btn" href="' . \LunarisSite\Site::e(getLink('account/manage')) . '">Back to Account Management</a></p>';
