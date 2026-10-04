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

$mails = [
	'mail.password_changed.html.twig' => ['changed on', 'from the address 203.0.113.57', BASE_URL . 'account/lost'],
	'mail.account.lost.new-password.html.twig' => ['<b>lunaris_tester</b>', 'was reset with the code', BASE_URL . 'account/manage'],
	'mail.account.lost.new-email.html.twig' => ['<b>lunaris_tester</b>', 'was recovered with its recovery key', 'this is now its e-mail address'],
];
foreach ($mails as $template => $says) {
	$html = $twig->render($template, $values);
	check(!str_contains($html, $secret), "$template: no password in the e-mail");
	$missing = array_filter($says, static fn(string $s): bool => !str_contains($html, $s));
	check($missing === [] && str_contains($html, 'Every remembered device and every game login was logged out')
		&& str_contains($html, 'support@example.com') && str_contains($html, 'Staff never ask for your password.'),
		"$template: says what happened, that the game logins ended, and where to get help" . ($missing ? ' (missing: ' . implode(' | ', $missing) . ')' : ''));
}
foreach (['account/lost/finish.new-password.html.twig' => 'Your password has been changed.', 'account/lost/finish.new-email.html.twig' => 'Your password and e-mail address have been changed.'] as $template => $says) {
	$html = $twig->render($template, $values);
	check(!str_contains($html, $secret) && str_contains($html, $says) && str_contains($html, '<small>note</small>'), "$template: the page says it is done, never shows the password");
}
// templates MyAAC still sends: they never had the password, and still do not
foreach (['mail.account.verify.html.twig', 'account.welcome_mail.html.twig'] as $template) {
	$html = $twig->render($template, ['account' => 'lunaris_tester'] + $values + ['verify_url' => BASE_URL . 'account/confirm-email/x']); // here the account is its name
	check(!str_contains($html, $secret), "$template: no password");
}

// the pages: the password is no longer handed to a template, and no message promises it by e-mail
foreach (['system/pages/account/change-password.php', 'system/pages/account/lost/email/set-new-password.php', 'system/pages/account/lost/recovery-key/step-3.php'] as $file) {
	$src = (string)file_get_contents("$root/website/$file");
	check(!preg_match("~'(newPassword|new_password)'\s*=>~", $src) && !str_contains($src, '$org_pass'), "$file: the password is not passed to any template");
	check(!preg_match('~e-mail with (your |new )+(account name and )?password|password were send|this informations~i', $src), "$file: no message says the password was or will be e-mailed");
}

echo "$passed passed, $failed failed\n";
exit($failed ? 1 : 0);
