<?php

use MyAAC\Models\Account as AccountModel;

defined('MYAAC') or die('Direct access not allowed!');

csrfProtect();

$title = 'Lost Account';

$key = $_POST['key'];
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
								tibiaot_end_game_logins((int)$account->getId(), 'lost account by recovery key'); // TibiaOT: remembered devices and game sessions end

								$statusMsg = '';
								if ($account->getCustomField('email_next') < time()) {
									$mailBody = $twig->render('mail.account.lost.new-email.html.twig', [
										'account' => $account,
										'newEmail' => $newEmail,
									]);

									// TibiaOT: the e-mail says what changed, never the password (mail.account.lost.new-email.html.twig)
									if (_mail($account->getCustomField('email'), configLua('serverName') . ' - Your account was recovered', $mailBody)) {
										$statusMsg = '<br /><small>You can log in with your new password now. We sent a note about the change to your new e-mail address.</small>';
									} else {
										$statusMsg = '<br /><p class="error">You can log in with your new password now, but the e-mail about the change could not be sent. For Admin: More info can be found in system/logs/mailer-error.log</p>';
									}
								} else {
									$statusMsg = '<br /><small>You can log in with your new password now. No e-mail was sent: this account received one a short while ago.</small>';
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
							$errors[] = 'This email is already registered!';
						}
					} else {
						$errors[] = Validator::getLastError();
					}
				}
				else {
					$errors[] = 'Passwords are not the same!';
				}
			}
			else {
				$errors[] = Validator::getLastError();
			}
		}
		else {
			$errors[] = 'Wrong recovery key!';
		}
	}
	else {
		$errors[] = 'Account of this character has no recovery key!';
	}
}
else {
	$errors[] = "Player or account of player <b>" . escapeHtml($nick) . "</b> doesn't exist.";
}

if (!empty($errors)) {
	$twig->display('error_box.html.twig', [
		'errors' => $errors,
	]);
}

$twig->display('account.back_button.html.twig', [
	'new_line' => true,
	'center' => true,
	'action' => getLink('account/lost/recovery-key/step-2') . '?nick=' . urlencode($nick) . '&key=' . urlencode($key),
]);
