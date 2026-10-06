<?php
defined('MYAAC') or die('Direct access not allowed!');

csrfProtect();

$title = 'Lost Account';

$code = $_REQUEST['code'] ?? '';
$character = $_REQUEST['character'] ?? '';

if(empty($code) || empty($character)) {
	$twig->display('account/lost/check-code.html.twig', [
		'code' => $code,
		'characters' => $character,
	]);
}
else {
	$player = new OTS_Player();
	$account = new OTS_Account();
	$player->find($character);
	if($player->isLoaded()) {
		$account = $player->getAccount();
	}

	if($account->isLoaded()) {
		// TibiaOT: exact, not loose ==; at most TIBIAOT_RESET_CODE_HOURS old (Astra review 03, A-04); code and time in one read (round 3)
		if(tibiaot_reset_code_valid((int)$account->getId(), is_string($code) ? $code : '')) {
			$twig->display('account/lost/check-code.finish.html.twig', [
				'character' => $character,
				'code' => $code,
			]);
		}
		else {
			$error = 'That code is not right, or it has expired.';
		}
	}
	else {
		$error = 'There is no such character.';
	}
}

if(!empty($error)) {
	$twig->display('error_box.html.twig', [
		'errors' => [$error],
	]);

	echo '<br/>';

	$twig->display('account/lost/check-code.html.twig', [

	]);
}
