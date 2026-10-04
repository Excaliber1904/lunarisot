<?php
// Phase 4 (step 7): the website's Downloads page (/downloads, website/plugins/lunaris-client). Each PC client file in
// the website's files/ folder gets a card with its real size and SHA-256 (checked against the file itself; a phone app
// file is never listed: D66, no phone app on the website for the launch), a missing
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
// PC clients only (owner, 2026-10-04, D66: no phone app anywhere on the website for the launch, it comes later)
check(preg_match_all('/class="dl-client[ "]/', $html) === 2 && !preg_match('/android|\.apk\b|phone memory|play on the go|tablets?/i', $html), 'two client cards (Lunaris Client, Standard Client), and no phone app on the page');
// the names (owner, 2026-10-03, D32): the Lunaris Client is our official client, the 15.11 client the Standard Client;
// the Lunaris Client first and "Recommended", the Standard Client second as the "Classic Experience" (owner, D59), never
// "Recommended" and never "official"
$ltcAt = strpos($html, '<b>Lunaris Client</b><span class="badge best">Recommended</span>');
$stdAt = strpos($html, '<b>Standard Client</b><span class="badge">Classic Experience</span>');
check($ltcAt !== false && $stdAt !== false && $ltcAt < $stdAt && substr_count($html, '>Recommended</span>') === 1 && str_contains($html, '<li>Our official client</li>') && !preg_match('/Game Client|official 15\.11/i', $html), 'the cards: the Lunaris Client first (Recommended, our official client), then the Standard Client (Classic Experience)');
check(!str_contains($html, 'bin\\client.exe</strong>'), "MyAAC's old database page is gone (the plugin's page shows)");

$files = $root . '/website/files/';
$clientFiles = ['LunarisOT-client.zip' => 'Standard Client', 'LunarisClient-*-windows.zip' => 'Lunaris Client'];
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
foreach (['How to Start', 'Create an Account', 'Unzip and Start', 'Good to Know', 'Only download the client from this page', 'Get-FileHash'] as $text) {
	check(str_contains($html, $text), "the page says \"$text\"");
}
// the checksums and the PowerShell check sit in a closed "For Advanced Players" part, never on the cards (owner, wording
// review 2026-10-04: one plain safety line for everyone; players don't code)
$cardsEnd = strpos($html, 'How to Start');
check(preg_match('~<details class="dl-check"><summary>For Advanced Players: Check Your Download</summary>.*?Get-FileHash.*?</details>~s', $html) === 1
	&& $cardsEnd !== false && !str_contains(substr($html, 0, $cardsEnd), 'SHA-256'), 'the SHA-256 codes and the PowerShell check are in the closed "For Advanced Players" part, not on the cards');
check(!preg_match('/class="(button|note)[ "]/', $html), 'no class the template also styles (button, note)');
check(str_contains($html, '<li>Wheel of Destiny, Gem Atelier and Fragment Workshop</li>') && !str_contains($html, 'set it in the Standard Client'), 'the Lunaris Client card lists its own Wheel of Destiny (wheel chat, 2026-10-03)');

// a changed file gets a new checksum (the cache follows size and time). The probe is a stand-in Lunaris Client zip, newer
// than the real one, so the card lists it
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
// a phone app file left in files/ is never listed (PC clients only)
$apkProbe = $files . 'LunarisClient-0.0-android.apk';
file_put_contents($apkProbe, 'not offered');
[, $probeHtml] = get('/downloads');
unlink($apkProbe);
check(!str_contains($probeHtml, rawurlencode(basename($apkProbe))) && preg_match_all('/class="dl-client[ "]/', $probeHtml) === 2, 'a phone app file in files/ is never listed');
echo $failed === 0 ? "DONE all passed\n" : "DONE $failed failed\n";
exit($failed === 0 ? 0 : 1);
