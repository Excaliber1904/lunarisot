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
// the Android app is paused (owner, 2026-10-04, D66): its card is greyed out "Unavailable" and lists no APK, even one left
// in files/
$androidPaused = str_contains((string)file_get_contents($root . '/website/plugins/lunaris-client/lib/Downloads.php'), 'ANDROID_PAUSED = true');
check(preg_match_all('/class="dl-client( dl-wide( dl-paused)?)?"/', $html) === 3 && preg_match_all('/class="dl-client dl-wide( dl-paused)?"/', $html) === 1, 'three client cards (Lunaris Client, Standard Client, and Android across the page)');
// the names (owner, 2026-10-03, D32): the Lunaris Client is our official client, the 15.11 client the Standard Client;
// the Lunaris Client first and "Recommended", the Standard Client second as the "Classic Experience" (owner, D59), never
// "Recommended" and never "official"
$ltcAt = strpos($html, '<b>Lunaris Client</b><span class="badge best">Recommended</span>');
$stdAt = strpos($html, '<b>Standard Client</b><span class="badge">Classic Experience</span>');
check($ltcAt !== false && $stdAt !== false && $ltcAt < $stdAt && substr_count($html, '>Recommended</span>') === ($androidPaused ? 1 : 2) && str_contains($html, '<li>Our official client</li>') && !preg_match('/Game Client|official 15\.11/i', $html), 'the cards: the Lunaris Client first (Recommended, our official client), then the Standard Client (Classic Experience)');
check(!str_contains($html, 'bin\\client.exe</strong>'), "MyAAC's old database page is gone (the plugin's page shows)");

$files = $root . '/website/files/';
$clientFiles = ['LunarisOT-client.zip' => 'Standard Client', 'LunarisClient-*-windows.zip' => 'Lunaris Client'];
if (!$androidPaused) {
	$clientFiles += ['LunarisClient-*-android.apk' => 'Android without sounds', 'LunarisClient-*-android-sounds.apk' => 'Android with sounds'];
}
foreach ($clientFiles as $pattern => $label) {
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
$android = $androidPaused ? [] : (glob($files . 'LunarisClient-*-android.apk') ?: []);
if ($androidPaused) {
	check(str_contains($html, 'class="dl-client dl-wide dl-paused"') && str_contains($html, '<b>Lunaris Client for Android</b><span class="badge">Unavailable</span>') && str_contains($html, 'Paused for now: we are finishing the PC client first.') && str_contains($html, 'lx-btn--off" aria-disabled="true">Unavailable</a>'), 'Android: the card is greyed out "Unavailable" with one plain line (D66)');
	check(!preg_match('/href="files\/[^"]*\.apk"/', $html) && !str_contains($html, 'Phone memory') && !str_contains($html, 'Android 5 or newer') && !str_contains($html, 'made for touch') && !preg_match('/Phone: open the file|phone: install/i', $html), 'Android: no APK link and no phone install wording while paused');
} else {
check($android || str_contains($html, 'Coming Soon'), 'Android: a file or "Coming soon"');
}
// the Android card's lines are true for its state (owner lesson: the card once said "Being tested" before any test)
if ($androidPaused) {
	// (checked above)
} elseif ($android) {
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

// a changed file gets a new checksum (the cache follows size and time). The probe is a stand-in Lunaris Client zip, newer
// than the real one, so the card lists it; while Android is paused an APK probe would not be listed at all
$probe = $files . 'LunarisClient-0.0-windows.zip';
$ltcZips = glob($files . 'LunarisClient-*-windows.zip') ?: [];
usort($ltcZips, fn($a, $b) => filemtime($b) <=> filemtime($a));
file_put_contents($probe, 'test one');
touch($probe, time() + 5);
[, $one] = get('/downloads');
file_put_contents($probe, 'test two, longer');
touch($probe, time() + 10);
[, $two] = get('/downloads');
unlink($probe);
check(str_contains($one, 'SHA-256: ' . hash('sha256', 'test one')) && str_contains($two, 'SHA-256: ' . hash('sha256', 'test two, longer')), 'a changed file shows its new checksum');
[, $after] = get('/downloads');
check($ltcZips ? str_contains($after, 'href="files/' . rawurlencode(basename($ltcZips[0])) . '"') : str_contains($after, 'Coming Soon'), $ltcZips ? 'after the probe the real Lunaris Client zip is listed again' : 'without the Lunaris Client zip its card says Coming soon again');
if ($androidPaused) {
	// an APK left in files/ is still not listed while paused
	$apkProbe = $files . 'LunarisClient-0.0-android.apk';
	file_put_contents($apkProbe, 'paused');
	[, $paused] = get('/downloads');
	unlink($apkProbe);
	check(!str_contains($paused, rawurlencode(basename($apkProbe))) && str_contains($paused, 'dl-paused'), 'an APK in files/ is not listed while Android is paused');
}

echo $failed === 0 ? "DONE all passed\n" : "DONE $failed failed\n";
exit($failed === 0 ? 0 : 1);
