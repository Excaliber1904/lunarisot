<?php
/**
 * Change Email
 *
 * @package   MyAAC
 * @author    Gesior <jerzyskalski@wp.pl>
 * @author    Slawkens <slawkens@gmail.com>
 * @copyright 2019 MyAAC
 * @link      https://my-aac.org
 */
defined('MYAAC') or die('Direct access not allowed!');

$title = 'Change E-mail'; // TibiaOT: the wording review's words on this page (W-16 (b)), dates as on every page (S-3)
require __DIR__ . '/base.php';

if(!$logged) {
	return;
}

csrfProtect();

// TibiaOT (Astra review 03, round 3, A-11): the pending address and its time in one read, and below they are scheduled,
// cancelled and confirmed together. Read and written apart, a confirm could pair one request's finished wait with the
// address of a request made meanwhile, or confirm one cancelled meanwhile.
$pending = $db->query('SELECT `email_new`, `email_new_time` FROM `accounts` WHERE `id` = ' . (int)$account_logged->getId())->fetch(PDO::FETCH_ASSOC) ?: [];
$email_new_time = (int)($pending['email_new_time'] ?? 0);

if($email_new_time > 10) {
	$email_new = (string)($pending['email_new'] ?? '');
}

if($email_new_time < 10) {
	if(isset($_POST['changeemailsave']) && $_POST['changeemailsave'] == 1) {
		$email_new = $_POST['new_email'];
		$post_password = $_POST['password'];

		if(!Validator::email($email_new)) {
			$errors[] = Validator::getLastError();
		}
		// TibiaOT (owner, 2026-10-04): the e-mail address is the login, so no other account may already use it
		elseif(tibiaot_email_taken($email_new, (int)$account_logged->getId())) {
			$errors[] = 'Another account already uses this e-mail address.';
		}

		if(empty($post_password)) {
			$errors[] = 'Please enter your password.';
		}
		else {
			$post_password = encrypt((USE_ACCOUNT_SALT ? $account_logged->getCustomField('salt') : '') . $post_password);
			if(!hash_equals((string)$account_logged->getPassword(), $post_password)) { // TibiaOT: exact, not loose !=
				$errors[] = 'That password is not right.';
			}
		}

		if(empty($errors)) {
			$email_new_time = time() + setting('core.account_mail_change') * 24 * 3600;
			$db->prepare('UPDATE `accounts` SET `email_new` = ?, `email_new_time` = ? WHERE `id` = ?')->execute([$email_new, $email_new_time, (int)$account_logged->getId()]); // TibiaOT (A-11): together
			$twig->display('success.html.twig', array(
				'title' => 'E-mail Change Requested',
				'description' => 'You asked to change your e-mail address to <b>' . escapeHtml($email_new) . '</b>. It changes after <b>' . date("j F Y, H:i", $email_new_time) . ' US Eastern</b>; until then you can cancel the request.'
			));
		}
		else
		{
			//show errors
			$twig->display('error_box.html.twig', array('errors' => $errors));

			//show form
			$twig->display('account.change-email.html.twig', array(
				'new_email' => isset($_POST['new_email']) ? $_POST['new_email'] : null
			));
		}
	}
	else
	{
		$twig->display('account.change-email.html.twig', array(
			'new_email' => isset($_POST['new_email']) ? $_POST['new_email'] : null
		));
	}

}
else
{
	if($email_new_time < time()) {
		// TibiaOT: checked again when the change is confirmed: another account may have started using the address while
		// this one waited. Then the request ends and the form asks for another address.
		if (isset($_POST['changeemailsave']) && $_POST['changeemailsave'] == 1 && tibiaot_email_taken((string)$email_new, (int)$account_logged->getId())) {
			// TibiaOT (A-11): ends this request only, not one made meanwhile
			$db->prepare("UPDATE `accounts` SET `email_new` = '', `email_new_time` = 0 WHERE `id` = ? AND `email_new` = ? AND `email_new_time` = ?")->execute([(int)$account_logged->getId(), (string)$email_new, $email_new_time]);
			$twig->display('error_box.html.twig', ['errors' => ['Another account started using <b>' . escapeHtml((string)$email_new) . '</b> while you waited, so your e-mail address was not changed. Please pick another one.']]);
			$twig->display('account.change-email.html.twig', ['new_email' => null]);
		}
		else if (isset($_POST['changeemailsave']) && $_POST['changeemailsave'] == 1) {
			// TibiaOT (Astra review 03, round 3, A-11): only the request read above, still exactly as read and with its wait
			// over, in one update
			$confirm = $db->prepare("UPDATE `accounts` SET `email` = ?, `email_new` = '', `email_new_time` = 0 WHERE `id` = ? AND `email_new` = ? AND `email_new_time` = ? AND `email_new_time` < ?");
			$confirm->execute([(string)$email_new, (int)$account_logged->getId(), (string)$email_new, $email_new_time, time()]);
			if ($confirm->rowCount() === 1) {
				tibiaot_end_reset_code((int)$account_logged->getId()); // TibiaOT (Astra review 03, A-04): the old mailbox's link stops working
				tibiaot_log_action($account_logged, 'Account email changed to <b>' . $email_new . '</b>'); // LunarisOT: a failed history line never stops the page (the quality backlog chat, 2026-10-15; Astra review 04, round 3, (3))

				$twig->display('success.html.twig', array(
					'title' => 'E-mail Address Changed',
					'description' => 'Your e-mail address is now <b>' . escapeHtml((string)$email_new) . '</b>.'
				));
			}
			else {
				$twig->display('error_box.html.twig', ['errors' => ['Your e-mail change was canceled or changed in the meantime, so your e-mail address stays as it is. Open Change E-mail again to see where it stands.']]);
			}
		}
		else
		{
			$custom_buttons = '
<table width="100%">
	<tr>
		<td width="30">&nbsp;</td>
		<td align=left>
			<form action="' . getLink('account/email') . '" method="post">
				' . csrf(true) . '
				<input type="hidden" name="changeemailsave" value=1 >
				' . $twig->render('buttons.base.html.twig', ['button_name' => 'Confirm', 'button_color' => 'gold']) . '
			</form>
		</td>
		<td align=left>
			<form action="' . getLink('account/email') . '" method="post">
				' . csrf(true) . '
				<input type="hidden" name="emailchangecancel" value=1 >
				' . $twig->render('buttons.cancel.html.twig') . '
			</form>
		</td>
		<td align=right>
			<form action="' . getLink('account/manage') . '" method="post" >
				' . csrf(true) . '
				' . $twig->render('buttons.back.html.twig') . '
			</form>
		</td>
		<td width="30">&nbsp;</td>
	</tr>
</table>';
			// a question, not yet accepted: its title and button say so ("Confirm", was "I Agree")
			$twig->display('success.html.twig', array(
				'title' => 'Confirm the New E-mail Address',
				'description' => 'Confirm <b>' . escapeHtml((string)$email_new) . '</b> as your new e-mail address?',
				'custom_buttons' => $custom_buttons
			));
		}
	}
	else if(!isset($_POST['emailchangecancel']) || $_POST['emailchangecancel'] != 1)
	{
		$custom_buttons = '
<table style="width:100%;" >
	<tr align="center">
		<td>
			<table border="0" cellspacing="0" cellpadding="0" >
				<form action="' .getLink('account/email') . '" method="post" >
					' . csrf(true) . '
					<tr>
						<td style="border:0px;" >
							<input type="hidden" name="emailchangecancel" value="1" >
							' . $twig->render('buttons.cancel.html.twig') . '
						</td>
					</tr>
				</form>
			</table>
		</td>
		<td>
			<table border="0" cellspacing="0" cellpadding="0" >
				<form action="' . getLink('account/manage') . '" method="post" >
					' . csrf(true) . '
					<tr>
						<td style="border:0px;" >
							' . $twig->render('buttons.back.html.twig') . '
						</td>
					</tr>
				</form>
			</table>
		</td>
	</tr>
</table>';
		$twig->display('success.html.twig', array(
			'title' => 'E-mail Change Pending',
			'description' => 'You asked to change this account\'s e-mail address to <b>' . escapeHtml((string)$email_new) . '</b>. It changes on <b>' . date("j F Y, H:i", $email_new_time) . ' US Eastern</b>. Don\'t want that? Click Cancel.',
			'custom_buttons' => $custom_buttons
		));
	}
}
if(isset($_POST['emailchangecancel']) && $_POST['emailchangecancel'] == 1) {
	$db->prepare("UPDATE `accounts` SET `email_new` = '', `email_new_time` = 0 WHERE `id` = ?")->execute([(int)$account_logged->getId()]); // TibiaOT (A-11): together

	$custom_buttons = '<div style="text-align:center"><table border="0" cellspacing="0" cellpadding="0" ><form action="' . getLink('account/manage') . '" method="post" >' . csrf(true) . '<tr><td style="border:0px;" >' . $twig->render('buttons.back.html.twig') . '</td></tr></form></table></div>';

	$twig->display('success.html.twig', array(
		'title' => 'E-mail Change Canceled',
		'description' => 'Your e-mail address stays as it is.',
		'custom_buttons' => $custom_buttons
	));
}
