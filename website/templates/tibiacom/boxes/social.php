<?php
/**
 * LunarisOT social box (replaces the template's Facebook/Twitter networks box, D-W7): plain links to our own accounts,
 * set in config.ini (social_discord, social_youtube, social_tiktok, social_instagram, social_x). Only the links that
 * are set show; with none set the box is not shown. No outside scripts or embeds.
 */
defined('MYAAC') or die('Direct access not allowed!');

$lxSocial = [];
foreach ([
	'discord' => 'Join Our Discord', // Title Case like the home page's button (wording review W-30)
	'youtube' => 'YouTube',
	'tiktok' => 'TikTok',
	'instagram' => 'Instagram',
	'x' => 'X',
] as $lxKey => $lxLabel) {
	// Discord: only a real invite link, read like the status bar and the home page (plugins/lunaris-site/lib/Contact.php)
	$lxUrl = $lxKey === 'discord' ? (class_exists(\LunarisSite\Contact::class) ? \LunarisSite\Contact::discord() : '') : trim((string)($config['social_' . $lxKey] ?? ''));
	if ($lxUrl !== '' && preg_match('~^https://[^\s"<>]+$~i', $lxUrl)) {
		$lxSocial[] = ['key' => $lxKey, 'label' => $lxLabel, 'url' => $lxUrl];
	}
}

if ($lxSocial) {
	$twig->display('social.html.twig', ['links' => $lxSocial]);
}
