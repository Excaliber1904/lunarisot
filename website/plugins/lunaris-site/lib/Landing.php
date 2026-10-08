<?php
/**
 * The home page (deploy/WEBSITE-PLAN.md D-W8 and "Polish", Part 4), in place of MyAAC's news list (hooks/landing.php
 * marks the spot, hooks/home.php puts this there):
 *
 *   before the launch  the launch box (countdown with the visitor's own time), Join in 3 Steps, Why LunarisOT (four
 *                      pillars, each with a link to its proof), At a Glance (the first six rows of SERVER-INFO.md's
 *                      "At a glance"), the Founder Packs (after the pillars on purpose: the store never comes first),
 *                      then the news (owner, 2026-10-02: keep everything that tells people about the server first)
 *   from the launch    the News Ticker and the news first, then Join in 3 Steps, Why LunarisOT and At a Glance; the
 *                      countdown and the Founder Packs are gone (the top strip shows the players online)
 *
 * The news: the newest post in full, up to four older ones by title and first lines, and a link to the archive. The
 * ticker merges MyAAC's short news ("tickers") with the news posts, newest first, so it is never empty and every
 * row opens the full text; each row and post shows its category's picture (CATEGORIES).
 */

namespace LunarisSite;

use LunarisPayments\Payments;
use LunarisPayments\Ui as ShopUi;

defined('MYAAC') or die('Direct access not allowed!');

final class Landing
{
	/** The launch: Saturday 12 December 2026, 00:00 US Eastern (D8) = 05:00 UTC. The Founder packs are sold until then. */
	public const LAUNCH = '2026-12-12T05:00:00Z';

	/**
	 * The news categories (MyAAC's myaac_news_categories 1-5, whose names are empty there; their icon_id is the id
	 * minus one): our names and the item pictures that stand for them.
	 */
	public const CATEGORIES = [
		1 => ['General', 2820],    // a scroll
		2 => ['Community', 4100],  // a figure
		3 => ['Updates', 7994],    // a toolbox
		4 => ['Events', 6578],     // a party hat
		5 => ['Technical', 8775],  // a gear wheel
	];

	public static function launch(): int
	{
		return (int)strtotime(self::LAUNCH);
	}

	/** The whole home page for the moment $now (before or from the launch). */
	public static function home(int $now, bool $logged): string
	{
		$doc = ServerInfo::load();
		$glance = $doc !== null ? self::glance($doc['doc']) : '';
		if ($now < self::launch()) {
			return Site::styles() . '<div class="land" id="land">'
				. self::launchBox($now, Site::discordInvite(), $logged)
				. self::steps($now, $logged)
				. self::pillars()
				. $glance
				. self::founder($now)
				. self::news()
				. '</div>' . self::script();
		}
		return Site::styles() . '<div class="land land--open" id="land">'
			. self::ticker()
			. self::news()
			. self::steps($now, $logged)
			. self::pillars()
			. $glance
			. '</div>';
	}

	/** A box title: the item picture and the words. */
	private static function title(int $sprite, string $text): string
	{
		return Site::picture('item', $sprite, 24) . Site::e($text);
	}

	/** The launch box: the countdown to the launch (only shown before it). */
	public static function launchBox(int $now, string $discord, bool $logged): string
	{
		$e = [Site::class, 'e'];
		$launch = self::launch();
		$name = Site::serverName();
		$buttons = ($logged
				? '<a class="lx-btn lx-btn--gold" href="' . $e(getLink('downloads')) . '">Download the Client</a>'
				: '<a class="lx-btn lx-btn--gold" href="' . $e(getLink('account/create')) . '">Create Account</a>')
			. ($discord !== '' ? '<a class="lx-btn land-discord" href="' . $e($discord) . '" target="_blank" rel="noopener">Join Our Discord</a>' : '');
		$left = max(0, $launch - $now);
		$cells = '';
		foreach (['d' => [intdiv($left, 86400), 'Days'], 'h' => [intdiv($left % 86400, 3600), 'Hours'], 'm' => [intdiv($left % 3600, 60), 'Minutes'], 's' => [$left % 60, 'Seconds']] as $unit => [$value, $label]) {
			$cells .= '<div class="land-count__cell"><b data-unit="' . $unit . '">' . ($unit === 'd' ? $value : str_pad((string)$value, 2, '0', STR_PAD_LEFT)) . '</b><span>' . $label . '</span></div>';
		}
		// day first, like every date on the site (wording review S-3): "Saturday, 12 December 2026, 00:00 US Eastern"
		$when = (new \DateTimeImmutable('@' . $launch))->setTimezone(new \DateTimeZone('America/New_York'))->format('l, j F Y, H:i') . ' US Eastern';
		return '<section class="land-launch" id="land-launch" data-launch="' . self::LAUNCH . '">'
			. '<picture class="land-launch__moon"><source srcset="images/lunaris/moon/moon-128.webp" type="image/webp"/><img src="images/lunaris/moon/moon-128.png" width="72" height="72" alt=""/></picture>'
			. '<p class="land-launch__kicker">The Launch</p>'
			. '<h2 class="land-launch__title" data-open-text="' . $e($name . ' Is Open') . '">' . $e($name) . ' Opens In</h2>'
			. '<div class="land-count" role="timer">' . $cells . '</div>'
			. '<p class="land-launch__when"><time datetime="' . self::LAUNCH . '">' . $e($when) . '</time></p>'
			. '<p class="land-launch__local" hidden></p>'
			. '<div class="land-launch__buttons">' . $buttons . '</div></section>';
	}

	/** The newest short news and news posts, newest first (MyAAC's types TICKER and NEWS), each row a link to its text. */
	public static function ticker(): string
	{
		global $db;
		$e = [Site::class, 'e'];
		$limit = max(3, min(10, (int)(setting('core.news_ticker_limit') ?: 5)));
		$rows = $db->query('SELECT `id`, `title`, `body`, `date`, `category` FROM `' . TABLE_PREFIX . 'news` WHERE `type` IN (' . NEWS . ', ' . TICKER . ') AND ' . self::shown() . ' ORDER BY `date` DESC, `id` DESC LIMIT ' . $limit)->fetchAll();
		if (!$rows) {
			return '';
		}
		$list = '<ul class="lx-ticker__list">';
		foreach ($rows as $row) {
			[$category, $sprite] = self::CATEGORIES[(int)$row['category']] ?? self::CATEGORIES[1];
			$title = trim(stripslashes((string)$row['title']));
			$list .= '<li><a class="lx-ticker__row" href="' . $e(getLink('news/archive') . '/' . (int)$row['id']) . '">'
				. '<img class="lx-ticker__icon" src="images/items/' . $sprite . '.png" width="32" height="32" alt="' . $e($category) . '" title="' . $e($category) . '"/>'
				. self::date((int)$row['date'], 'lx-ticker__date')
				. '<span class="lx-ticker__text">' . ($title !== '' ? '<b>' . $e($title) . '</b> ' : '') . $e(self::excerpt((string)$row['body'], 220)) . '</span>'
				. '<span class="lx-ticker__go" aria-hidden="true"></span></a></li>';
		}
		return Site::box(self::title(2834, 'News Ticker'), $list . '</ul>', 'land-ticker');
	}

	/** The news: the newest post in full, up to four older ones by title and first lines, and the archive. */
	public static function news(): string
	{
		global $db;
		$e = [Site::class, 'e'];
		$limit = max(1, min(5, (int)(setting('core.news_limit') ?: 5)));
		$rows = $db->query('SELECT `id`, `title`, `body`, `date`, `category`, `player_id`, `hide` FROM `' . TABLE_PREFIX . 'news` WHERE `type` = ' . NEWS . ' AND ' . self::shown() . ' ORDER BY `date` DESC, `id` DESC LIMIT ' . $limit)->fetchAll();
		if (!$rows) {
			return Site::box(self::title(2820, 'Latest News'), '<div class="lx-empty">' . Site::picture('item', 2820) . '<p>No news yet.</p></div>', 'land-news');
		}
		$first = array_shift($rows);
		[$category, $sprite] = self::CATEGORIES[(int)$first['category']] ?? self::CATEGORIES[1];
		$author = setting('core.news_author') ? self::author((int)$first['player_id']) : '';
		$html = '<article class="lx-news land-post">'
			. '<header class="lx-news__head"><img class="lx-news__icon" src="images/items/' . $sprite . '.png" width="32" height="32" alt="' . $e($category) . '" title="' . $e($category) . '"/>'
			. '<h2 class="lx-news__title"><a href="' . $e(self::link($first)) . '">' . $e(stripslashes((string)$first['title'])) . '</a></h2>'
			. self::date((int)$first['date'], 'lx-news__date') . ($author !== '' ? '<span class="lx-news__author">by ' . $e($author) . '</span>' : '') . '</header>'
			. '<div class="lx-news__body">' . $first['body'] . '</div>' . self::adminLinks($first) . '</article>';
		if ($rows) {
			$html .= '<div class="lx-divider" role="separator"></div><h3 class="land-older__title">Older News</h3><ul class="land-older">';
			foreach ($rows as $row) {
				[$category, $sprite] = self::CATEGORIES[(int)$row['category']] ?? self::CATEGORIES[1];
				$html .= '<li><a class="land-older__row" href="' . $e(self::link($row)) . '">'
					. '<img class="land-older__icon" src="images/items/' . $sprite . '.png" width="32" height="32" alt="' . $e($category) . '" title="' . $e($category) . '"/>'
					. '<span class="land-older__text"><b>' . $e(stripslashes((string)$row['title'])) . '</b><span>' . $e(self::excerpt((string)$row['body'], 180)) . '</span></span>'
					. self::date((int)$row['date'], 'land-older__date') . '</a></li>';
			}
			$html .= '</ul>';
		}
		$html .= '<p class="land-news__more"><a class="lx-btn" href="' . $e(getLink('news/archive')) . '">News Archive</a></p>';
		return Site::box(self::title(2820, 'Latest News'), $html, 'land-news');
	}

	/**
	 * Which posts show: the ones not hidden. A test copy can show hidden ones (drafts) as well, to look at the page
	 * with them before they go out (local config 'lunaris_preview_drafts' = true; never on the live server).
	 */
	private static function shown(): string
	{
		return config('lunaris_preview_drafts') === true ? '`hide` IN (0, 1)' : '`hide` != 1';
	}

	/** A post's own page (MyAAC's archive shows any post by its id). */
	private static function link(array $row): string
	{
		return getLink('news/archive') . '/' . (int)$row['id'];
	}

	/** A date as "1 Oct 2026". */
	private static function date(int $at, string $class): string
	{
		return '<time class="' . $class . '" datetime="' . date('c', $at) . '">' . Site::e(date('j M Y', $at)) . '</time>';
	}

	/** The plain text of a post's start: tags gone, cut after a word with "…" when longer than $max letters. */
	public static function excerpt(string $html, int $max): string
	{
		$html = (string)preg_replace('~<(br|/p|/li|/h[1-6]|/div)\b[^>]*>~i', ' $0', $html);
		$text = trim((string)preg_replace('/\s+/u', ' ', html_entity_decode(strip_tags($html), ENT_QUOTES | ENT_HTML5, 'UTF-8')));
		if (mb_strlen($text) <= $max) {
			return $text;
		}
		$cut = mb_substr($text, 0, $max);
		$space = mb_strrpos($cut, ' ');
		return rtrim(mb_substr($cut, 0, $space !== false && $space > $max * 0.6 ? $space : $max), ' ,.;:-') . '…';
	}

	/** The author's character name (MyAAC shows it when core.news_author is on). */
	private static function author(int $playerId): string
	{
		global $db;
		$name = $db->query('SELECT `name` FROM `players` WHERE `id` = ' . $playerId . ' LIMIT 1')->fetchColumn();
		return is_string($name) ? $name : '';
	}

	/** Edit and hide links for staff who may edit news (as on MyAAC's own news list). */
	private static function adminLinks(array $row): string
	{
		global $twig;
		if (!(hasFlag(FLAG_CONTENT_NEWS) || superAdmin())) {
			return '';
		}
		return '<div class="land-post__admin">' . $twig->render('admin.links.html.twig', ['page' => 'news', 'id' => (int)$row['id'], 'hide' => (int)$row['hide']]) . '</div>';
	}

	/** Join in 3 steps. */
	public static function steps(int $now, bool $logged): string
	{
		$e = [Site::class, 'e'];
		$open = $now >= self::launch();
		$steps = [
			[Site::picture('item', 3505), $logged ? 'Your Account Is Ready' : 'Create Your Account', $logged ? 'You are logged in.' : 'It takes a minute. You log in with your e-mail.',
				$logged ? '<a class="lx-btn" href="' . $e(getLink('account/manage')) . '">My Account</a>' : '<a class="lx-btn lx-btn--gold" href="' . $e(getLink('account/create')) . '">Create Account</a>'],
			[Site::picture('item', 9604), 'Download the Client', 'For Windows, free.', '<a class="lx-btn" href="' . $e(getLink('downloads')) . '">Downloads</a>'],
			[Site::picture('item', 3264), $open ? 'Log In and Play' : 'Log In on ' . (new \DateTimeImmutable('@' . self::launch()))->setTimezone(new \DateTimeZone('America/New_York'))->format('j F'),
				'Start at level 8 in Thais, Carlin or Venore.', '<a class="lx-btn" href="' . $e(getLink('server-info') . '#starting-out') . '">How to Start</a>'],
		];
		$html = '<ol class="lx-steps land-steps">';
		foreach ($steps as [$picture, $title, $line, $button]) {
			$html .= '<li class="lx-step">' . $picture . '<b class="land-step__title">' . $e($title) . '</b><span class="land-step__line">' . $e($line) . '</span><span class="land-step__button">' . $button . '</span></li>';
		}
		return Site::box(self::title(2818, 'Join in 3 Steps'), $html . '</ol>', 'land-steps');
	}

	/** The four pillars, each with one plain line and a link to its proof. */
	public static function pillars(): string
	{
		$e = [Site::class, 'e'];
		$info = getLink('server-info');
		$pillars = [
			// the proof is the Changelog (owner, 2026-10-03, D-W20: from now on; its menu entry still comes with the launch, D51).
			// D-QC16 (owner, wording review 2026-10-04): the claim says what is true until the quest register shows P0 and P1
			// verified (deploy/QUESTS-AND-CONTENT-PLAN.md section 13)
			[2821, 'Faithful to the Real Game', 'Quests, NPCs and bosses are built to match the real game, and more are restored every week. Every fix is listed.', 'What We Changed', getLink('change-log')],
			[2979, 'English First, for Everyone', 'One English-speaking world, with short and plain rules that keep it fair and friendly.', 'Read the Rules', getLink('rules')],
			// the VIP & Loyalty page's own words (owner, 2026-10-07: since D78 VIP adds a little power, crit and a stronger
			// familiar, and VIP bought adds loyalty points; the same words on every page and in the marketing)
			[3011, 'A Fair Shop', 'Premium is free for everyone. VIP is optional: more experience, a little extra power and comfort. Every loyalty title also comes with time.', 'What VIP Gives', $info . '#vip'],
			// "Server Info" here: At a Glance's button below already says "All Rates and Rules" (W-28)
			[3423, 'Here to Stay', 'No wipes after the launch. Every rate and rule is public, in one place.', 'Server Info', $info],
		];
		// one line on what LunarisOT is, for a visitor who arrives from a search or a share (W-32)
		$html = '<p class="land-pillars__lead">' . $e(Site::serverName()) . ' is the classic game on the full real map, with faster levels and premium free for everyone.</p><div class="land-pillars">';
		foreach ($pillars as [$sprite, $title, $line, $proof, $link]) {
			$html .= '<div class="lx-card lx-card--icon land-pillar">' . Site::picture('item', $sprite) . '<div><b class="land-pillar__title">' . $e($title) . '</b><span class="land-pillar__line">' . $e($line) . '</span>'
				. '<a class="land-pillar__proof" href="' . $e($link) . '">' . $e($proof) . ' &rsaquo;</a></div></div>';
		}
		return Site::box(self::title(25975, 'Why ' . Site::serverName()), $html . '</div>', 'land-pillars');
	}

	/** At a glance: the first six rows of SERVER-INFO.md's "At a glance", each cut to its first clause. */
	public static function glance(array $doc): string
	{
		$rows = array_slice(ServerInfo::glance($doc), 0, 6);
		if ($rows === []) {
			return '';
		}
		$html = '<div class="land-tiles">';
		foreach ($rows as [$label, $value]) {
			[$kind, $id] = ServerInfo::icon($label, [
				['world', 'item', 4989], ['pvp', 'item', 4989], ['experience', 'store', 'XP_Boost'], ['skill', 'item', 3264],
				['loot', 'item', 2478], ['premium', 'store', 'Premium_Time_30'], ['bless', 'item', 3077], ['party', 'item', 6578],
				['house', 'item', 2972], ['save', 'item', 2906], ['map', 'item', 2822],
			]);
			$html .= '<div class="land-tile">' . Site::picture($kind, $id) . '<div><span class="land-tile__label">' . Markdown::inline($label) . '</span><span class="land-tile__value">' . Markdown::inline(self::short($value)) . '</span></div></div>';
		}
		$html .= '</div><p class="land-glance-foot"><a class="lx-btn" href="' . Site::e(getLink('server-info')) . '">All Rates and Rules</a></p>';
		return Site::box(self::title(2822, 'At a Glance'), $html, 'land-glance');
	}

	/** A value cut to its first clause: "**Optional PvP**: players cannot ..." -> "**Optional PvP**"; asides in brackets go. */
	public static function short(string $value): string
	{
		do {
			$value = (string)preg_replace('/\s*\([^()]*\)/', '', $value, -1, $count);
		} while ($count > 0);
		$cut = preg_split('/(?<=\S)(?::|\.)\s/', $value, 2);
		return trim((string)($cut[0] ?? $value));
	}

	/** The Founder packs while they are sold (lunaris-payments: offers.php, the pack pictures). */
	public static function founder(int $now): string
	{
		if (!is_file(PLUGINS . 'lunaris-payments/lib/bootstrap.php')) {
			return '';
		}
		require_once PLUGINS . 'lunaris-payments/lib/bootstrap.php';
		$until = Payments::founderUntil();
		if ($now >= $until) {
			return '';
		}
		$e = [Site::class, 'e'];
		$seen = [];
		$cards = '';
		foreach (Payments::founderPacks() as $id => $pack) {
			// the pack's own new item: the first mount or outfit an earlier pack doesn't have
			$star = null;
			foreach ([['mount', array_keys($pack['mounts'])], ['outfit', array_keys($pack['outfits'])]] as [$kind, $names]) {
				foreach ($names as $name) {
					if ($star === null && !isset($seen[$name])) {
						$star = [$kind, (string)$name];
					}
					$seen[$name] = true;
				}
			}
			$picture = '';
			$item = '';
			if ($star !== null) {
				$pictures = ShopUi::rewardPictures($star[0], $star[1]);
				$picture = $pictures ? '<img src="' . $e($pictures[0]) . '" alt=""/>' : '';
				$item = 'the ' . $star[1] . ' ' . $star[0] . ($star[0] === 'outfit' ? ' with both addons' : '');
			}
			// everything else in the pack, by name (the Founder mark is in every pack: said once under the cards)
			$extra = [];
			foreach ([['mount', array_keys($pack['mounts'])], ['outfit', array_keys($pack['outfits'])]] as [$kind, $names]) {
				foreach ($names as $name) {
					if ($star === null || $star[1] !== (string)$name) {
						$extra[] = $name . ' ' . $kind;
					}
				}
			}
			if ((int)$pack['vip_days'] > 0) {
				$extra[] = (int)$pack['vip_days'] . ' days of VIP';
			}
			$best = $id === 'f_fullmoon';
			$cards .= '<div class="land-pack' . ($best ? ' land-pack--best' : '') . '">' . ($best ? '<span class="lx-badge lx-badge--gold land-pack__ribbon">Best Value</span>' : '')
				. Site::own('moon-' . ShopUi::packPhase((string)$id) . '.svg', 40, 'land-pack__moon')
				. '<h3 class="land-pack__name">' . $e($pack['name']) . '</h3>'
				. '<p class="land-pack__price">' . ShopUi::price((int)$pack['cents'], Payments::currency()) . '</p>'
				. '<div class="land-pack__pic">' . $picture . '</div>'
				. ($item !== '' ? '<p class="land-pack__item">' . $e(tibiaot_title($item)) . '</p>' : '')
				. '<p class="land-pack__lunari">' . Site::own('lunari.svg', 16) . $e(number_format((int)$pack['coins'])) . ' Lunari</p>'
				. ($extra ? '<span class="land-pack__extra">Also: ' . $e(implode(', ', $extra)) . '</span>' : '')
				. '</div>';
		}
		// "the Founder mark" said in plain words (W-27): it is what others see when they look at you
		$foot = '<div class="land-packs-foot"><p>Sold only until the launch: <b>' . $e(ShopUi::timeLeft($until - $now)) . ' left</b>. Every pack marks you as a Founder: others see it when they look at you. Their outfits and mounts are never sold again, and packs are refundable until the launch.</p>'
			. '<a class="lx-btn" href="' . $e(getLink('founder')) . '">See the Founder Packs</a></div>';
		return Site::box(self::title(3229, 'Founder Packs'), '<div class="land-packs">' . $cards . '</div>' . $foot, 'land-founder');
	}

	/** The countdown (every second) and the launch in the visitor's own time. */
	private static function script(): string
	{
		return <<<'HTML'
<script>
(function () {
	var box = document.getElementById('land-launch');
	if (!box || box.classList.contains('land-launch--open')) { return; }
	var launch = Date.parse(box.getAttribute('data-launch'));
	if (isNaN(launch)) { return; }
	var cell = function (unit) { return box.querySelector('[data-unit="' + unit + '"]'); };
	var d = cell('d'), h = cell('h'), m = cell('m'), s = cell('s');
	var two = function (n) { return (n < 10 ? '0' : '') + n; };
	var local = box.querySelector('.land-launch__local');
	try {
		if (local && window.Intl) {
			var zone = Intl.DateTimeFormat().resolvedOptions().timeZone || '';
			var text = new Intl.DateTimeFormat(undefined, { weekday: 'long', day: 'numeric', month: 'long', hour: '2-digit', minute: '2-digit', timeZoneName: 'short' }).format(new Date(launch));
			local.textContent = 'Your time: ' + text + (zone ? ' (' + zone.replace(/_/g, ' ') + ')' : '');
			local.hidden = false;
		}
	} catch (e) { /* no Intl: the US Eastern time above stays */ }
	var timer = null;
	var tick = function () {
		var left = Math.max(0, Math.floor((launch - Date.now()) / 1000));
		if (d) { d.textContent = Math.floor(left / 86400); }
		if (h) { h.textContent = two(Math.floor(left % 86400 / 3600)); }
		if (m) { m.textContent = two(Math.floor(left % 3600 / 60)); }
		if (s) { s.textContent = two(left % 60); }
		if (left === 0) {
			if (timer) { clearInterval(timer); }
			var title = box.querySelector('.land-launch__title');
			if (title && title.getAttribute('data-open-text')) { title.textContent = title.getAttribute('data-open-text') + '!'; }
		}
	};
	tick();
	timer = setInterval(tick, 1000);
})();
</script>
HTML;
	}
}
