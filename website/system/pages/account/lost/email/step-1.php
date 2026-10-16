<?php
defined('MYAAC') or die('Direct access not allowed!');

// LunarisOT (the quality backlog chat, 2026-10-15; the website wording review's (1), N-1): this page is reached through
// Lost Account's step 1 (account/lost/step-1.php sets $account); by its own address (a refresh, an old link) $account was
// never set and the page answered a blank 500. Such a request goes to Lost Account's start.
if (!isset($account) || !($account instanceof OTS_Account)) {
	header('Location: ' . getLink('account/lost'));
	return;
}

require __DIR__ . '/../base.php';

csrfProtect();

$title = 'Lost Account';

$nick = $_REQUEST['nick'] ?? '';

if($account->isLoaded()) {
	if($account->getCustomField('email_next') < time()) {
		$twig->display('account/lost/email.html.twig', [
			'nick' => $nick,
		]);
	}
	else {
		lostAccountWriteCooldown($nick, (int)$account->getCustomField('email_next'));
	}
}
else {
	$errors[] = "There is no character named <b>" . escapeHtml($nick) . "</b>.";
}

if (!empty($errors)) {
	$twig->display('error_box.html.twig', [
		'errors' => $errors,
	]);
}

$twig->display('account.back_button.html.twig', [
	'new_line' => true,
	'center' => true,
	'action' => getLink('account/lost'),
]);
