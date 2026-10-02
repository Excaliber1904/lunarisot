<?php
/**
 * LunarisOT "Join in 3 steps" box (replaces the template's newcomer box): create an account, download the client, log
 * in. Shown to visitors who are not logged in, on every page but the home page (its landing has the same steps,
 * plugins/lunaris-site).
 */
defined('MYAAC') or die('Direct access not allowed!');

if ($logged || (PAGE === 'news' && !isset($_GET['archive']))) {
	return;
}

$twig->display('join.html.twig', [
	'link_create' => getLink('account/create'),
	'link_downloads' => getLink('downloads'),
]);
