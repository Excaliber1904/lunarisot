<?php
/**
 * /downloads: the game clients (Phase 4 step 7), built to be read in seconds like /moonhunts (owner, 2026-10-01: icons,
 * short steps, no walls of text): one line on top, a card per client (what it is, size, version, a download button and
 * its SHA-256 checksum), four steps, a short "good to know" list and one "Important" box on checking a download.
 * The files and checksums come from the website's files/ folder (lib/Downloads.php). Replaces MyAAC's Downloads page.
 * (Pages run in MyAAC's global scope: the body is a closure so its variables can't overwrite the template's.)
 */
defined('MYAAC') or die('Direct access not allowed!');

use LunarisClient\Downloads;
use LunarisEvents\Ui;

require_once PLUGINS . 'lunaris-client/lib/Downloads.php';
require_once PLUGINS . 'lunaris-events/lib/Ui.php';

$title = 'Downloads';

echo (static function (): string {
	$e = static fn($text): string => Ui::e($text);
	$item = static fn(int $id, string $class = 'dl-sprite'): string => '<img class="' . $class . '" src="' . Ui::e(setting('core.item_images_url') . $id . setting('core.item_images_extension')) . '" alt=""/>';
	$files = Downloads::all();
	$server = (string)config('lua')['serverName'];

	// the download buttons are the site theme's (templates/tibiacom/lunaris.css: .lx-btn, gold for the recommended one),
	// the greys are the theme's indigo (old values as fallbacks)
	$html = '<style>
.dl { color: var(--lx-ink, #5A2800); }
.dl .InnerTableContainer { padding: 8px 10px; box-sizing: border-box; }
.dl p { margin: 4px 0 8px; line-height: 1.45; }
.dl .dl-sprite { width: 32px; height: 32px; image-rendering: pixelated; vertical-align: middle; flex: none; }
.dl-intro { font-size: 14px; line-height: 1.5; margin: 2px 0 10px; }
.dl-clients { display: grid; grid-template-columns: repeat(auto-fit, minmax(260px, 1fr)); gap: 10px; }
.dl-client.dl-wide { grid-column: 1 / -1; }
.dl-options { display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); gap: 10px; }
.dl-client { display: flex; flex-direction: column; gap: 6px; background: #F1E0C6; border: 1px solid #C9AE82; border-radius: 6px; padding: 10px; box-shadow: 0 1px 0 rgba(90, 40, 0, .12); min-width: 0; }
.dl-client .head { display: flex; align-items: center; gap: 8px; }
.dl-client .head .dl-sprite { width: 48px; height: 48px; }
.dl-client .head b { display: block; font-size: 14px; }
.dl-client .badge { display: inline-block; padding: 0 6px; border-radius: 3px; background: var(--lx-indigo-2, #505050); color: #fff; font-size: 10px; white-space: nowrap; }
.dl-client .badge.best { background: #2e7d32; }
.dl-client ul { margin: 0; padding: 0; list-style: none; font-size: 12px; }
.dl-client li { padding: 1px 0 1px 18px; position: relative; line-height: 1.4; }
.dl-client li::before { content: "\2713"; position: absolute; left: 2px; color: #2e7d32; font-weight: bold; }
.dl-client li.dl-note { color: #3f6b8f; }
.dl-client li.dl-note::before { content: "\2139"; color: #3f6b8f; }
.dl-client .facts { font-size: 11px; color: #6b5a3e; }
.dl-client .dl-btn { margin-top: auto; font-size: 13px; }
.dl-client .sum { min-height: 26px; font-family: Consolas, monospace; font-size: 10px; word-break: break-all; color: #6b5a3e; }
.dl-client.dl-paused { filter: grayscale(1); opacity: .7; }
.dl-option { display: flex; flex-direction: column; gap: 4px; border: 1px solid #C9AE82; border-radius: 5px; padding: 7px; background: #FAF0DC; }
.dl-option.best { border-color: #2e7d32; box-shadow: inset 3px 0 0 #2e7d32; }
.dl-option .opt-head { display: flex; align-items: center; justify-content: space-between; gap: 6px; font-size: 13px; }
.dl-option .opt-line { font-size: 12px; line-height: 1.4; }
.dl-option .opt-need li { color: #3f6b8f; }
.dl-option .opt-need li::before { content: "\2139"; color: #3f6b8f; }
.dl-steps { display: grid; grid-template-columns: repeat(auto-fill, minmax(150px, 1fr)); gap: 8px; }
.dl-step { position: relative; background: #F1E0C6; border: 1px solid #C9AE82; border-radius: 6px; padding: 10px 8px 8px; text-align: center; }
.dl-step .n { position: absolute; top: 6px; left: 6px; width: 20px; height: 20px; line-height: 20px; border-radius: 50%; background: var(--lx-indigo-2, #505050); color: #fff; font-size: 11px; font-weight: bold; }
.dl-step .dl-sprite { width: 40px; height: 40px; }
.dl-step b { display: block; margin: 4px 0 2px; font-size: 13px; }
.dl-step span { display: block; font-size: 11px; line-height: 1.4; }
.dl-good { margin: 0; padding: 0; list-style: none; columns: 2 300px; column-gap: 18px; }
.dl-good li { padding: 2px 0 2px 20px; position: relative; break-inside: avoid; font-size: 12px; }
.dl-good li::before { content: "\2713"; position: absolute; left: 2px; color: #2e7d32; font-weight: bold; }
.dl-important { background: #FFF4D6; border: 1px solid #D9B45A; border-left: 5px solid #D9B45A; border-radius: 4px; padding: 8px 10px; font-size: 12px; line-height: 1.5; }
.dl-important code { white-space: nowrap; font-family: Consolas, monospace; background: #fff; padding: 1px 4px; border-radius: 3px; }
</style><div class="dl">';

	// ------------------------------------------------------------------------------------------ the clients
	$client = static function (string $key, int $icon, string $name, string $badge, bool $best, array $points, array $notes, string $start) use ($files, $e, $item): string {
		$f = $files[$key] ?? null;
		$html = '<div class="dl-client"><div class="head">' . $item($icon) . '<div><b>' . $e($name) . '</b><span class="badge' . ($best ? ' best' : '') . '">' . $e($badge) . '</span></div></div><ul>';
		foreach ($points as $p) {
			$html .= '<li>' . $e($p) . '</li>';
		}
		foreach ($notes as $n) {
			$html .= '<li class="dl-note">' . $e($n) . '</li>';
		}
		$html .= '</ul>';
		if ($f) {
			$html .= '<div class="facts">' . $e(Downloads::size($f['size'])) . ' &middot; ' . ($key === 'official' ? 'game version ' . $e($f['version']) : 'version ' . $e($f['version'])) . ' &middot; start: ' . $e($start) . '</div>';
			$html .= '<a class="dl-btn lx-btn lx-btn--block' . ($best ? ' lx-btn--gold' : '') . '" href="' . $e($f['url']) . '" download>Download</a>';
			$html .= '<div class="sum" title="SHA-256 checksum">SHA-256: ' . $e($f['sha256']) . '</div>';
		} else {
			$html .= '<a class="dl-btn lx-btn lx-btn--block lx-btn--off">Coming Soon</a>';
			$html .= '<div class="sum">SHA-256: shown here when it is ready</div>'; // keeps the buttons in one line
		}
		return $html . '</div>';
	};
	// the names (owner, 2026-10-03, D32): the Lunaris Client is our official client, the 15.11 client the Standard Client.
	// The Lunaris Client comes first and is "Recommended" (owner, 2026-10-03, D59: its own Wheel of Destiny works, so swap
	// them; D44 had waited for the self-update too); the Standard Client stays as a choice, "Classic Experience" (owner:
	// "don't call the standard client recommended anymore ... call it Classic Experience")
	$cards = $client('ltc', 25975, 'Lunaris Client', 'Recommended', true,
		['Our official client', 'Wheel of Destiny, Gem Atelier and Fragment Workshop', 'Helper: healing, cures, supplies, training', 'Attacks monsters while you play', 'Same account and characters'],
		[], 'LunarisClient.exe');
	$cards .= $client('official', 3059, 'Standard Client', 'Classic Experience', false,
		['Every feature of the game', 'Already set up for ' . $server],
		[], 'bin\\client.exe');
	// Android (deploy/ltc/ANDROID.md), two downloads of the same app (owner, 2026-10-01): without sounds (recommended)
	// and with them, each with what it gives and what the phone needs. The app keeps its whole game package in the phone's
	// memory, hence the memory advice; free space = the download plus the installed app (about twice the file + 30 MB).
	// The lines follow the files, so the card never claims what is not there yet.
	$options = [
		'android' => ['Without Sounds', true, 'Smaller and lighter: runs well on most phones.', 3],
		'android-sounds' => ['With Sounds', false, 'Every game sound and music, as on a PC.', 4],
	];
	$androidFiles = array_filter(array_intersect_key($files, $options));
	if (Downloads::ANDROID_PAUSED) {
		// paused by the owner (2026-10-04, D66: "gray it out as unavailable ... we may continue in the future once we have a
		// stable pc version"): greyed out, one plain line, no download
		$cards .= '<div class="dl-client dl-wide dl-paused"><div class="head">' . $item(3036) . '<div><b>Lunaris Client for Android</b><span class="badge">Unavailable</span></div></div>'
			. '<ul><li class="dl-note">' . $e('Paused for now: we are finishing the PC client first.') . '</li></ul>'
			. '<a class="dl-btn lx-btn lx-btn--block lx-btn--off" aria-disabled="true">Unavailable</a></div>';
	}
	$android = '<div class="dl-client dl-wide"><div class="head">' . $item(3036) . '<div><b>Lunaris Client for Android</b><span class="badge">Phones and Tablets</span></div></div><ul>';
	foreach ($androidFiles ? ['Play on the go', 'Same account and characters', 'The same Helper as on a PC', 'The same Wheel of Destiny, made for touch'] : ['Play on the go'] as $p) {
		$android .= '<li>' . $e($p) . '</li>';
	}
	foreach ($androidFiles ? ['Android 5 or newer, 64-bit phone', 'Switch any time: install the other over it'] : ['Not ready yet: it will be listed here first'] as $n) {
		$android .= '<li class="dl-note">' . $e($n) . '</li>';
	}
	$android .= '</ul><div class="dl-options">';
	foreach ($options as $key => [$label, $best, $line, $memory]) {
		$f = $files[$key] ?? null;
		if (!$f) {
			continue;
		}
		$free = (int)(ceil((2 * $f['size'] / 1048576 + 30) / 50) * 50);
		$android .= '<div class="dl-option' . ($best ? ' best' : '') . '"><div class="opt-head"><b>' . $e($label) . '</b>' . ($best ? '<span class="badge best">Recommended</span>' : '') . '</div>'
			. '<div class="opt-line">' . $e($line) . '</div>'
			. '<ul class="opt-need"><li>Phone memory: ' . $memory . ' GB or more</li><li>Free space: ' . $free . ' MB</li></ul>'
			. '<div class="facts">' . $e(Downloads::size($f['size'])) . ' &middot; version ' . $e($f['version']) . '</div>'
			. '<a class="dl-btn lx-btn lx-btn--block' . ($best ? ' lx-btn--gold' : '') . '" href="' . $e($f['url']) . '" download>Download ' . $e($label) . '</a>'
			. '<div class="sum" title="SHA-256 checksum">SHA-256: ' . $e($f['sha256']) . '</div></div>';
	}
	$android .= '</div>';
	if (!$androidFiles) {
		$android .= '<a class="dl-btn lx-btn lx-btn--block lx-btn--off">Coming Soon</a><div class="sum">SHA-256: shown here when it is ready</div>';
	} else {
		$android .= '<ul><li class="dl-note">First version: tell us what looks wrong</li></ul>';
	}
	if (!Downloads::ANDROID_PAUSED) {
		$cards .= $android . '</div>';
	}
	$html .= Ui::box('Downloads', '<p class="dl-intro">Pick a client, download it and log in with your ' . $e($server) . ' account. Nothing else to install, no IP changer.</p><div class="dl-clients">' . $cards . '</div>');

	// ------------------------------------------------------------------------------------------ steps
	$steps = [
		[3505, 'Create an Account', 'On this website: <a href="account/create">Create Account</a>.'],
		[3503, 'Download', 'Pick a client above.'],
		[2854, 'Unzip and Start', 'Unzip anywhere and start the program named on the card.'],
		[2972, 'Log In', 'With your e-mail address and password.'],
	];
	$stepHtml = '';
	foreach ($steps as $i => [$icon, $head, $line]) {
		$stepHtml .= '<div class="dl-step"><span class="n">' . ($i + 1) . '</span>' . $item($icon) . '<b>' . $e($head) . '</b><span>' . $line . '</span></div>';
	}
	$html .= Ui::box('How to Start', '<div class="dl-steps">' . $stepHtml . '</div>');

	// ------------------------------------------------------------------------------------------ good to know
	$good = [
		'Both clients work with the same account and characters.',
		'Up to 2 characters online at once, each played by hand.',
		'Helpers are allowed only as built into the Lunaris Client: its Helper attacks monsters only while you are at the keyboard.',
		'Other bots, cavebots and macros are not allowed.',
		'To update, unzip over the old folder: your settings stay.',
		'Problems? Ask in the Help channel in the game, or say !commands.',
	];
	$list = '<ul class="dl-good">';
	foreach ($good as $g) {
		$list .= '<li>' . $e($g) . '</li>';
	}
	$list .= '</ul><p style="margin-top:8px"><a href="rules">Read the Server Rules</a></p>';
	$html .= Ui::box('Good to Know', $list);

	$html .= Ui::box('Important', '<div class="dl-important"><b>Only download clients from this page.</b> To check a download, open PowerShell in its folder and run <code>Get-FileHash &lt;file name&gt;</code>: the code it shows must match the SHA-256 code on the card.</div>');

	return $html . '</div>';
})();
