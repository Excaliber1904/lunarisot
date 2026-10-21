<?php
// The website stability 2 chat (2026-10-21; cloud T4's improvement 8): a broken payments key file never breaks every
// page. Security::checkoutOrigins() (website/plugins/lunaris-security/lib/Security.php), which every page's
// Content-Security-Policy is built with, `require`d payments.local.php to find the sandbox's mock origin: a syntax error
// in that file (a key pasted with a stray quote) was a ParseError on every page, the admin panel included. Runs the
// real class with the PHP CLI on scratch key files. No server.
//   php deploy/tests/ws2_csp_payments_file.php [Security.php]

$root = dirname(__DIR__, 2);
$security = $argv[1] ?? $root . '/website/plugins/lunaris-security/lib/Security.php';
$passed = $failed = 0;
function check(bool $ok, string $what): void
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
}

define('MYAAC', true);
define('BASE', $root . '/website/');
define('BASE_URL', 'https://lunarisot.example/');
require $security;
$class = '\LunarisSecurity\Security';
if (!class_exists($class)) {
	foreach (get_declared_classes() as $c) {
		if (str_ends_with($c, '\Security') || $c === 'Security') {
			$class = $c;
		}
	}
}

$dir = sys_get_temp_dir() . '/ws2-csp-' . getmypid() . '/';
mkdir($dir);
register_shutdown_function(static function () use ($dir) {
	array_map('unlink', glob($dir . '*'));
	@rmdir($dir);
});
file_put_contents($dir . 'good.php', "<?php return ['mode' => 'sandbox', 'api_base' => ['http://127.0.0.1:8096/v1']];");
file_put_contents($dir . 'broken.php', "<?php return ['mode' => 'sandbox', 'api_base' => ['http://127.0.0.1:8096/v1']];\n'oops"); // a stray quote

global $config;
$config = ['lunaris_payments_config' => $dir . 'good.php'];
$origins = $class::checkoutOrigins();
check(in_array('http://127.0.0.1:8096', $origins, true) && in_array('https://checkout.stripe.com', $origins, true), 'a good sandbox key file adds its mock origin: ' . implode(' ', $origins));

$config = ['lunaris_payments_config' => $dir . 'broken.php'];
try {
	$origins = $class::checkoutOrigins();
	check(in_array('https://checkout.stripe.com', $origins, true) && !in_array('http://127.0.0.1:8096', $origins, true), 'a key file with a syntax error leaves the providers\' origins, and the page answers');
} catch (Throwable $e) {
	check(false, 'a key file with a syntax error leaves the providers\' origins, and the page answers (' . get_class($e) . ': ' . $e->getMessage() . ')');
}

$config = ['lunaris_payments_config' => $dir . 'missing.php'];
check(in_array('https://www.paypal.com', $class::checkoutOrigins(), true), 'no key file: the providers\' origins as before');

echo "ws2_csp_payments_file: $passed passed, $failed failed" . PHP_EOL;
exit($failed ? 1 : 0);
