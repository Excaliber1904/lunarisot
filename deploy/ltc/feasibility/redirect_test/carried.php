<?php
// What a request to the redirect test's servers carried (redirector.php, catcher.php): "forget" (a forgettoken), "token"
// (a sign-in by a Remember Me token), "password" (a sign-in with the password) or "other" (a GET, or a body that is not
// the client's JSON)
function redirect_test_carried(string $body): string
{
	$fields = json_decode($body, true);
	if (!is_array($fields)) {
		return 'other';
	}
	if (($fields['type'] ?? '') === 'forgettoken') {
		return 'forget';
	}
	if (isset($fields['token'])) {
		return 'token';
	}
	return isset($fields['password']) ? 'password' : 'other';
}
