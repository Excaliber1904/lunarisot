<?php
// Part C's test server B (client chat 3, 2026-10-07; deploy/ltc/feasibility/redirect-run.ps1): where the redirector sends
// the client. Anything that arrives here followed a redirect: noted in hits-b.log (method, address, body size, whether
// the body held the test sign-in's e-mail, which REDIRECT_MARKER names, and what it carried: password, token, forget or
// other; never the body itself), then answered as a login server's refusal so the client has an answer to show.
require __DIR__ . '/carried.php';
$uri = $_SERVER['REQUEST_URI'] ?? '/';
$body = file_get_contents('php://input');
$marker = getenv('REDIRECT_MARKER') ?: '';
$email = ($marker !== '' && strpos($body, $marker) !== false) ? 'with-login' : 'without-login';
file_put_contents(__DIR__ . '/hits-b.log', sprintf("%s %s %d %s %s\n", $_SERVER['REQUEST_METHOD'] ?? '?', $uri, strlen($body), $email, redirect_test_carried($body)), FILE_APPEND | LOCK_EX);
$answer = json_encode(['errorCode' => 3, 'errorMessage' => 'The catcher got this request.']);
header('Content-Type: application/json');
header('Content-Length: ' . strlen($answer));
echo $answer;
return true;
