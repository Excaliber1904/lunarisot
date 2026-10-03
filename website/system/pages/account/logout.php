<?php
/**
 * Logout Account
 *
 * @package   MyAAC
 * @author    Slawkens <slawkens@gmail.com>
 * @copyright 2021 MyAAC
 * @link      https://my-aac.org
 */
defined('MYAAC') or die('Direct access not allowed!');

$title = 'Logout';

require __DIR__ . '/base.php';

if(!$logged) {
	return;
}

// TibiaOT (website chat 2, Part 9; Phase 5 chat 1 finding (3)): only a POST with the page's own token logs out (the
// theme's Log Out button is such a form). A plain link (GET /account/logout) could be followed by any other site, so it
// shows the same button instead.
if(!isRequestMethod('post') || !isValidToken()) {
	echo '<div class="lx-note"><b>Log out of your account?</b></div>'
		. '<form method="post" action="' . htmlspecialchars(getLink('account/logout')) . '" class="lx-buttonrow">' . csrf(true)
		. '<button type="submit" class="lx-btn lx-btn--gold">Log Out</button>'
		. '<a class="lx-btn" href="' . htmlspecialchars(getLink('account/manage')) . '">Back to My Account</a></form>';
	return;
}

require SYSTEM . 'logout.php';

$twig->display('account.logout.html.twig');
