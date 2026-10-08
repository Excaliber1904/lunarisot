<?php
/**
 * /game-logins: "Log Out Everywhere" on Account Management (lib/GameLogins.php). A POST with the form's token ends every
 * remembered device and every game login session of the logged-in account, notes it in the account's logs and goes back
 * to Account Management, which says what was ended; a GET shows the box on its own. Logged-in accounts only.
 * (Pages run in MyAAC's global scope.)
 */
defined('MYAAC') or die('Direct access not allowed!');

require_once PLUGINS . 'lunaris-site/lib/bootstrap.php';
require_once PLUGINS . 'lunaris-site/lib/GameLogins.php';

$title = 'Game Logins';

if (empty($logged) || !isset($account_logged) || !$account_logged->isLoaded()) {
	header('Location: ' . getLink('account/manage'), true, 303);
	exit;
}
if (isRequestMethod('post')) {
	csrfProtect();
	$lunarisEnded = \LunarisSite\GameLogins::endAll((int)$account_logged->getId());
	// (a history line that fails never loses the note, "could not finish" included: Astra review 04, round 3, A-15's sweep)
	tibiaot_log_action($account_logged, \LunarisSite\GameLogins::doneText($lunarisEnded));
	setSession(\LunarisSite\GameLogins::DONE, $lunarisEnded);
	header('Location: ' . getLink('account/manage') . '#Game+Logins', true, 303);
	exit;
}
echo \LunarisSite\GameLogins::box((int)$account_logged->getId());
echo '<p><a class="lx-btn" href="' . \LunarisSite\Site::e(getLink('account/manage')) . '">Back to Account Management</a></p>';
