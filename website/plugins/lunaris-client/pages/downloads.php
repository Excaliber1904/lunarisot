<?php
/**
 * /downloads: the game clients (Phase 4 step 7), built to be read in seconds like /moonhunts (owner, 2026-10-01: icons,
 * short steps, no walls of text): one line on top, a card per client (what it is, size, version, a download button),
 * four steps, a short "good to know" list and one "Important" box: a plain safety line, and the SHA-256 checksums with
 * the PowerShell check in a closed "For Advanced Players" part (owner, wording review 2026-10-04: players don't code).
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
.dl-important p { margin: 0 0 6px; }
.dl-check { margin-top: 6px; padding-top: 6px; border-top: 1px solid rgba(169, 130, 46, .35); }
.dl-check summary { cursor: pointer; font-weight: bold; }
.dl-check summary:focus-visible { outline: 2px solid #D9B45A; outline-offset: 2px; }
.dl-check p { margin: 6px 0 4px; }
.dl-sums { margin: 0; padding: 0; list-style: none; }
.dl-sums li { margin: 3px 0; }
.dl-sums .dl-sum { font-family: Consolas, monospace; font-size: 11px; word-break: break-all; color: #6b5a3e; }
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
			$html .= '<div class="facts">' . $e(Downloads::size($f['size'])) . ' &middot; ' . ($key === 'official' ? 'game version ' . $e($f['version']) : 'version ' . $e($f['version'])) . ' &middot; open ' . $e($start) . '</div>';
			$html .= '<a class="dl-btn lx-btn lx-btn--block' . ($best ? ' lx-btn--gold' : '') . '" href="' . $e($f['url']) . '" download>Download</a>';
		} else {
			$html .= '<a class="dl-btn lx-btn lx-btn--block lx-btn--off">Coming Soon</a>';
		}
		return $html . '</div>';
	};
	// the names (owner, 2026-10-03, D32): the Lunaris Client is our official client, the 15.11 client the Standard Client.
	// The Lunaris Client comes first and is "Recommended" (owner, 2026-10-03, D59: its own Wheel of Destiny works, so swap
	// them; D44 had waited for the self-update too); the Standard Client stays as a choice, "Classic Experience" (owner:
	// "don't call the standard client recommended anymore ... call it Classic Experience")
	$cards = $client('ltc', 25975, 'Lunaris Client', 'Recommended', true,
		['Our official client', 'Wheel of Destiny, Gem Atelier and Fragment Workshop', 'Helper: healing, cures, supplies, training', 'Its Helper attacks monsters only while you play'],
		[], 'LunarisClient.exe');
	$cards .= $client('official', 3059, 'Standard Client', 'Classic Experience', false,
		['Every feature of the game', 'Already set up for ' . $server],
		[], 'client.exe in the bin folder');
	// PC clients only (owner, 2026-10-04: the phone app is not mentioned anywhere on the website for the launch, it comes
	// later; its card and options are in git history before that change, deploy/LAUNCH-PLAN.md D66)
	// the box is not titled "Downloads" again: the page title band already says it (polish rule)
	$html .= Ui::box('Pick Your Client', '<p class="dl-intro">Pick a client, download it and log in with your ' . $e($server) . ' account. Nothing else to install.</p><div class="dl-clients">' . $cards . '</div>');

	// ------------------------------------------------------------------------------------------ steps
	$steps = [
		[3505, 'Create an Account', 'It takes a minute: <a href="account/create">Create Account</a>.'],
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
		'Only the Helper built into the Lunaris Client is allowed, and it attacks monsters only while you are at the keyboard.',
		'Other bots, cavebots and macros are not allowed.',
		'To update, unzip over the old folder: your settings stay.',
		'Problems? Ask in the game\'s Help channel, or see the Support page.',
	];
	$list = '<ul class="dl-good">';
	foreach ($good as $g) {
		$list .= '<li>' . $e($g) . '</li>';
	}
	$list .= '</ul><p style="margin-top:8px"><a href="rules">Read the Server Rules</a></p>';
	$html .= Ui::box('Good to Know', $list);

	// one plain safety line for everyone; the checksums and the PowerShell check behind a closed part (a <details>: no
	// script, the CSP stays) for players who want them (owner, wording review 2026-10-04: players don't code). Once the
	// client and Setup are code-signed (D72) a line can say Windows shows the publisher's name: the owner's legal name.
	$sums = '';
	foreach (['ltc' => 'Lunaris Client', 'official' => 'Standard Client'] as $key => $label) {
		$f = $files[$key] ?? null;
		$sums .= '<li><b>' . $e($label) . ':</b> ' . ($f ? '<span class="dl-sum">SHA-256: ' . $e($f['sha256']) . '</span>' : 'shown here when it is ready') . '</li>';
	}
	$html .= Ui::box('Important', '<div class="dl-important"><p><b>Only download the client from this page.</b> Other sites can hide harmful programs in fake copies.</p>'
		. '<details class="dl-check"><summary>For Advanced Players: Check Your Download</summary>'
		. '<p>Each file has a SHA-256 code. To check a download, open PowerShell in its folder and run <code>Get-FileHash &lt;file name&gt;</code>. The code it shows must match the one here.</p>'
		. '<ul class="dl-sums">' . $sums . '</ul></details></div>');

	return $html . '</div>';
})();
