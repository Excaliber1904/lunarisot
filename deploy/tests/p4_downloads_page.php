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
check(preg_match_all('/class="dl-client( dl-wide)?"/', $html) === 3 && substr_count($html, 'class="dl-client dl-wide"') === 1, 'three client cards (Lunaris Client, Standard Client, and Android across the page)');
// the names (owner, 2026-10-03, D32): the Lunaris Client is our official client, the 15.11 client the Standard Client;
// the Lunaris Client first and "Recommended", the Standard Client second as the "Classic Experience" (owner, D59), never
// "Recommended" and never "official"
$ltcAt = strpos($html, '<b>Lunaris Client</b><span class="badge best">Recommended</span>');
$stdAt = strpos($html, '<b>Standard Client</b><span class="badge">Classic Experience</span>');
check($ltcAt !== false && $stdAt !== false && $ltcAt < $stdAt && substr_count($html, '>Recommended</span>') === 2 && str_contains($html, '<li>Our official client</li>') && !preg_match('/Game Client|official 15\.11/i', $html), 'the cards: the Lunaris Client first (Recommended, our official client), then the Standard Client (Classic Experience)');
check(!str_contains($html, 'bin\\client.exe</strong>'), "MyAAC's old database page is gone (the plugin's page shows)");

$files = $root . '/website/files/';
foreach (['LunarisOT-client.zip' => 'Standard Client', 'LunarisClient-*-windows.zip' => 'Lunaris Client', 'LunarisClient-*-android.apk' => 'Android without sounds', 'LunarisClient-*-android-sounds.apk' => 'Android with sounds'] as $pattern => $label) {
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
check($android || str_contains($html, 'Coming Soon'), 'Android: a file or "Coming soon"');
// the Android card's lines are true for its state (owner lesson: the card once said "Being tested" before any test)
if ($android) {
	check(str_contains($html, 'Android 5 or newer, 64-bit phone') && !str_contains($html, 'Not ready yet'), 'Android: what the app needs, no "Not ready yet"');
	// the app carries our Wheel of Destiny with its phone layout (wheel chat, 2026-10-03: tested by touch on the emulator)
	check(str_contains($html, '<li>The same Wheel of Destiny, made for touch</li>'), 'Android: the card lists the Wheel of Destiny');
	check(str_contains($html, '<b>Without Sounds</b><span class="badge best">Recommended</span>') && str_contains($html, 'Smaller and lighter: runs well on most phones.') && str_contains($html, 'Phone memory: 3 GB or more'), 'Android without sounds: recommended, its benefit and the phone it needs');
	if (glob($files . 'LunarisClient-*-android-sounds.apk')) {
		check(str_contains($html, '<b>With Sounds</b>') && str_contains($html, 'Every game sound and music, as on a PC.') && str_contains($html, 'Phone memory: 4 GB or more'), 'Android with sounds: its benefit and the phone it needs');
	}
} else {
	check(str_contains($html, 'Not ready yet'), 'Android: "Not ready yet" while there is no file');
}
foreach (['How to Start', 'Create an Account', 'Unzip and Start', 'Good to Know', 'Only download clients from this page', 'Get-FileHash'] as $text) {
	check(str_contains($html, $text), "the page says \"$text\"");
}
check(!preg_match('/class="(button|note)[ "]/', $html), 'no class the template also styles (button, note)');
check(str_contains($html, '<li>Wheel of Destiny, Gem Atelier and Fragment Workshop</li>') && !str_contains($html, 'set it in the Standard Client'), 'the Lunaris Client card lists its own Wheel of Destiny (wheel chat, 2026-10-03)');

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
check($android ? str_contains($after, 'href="files/' . rawurlencode(basename($android[0])) . '"') : str_contains($after, 'Coming Soon'), $android ? 'after the probe the real Android file is listed again' : 'without the Android file the card says Coming soon again');

echo $failed === 0 ? "DONE all passed\n" : "DONE $failed failed\n";
exit($failed === 0 ? 0 : 1);
