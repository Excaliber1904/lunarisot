<?php
/**
 * Shared pieces of the lunaris-site plugin (the landing sections and the Server Info page): the template's boxes,
 * pictures, this page's own path for in-page links, the Discord invite, the online count, and the stylesheet. Our
 * classes start with land- and srv-; the theme's components (.lx-*, templates/tibiacom/lunaris.css) are used as
 * they are, with a zero-specificity copy for when that stylesheet is missing.
 */

namespace LunarisSite;

defined('MYAAC') or die('Direct access not allowed!');

final class Site
{
	public static function e(string|int|float|null $text): string
	{
		return htmlspecialchars((string)$text, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
	}

	public static function serverName(): string
	{
		return (string)(config('lua')['serverName'] ?? 'LunarisOT');
	}

	/** A titled box of the site template; $titleHtml is HTML (escaped by the caller). With $id it is a jump target. */
	public static function box(string $titleHtml, string $content, string $id = ''): string
	{
		global $twig;
		$html = $twig->render('tables.headline.html.twig', ['title' => $titleHtml, 'content' => $content]);
		return ($id !== '' ? '<div class="site-anchor" id="' . self::e($id) . '">' . $html . '</div>' : $html) . '<br/>';
	}

	/** An item sprite (website/images/items) or a store picture (website/images/store/64) as <img>. */
	public static function picture(string $kind, int|string $id, int $size = 32): string
	{
		if ($kind === 'store') {
			$src = 'images/store/64/' . preg_replace('/[^A-Za-z0-9_\-]/', '', (string)$id) . '.png';
		} else {
			$src = (string)(setting('core.item_images_url') ?: '/images/items/') . (int)$id . (string)(setting('core.item_images_extension') ?: '.png');
		}
		return '<img class="lx-sprite site-pic" src="' . self::e($src) . '" width="' . $size . '" height="' . $size . '" alt=""/>';
	}

	/** One of our own pictures (website/images/lunaris). */
	public static function own(string $file, int $size, string $class = 'site-own'): string
	{
		return '<img class="' . self::e($class) . '" src="images/lunaris/' . self::e($file) . '" width="' . $size . '" height="' . $size . '" alt=""/>';
	}

	/**
	 * This page's own address for in-page links (MyAAC sets <base href> to the site root, so "#x" alone would open the
	 * home page); only the page's own path, never a host from the request.
	 */
	public static function here(string $page): string
	{
		$path = (string)strtok((string)($_SERVER['REQUEST_URI'] ?? ''), '?#');
		return preg_match('#^/(index\.php/)?' . preg_quote($page, '#') . '/?$#', $path) ? rtrim($path, '/') : '/' . $page;
	}

	/**
	 * The Discord invite, from the one place it is set: the template's config.ini (social_discord, also read by the
	 * template's social box and status bar). Only a real invite link counts (https://discord.gg/... or
	 * https://discord.com/invite/...); empty = no Discord button anywhere on our pages. See lib/Contact.php.
	 */
	public static function discordInvite(): string
	{
		return Contact::discord();
	}

	/** Players online now, staff not counted (website/system/functions_custom.php). */
	public static function onlineCount(): int
	{
		return function_exists('tibiaot_public_online_ids') ? count(tibiaot_public_online_ids()) : 0;
	}

	public static function styles(): string
	{
		return '<style>' . self::CSS . '</style>';
	}

	private const CSS = <<<'CSS'
/* LunarisOT landing sections and Server Info (plugins/lunaris-site/lib/Site.php) */
.land, .srv { color: var(--lx-ink, #2b2115); font-family: var(--lx-text, Verdana, Arial, sans-serif); }
.land .InnerTableContainer, .srv .InnerTableContainer { box-sizing: border-box; padding: 10px 12px; color: var(--lx-ink, #2b2115); font-size: 13px; line-height: 1.5; }
.land p, .srv p { margin: 0 0 8px; }
.land .site-anchor, .srv .site-anchor { scroll-margin-top: 70px; }
.land .site-pic, .srv .site-pic { flex: none; }
.land code, .srv code { padding: 0 5px; border: 1px solid rgba(43, 33, 21, .18); border-radius: 4px; background: var(--lx-paper, #f1e0c6); color: var(--lx-ink, #2b2115); font: bold 12px/1.6 Consolas, 'Courier New', monospace; white-space: nowrap; }
.land .land-muted, .srv .srv-updated { color: var(--lx-ink-soft, #5c4a33); font-size: 12px; }
.TableContainer .CaptionContainer .Text .site-pic { width: 24px; height: 24px; margin: -4px 6px -4px 0; vertical-align: middle; }

/* the launch box */
.land .land-launch { position: relative; overflow: hidden; margin: 0 0 14px; padding: 18px 14px 16px; border: 1px solid var(--lx-silver-dark, #8d98c4); border-radius: var(--lx-radius, 6px); background: radial-gradient(ellipse at 50% -10%, rgba(240, 201, 90, .28), transparent 58%), linear-gradient(180deg, var(--lx-indigo-2, #2e3a6b), var(--lx-indigo, #1b2340) 55%, var(--lx-night, #0e1424)); box-shadow: inset 0 1px 0 rgba(255, 255, 255, .12), 0 6px 18px rgba(0, 0, 0, .3); color: #f3eedb; text-align: center; }
.land .land-launch::before { content: ''; position: absolute; inset: 0; pointer-events: none; opacity: .5; background-image: radial-gradient(1px 1px at 22px 30px, #fff 50%, transparent 51%), radial-gradient(1px 1px at 140px 90px, #dfe6ff 50%, transparent 51%), radial-gradient(1.5px 1.5px at 262px 24px, #fff 50%, transparent 51%), radial-gradient(1px 1px at 330px 150px, #cfd8ff 50%, transparent 51%); background-size: 360px 180px; }
.land .land-launch > * { position: relative; }
.land .land-launch__moon { display: block; width: 72px; height: 72px; margin: 0 auto 6px; border-radius: 50%; box-shadow: 0 0 22px 4px rgba(200, 212, 255, .35); }
.land .land-launch__moon img { display: block; width: 72px; height: 72px; }
.land .land-launch__kicker { margin: 0; color: var(--lx-silver, #c9d3e3); font-size: 11.5px; font-weight: bold; letter-spacing: 2px; text-transform: uppercase; }
.land .land-launch__title { margin: 2px 0 10px; color: #f6efd6; font-family: var(--lx-title, Georgia, serif); font-size: 28px; font-weight: normal; line-height: 1.2; letter-spacing: .5px; text-shadow: 0 2px 6px rgba(0, 0, 0, .6); }
.land .land-count { display: flex; justify-content: center; gap: 8px; margin: 0 auto 10px; }
.land .land-count__cell { min-width: 66px; padding: 6px 4px 5px; border: 1px solid rgba(201, 211, 227, .35); border-radius: var(--lx-radius, 6px); background: rgba(14, 20, 36, .55); box-shadow: inset 0 1px 0 rgba(255, 255, 255, .08); }
.land .land-count__cell b { display: block; color: var(--lx-gold, #d9b45a); font: bold 28px/1.1 var(--lx-text, Verdana, Arial, sans-serif); font-variant-numeric: tabular-nums; }
.land .land-count__cell span { color: var(--lx-silver, #c9d3e3); font-size: 11px; letter-spacing: 1px; text-transform: uppercase; }
.land .land-launch__when { margin: 0; color: #f3eedb; font-size: 13px; }
.land .land-launch__local { margin: 2px 0 0; color: var(--lx-silver, #c9d3e3); font-size: 12px; }
.land .land-launch__buttons { display: flex; flex-wrap: wrap; justify-content: center; gap: 8px; margin: 12px 0 0; }
.land .land-discord, .land a.land-discord { border-color: #8891f2; background: linear-gradient(180deg, #6974f5, #4752c4); color: #fff; }
.land .land-discord:hover, .land a.land-discord:hover { background: linear-gradient(180deg, #7983f7, #5865f2); color: #fff; }
.land .land-online { display: inline-flex; align-items: center; gap: 8px; margin: 0 0 4px; color: #f3eedb; font-size: 14px; text-decoration: none; }
.land .land-online b { color: var(--lx-gold, #d9b45a); font-size: 26px; }
.land .land-online__dot { width: 10px; height: 10px; border-radius: 50%; background: #5bd48a; box-shadow: 0 0 8px #5bd48a; }

/* steps, pillars, at a glance */
.land .land-steps { margin: 0; }
.land .land-steps .lx-step { display: flex; flex-direction: column; align-items: center; }
.land .land-step__title { display: block; margin: 2px 0; font-size: 14px; }
.land .land-step__line { display: block; color: var(--lx-ink-soft, #5c4a33); font-size: 12.5px; line-height: 1.45; }
.land .land-step__button { display: block; margin-top: auto; padding-top: 8px; }
.land .land-pillars__lead { margin: 0 0 10px; font-size: 14px; line-height: 1.5; }
.land .land-pillars { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 10px; }
.land .land-pillar { align-items: flex-start; }
.land .land-pillar__title { display: block; margin: 0 0 2px; font-size: 14px; }
.land .land-pillar__line { display: block; margin: 0 0 4px; color: var(--lx-ink-soft, #5c4a33); font-size: 13px; line-height: 1.5; }
.land .land-pillar__proof { font-size: 13px; font-weight: bold; }
.land .land-tiles, .srv .srv-tiles { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 8px; margin: 0 0 10px; }
.land .land-tile, .srv .srv-tile { display: flex; align-items: center; gap: 8px; min-width: 0; box-sizing: border-box; padding: 8px 10px; border: 1px solid rgba(43, 33, 21, .2); border-radius: var(--lx-radius, 6px); background: var(--lx-paper-3, #e7d6b8); color: var(--lx-ink, #2b2115); text-decoration: none; }
.srv a.srv-tile { font-weight: normal; }
.srv a.srv-tile--link:hover { background: #f3e5c6; text-decoration: none; }
.land .land-tile__label, .srv .srv-tile__label { display: block; color: var(--lx-ink-soft, #5c4a33); font-size: 11px; font-weight: bold; letter-spacing: .5px; text-transform: uppercase; }
.land .land-tile__value { display: block; font-size: 13.5px; line-height: 1.35; }
.land .land-glance-foot { margin: 0; text-align: center; }

/* Founder packs teaser */
.land .land-packs { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 10px; margin: 6px 0 10px; }
.land .land-pack { position: relative; display: flex; flex-direction: column; align-items: center; min-width: 0; box-sizing: border-box; padding: 12px 8px 10px; border: 1px solid rgba(43, 33, 21, .22); border-radius: var(--lx-radius, 6px); background: var(--lx-paper-3, #e7d6b8); text-align: center; }
.land .land-pack.land-pack--best { border: 2px solid var(--lx-gold, #d9b45a); background: linear-gradient(180deg, #f8ebc9, var(--lx-paper-3, #e7d6b8) 60%); }
.land .land-pack__ribbon { position: absolute; top: -11px; left: 50%; transform: translateX(-50%); }
.land .land-pack__moon { display: block; image-rendering: pixelated; }
.land .land-pack__name { margin: 2px 0 0; font-family: var(--lx-title, Georgia, serif); font-size: 19px; font-weight: normal; letter-spacing: .4px; }
.land .land-pack__price { margin: 0 0 4px; font-size: 19px; font-weight: bold; }
.land .land-pack__pic { display: flex; align-items: flex-end; justify-content: center; min-height: 64px; }
.land .land-pack__pic img { display: block; image-rendering: pixelated; }
.land .land-pack__item { margin: 2px 0 0; font-size: 12.5px; font-weight: bold; line-height: 1.35; }
.land .land-pack__lunari { display: inline-flex; align-items: center; gap: 4px; margin: 4px 0 0; font-size: 12.5px; font-weight: bold; }
.land .land-pack__lunari img { image-rendering: pixelated; }
.land .land-pack__extra { color: var(--lx-ink-soft, #5c4a33); font-size: 12px; }
.land .land-packs-foot { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 8px; padding: 8px 10px; border-radius: var(--lx-radius, 6px); background: var(--lx-paper-2, #d4c0a1); }
.land .land-packs-foot p { margin: 0; font-size: 13px; }

/* the news: the newest post in full, older ones as rows (icon, title and first lines, date), the archive */
.land .land-post .lx-news__head { align-items: center; }
.land .land-post .lx-news__icon, .lx-news__icon { flex: none; width: 32px; height: 32px; image-rendering: pixelated; }
.land .lx-news__title a, .lx-news__title a { color: inherit; text-decoration: none; }
.land .lx-news__title a:hover, .lx-news__title a:hover { color: var(--lx-link, #2a4a9a); text-decoration: underline; }
.land .land-post__admin { margin: 8px 0 0; font-size: 12px; }
.land .land-older__title { margin: 0 0 8px; color: var(--lx-ink-soft, #5c4a33); font-family: var(--lx-title, Georgia, serif); font-size: 16px; font-weight: normal; letter-spacing: .4px; }
.land .land-older { margin: 0 0 12px; padding: 0; list-style: none; border: 1px solid rgba(120, 88, 36, .2); border-radius: var(--lx-radius, 6px); overflow: hidden; }
.land .land-older li { margin: 0; }
.land .land-older li + li { border-top: 1px solid rgba(120, 88, 36, .16); }
.land .land-older li:nth-child(even) { background: rgba(227, 207, 171, .35); }
.land a.land-older__row { display: grid; grid-template-columns: 32px minmax(0, 1fr) auto; align-items: center; gap: 12px; padding: 8px 12px; color: var(--lx-ink, #2b2115); text-decoration: none; transition: background-color .15s ease; }
.land a.land-older__row:hover { background: rgba(240, 214, 138, .45); text-decoration: none; }
.land .land-older__icon { width: 32px; height: 32px; image-rendering: pixelated; }
.land .land-older__text { min-width: 0; }
.land .land-older__text b { display: block; overflow: hidden; color: var(--lx-ink, #2b2115); font-size: 14px; text-overflow: ellipsis; white-space: nowrap; }
.land a.land-older__row:hover .land-older__text b { color: var(--lx-link, #2a4a9a); }
.land .land-older__text span { display: -webkit-box; overflow: hidden; color: var(--lx-ink-soft, #5c4a33); font-size: 13px; line-height: 1.45; -webkit-line-clamp: 2; -webkit-box-orient: vertical; }
.land .land-older__date { color: var(--lx-ink-soft, #5c4a33); font-size: 12.5px; white-space: nowrap; }
.land .land-news__more { margin: 0; text-align: center; }
.land .lx-ticker__text { color: var(--lx-ink-soft, #5c4a33); }
.land .lx-ticker__text b { color: var(--lx-ink, #2b2115); }
.land a.lx-ticker__row:hover .lx-ticker__text b { color: var(--lx-link, #2a4a9a); }

/* Server Info */
.srv .srv-lead { margin: 0 0 2px; font-size: 13px; }
.srv .srv-updated { margin: 0 0 10px; }
.srv .srv-jump { margin: 0; }
.srv .srv-jump a, .Content .srv .srv-jump a { gap: 5px; min-width: 0; max-width: 100%; box-sizing: border-box; white-space: normal; }
.srv .srv-jump .site-pic { width: 24px; height: 24px; }
.srv .srv-tile__pic { display: flex; flex: none; align-items: center; justify-content: center; width: 32px; }
.srv .srv-tile__value { display: block; font-size: 12px; line-height: 1.4; }
.srv .srv-check { margin: 0 0 10px; }
.srv .srv-check li { line-height: 1.45; }
.srv .srv-h3 { margin: 10px 0 6px; font-size: 13px; }
.srv .srv-scroll { margin: 0 0 10px; }
.srv .srv-table { width: 100%; border-collapse: collapse; }
.srv .srv-table th, .srv .srv-table td { padding: 5px 8px; text-align: left; vertical-align: top; }
.srv .srv-table tbody th { background: var(--lx-paper-2, #d4c0a1); color: var(--lx-ink, #2b2115); font-weight: bold; }
.srv .srv-table tbody tr:nth-child(even) td { background: rgba(212, 192, 161, .35); }
.srv .srv-table .srv-gap, .srv .srv-table tbody tr td.srv-gap { width: 14px; padding: 0; border: 0; background: transparent; }
.srv .srv-table--bands { width: auto; min-width: 60%; }
.srv .srv-band { font-weight: bold; }
.srv .srv-table td.srv-band--fast, .srv .srv-legend .srv-band--fast { background: #d4ead0; color: #1e5b22; }
.srv .srv-table td.srv-band--medium, .srv .srv-legend .srv-band--medium { background: #d9e3f4; color: #23408f; }
.srv .srv-table td.srv-band--slow, .srv .srv-legend .srv-band--slow { background: #f3dcd3; color: #8a2b1b; }
.srv .srv-legend { display: flex; flex-wrap: wrap; gap: 6px; margin: 0 0 10px; font-size: 11px; }
.srv .srv-legend .srv-band { padding: 1px 8px; border-radius: 999px; }
.srv .srv-important { margin: 4px 0 0; }
.srv .srv-et-yours { color: var(--lx-ink-soft, #5c4a33); font-weight: normal; }
/* phones (website chat 2, Part 5): sections fold to their title, a compact way to jump, Back to Top */
.srv .srv-pick[hidden] { display: none; }
.srv .srv-totop { display: none; }
.srv .srv-pick { display: flex; flex-direction: column; gap: 4px; margin: 0; }
.srv .srv-pick__label { color: var(--lx-ink-soft, #5c4a33); font-size: 12px; font-weight: bold; letter-spacing: .4px; text-transform: uppercase; }
.srv .srv-pick__select { box-sizing: border-box; width: 100%; min-height: 44px; padding: 8px 10px; border: 1px solid rgba(120, 88, 36, .45); border-radius: var(--lx-radius, 6px); background: #fffaf0; color: var(--lx-ink, #2b2115); font: 15px/1.3 var(--lx-text, Verdana, Arial, sans-serif); }
@media (max-width: 800px) {
	.srv .srv-totop { display: block; margin: 10px 0 0; text-align: right; font-size: 13px; }
	.srv .srv-totop a::before { content: '\2191\00a0'; }
	.srv.srv--phone .site-anchor:not(#top) .CaptionContainer { position: relative; padding-right: 34px; cursor: pointer; }
	.srv.srv--phone .site-anchor:not(#top) .CaptionContainer::after { content: '\2212'; position: absolute; right: 12px; top: 50%; width: 22px; height: 22px; margin-top: -11px; border: 1px solid rgba(240, 214, 138, .6); border-radius: 50%; color: var(--lx-gold-light, #f0d68a); font: bold 15px/21px var(--lx-text, Verdana, Arial, sans-serif); text-align: center; }
	.srv.srv--phone .site-anchor.is-folded:not(#top) .CaptionContainer::after { content: '+'; }
	.srv.srv--phone .site-anchor.is-folded .TableContainer > table { display: none; }
	.srv.srv--phone .site-anchor:not(#top) + br { display: none; }
	.srv.srv--phone .site-anchor:not(#top) { margin-bottom: 8px; }
	.srv.srv--phone .srv-jump { display: none; } /* the drop-down list instead (D-W17) */
}

@media (max-width: 760px) {
	.land .land-pillars, .land .land-packs { grid-template-columns: minmax(0, 1fr); }
	.land .land-tiles, .srv .srv-tiles { grid-template-columns: repeat(2, minmax(0, 1fr)); }
	.land .land-count__cell { min-width: 0; flex: 1 1 0; }
	.land .land-count__cell b { font-size: 24px; }
	.land .land-launch__title { font-size: 22px; }
	.srv .srv-table--bands { width: 100%; }
}
@media (max-width: 600px) {
	/* phones: each step one compact row (number, picture, words, button), each pack too */
	.land .land-steps .lx-step { display: grid; grid-template-columns: 28px 34px minmax(0, 1fr); grid-template-areas: "num pic title" "num pic line" "num pic button"; column-gap: 8px; align-items: center; padding: 8px 10px; text-align: left; }
	.land .land-steps .lx-step::before { grid-area: num; justify-self: center; margin: 0; text-align: center; }
	.land .land-steps .lx-step > img { grid-area: pic; margin: 0; }
	.land .land-step__title { grid-area: title; margin: 0; }
	.land .land-step__line { grid-area: line; }
	.land .land-step__button { grid-area: button; justify-self: start; padding-top: 6px; }
	.land .land-pack { display: grid; grid-template-columns: 44px minmax(0, 1fr) auto; grid-template-areas: "moon name pic" "moon price pic" "item item pic" "lunari lunari pic" "extra extra extra"; column-gap: 8px; align-items: center; padding: 10px; text-align: left; }
	.land .land-pack__moon { grid-area: moon; }
	.land .land-pack__name { grid-area: name; margin: 0; }
	.land .land-pack__price { grid-area: price; margin: 0; }
	.land .land-pack__pic { grid-area: pic; min-height: 0; }
	.land .land-pack__item { grid-area: item; margin: 4px 0 0; }
	.land .land-pack__lunari { grid-area: lunari; }
	.land .land-pack__extra { grid-area: extra; margin-top: 4px; }
	.land .land-pack__ribbon { left: auto; right: 10px; transform: none; }
	.land a.land-older__row { grid-template-columns: 32px minmax(0, 1fr); grid-template-areas: "icon date" "icon text"; row-gap: 1px; padding: 8px 10px; }
	.land .land-older__icon { grid-area: icon; align-self: start; margin-top: 2px; }
	.land .land-older__date { grid-area: date; font-size: 12px; }
	.land .land-older__text { grid-area: text; }
	.land .land-older__text b { white-space: normal; }
	.srv .srv-table--stack thead { display: none; }
	.srv .srv-table--stack, .srv .srv-table--stack tbody, .srv .srv-table--stack tr, .srv .srv-table--stack th, .srv .srv-table--stack td { display: block; width: auto; }
	.srv .srv-table--stack tr { margin: 0 0 8px; border: 1px solid rgba(43, 33, 21, .2); border-radius: var(--lx-radius, 6px); overflow: hidden; }
	.srv .srv-table--stack tbody tr:nth-child(even) td { background: transparent; }
	.srv .srv-table--stack td[data-label]::before { content: attr(data-label) ': '; color: var(--lx-ink-soft, #5c4a33); font-weight: bold; }
}
@media (max-width: 420px) {
	.srv .srv-tiles { grid-template-columns: minmax(0, 1fr); }
	.land .land-tile { padding: 6px 8px; }
}

/* the theme's components when its stylesheet is missing (zero specificity: lunaris.css always wins) */
:where(.land, .srv) :where(.lx-btn) { display: inline-flex; align-items: center; justify-content: center; gap: 6px; box-sizing: border-box; min-height: 34px; padding: 6px 14px; border: 1px solid #8d98c4; border-radius: 4px; background: linear-gradient(180deg, #2e3a6b, #1b2340); color: #f3eedb; font: bold 12px/1.2 Verdana, Arial, sans-serif; text-decoration: none; white-space: nowrap; cursor: pointer; }
:where(.land, .srv) :where(.lx-btn--gold) { border-color: #7a5d1c; background: linear-gradient(180deg, #f0d68a, #d9b45a 45%, #a8822e); color: #2b2115; }
:where(.land, .srv) :where(.lx-card) { box-sizing: border-box; min-width: 0; padding: 12px; border: 1px solid rgba(43, 33, 21, .2); border-radius: 6px; background: #e7d6b8; }
:where(.land, .srv) :where(.lx-card--icon) { display: flex; align-items: flex-start; gap: 10px; }
:where(.land, .srv) :where(.lx-badge) { display: inline-block; padding: 1px 8px; border-radius: 999px; background: #1b2340; color: #c9d3e3; font: bold 11px/1.6 Verdana, Arial, sans-serif; white-space: nowrap; }
:where(.land, .srv) :where(.lx-badge--gold) { background: #d9b45a; color: #2b2115; }
:where(.land, .srv) :where(.lx-note) { position: relative; margin: 0 0 12px; padding: 10px 12px 10px 46px; border: 1px solid rgba(168, 130, 46, .55); border-left: 4px solid #d9b45a; border-radius: 6px; background: #f8ebc9; }
:where(.land, .srv) :where(.lx-note)::before { content: '!'; position: absolute; left: 12px; top: 9px; width: 24px; height: 24px; border-radius: 50%; background: #d9b45a; font: bold 15px/24px Verdana, Arial, sans-serif; text-align: center; }
:where(.land, .srv) :where(.lx-check) { margin: 0 0 10px; padding: 0; list-style: none; }
:where(.land, .srv) :where(.lx-check li) { position: relative; margin: 3px 0; padding-left: 20px; }
:where(.land, .srv) :where(.lx-check li)::before { content: '\2713'; position: absolute; left: 2px; color: #2e7d32; font-weight: bold; }
:where(.land, .srv) :where(.lx-steps) { display: grid; grid-template-columns: repeat(auto-fit, minmax(min(160px, 100%), 1fr)); gap: 10px; padding: 0; list-style: none; counter-reset: lx-step; }
:where(.land, .srv) :where(.lx-step) { position: relative; box-sizing: border-box; padding: 12px 10px; border: 1px solid rgba(43, 33, 21, .2); border-radius: 6px; background: #e7d6b8; text-align: center; counter-increment: lx-step; }
:where(.land, .srv) :where(.lx-step)::before { content: counter(lx-step); display: block; width: 26px; height: 26px; margin: 0 auto 6px; border-radius: 50%; background: #1b2340; color: #f3eedb; font: bold 13px/26px Verdana, Arial, sans-serif; }
:where(.land, .srv) :where(.lx-sprite) { display: inline-block; width: 32px; height: 32px; object-fit: contain; image-rendering: pixelated; vertical-align: middle; }
:where(.land, .srv) :where(.lx-jump) { display: flex; flex-wrap: wrap; gap: 6px; padding: 8px; border-radius: 6px; background: #d4c0a1; }
:where(.land, .srv) :where(.lx-jump a) { display: inline-flex; align-items: center; min-height: 30px; padding: 3px 10px; border-radius: 999px; background: #f1e0c6; font-size: 12px; text-decoration: none; }
:where(.land, .srv) :where(.lx-table) { width: 100%; border-collapse: collapse; background: #f1e0c6; font-size: 12px; }
:where(.land, .srv) :where(.lx-table th) { padding: 6px 8px; background: #1b2340; color: #c9d3e3; text-align: left; }
:where(.land, .srv) :where(.lx-scroll) { max-width: 100%; overflow-x: auto; }
CSS;
}
