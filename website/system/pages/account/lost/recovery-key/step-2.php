<?php
defined('MYAAC') or die('Direct access not allowed!');

csrfProtect();

$title = 'Lost Account';

// TibiaOT (Astra review 03, round 2, A-08): the key from a form only. It was read from the address too, and the Back
// buttons put it there, so it stood in the browser's address bar and history.
$key = is_string($_POST['key'] ?? null) ? $_POST['key'] : '';
$nick = $_REQUEST['nick'] ?? '';

$player = new OTS_Player();
$account = new OTS_Account();
$player->find($nick);
if($player->isLoaded()) {
	$account = $player->getAccount();
}

if($account->isLoaded()) {
	$accountKey = $account->getCustomField('key');
	if(!empty($accountKey)) {
		if(hash_equals((string)$accountKey, (string)$key)) { // TibiaOT: exact, not loose ==
			$twig->display('account/lost/recovery-key.step-2.html.twig', [
				'nick' => $nick,
				'key' => $key,
			]);
		}
		else {
			$errors[] = 'That recovery key is not right.';
		}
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
	'action' => getLink('account/lost/step-1') . '?action=recovery-key&nick=' . urlencode($nick),
	'fields' => ['key' => $key], // TibiaOT (A-08): in the form, not the address
]);
