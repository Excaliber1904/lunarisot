<?php
// The website stability 2 chat (2026-10-21; cloud T4's improvement 4): the pages LunarisOT does not offer (the forum
// and the gallery, N-2 of the website wording review) answer "Page Not Found" by every address that reaches them. The
// quality backlog chat's check (2026-10-15, system/router.php) read the address as typed, so `//gallery/1`, `/Gallery`
// and `?subtopic=/forum` still loaded the pages; the router's resolved file decides now. Reads only: GET requests to
// the local website. Needs the website on http://127.0.0.1:8080 (website-suite.ps1).
//   tools\php\php.exe deploy\tests\ws2_pages_off.php

const SITE = 'http://127.0.0.1:8080';
$passed = $failed = 0;
function check(bool $ok, string $what): void
{
	global $passed, $failed;
	$ok ? $passed++ : $failed++;
	echo ($ok ? 'PASS ' : 'FAIL ') . $what . PHP_EOL;
}
function get(string $path): array
{
	$c = curl_init(SITE . $path);
	curl_setopt_array($c, [CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 60, CURLOPT_PATH_AS_IS => true]);
	$body = (string)curl_exec($c);
	$status = (int)curl_getinfo($c, CURLINFO_RESPONSE_CODE);
	curl_close($c);
	return [$status, $body];
}

foreach (['/forum', '/gallery', '/%66orum/', '//gallery/1', '//gallery', '/Gallery', '/GALLERY', '/Forum', '//forum', '/?subtopic=/forum', '/?subtopic=gallery', '/?subtopic=forum', '/index.php/gallery', '/index.php//gallery'] as $path) {
	[$status, $body] = get($path);
	$title = preg_match('#<title>([^<]*)</title>#', $body, $m) ? $m[1] : '';
	check($status === 404 && !str_contains($title, 'Gallery') && !str_contains($title, 'Forum'), "$path answers Page Not Found ($status, title \"$title\")");
}
foreach (['/', '/news', '/highscores', '/guilds'] as $path) {
	[$status] = get($path);
	check($status === 200, "$path still answers ($status)");
}

echo "ws2_pages_off: $passed passed, $failed failed" . PHP_EOL;
exit($failed ? 1 : 0);
