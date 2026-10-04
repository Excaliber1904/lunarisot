<?php
/**
 * LunarisOT "Join in 3 steps" box (replaces the template's newcomer box): create an account, download the client, log
 * in. Shown to visitors who are not logged in, on every page but the home page (its landing has the same steps,
 * plugins/lunaris-site), the sign-up and login pages and Downloads (each is one of the steps).
 */
defined('MYAAC') or die('Direct access not allowed!');

if ($logged || !empty($lxHome) || in_array(PAGE, ['account/create', 'account/manage', 'downloads'], true)) {
	return;
}

// before the launch the third step names the day, like the home page's own steps (plugins/lunaris-site lib/Landing.php;
// wording review W-29): "Log In and Play" only once playing is possible. $lxLaunchAt/$lxNow come from index.php.
$lxJoinOpen = !isset($lxLaunchAt, $lxNow) || $lxNow >= $lxLaunchAt;
$twig->display('join.html.twig', [
	'link_create' => getLink('account/create'),
	'link_downloads' => getLink('downloads'),
	'login_step' => $lxJoinOpen ? 'Log In and Play'
		: 'Log In on ' . (new DateTimeImmutable('@' . $lxLaunchAt))->setTimezone(new DateTimeZone('America/New_York'))->format('j F'),
]);
