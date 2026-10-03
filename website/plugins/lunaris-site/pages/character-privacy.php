<?php
/**
 * /character-privacy: the Account Management setting "hide the equipment, outfits and mounts of my characters" (D49,
 * lib/Privacy.php). A POST with the form's token saves it, notes it in the account's logs and goes back to Account
 * Management; a GET shows the setting on its own. Logged-in accounts only.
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
	$lunarisHide = !empty($_POST['hide_looks']);
	\LunarisSite\Privacy::setHidesLooks((int)$account_logged->getId(), $lunarisHide);
	$account_logged->logAction($lunarisHide ? 'Hid the equipment, outfits and mounts of the characters on the website.' : 'Showed the equipment, outfits and mounts of the characters on the website again.');
	header('Location: ' . getLink('account/manage') . '#Character+Page', true, 303);
	exit;
}
echo \LunarisSite\Site::box(\LunarisSite\Site::picture('item', 4100, 24) . 'Character Page', \LunarisSite\Privacy::form((int)$account_logged->getId()), 'character-page');
echo '<p><a class="lx-btn" href="' . \LunarisSite\Site::e(getLink('account/manage')) . '">Back to Account Management</a></p>';
