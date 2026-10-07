<?php
// Part C's test server A (client chat 3, 2026-10-07; deploy/ltc/feasibility/redirect-run.ps1): PHP's built-in server
// with this router answers /login/<code> with that redirect (301, 302, 307, 308) to the catcher (server B), as a broken
// server setup or a hostile network could. Each request is noted in hits-a.log beside this file: its method, address,
// the size of its body and what it carried (password, token, forget or other; never the body itself: the test sign-in's
// e-mail and password are made up for the run anyway).
// /login/token/<code> is a Remember Me address: a sign-in there with the password and Remember Me is answered as the login
// server answers one, with a new device token (made up: it opens nothing), so the client keeps a device for this
// address; the device's token sign-in and its forget are then answered with the redirect.
// Run by redirect-run.ps1: php -S 127.0.0.1:<port> redirector.php, with REDIRECT_CATCHER (the catcher's base address).
require __DIR__ . '/carried.php';
$uri = $_SERVER['REQUEST_URI'] ?? '/';
$body = file_get_contents('php://input');
$kind = redirect_test_carried($body);
file_put_contents(__DIR__ . '/hits-a.log', sprintf("%s %s %d %s\n", $_SERVER['REQUEST_METHOD'] ?? '?', $uri, strlen($body), $kind), FILE_APPEND | LOCK_EX);
$catcher = getenv('REDIRECT_CATCHER') ?: 'http://127.0.0.1:1';
if (preg_match('#^/login/token/\d+$#', $uri) && $kind === 'password') {
	$answer = json_encode(['remembertoken' => bin2hex(random_bytes(32))]);
	header('Content-Type: application/json');
	header('Content-Length: ' . strlen($answer));
	echo $answer;
	return true;
}
if (preg_match('#/(301|302|307|308)(/|$)#', $uri, $m)) {
	http_response_code((int)$m[1]);
	header('Location: ' . $catcher . '/caught' . $uri);
	header('Content-Type: text/plain');
	// (301 and 302 as a web server sends them, with the body's length; 307 and 308 without one: IX then can't read the
	// body, as with a hostile network's answer, and only the status line tells what it was)
	if ((int)$m[1] < 307) {
		header('Content-Length: 5');
	}
	echo 'moved';
	return true;
}
http_response_code(404);
echo 'no such test';
return true;
