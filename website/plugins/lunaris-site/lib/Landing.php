<?php
/**
 * The home page's landing sections above the news (deploy/WEBSITE-PLAN.md D-W8), in this order: the launch box
 * (countdown to the launch with the visitor's own time; after the launch "N online now", staff not counted), Join in
 * 3 steps, the four pillars (each with a link to its proof), At a glance (the first six rows of SERVER-INFO.md's "At
 * a glance"), and the Founder packs while they are sold (after the pillars on purpose: the store never comes first).
 * The news follows as before. Shown by hooks/landing.php on MyAAC's news page only.
 */

namespace LunarisSite;

use LunarisPayments\Payments;
use LunarisPayments\Ui as ShopUi;

defined('MYAAC') or die('Direct access not allowed!');

final class Landing
{
	/** The launch: Saturday 12 December 2026, 00:00 US Eastern (D8) = 05:00 UTC. The Founder packs are sold until then. */
	public const LAUNCH = '2026-12-12T05:00:00Z';

	public static function launch(): int
	{
		return (int)strtotime(self::LAUNCH);
	}

	/** All sections. */
	public static function render(int $now, bool $logged): string
	{
		$doc = ServerInfo::load();
		return Site::styles() . '<div class="land" id="land">'
			. self::launchBox($now, $now >= self::launch() ? Site::onlineCount() : 0, Site::discordInvite(), $logged)
			. self::steps($now, $logged)
			. self::pillars()
			. ($doc !== null ? self::glance($doc['doc']) : '')
			. self::founder($now)
			. '</div>' . self::script();
	}

	/** The launch box: before the launch a countdown, after it the number of players online. */
	public static function launchBox(int $now, int $online, string $discord, bool $logged): string
	{
		$e = [Site::class, 'e'];
		$launch = self::launch();
		$name = Site::serverName();
		$buttons = ($logged
				? '<a class="lx-btn lx-btn--gold" href="' . $e(getLink('downloads')) . '">Download the Client</a>'
				: '<a class="lx-btn lx-btn--gold" href="' . $e(getLink('account/create')) . '">Create Account</a>')
			. ($discord !== '' ? '<a class="lx-btn land-discord" href="' . $e($discord) . '" target="_blank" rel="noopener">Join Our Discord</a>' : '');
		$moon = Site::own('moon-full.svg', 64, 'land-launch__moon');
		if ($now < $launch) {
			$left = $launch - $now;
			$cells = '';
			foreach (['d' => [intdiv($left, 86400), 'Days'], 'h' => [intdiv($left % 86400, 3600), 'Hours'], 'm' => [intdiv($left % 3600, 60), 'Minutes'], 's' => [$left % 60, 'Seconds']] as $unit => [$value, $label]) {
				$cells .= '<div class="land-count__cell"><b data-unit="' . $unit . '">' . ($unit === 'd' ? $value : str_pad((string)$value, 2, '0', STR_PAD_LEFT)) . '</b><span>' . $label . '</span></div>';
			}
			$when = (new \DateTimeImmutable('@' . $launch))->setTimezone(new \DateTimeZone('America/New_York'))->format('l, F j, Y, H:i') . ' US Eastern';
			$inner = $moon . '<p class="land-launch__kicker">The Launch</p>'
				. '<h2 class="land-launch__title" data-open-text="' . $e($name . ' Is Open') . '">' . $e($name) . ' Opens In</h2>'
				. '<div class="land-count" role="timer">' . $cells . '</div>'
				. '<p class="land-launch__when"><time datetime="' . self::LAUNCH . '">' . $e($when) . '</time></p>'
				. '<p class="land-launch__local" hidden></p>';
		} else {
			$inner = $moon . '<p class="land-launch__kicker">The World Is Open</p>'
				. '<h2 class="land-launch__title">' . $e($name) . ' Is Open</h2>'
				. '<a class="land-online" href="' . $e(getLink('online')) . '"><span class="land-online__dot" aria-hidden="true"></span><b data-online="' . $online . '">' . number_format($online) . '</b> ' . ($online === 1 ? 'Player' : 'Players') . ' Online</a>';
		}
		return '<section class="land-launch' . ($now >= $launch ? ' land-launch--open' : '') . '" id="land-launch" data-launch="' . self::LAUNCH . '">' . $inner
			. '<div class="land-launch__buttons">' . $buttons . '</div></section>';
	}

	/** Join in 3 steps. */
	public static function steps(int $now, bool $logged): string
	{
		$e = [Site::class, 'e'];
		$open = $now >= self::launch();
		$steps = [
			[Site::picture('item', 3505), $logged ? 'Your Account Is Ready' : 'Create Your Account', $logged ? 'You are logged in.' : 'It takes a minute. You log in with your e-mail.',
				$logged ? '<a class="lx-btn" href="' . $e(getLink('account/manage')) . '">My Account</a>' : '<a class="lx-btn lx-btn--gold" href="' . $e(getLink('account/create')) . '">Create Account</a>'],
			[Site::picture('item', 9604), 'Download the Client', 'For Windows or Android, free.', '<a class="lx-btn" href="' . $e(getLink('downloads')) . '">Downloads</a>'],
			[Site::picture('item', 3264), $open ? 'Log In and Play' : 'Log In on ' . (new \DateTimeImmutable('@' . self::launch()))->setTimezone(new \DateTimeZone('America/New_York'))->format('F j'),
				'Start at level 8 in Thais, Carlin or Venore.', '<a class="lx-btn" href="' . $e(getLink('server-info') . '#starting-out') . '">How to Start</a>'],
		];
		$html = '<ol class="lx-steps land-steps">';
		foreach ($steps as [$picture, $title, $line, $button]) {
			$html .= '<li class="lx-step">' . $picture . '<b class="land-step__title">' . $e($title) . '</b><span class="land-step__line">' . $e($line) . '</span><span class="land-step__button">' . $button . '</span></li>';
		}
		return Site::box('Join in 3 Steps', $html . '</ol>', 'land-steps');
	}

	/** The four pillars, each with one plain line and a link to its proof. */
	public static function pillars(): string
	{
		$e = [Site::class, 'e'];
		$info = getLink('server-info');
		$pillars = [
			[2821, 'Faithful to the Real Game', 'Quests, NPCs and bosses work as in the real game. Every change we made is listed, with the reason.', 'What We Changed', $info . '#what-differs-from-real-tibia-and-why'],
			[2979, 'English First, for Everyone', 'One English-speaking world, with short and plain rules that keep it fair and friendly.', 'Read the Rules', getLink('rules')],
			[3011, 'A Fair Shop', 'VIP is comfort and looks: nothing you can\'t earn by playing. Loyalty comes with time and is never sold.', 'What VIP Gives', $info . '#vip'],
			[3423, 'Here to Stay', 'No wipes after the launch. Every rate and rule is public, in one place.', 'All Rates and Rules', $info],
		];
		$html = '<div class="land-pillars">';
		foreach ($pillars as [$sprite, $title, $line, $proof, $link]) {
			$html .= '<div class="lx-card lx-card--icon land-pillar">' . Site::picture('item', $sprite) . '<div><b class="land-pillar__title">' . $e($title) . '</b><span class="land-pillar__line">' . $e($line) . '</span>'
				. '<a class="land-pillar__proof" href="' . $e($link) . '">' . $e($proof) . ' &rsaquo;</a></div></div>';
		}
		return Site::box('Why ' . $e(Site::serverName()), $html . '</div>', 'land-pillars');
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
		return Site::box('At a Glance', $html, 'land-glance');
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
		$foot = '<div class="land-packs-foot"><p>Sold only until the launch: <b>' . $e(ShopUi::timeLeft($until - $now)) . ' left</b>. Every pack has the Founder mark. Never sold again, refundable until the launch.</p>'
			. '<a class="lx-btn" href="' . $e(getLink('founder')) . '">See the Founder Packs</a></div>';
		return Site::box('Founder Packs', '<div class="land-packs">' . $cards . '</div>' . $foot, 'land-founder');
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
