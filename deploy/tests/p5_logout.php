<?php
// Logging out only by POST with the page's own token (website chat 2, Part 9; owner D-W22; Phase 5 chat 1 finding (3)):
// a plain link (GET /account/logout, the admin panel's ?action=logout) could be followed by another site to log a
// player or an admin out. Now the link shows a Log Out button, a POST without the token is refused, and the theme's
// button (a form with the token) logs out. The admin panel: its two links are forms and admin/index.php logs out only
// on a POST with a valid token (checked in the source; the test never logs in as an admin).
// Logs in as Bot Tester 3's account (setup/bot-accounts.local.sql; logging in only). Needs the website on port 8080.
//   tools\php\php.exe deploy\tests\p5_logout.php
const SITE = 'http://127.0.0.1:8080';
$root = dirname(__DIR__, 2);

$failed = 0;
$passed = 0;
function check(bool $ok, string $what): bool
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
	return $ok;
}
final class Browser
{
	private string $jar;

	public function __construct()
	{
		$this->jar = sys_get_temp_dir() . '/lunaris-logout-' . getmypid() . '.txt';
		@unlink($this->jar);
	}

	public function __destruct()
	{
		@unlink($this->jar);
	}

	public function request(string $method, string $url, array $form = []): string
	{
		$ch = curl_init($url);
		curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_COOKIEJAR => $this->jar, CURLOPT_COOKIEFILE => $this->jar, CURLOPT_FOLLOWLOCATION => true, CURLOPT_TIMEOUT => 60]);
		if ($method === 'POST') {
			curl_setopt_array($ch, [CURLOPT_POST => true, CURLOPT_POSTFIELDS => http_build_query($form)]);
		}
		$body = (string)curl_exec($ch);
		curl_close($ch);
		return $body;
	}

	public function token(string $url): string
	{
		return preg_match('/name="csrf_token" value="([a-f0-9]+)"/', $this->request('GET', $url), $m) ? $m[1] : '';
	}

	public function loggedIn(): bool
	{
		return str_contains($this->request('GET', SITE . '/account/manage'), 'Lunari and VIP');
	}
}

preg_match('/password: (\S+)/', (string)@file_get_contents("$root/setup/bot-accounts.local.sql"), $m);
$password = $m[1] ?? '';
$browser = new Browser();
$login = static function () use ($browser, $password): bool {
	$browser->request('POST', SITE . '/account/manage', ['account_login' => '@bot3', 'password_login' => $password, 'csrf_token' => $browser->token(SITE . '/account/manage')]);
	return $browser->loggedIn();
};
if (check($password !== '' && $login(), 'Bot Tester 3\'s account logs in')) {
	$page = $browser->request('GET', SITE . '/account/logout');
	check($browser->loggedIn() && str_contains($page, 'Log out of your account?') && preg_match('~<form method="post" action="[^"]*/account/logout"[^>]*><input type="hidden" name="csrf_token"~', $page) === 1,
		'a plain link (GET /account/logout) does not log out: it shows a Log Out button (a form with the token)');
	$browser->request('POST', SITE . '/account/logout', ['csrf_token' => str_repeat('0', 32)]);
	check($browser->loggedIn(), 'a POST with a wrong token does not log out');
	$browser->request('POST', SITE . '/account/logout', []);
	check($browser->loggedIn(), 'a POST without a token does not log out');
	$token = $browser->token(SITE . '/account/manage');
	$out = $browser->request('POST', SITE . '/account/logout', ['csrf_token' => $token]);
	check(!$browser->loggedIn() && !str_contains($out, 'Log out of your account?'), 'the Log Out button (POST with the page\'s token) logs out');
	// the theme's own button: a form with the token on every page
	check($login() && preg_match('~<form class="lx-login__form" action="[^"]*/account/logout" method="post">\s*<input type="hidden" name="csrf_token"~', $browser->request('GET', SITE . '/rules')) === 1, 'the menu\'s Log Out is a form with the token');
	$browser->request('POST', SITE . '/account/logout', ['csrf_token' => $browser->token(SITE . '/account/manage')]);
	check(!$browser->loggedIn(), 'logged out again at the end');
}

// the admin panel (source checks)
$index = (string)file_get_contents("$root/website/admin/index.php");
$template = (string)file_get_contents("$root/website/admin/template/template.php");
$bar = (string)file_get_contents("$root/website/system/templates/admin-bar.html.twig");
check(str_contains($index, "if (ACTION == 'logout' && isRequestMethod('post') && isValidToken()) {") && !preg_match("~if \(ACTION == 'logout'\) \{~", $index), 'the admin panel logs out only on a POST with a valid token');
check(str_contains($template, '<form method="post" action="?action=logout"') && str_contains($template, 'csrf(true)') && !str_contains($template, 'href="?action=logout"'), "the admin panel's own Log out is a form with the token");
check(str_contains($bar, '<form method="post" action="{{ constant(\'ADMIN_URL\') }}?action=logout"') && str_contains($bar, '{{ csrf() }}') && !str_contains($bar, 'href="{{ constant(\'ADMIN_URL\') }}?action=logout"'), "the admin bar's Logout is a form with the token");
[$code] = (static function (): array {
	$ch = curl_init(SITE . '/admin/?action=logout');
	curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 30]);
	curl_exec($ch);
	$c = (int)curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
	curl_close($ch);
	return [$c];
})();
check($code === 200, "GET /admin/?action=logout still answers (the login page; nothing to log out) ($code)");

echo "$passed passed, $failed failed\n";
exit($failed ? 1 : 0);
