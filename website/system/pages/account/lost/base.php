<?php
defined('MYAAC') or die('Direct access not allowed!');

function lostAccountWriteCooldown(string $nick, int $time): void
{
	global $twig;

	$inSec = $time - time();
	$minutesLeft = floor($inSec / 60);
	$secondsLeft = $inSec - ($minutesLeft * 60);
	$timeLeft = "$minutesLeft minutes $secondsLeft seconds";

	$timeRounded = ceil(setting('core.mail_lost_account_interval') / 60);

	$twig->display('error_box.html.twig', [
		'errors' => ["We already sent an e-mail for <b>" . escapeHtml($nick) . "</b>'s account in the last $timeRounded minutes. Please wait $timeLeft before you try again."]
	]);
}
