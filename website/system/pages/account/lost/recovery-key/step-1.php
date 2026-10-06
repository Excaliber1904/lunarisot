<?php
defined('MYAAC') or die('Direct access not allowed!');

csrfProtect();

$title = 'Lost Account';

$nick = $_REQUEST['nick'] ?? '';
$key = is_string($_POST['key'] ?? null) ? $_POST['key'] : ''; // TibiaOT (Astra review 03, round 2, A-08): from a form only, never an address

if($account->isLoaded()) {
	$account_key = $account->getCustomField('key');

	if(!empty($account_key)) {
		$twig->display('account/lost/recovery-key.step-1.html.twig', [
			'nick' => $nick,
			'key' => $key,
		]);
	}
	else {
		$errors[] = "This character's account has no recovery key.";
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
