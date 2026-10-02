<?php
/**
 * LunarisOT social box (replaces the template's Facebook/Twitter networks box, D-W7): plain links to our own accounts,
 * set in config.ini (social_discord, social_youtube, social_tiktok, social_instagram, social_x). Only the links that
 * are set show; with none set the box is not shown. No outside scripts or embeds.
 */
defined('MYAAC') or die('Direct access not allowed!');

$lxSocial = [];
foreach ([
	'discord' => 'Join our Discord',
	'youtube' => 'YouTube',
	'tiktok' => 'TikTok',
	'instagram' => 'Instagram',
	'x' => 'X',
] as $lxKey => $lxLabel) {
	$lxUrl = trim((string)($config['social_' . $lxKey] ?? ''));
	// Discord: only a real invite link, like the status bar and the home page (plugins/lunaris-site)
	$lxPattern = $lxKey === 'discord' ? '~^https://(discord\.gg|(www\.)?discord\.com/invite)/[A-Za-z0-9-]{2,64}/?$~' : '~^https?://[^\s"<>]+$~i';
	if ($lxUrl !== '' && preg_match($lxPattern, $lxUrl)) {
		$lxSocial[] = ['key' => $lxKey, 'label' => $lxLabel, 'url' => $lxUrl];
	}
}

if ($lxSocial) {
	$twig->display('social.html.twig', ['links' => $lxSocial]);
}
