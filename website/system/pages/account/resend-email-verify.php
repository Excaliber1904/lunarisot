<?php

use MyAAC\Models\AccountEmailVerify;

defined('MYAAC') or die('Direct access not allowed!');

$title = 'Send the Confirmation Again'; // TibiaOT (wording review W-21)

$errorWithBackButton = function ($msg) use ($twig) {
	$errors = [$msg];

	$twig->display('error_box.html.twig', ['errors' => $errors]);
	$twig->display('account.back_button.html.twig', [
		'action' => getLink('account/resend-email-verify'),
	]);
};

// TibiaOT (owner, 2026-10-04: the lines found in the wording review fixed): plain words that say what to do
if (!setting('core.mail_enabled') || !setting('core.account_mail_verify')) {
	$errorWithBackButton('E-mail confirmation is not switched on, so there is nothing to send again.');
	return;
}

$showForm = true;

if (isset($_POST['submit']) && $_POST['submit'] == '1') {
	$email = $_REQUEST['email'];
	$tibiaotMaybeSent = 'If an account uses this e-mail address, we sent it a new confirmation link. No e-mail after a few minutes? Check your spam folder.';

	if (empty($email) || !filter_var($email, FILTER_VALIDATE_EMAIL)) {
		$errorWithBackButton('Please enter a valid e-mail address.');
		return;
	}

	$account = new OTS_Account();
	$account->findByEMail($email);
	if ($account->isLoaded()) {
		if ($account->getCustomField('email_verified') == '1') {
			$errorWithBackButton('This e-mail address is already confirmed. You can <a href="' . getLink('account/manage') . '">log in</a>.');
			return;
		}

		$accountEmailVerify = AccountEmailVerify::where('account_id', $account->getId())->orderBy('sent_at', 'DESC')->first();
		if ($accountEmailVerify && time() - $accountEmailVerify->sent_at < 60) {
			$errorWithBackButton('We send one e-mail a minute at most. Please try again in a minute.');
			return;
		}

		$tmp_account = $email;
		if (!config('account_login_by_email')) {
			$tmp_account = (USE_ACCOUNT_NAME ? $account->getName() : $account->getId());
		}

		$hash = md5(generateRandomString(16, true, true) . $email);

		AccountEmailVerify::create([
			'account_id' => $account->getId(),
			'hash' => $hash,
			'sent_at' => time(),
		]);

		$verify_url = getLink('account/confirm-email/' . $hash);
		$body_html = $twig->render('mail.account.resend-email-verify.html.twig', array(
			'account' => $tmp_account,
			'verify_url' => generateLink($verify_url, $verify_url, true)
		));

		if (_mail($account->getEMail(), 'Confirm your ' . configLua('serverName') . ' e-mail address', $body_html)) { // TibiaOT (W-21)
			$message = $tibiaotMaybeSent;
			$showForm = false;
		} else {
			$message = "<p class='error'>" . tibiaot_mail_failed() . '</p>'; // TibiaOT (wording review W-16f): no file path for players
			$tibiaotNotSent = true;
		}
	}
	else {
		// the same words whether or not an account uses the address (they never tell which addresses have accounts)
		$message = $tibiaotMaybeSent;
		$showForm = false;
	}

	$twig->display('success.html.twig', array(
		'title' => empty($tibiaotNotSent) ? 'Check Your E-mail' : 'E-mail Not Sent',
		'description' => $message,
	));
}

//show errors if not empty
if (!empty($errors)) {
	$twig->display('error_box.html.twig', ['errors' => $errors]);
	$twig->display('account.back_button.html.twig', [
		'action' => getLink('account/resend-email-verify'),
	]);
}

if ($showForm) {
	$twig->display('account.resend-email-verify.html.twig');
}
