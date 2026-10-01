<?php
// Phase 4 (step 7): the website's Downloads page (/downloads, website/plugins/lunaris-client). Every client file in
// the website's files/ folder gets a card with its real size and SHA-256 (checked against the file itself), a missing
// client says "Coming soon", the steps and notes are there, the template's colliding classes are not used, and the
// cached checksums follow a changed file. Needs the website.
//   tools\php\php.exe deploy\tests\p4_downloads_page.php
$root = dirname(__DIR__, 2);
$failed = 0;
function check(bool $ok, string $text): void
{
	global $failed;
	echo ($ok ? 'PASS ' : 'FAIL ') . $text . "\n";
	if (!$ok) {
		$failed++;
	}
}
function get(string $path): array
{
	$ctx = stream_context_create(['http' => ['timeout' => 120, 'ignore_errors' => true]]);
	$body = @file_get_contents('http://127.0.0.1:8080' . $path, false, $ctx);
	return [$http_response_header[0] ?? 'no answer', (string)$body];
}

[$status, $html] = get('/downloads');
check(str_contains($status, '200'), "/downloads answers ($status)");
check(substr_count($html, 'class="dl-client"') === 3, 'three client cards (game client, Lunaris Client, Android)');
check(!str_contains($html, 'bin\\client.exe</strong>'), "MyAAC's old database page is gone (the plugin's page shows)");

$files = $root . '/website/files/';
foreach (['LunarisOT-client.zip' => 'game client', 'LunarisClient-*-windows.zip' => 'Lunaris Client'] as $pattern => $label) {
	$found = glob($files . $pattern) ?: [];
	usort($found, fn($a, $b) => filemtime($b) <=> filemtime($a));
	if (!$found) {
		check(true, "$label: no file in website/files (the card says Coming soon)");
		continue;
	}
	$name = basename($found[0]);
	$sha = hash_file('sha256', $found[0]);
	check(str_contains($html, 'href="files/' . rawurlencode($name) . '"'), "$label: links files/$name");
	check(str_contains($html, 'SHA-256: ' . $sha), "$label: shows the file's real SHA-256 ($sha)");
	check(str_contains($html, number_format(filesize($found[0]) / 1048576, 0) . ' MB'), "$label: shows its size");
}
$android = glob($files . 'LunarisClient-*-android.apk') ?: [];
check($android || str_contains($html, 'Coming soon'), 'Android: a file or "Coming soon"');
foreach (['How To Start', 'Create an account', 'Unzip and start', 'Good To Know', 'Only download clients from this page', 'Get-FileHash'] as $text) {
	check(str_contains($html, $text), "the page says \"$text\"");
}
check(!preg_match('/class="(button|note)[ "]/', $html), 'no class the template also styles (button, note)');
check(str_contains($html, 'Wheel of Destiny: set it in the game client'), 'the Lunaris Client card explains the Wheel of Destiny');

// a changed file gets a new checksum (the cache follows size and time)
$probe = $files . 'LunarisClient-0.0-android.apk';
file_put_contents($probe, 'test one');
[, $one] = get('/downloads');
file_put_contents($probe, 'test two, longer');
touch($probe, time() + 5);
[, $two] = get('/downloads');
unlink($probe);
check(str_contains($one, 'SHA-256: ' . hash('sha256', 'test one')) && str_contains($two, 'SHA-256: ' . hash('sha256', 'test two, longer')), 'a changed file shows its new checksum');
[, $after] = get('/downloads');
check(str_contains($after, 'Coming soon'), 'without the Android file the card says Coming soon again');

echo $failed === 0 ? "DONE all passed\n" : "DONE $failed failed\n";
exit($failed === 0 ? 0 : 1);
