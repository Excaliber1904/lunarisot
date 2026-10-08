<?php

use MyAAC\Models\Account as AccountModel;

defined('MYAAC') or die('Direct access not allowed!');

csrfProtect();

$title = 'Lost Account';

$key = is_string($_POST['key'] ?? null) ? $_POST['key'] : '';
$nick = $_POST['nick'] ?? '';
$newPassword = $_POST['password'] ?? '';
$passwordRepeat = $_POST['password_repeat'] ?? '';
$newEmail = $_POST['email'] ?? '';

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
			if(Validator::password($newPassword)) {
				if ($newPassword == $passwordRepeat) {
					if (Validator::email($newEmail)) {
						$emailExists = AccountModel::where('email', $newEmail)->count() > 0;
						if (!$emailExists) {

							$hooks->trigger(HOOK_ACCOUNT_LOST_RECOVERY_KEY_STEP_3_POST);

							if (empty($errors)) {
								$account->setEMail($newEmail);

								$tmp_new_pass = $newPassword;
								if (USE_ACCOUNT_SALT) {
									$salt = generateRandomString(10, false, true, true);
									$tmp_new_pass = $salt . $newPassword;
								}

								$account->setPassword(encrypt($tmp_new_pass));
								$account->save();

								if (USE_ACCOUNT_SALT) {
									$account->setCustomField('salt', $salt);
								}
								$gameLoginsEnded = tibiaot_end_game_logins((int)$account->getId(), 'lost account by recovery key'); // TibiaOT: remembered devices and game sessions end
								tibiaot_log_action($account, 'Password and e-mail address changed with the recovery key.'); // TibiaOT (Astra review 03, B-01): in the account's history; never stops the page (Astra review 04, round 3, A-15)

								$statusMsg = '';
								if ($account->getCustomField('email_next') < time()) {
									$mailBody = $twig->render('mail.account.lost.new-email.html.twig', [
										'account' => $account,
										'newEmail' => $newEmail,
									]);

									// TibiaOT: the e-mail says what changed, never the password (mail.account.lost.new-email.html.twig)
									if (_mail($account->getCustomField('email'), 'Your ' . configLua('serverName') . ' account was recovered', $mailBody)) {
										$statusMsg = '<br /><small>You can log in with your new password now. We sent a note about the change to your new e-mail address.</small>';
									} else {
										$statusMsg = '<br /><p class="error">You can log in with your new password now, but the e-mail about the change could not be sent.</p>'; // TibiaOT (wording review W-16f): no file path for players
									}
								} else {
									$statusMsg = '<br /><small>You can log in with your new password now. No e-mail was sent: this account received one a short while ago.</small>';
								}
								if (!$gameLoginsEnded) {
									$statusMsg .= '<p class="error">' . tibiaot_game_logins_not_ended(false) . '</p>'; // TibiaOT (Astra review 04, round 2, A-09)
								}

								$twig->display('account/lost/finish.new-email.html.twig', [
									'statusMsg' => $statusMsg,
									'account' => $account,
									'newEmail' => $newEmail,
								]);

								return;
							}
						}
						else {
							$errors[] = 'Another account already uses this e-mail address.';
						}
					} else {
						$errors[] = Validator::getLastError();
					}
				}
				else {
					$errors[] = "The two passwords don't match.";
				}
			}
			else {
				$errors[] = Validator::getLastError();
			}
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
	'action' => getLink('account/lost/recovery-key/step-2') . '?nick=' . urlencode($nick),
	'fields' => ['key' => $key], // TibiaOT (Astra review 03, round 2, A-08): in the form, never in the address
]);
