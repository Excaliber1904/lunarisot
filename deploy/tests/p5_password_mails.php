<?php
// No password in an e-mail or on a "done" page (client launch chat's findings (18), 2026-10-04): MyAAC mailed the new
// password in plain text after Change Password and both lost-account resets, and showed it again on the reset pages.
// Renders each template with Twig as the site does (the theme first, then MyAAC's own) with a known password among
// the values and checks it is nowhere, the e-mails say what happened and where to get help; the pages no longer hand
// the password to a template, and their messages no longer promise it by e-mail. No server or database needed.
//   tools\php\php.exe deploy\tests\p5_password_mails.php
$root = dirname(__DIR__, 2);
$failed = 0;
$passed = 0;
function check(bool $ok, string $what): void
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
}

require $root . '/website/vendor/autoload.php';
const BASE_URL = 'https://play.example.com/';
const USE_ACCOUNT_NAME = true;
$twig = new \Twig\Environment(new \Twig\Loader\FilesystemLoader([$root . '/website/templates/tibiacom', $root . '/website/system/templates']), ['strict_variables' => true]);
$twig->addFunction(new \Twig\TwigFunction('getLink', static fn(string $page): string => BASE_URL . $page));
$twig->addFunction(new \Twig\TwigFunction('config', static fn(string $key) => ['lua' => ['serverName' => 'LunarisOT']][$key] ?? null));
$twig->addFunction(new \Twig\TwigFunction('lunaris_contact', static fn(): string => '<a href="mailto:support@example.com">support@example.com</a>', ['is_safe' => ['html']]));
$twig->addGlobal('config', ['lua' => ['serverName' => 'LunarisOT']]);
$twig->addFilter(new \Twig\TwigFilter('urlencode', static fn($s): string => urlencode((string)$s))); // MyAAC's own (system/twig.php)
$account = new class {
	public function getName(): string
	{
		return 'lunaris_tester';
	}
};
$secret = 'Sekret4Mail99';
// every value a page could pass, the password included, so a template that still prints it shows up here
$values = ['account' => $account, 'ip' => '203.0.113.57', 'newEmail' => 'new@example.com', 'statusMsg' => '<small>note</small>',
	'newPassword' => $secret, 'new_password' => $secret, 'password' => $secret];

// the wording review's words (W-23): no account name (players never use the random one), "IP address", the date day first
// with US Eastern
$mails = [
	'mail.password_changed.html.twig' => ['changed on', 'US Eastern, from the IP address 203.0.113.57', BASE_URL . 'account/lost'],
	'mail.account.lost.new-password.html.twig' => ['was reset with the code we sent to this e-mail address', BASE_URL . 'account/manage'],
	'mail.account.lost.new-email.html.twig' => ['was recovered with its recovery key', 'this is now its e-mail address'],
];
foreach ($mails as $template => $says) {
	$html = $twig->render($template, $values);
	check(!str_contains($html, $secret) && !str_contains($html, 'lunaris_tester'), "$template: no password and no account name in the e-mail");
	$missing = array_filter($says, static fn(string $s): bool => !str_contains($html, $s));
	check($missing === [] && str_contains($html, 'Every remembered device and every game login was logged out')
		&& str_contains($html, 'support@example.com') && str_contains($html, 'Staff never ask for your password.'),
		"$template: says what happened, that the game logins ended, and where to get help" . ($missing ? ' (missing: ' . implode(' | ', $missing) . ')' : ''));
}
foreach (['account/lost/finish.new-password.html.twig' => 'Your password has been changed.', 'account/lost/finish.new-email.html.twig' => 'Your password and e-mail address have been changed.'] as $template => $says) {
	$html = $twig->render($template, $values);
	check(!str_contains($html, $secret) && str_contains($html, $says) && str_contains($html, '<small>note</small>'), "$template: the page says it is done, never shows the password");
}
// accounts log in by e-mail: the "Account Recovered" page does not show the random account name they never use (the
// owner's OK, 2026-10-04: the lines found in the wording review)
$recovered = $twig->render('account/lost/finish.new-email.html.twig', ['config' => ['lua' => ['serverName' => 'LunarisOT'], 'account_login_by_email' => true]] + $values);
check(!str_contains($recovered, 'lunaris_tester') && !str_contains($recovered, 'Account Name:') && str_contains($recovered, 'New E-mail Address:') && str_contains($recovered, 'new@example.com'),
	'account/lost/finish.new-email.html.twig: with e-mail logins, no account name, the new address shown');
// templates MyAAC still sends: they never had the password, and still do not; their words (wording review W-20 to W-24)
$says = [
	'mail.account.verify.html.twig' => ['Please confirm your e-mail address with this link:', BASE_URL . 'account/confirm-email/x', 'You can log in once it is confirmed.'],
	'mail.account.resend-email-verify.html.twig' => ['Here is the link to confirm your <b>LunarisOT</b> e-mail address:', BASE_URL . 'account/confirm-email/x'],
	'account.welcome_mail.html.twig' => ['Your account is ready.', BASE_URL . 'downloads', BASE_URL . 'server-info', 'staff never ask for it', 'support@example.com', 'See you in the game!'],
	// how long the link works: send-code.php passes TIBIAOT_RESET_CODE_HOURS (Astra review 03, A-04)
	'mail.account.lost.code.html.twig' => ['Open this link to choose a new one:', 'enter this code: <b>C0DE1234</b>', 'The link works for 24 hours.', 'your password stays as it is'],
	'mail.account.register.html.twig' => ['Here is the recovery key of your', '<b>KEY123</b>', 'Keep it somewhere safe.'],
];
foreach ($says as $template => $lines) {
	$html = $twig->render($template, ['account' => 'lunaris_tester', 'verify_url' => BASE_URL . 'account/confirm-email/x', 'newCode' => 'C0DE1234', 'nick' => 'Bot Tester', 'recovery_key' => 'KEY123', 'hours' => 24] + $values); // here the account is its name
	$missing = array_filter($lines, static fn(string $s): bool => !str_contains($html, $s));
	check(!str_contains($html, $secret) && !str_contains($html, '****') && (!str_contains($html, 'lunaris_tester') || $template === 'account.welcome_mail.html.twig') && $missing === [],
		"$template: no password (not even masked), no account name, and the plain words" . ($missing ? ' (missing: ' . implode(' | ', $missing) . ')' : ''));
}

// the pages: the password is no longer handed to a template, and no message promises it by e-mail
foreach (['system/pages/account/change-password.php', 'system/pages/account/lost/email/set-new-password.php', 'system/pages/account/lost/recovery-key/step-3.php'] as $file) {
	$src = (string)file_get_contents("$root/website/$file");
	check(!preg_match("~'(newPassword|new_password)'\s*=>~", $src) && !str_contains($src, '$org_pass'), "$file: the password is not passed to any template");
	check(!preg_match('~e-mail with (your |new )+(account name and )?password|password were send|this informations~i', $src), "$file: no message says the password was or will be e-mailed");
}

echo "$passed passed, $failed failed\n";
exit($failed ? 1 : 0);
