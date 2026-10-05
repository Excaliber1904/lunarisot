<?php
/**
 * Page pieces for the shop pages (Buy Lunari, VIP, Founder Packs) and the account box. The boxes are the site
 * template's own "headline" boxes, so the pages follow the template; inside them the shop's own pieces (classes
 * shop-*) use the theme's colour tokens (--lx-*, website/templates/tibiacom/lunaris.css) with fallbacks, and the
 * theme's components (.lx-btn, .lx-card, .lx-note, .lx-check, .lx-steps, .lx-jump, .lx-badge, .lx-sprite) with a
 * zero-specificity copy below, so the pages also read well without the theme's stylesheet.
 *
 * Payment buttons (deploy/WEBSITE-PLAN.md D-W11, images/payments/SOURCES.txt): our own neutral buttons, all the same
 * size, PayPal first (PayPal asks for equal or better placement), its 2024 logo white on the dark button; the card
 * button says "Card" with the Google Pay acceptance mark beside it (a mark, never a Google Pay button); crypto only
 * while that provider is on, as a plain word (no NOWPayments logo); no Apple Pay.
 */

namespace LunarisPayments;

defined('MYAAC') or die('Direct access not allowed!');

final class Ui
{
	/** Our own pictures (website/images/lunaris, see SOURCES.txt there), relative to the site root (<base href>). */
	public const PICTURES = 'images/lunaris/';
	public const PAYMENT_MARKS = 'images/payments/';
	/** The theme's zone for times we show (server time is New York, setup/myaac-bootstrap.php). */
	public const ZONE = 'America/New_York';

	public static function e(string|int|float|null $text): string
	{
		return htmlspecialchars((string)$text, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
	}

	/** A titled box; $content is HTML. With $id the box is a jump target. */
	public static function box(string $title, string $content, string $id = ''): string
	{
		global $twig;
		$html = $twig->render('tables.headline.html.twig', ['title' => self::e($title), 'content' => $content]);
		return ($id !== '' ? '<div class="shop-anchor" id="' . self::e($id) . '">' . $html . '</div>' : $html) . '<br/>';
	}

	/**
	 * A table of rows (each a list of HTML cells), with an optional header row.
	 * @param array<int, array<int, string>> $rows
	 */
	public static function table(array $rows, ?array $header = null): string
	{
		global $config;
		$html = '<table class="TableContent" width="100%" cellspacing="1" cellpadding="4">';
		if ($header !== null) {
			$html .= '<tr class="LabelH">';
			foreach ($header as $cell) {
				$html .= '<td><b>' . $cell . '</b></td>';
			}
			$html .= '</tr>';
		}
		foreach ($rows as $i => $row) {
			$color = $i % 2 === 0 ? ($config['lightborder'] ?? '#F1E0C6') : ($config['darkborder'] ?? '#D4C0A1');
			$html .= '<tr style="background-color: ' . $color . ';">';
			foreach ($row as $cell) {
				$html .= '<td>' . $cell . '</td>';
			}
			$html .= '</tr>';
		}
		return $html . '</table>';
	}

	/** "4 Oct 2026, 13:00" in US Eastern, day first like every date on the site (wording review S-3); $zone adds "US Eastern". */
	public static function date(int|string|null $time, bool $zone = false): string
	{
		return (int)$time > 0 ? self::eastern((int)$time, 'j M Y, H:i', $zone) : '-';
	}

	public static function price(int $cents, string $currency): string
	{
		return ($currency === 'USD' ? '$' : '') . number_format($cents / 100, 2) . ($currency === 'USD' ? '' : ' ' . $currency);
	}

	/** A message above the page: 'note' (information) or 'error'. $html is HTML. */
	public static function notice(string $html, string $kind = 'note'): string
	{
		$error = $kind === 'error';
		return '<div class="shop-notice' . ($error ? ' shop-notice--error' : '') . '" role="' . ($error ? 'alert' : 'status') . '">' . $html . '</div>';
	}

	/** What a shop page shows instead of itself while the payment tables wait for the installer (Payments::schemaReady()). */
	public static function updating(string $title): string
	{
		return self::styles() . '<div class="shop">' . self::box($title, self::notice('<b>Payments are being updated.</b> Buying is paused for a few minutes. Your Lunari, VIP days and Founder packs are safe. Please try again soon.')) . '</div>';
	}

	/** The one highlighted "Important" note of a page; $html is HTML. */
	public static function important(string $html): string
	{
		return '<div class="lx-note shop-important"><b>Important:</b> ' . $html . '</div>';
	}

	/** A checkmark list; each item is HTML. */
	public static function check(array $items): string
	{
		return '<ul class="lx-check shop-check"><li>' . implode('</li><li>', $items) . '</li></ul>';
	}

	/**
	 * Numbered step boxes: each [picture HTML, title, one line (HTML), button HTML or ''].
	 * @param array<int, array{0: string, 1: string, 2: string, 3: string}> $steps
	 */
	public static function steps(array $steps): string
	{
		$html = '<ol class="lx-steps shop-steps">';
		foreach ($steps as [$picture, $title, $line, $button]) {
			$html .= '<li class="lx-step">' . $picture . '<b class="shop-step__title">' . self::e($title) . '</b><span class="shop-step__line">' . $line . '</span>'
				. ($button !== '' ? '<span class="shop-step__button">' . $button . '</span>' : '') . '</li>';
		}
		return $html . '</ol>';
	}

	/**
	 * Facts as small picture cards: each [picture HTML, title (HTML), one line (HTML)].
	 * @param array<int, array{0: string, 1: string, 2: string}> $facts
	 */
	public static function facts(array $facts): string
	{
		$html = '<div class="shop-facts">';
		foreach ($facts as [$picture, $title, $line]) {
			$html .= '<div class="lx-card lx-card--icon shop-fact"><span class="shop-fact__pic">' . $picture . '</span><div><b class="shop-fact__title">' . $title . '</b><span class="shop-fact__line">' . $line . '</span></div></div>';
		}
		return $html . '</div>';
	}

	/** Clickable question cards, one open at a time: each [question, answer HTML]. */
	public static function questions(string $group, array $items): string
	{
		$html = '<div class="shop-faq">';
		foreach ($items as $i => [$question, $answer]) {
			$html .= '<details name="' . self::e($group) . '"' . ($i === 0 ? ' open' : '') . '><summary>' . self::e($question) . '</summary><div>' . $answer . '</div></details>';
		}
		return $html . '</div>';
	}

	/**
	 * This page's own address for in-page links. MyAAC sets <base href> to the site root, so a bare "#prices" would
	 * open the home page; and only this page's own path is used (a request for "//other.site/?subtopic=vip" must not
	 * turn every jump link into a link to the other site).
	 */
	public static function here(string $page): string
	{
		$path = (string)strtok((string)($_SERVER['REQUEST_URI'] ?? ''), '?#');
		return preg_match('#^/(index\.php/)?' . preg_quote($page, '#') . '/?$#', $path) ? rtrim($path, '/') : '/' . $page;
	}

	/** The jump bar: [anchor id => label]. */
	public static function jump(string $here, array $links): string
	{
		$html = '<nav class="lx-jump shop-jump" aria-label="On this page">';
		foreach ($links as $id => $label) {
			$html .= '<a href="' . self::e($here . '#' . $id) . '">' . self::e($label) . '</a>';
		}
		return $html . '</nav>';
	}

	/** An item sprite (website/images/items/<id>.png, 32x32; at 64 drawn twice as big, pixel for pixel). */
	public static function item(int $id, string $class = 'lx-sprite', int $size = 32): string
	{
		$base = (string)(setting('core.item_images_url') ?: '/images/items/');
		$ext = (string)(setting('core.item_images_extension') ?: '.png');
		return '<img class="' . self::e($class) . '" src="' . self::e($base . $id . $ext) . '" width="' . $size . '" height="' . $size . '" alt=""/>';
	}

	/** A store picture (website/images/store/64/<name>.png). */
	public static function store(string $name, string $class = 'lx-sprite lx-sprite--lg', int $size = 64): string
	{
		return '<img class="' . self::e($class) . '" src="images/store/64/' . self::e($name) . '.png" width="' . $size . '" height="' . $size . '" alt=""/>';
	}

	/** One of our own pictures (images/lunaris/...). */
	public static function picture(string $file, string $class, int $width, int $height, string $alt = ''): string
	{
		return '<img class="' . self::e($class) . '" src="' . self::e(self::PICTURES . $file) . '" width="' . $width . '" height="' . $height . '" alt="' . self::e($alt) . '"/>';
	}

	/** The Lunari coin. */
	public static function coin(int $size = 32): string
	{
		return self::picture('lunari.svg', 'shop-coin', $size, $size);
	}

	/** "1,300 Lunari" with the coin in front. */
	public static function lunari(int $amount, int $size = 16): string
	{
		return '<span class="shop-lunari">' . self::coin($size) . number_format($amount) . ' Lunari</span>';
	}

	/** A pack's moon phase picture: crescent, half or full. */
	public static function moon(string $phase, int $size = 56): string
	{
		$phase = in_array($phase, ['crescent', 'half', 'full'], true) ? $phase : 'full';
		return self::picture('moon-' . $phase . '.svg', 'shop-moon', $size, $size);
	}

	/** The moon phase of a Founder pack, from its id (f_crescent, f_halfmoon, f_fullmoon). */
	public static function packPhase(string $packId): string
	{
		return ['f_crescent' => 'crescent', 'f_halfmoon' => 'half', 'f_fullmoon' => 'full'][$packId] ?? 'full';
	}

	/**
	 * A reward's pictures: our drawings in images/lunaris/rewards (by name: "Jousting Eagle" -> jousting-eagle.gif,
	 * an outfit as -male and -female), else the store pictures. Web paths, relative to the site root.
	 * @return list<string>
	 */
	public static function rewardPictures(string $kind, string $name): array
	{
		$slug = trim((string)preg_replace('/[^a-z0-9]+/', '-', strtolower($name)), '-');
		$files = $kind === 'outfit' ? ["rewards/{$slug}-male.gif", "rewards/{$slug}-female.gif"] : ["rewards/{$slug}.gif"];
		$out = [];
		foreach ($files as $file) {
			if (is_file(BASE . self::PICTURES . $file)) {
				$out[] = self::PICTURES . $file;
			}
		}
		if ($out === []) {
			$store = str_replace(' ', '_', $name);
			foreach ($kind === 'outfit' ? ["Outfit_{$store}_Male_Addon_3", "Outfit_{$store}_Female_Addon_3"] : [$store] as $file) {
				if (is_file(BASE . 'images/store/64/' . $file . '.png')) {
					$out[] = 'images/store/64/' . $file . '.png';
				}
			}
		}
		return $out;
	}

	/** The pictures of a reward as <img> tags (native size: pixel art is never scaled). */
	public static function rewardImages(string $kind, string $name): string
	{
		$html = '';
		foreach (self::rewardPictures($kind, $name) as $i => $src) {
			$html .= '<img class="shop-reward__img" src="' . self::e($src) . '" alt="' . self::e($name . ($kind === 'outfit' ? ($i === 0 ? ' (male)' : ' (female)') : '')) . '"/>';
		}
		return $html;
	}

	/**
	 * What a Founder pack contains, each with its picture, in the order and words of Payments::founderContents()
	 * ("500 Lunari", "the Jousting Eagle mount", ...; deploy/tests/p5_shop_pages.php checks they match).
	 * @return list<array{0: string, 1: string}> [pictures HTML, label]
	 */
	public static function packRewards(array $pack): array
	{
		$items = [[self::coin(32), number_format((int)$pack['coins']) . ' Lunari']];
		foreach ($pack['mounts'] as $name => $id) {
			$items[] = [self::rewardImages('mount', (string)$name), "the {$name} mount"];
		}
		foreach ($pack['outfits'] as $name => $looks) {
			$items[] = [self::rewardImages('outfit', (string)$name), "the {$name} outfit with both addons"];
		}
		if ((int)$pack['vip_days'] > 0) {
			$items[] = [self::store('Premium_Time_30', 'shop-reward__img', 64), "{$pack['vip_days']} days of VIP"];
		}
		$items[] = [self::item(9222, 'lx-sprite shop-reward__sprite'), 'the Founder mark'];
		return $items;
	}

	/** The provider's name as players know it (the lib's labels are for the receipts). */
	public static function methodName(string $provider): string
	{
		return ['paypal' => 'PayPal', 'stripe' => 'Card', 'nowpayments' => 'Crypto'][$provider] ?? ucfirst($provider);
	}

	private const CARD_ICON = '<svg class="shop-cardicon" viewBox="0 0 24 16" width="24" height="16" aria-hidden="true" focusable="false"><rect x="0.75" y="0.75" width="22.5" height="14.5" rx="2.5" fill="none" stroke="currentColor" stroke-width="1.5"/><rect x="0.75" y="4" width="22.5" height="3" fill="currentColor"/><rect x="3.5" y="10" width="7" height="2" rx="1" fill="currentColor"/></svg>';

	/** The Google Pay acceptance mark, unchanged (its file keeps the clear space round the mark). */
	private static function googlePayMark(string $class): string
	{
		return '<img class="' . $class . '" src="' . self::PAYMENT_MARKS . 'google-pay-mark.svg" width="56" height="38" alt="Google Pay" title="Google Pay works at the card checkout"/>';
	}

	/**
	 * The payment buttons of a form (each submits name="provider"): PayPal, Card (with the Google Pay mark under it),
	 * Crypto, in that order, for the providers that are on.
	 * @param array<string, object> $providers Payments::enabledProviders()
	 */
	public static function payButtons(array $providers): string
	{
		$cols = '';
		$names = self::methodOrder($providers);
		foreach ($names as $name) {
			$button = match ($name) {
				'paypal' => '<button type="submit" name="provider" value="paypal" class="shop-paybtn shop-paybtn--paypal" title="Pay with PayPal"><img src="' . self::PAYMENT_MARKS . 'paypal-logo-white.png" width="60" height="20" alt="PayPal"/></button>',
				'stripe' => '<button type="submit" name="provider" value="stripe" class="shop-paybtn shop-paybtn--card" title="Pay by card">' . self::CARD_ICON . '<span>Card</span></button>' . self::googlePayMark('shop-gpay'),
				'nowpayments' => '<button type="submit" name="provider" value="nowpayments" class="shop-paybtn shop-paybtn--crypto" title="Pay with crypto">Crypto</button>',
				default => '<button type="submit" name="provider" value="' . self::e($name) . '" class="shop-paybtn">' . self::e(self::methodName($name)) . '</button>',
			};
			$cols .= '<div class="shop-pay__col">' . $button . '</div>';
		}
		// one row, all buttons the same width
		return '<div class="shop-pay" style="--shop-pay-n: ' . max(1, count($names)) . ';">' . $cols . '</div>';
	}

	/**
	 * The payment methods we accept, as marks that are not buttons (for visitors who are not logged in, and as a
	 * reminder under the packs). On the light page: the PayPal logo in black.
	 * @param array<string, object>|null $providers null = the methods of the launch (PayPal and card)
	 */
	public static function payMarks(?array $providers, string $label = 'Payment Methods'): string
	{
		$names = $providers === null ? ['paypal', 'stripe'] : self::methodOrder($providers);
		if ($names === []) {
			return '';
		}
		$html = '<div class="shop-marks"><span class="shop-marks__label">' . self::e($label) . ':</span>';
		foreach ($names as $name) {
			$html .= '<span class="shop-mark">' . match ($name) {
				'paypal' => '<img class="shop-mark__paypal" src="' . self::PAYMENT_MARKS . 'paypal-logo-black.png" width="60" height="20" alt="PayPal"/>',
				'stripe' => '<span class="shop-mark__chip">' . self::CARD_ICON . 'Card</span>' . self::googlePayMark('shop-mark__gpay'),
				default => '<span class="shop-mark__chip">' . self::e(self::methodName($name)) . '</span>',
			} . '</span>';
		}
		return $html . '</div>';
	}

	/** Provider names in button order: PayPal first (equal or better placement), then card, then the rest. */
	private static function methodOrder(array $providers): array
	{
		$names = array_keys($providers);
		$order = ['paypal' => 0, 'stripe' => 1, 'nowpayments' => 2];
		usort($names, static fn($a, $b) => ($order[$a] ?? 9) <=> ($order[$b] ?? 9) ?: strcmp((string)$a, (string)$b));
		return $names;
	}

	/**
	 * An exact number as a whole number and a fraction: 850 * 30 / 90 -> "283⅓", 40 * 100 / 750 -> "5⅓".
	 */
	public static function fraction(int $numerator, int $denominator): string
	{
		if ($denominator <= 0) {
			return '-';
		}
		$whole = intdiv($numerator, $denominator);
		$rest = $numerator % $denominator;
		if ($rest === 0) {
			return number_format($whole);
		}
		$gcd = static function (int $a, int $b) use (&$gcd): int {
			return $b === 0 ? $a : $gcd($b, $a % $b);
		};
		$g = $gcd($rest, $denominator);
		[$n, $d] = [intdiv($rest, $g), intdiv($denominator, $g)];
		$glyphs = ['1/2' => '½', '1/3' => '⅓', '2/3' => '⅔', '1/4' => '¼', '3/4' => '¾', '1/5' => '⅕', '2/5' => '⅖', '3/5' => '⅗', '4/5' => '⅘',
			'1/6' => '⅙', '5/6' => '⅚', '1/8' => '⅛', '3/8' => '⅜', '5/8' => '⅝', '7/8' => '⅞'];
		$part = $glyphs["{$n}/{$d}"] ?? " {$n}/{$d}";
		return ($whole > 0 ? number_format($whole) : ($part[0] === ' ' ? '0' : '')) . $part;
	}

	/** A date (and time) in US Eastern, the server's zone, day first: "Saturday, 12 December 2026, 00:00 US Eastern". */
	public static function eastern(int $time, string $format = 'l, j F Y, H:i', bool $zone = true): string
	{
		return (new \DateTimeImmutable('@' . $time))->setTimezone(new \DateTimeZone(self::ZONE))->format($format) . ($zone ? ' US Eastern' : '');
	}

	/**
	 * Time left in plain words, rounded down like a countdown: "70 days and 13 hours", "5 hours and 2 minutes".
	 * (A countdown elsewhere on the page shows the same days.)
	 */
	public static function timeLeft(int $seconds): string
	{
		$seconds = max(0, $seconds);
		$unit = static fn(int $n, string $one): string => $n . ' ' . $one . ($n === 1 ? '' : 's');
		[$d, $h, $m] = [intdiv($seconds, 86400), intdiv($seconds % 86400, 3600), intdiv($seconds % 3600, 60)];
		if ($d > 0) {
			return $unit($d, 'day') . ($h > 0 ? ' and ' . $unit($h, 'hour') : '');
		}
		if ($h > 0) {
			return $unit($h, 'hour') . ($m > 0 ? ' and ' . $unit($m, 'minute') : '');
		}
		return $unit(max(1, $m), 'minute');
	}

	/** A <time> that the page script also shows in the visitor's own time zone. */
	public static function localTime(int $time, string $text): string
	{
		return '<time class="shop-local" datetime="' . gmdate('Y-m-d\TH:i:s\Z', $time) . '">' . self::e($text) . '</time>';
	}

	/** Adds "(your time: ...)" after each shop-local time when the visitor is not in US Eastern. */
	public static function localTimeScript(): string
	{
		return <<<'HTML'
<script>
(function () {
	if (!window.Intl || !Intl.DateTimeFormat) { return; }
	var zone = Intl.DateTimeFormat().resolvedOptions().timeZone || '';
	if (zone === 'America/New_York') { return; }
	var fmt = new Intl.DateTimeFormat(undefined, { weekday: 'short', day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit' });
	document.querySelectorAll('time.shop-local[datetime]').forEach(function (el) {
		var note = document.createElement('span');
		note.className = 'shop-local__yours';
		note.textContent = ' (your time: ' + fmt.format(new Date(el.getAttribute('datetime'))) + ')';
		el.parentNode.insertBefore(note, el.nextSibling);
	});
})();
</script>
HTML;
	}

	/** The shop pages' stylesheet (once per page). */
	public static function styles(): string
	{
		return '<style>' . self::CSS . '</style>';
	}

	private const CSS = <<<'CSS'
/* LunarisOT shop pages (plugins/lunaris-payments/lib/Ui.php) */
.shop { color: var(--lx-ink, #2b2115); font-family: var(--lx-text, Verdana, Arial, sans-serif); }
.shop .InnerTableContainer { box-sizing: border-box; padding: 10px 12px; color: var(--lx-ink, #2b2115); font-size: 13px; line-height: 1.5; }
.shop p { margin: 0 0 8px; }
.shop .shop-lead { margin: 0 0 12px; font-size: 14px; line-height: 1.55; }
.shop .shop-muted { color: var(--lx-ink-soft, #5c4a33); font-size: 12.5px; }
.shop .shop-center { text-align: center; }
.shop .shop-nowrap { white-space: nowrap; }
.shop .shop-anchor { scroll-margin-top: 70px; }
.shop .shop-coin { display: inline-block; vertical-align: middle; image-rendering: pixelated; }
.shop .shop-lunari { display: inline-flex; align-items: center; gap: 4px; white-space: nowrap; }
.shop .shop-notice { margin: 0 0 10px; padding: 8px 10px; border: 1px solid rgba(35, 64, 143, .3); border-left: 4px solid var(--lx-link, #23408f); border-radius: var(--lx-radius, 6px); background: #e9ecf5; color: var(--lx-ink, #2b2115); font-size: 12px; line-height: 1.5; }
.shop .shop-notice--error { border-color: rgba(179, 38, 30, .35); border-left-color: var(--lx-bad, #b3261e); background: #f7e1dd; }
.shop .shop-important { margin: 10px 0 0; }
.shop .shop-check { margin: 0 0 10px; }
.shop .shop-check li { line-height: 1.45; }
.shop .shop-jump { margin: 2px 0 0; }
.shop .shop-jump a, .Content .shop .shop-jump a { min-width: 0; max-width: 100%; box-sizing: border-box; white-space: normal; }

/* facts */
.shop .shop-facts { display: grid; grid-template-columns: repeat(auto-fit, minmax(min(190px, 100%), 1fr)); gap: 8px; margin: 0 0 12px; }
.shop .shop-fact { align-items: center; padding: 8px 10px; }
.shop .shop-fact__pic, .shop .shop-perk__pic { display: flex; flex: none; align-items: center; justify-content: center; width: 40px; }
.shop .shop-perk__pic { width: 64px; height: 64px; }
.shop .shop-perk__pair { display: flex; flex-direction: row; align-items: center; justify-content: center; width: 64px; height: 64px; } /* the two potions side by side (they stood corner to corner) */
.shop .shop-perk__pair img { width: 30px; height: 30px; }
.shop .shop-fact__title { display: block; font-size: 13.5px; line-height: 1.35; }
.shop .shop-fact__line { display: block; color: var(--lx-ink-soft, #5c4a33); font-size: 12.5px; line-height: 1.4; }

/* steps */
.shop .shop-steps { margin: 0 0 10px; }
.shop .shop-steps .lx-step { display: flex; flex-direction: column; align-items: center; }
.shop .shop-step__title { display: block; margin: 2px 0; font-size: 14px; }
.shop .shop-step__line { display: block; color: var(--lx-ink-soft, #5c4a33); font-size: 12.5px; line-height: 1.45; }
.shop .shop-step__button { display: block; margin-top: auto; padding-top: 8px; }

/* Founder packs */
.shop .shop-packs { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 12px; align-items: stretch; margin: 6px 0 10px; }
.shop .shop-pack { position: relative; display: flex; flex-direction: column; min-width: 0; box-sizing: border-box; padding: 14px 10px 10px; border: 1px solid rgba(43, 33, 21, .22); border-radius: var(--lx-radius, 6px); background: var(--lx-paper-3, #e7d6b8); box-shadow: inset 0 1px 0 rgba(255, 255, 255, .45); }
.shop .shop-pack.shop-pack--best { border: 2px solid var(--lx-gold, #d9b45a); background: linear-gradient(180deg, #f8ebc9, var(--lx-paper-3, #e7d6b8) 55%); box-shadow: 0 0 0 1px var(--lx-gold-dark, #a8822e), 0 6px 16px rgba(168, 130, 46, .28); }
.shop .shop-pack__ribbon { position: absolute; top: -11px; left: 50%; transform: translateX(-50%); }
.shop .shop-pack__head { margin-bottom: 6px; text-align: center; }
.shop .shop-moon { display: block; margin: 0 auto 2px; image-rendering: pixelated; }
.shop .shop-pack__name { margin: 0; color: var(--lx-ink, #2b2115); font-family: var(--lx-title, Georgia, serif); font-size: 21px; font-weight: normal; letter-spacing: .4px; line-height: 1.3; }
.shop .shop-pack__price { margin: 2px 0 0; color: var(--lx-ink, #2b2115); font-size: 22px; font-weight: bold; line-height: 1.2; }
.shop .shop-rewards { flex: 1 1 auto; margin: 0 0 10px; padding: 0; list-style: none; }
.shop .shop-rewards li { display: flex; align-items: center; gap: 8px; min-height: 40px; padding: 3px 0; border-top: 1px dashed rgba(43, 33, 21, .2); }
.shop .shop-rewards li:first-child { border-top: 0; }
.shop .shop-reward__pics { display: flex; flex: none; align-items: flex-end; justify-content: center; gap: 0; min-width: 64px; }
.shop .shop-reward__pics .shop-coin, .shop .shop-reward__pics .shop-reward__sprite { margin: 0 16px; }
.shop .shop-reward__img { display: block; max-width: none; image-rendering: pixelated; }
.shop .shop-reward__name { display: block; min-width: 0; font-size: 13px; font-weight: bold; line-height: 1.35; }
.shop .shop-reward__name::first-letter { text-transform: uppercase; }
.shop .shop-pack__buy { margin-top: auto; }
.shop .shop-pack__state { margin: 0; padding: 8px; border-radius: 4px; background: rgba(255, 255, 255, .35); font-size: 13px; text-align: center; }
.shop .shop-pack__state .lx-badge { margin-right: 4px; }
.shop .shop-packs-foot { margin: 4px 0 0; }

/* payment buttons: same size, side by side, PayPal first */
.shop .shop-pay { display: grid; grid-template-columns: repeat(var(--shop-pay-n, 2), minmax(0, 1fr)); gap: 6px; align-items: start; }
.shop .shop-pay__col { display: flex; flex-direction: column; align-items: stretch; min-width: 0; }
.shop .shop-paybtn { display: flex; align-items: center; justify-content: center; gap: 5px; box-sizing: border-box; width: 100%; min-width: 0; height: 42px; margin: 0; padding: 0 4px; border: 1px solid var(--lx-silver-dark, #8d98c4); border-radius: 4px; background: linear-gradient(180deg, var(--lx-indigo-2, #2e3a6b), var(--lx-indigo, #1b2340)); box-shadow: inset 0 1px 0 rgba(255, 255, 255, .12), 0 1px 2px rgba(0, 0, 0, .35); color: #fff; font: bold 13px/1 var(--lx-text, Verdana, Arial, sans-serif); cursor: pointer; -webkit-appearance: none; appearance: none; }
.shop .shop-paybtn:hover { background: linear-gradient(180deg, #3b4a86, var(--lx-indigo-2, #2e3a6b)); }
.shop .shop-paybtn:focus-visible { outline: 2px solid var(--lx-gold, #d9b45a); outline-offset: 2px; }
.shop .shop-paybtn img { display: block; width: auto; height: 20px; }
.shop .shop-cardicon { flex: none; }
.shop .shop-gpay { display: block; width: auto; height: 38px; margin: 2px auto 0; }
.shop .shop-marks { display: flex; flex-wrap: wrap; align-items: center; gap: 6px 10px; margin: 8px 0 0; font-size: 13px; }
.shop .shop-marks__label { font-weight: bold; }
.shop .shop-mark { display: inline-flex; flex: none; align-items: center; justify-content: center; gap: 6px; height: 32px; min-width: 76px; box-sizing: border-box; padding: 0 10px; border: 1px solid rgba(43, 33, 21, .25); border-radius: 6px; background: #fffaf0; } /* every payment mark in the same chip */
.shop .shop-mark__paypal { display: block; width: auto; height: 18px; }
.shop .shop-mark__gpay { display: block; width: auto; height: 30px; margin: 0 -8px; }
.shop .shop-mark__chip { display: inline-flex; align-items: center; gap: 6px; font-weight: bold; }

/* VIP */
.shop .shop-perks { display: grid; grid-template-columns: repeat(auto-fit, minmax(min(210px, 100%), 1fr)); gap: 8px; margin: 0 0 12px; }
.shop .shop-perk { align-items: center; padding: 8px 10px; }
.shop .shop-perk__title { display: block; font-size: 14px; line-height: 1.3; }
.shop .shop-perk__line { display: block; color: var(--lx-ink-soft, #5c4a33); font-size: 12.5px; line-height: 1.45; }
.shop .shop-looks { display: grid; grid-template-columns: repeat(auto-fit, minmax(min(128px, 100%), 1fr)); gap: 8px; margin: 0 0 8px; }
.shop .shop-look { display: flex; flex-direction: column; align-items: center; gap: 4px; min-width: 0; padding: 8px; text-align: center; }
.shop .shop-look__pics { display: flex; align-items: flex-end; justify-content: center; gap: 2px; min-height: 64px; }
.shop .shop-look b { font-size: 13px; line-height: 1.3; }
.shop .shop-look span { color: var(--lx-ink-soft, #5c4a33); font-size: 12px; }
.shop .shop-prices { display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 10px; margin: 6px 0 10px; }
.shop .shop-price { position: relative; display: flex; flex-direction: column; align-items: center; min-width: 0; box-sizing: border-box; padding: 12px 8px 10px; border: 1px solid rgba(43, 33, 21, .22); border-radius: var(--lx-radius, 6px); background: var(--lx-paper-3, #e7d6b8); text-align: center; }
.shop .shop-price.shop-price--best { border: 2px solid var(--lx-gold, #d9b45a); background: linear-gradient(180deg, #f8ebc9, var(--lx-paper-3, #e7d6b8) 60%); }
.shop .shop-price__days { margin: 2px 0 0; font-family: var(--lx-title, Georgia, serif); font-size: 19px; letter-spacing: .4px; line-height: 1.3; }
.shop .shop-price__cost { display: flex; align-items: center; justify-content: center; gap: 5px; margin: 4px 0 0; font-size: 17px; font-weight: bold; }
.shop .shop-price__per { color: var(--lx-ink-soft, #5c4a33); font-size: 12px; }
.shop .shop-price__save { min-height: 22px; margin: 4px 0 0; }
.shop .shop-price__buy { width: 100%; margin-top: auto; padding-top: 8px; }
.shop .shop-price__buy form { margin: 0; }
.shop .shop-status { display: flex; flex-wrap: wrap; align-items: center; gap: 4px 14px; margin: 0 0 6px; padding: 8px 10px; border-radius: var(--lx-radius, 6px); background: var(--lx-paper-2, #d4c0a1); font-size: 13px; }
.shop .shop-price__points { color: var(--lx-gold-dark, #a8822e); font-size: 12px; font-weight: bold; }

/* VIP & Loyalty (D78): the two paths, the ladder, the account's own loyalty */
.shop .shop-paths { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 10px; margin: 0 0 10px; }
.shop .shop-path { display: flex; flex-direction: column; align-items: center; gap: 4px; text-align: center; }
.shop .shop-path__title { font-family: var(--lx-title, Georgia, serif); font-size: 21px; font-weight: normal; letter-spacing: .4px; line-height: 1.3; }
.shop .shop-path__line { color: var(--lx-ink-soft, #5c4a33); font-size: 13px; line-height: 1.5; }
.shop .shop-path__buttons { display: flex; flex-wrap: wrap; justify-content: center; gap: 6px; margin-top: auto; padding-top: 8px; }
.shop .shop-h3 { margin: 14px 0 6px; font-family: var(--lx-title, Georgia, serif); font-size: 17px; font-weight: normal; letter-spacing: .3px; }
.shop .shop-ladder { margin: 0 0 6px; }
.shop .shop-ladder .shop-num { text-align: right; font-variant-numeric: tabular-nums; }
.shop .shop-ladder tr.shop-ladder__mine td { background: #f8ebc9; }
.shop .shop-mine { margin: 0 0 10px; }
.shop .shop-mine__next { margin: 0 0 4px; }
.shop .shop-progress { height: 12px; margin: 6px 0 2px; overflow: hidden; border: 1px solid rgba(168, 130, 46, .55); border-radius: 999px; background: var(--lx-paper-4, #f1e0c6); }
.shop .shop-progress > span { display: block; width: var(--shop-progress, 0%); height: 100%; background: linear-gradient(90deg, var(--lx-gold-dark, #a8822e), var(--lx-gold, #d9b45a)); }
.shop .shop-progress__label { margin: 0; }

/* Buy Lunari */
.shop .shop-pkgs { display: grid; grid-template-columns: repeat(5, minmax(0, 1fr)); gap: 8px; margin: 6px 0 12px; }
.shop .shop-pkg { position: relative; display: block; min-width: 0; margin: 0; cursor: pointer; }
.shop .shop-pkg__radio { position: absolute; top: 10px; left: 8px; width: 16px; height: 16px; margin: 0; accent-color: var(--lx-gold-dark, #a8822e); }
.shop .shop-pkg__body { display: flex; flex-direction: column; align-items: center; gap: 2px; height: 100%; box-sizing: border-box; padding: 12px 6px 10px; border: 1px solid rgba(43, 33, 21, .22); border-radius: var(--lx-radius, 6px); background: var(--lx-paper-3, #e7d6b8); text-align: center; }
.shop .shop-pkg__radio:checked + .shop-pkg__body { border: 2px solid var(--lx-gold-dark, #a8822e); background: #f8ebc9; box-shadow: 0 0 0 2px rgba(217, 180, 90, .45); }
.shop .shop-pkg__radio:focus-visible + .shop-pkg__body { outline: 2px solid var(--lx-link, #23408f); outline-offset: 2px; }
.shop .shop-pkg__total { font-size: 15px; line-height: 1.3; }
.shop .shop-pkg__split { color: var(--lx-ink-soft, #5c4a33); font-size: 12px; line-height: 1.35; }
.shop .shop-pkg__price { margin-top: 4px; font-size: 16px; }
.shop .shop-pkg .lx-badge { margin-top: 4px; }
.shop .shop-paybox { padding: 10px; border-radius: var(--lx-radius, 6px); background: var(--lx-paper-2, #d4c0a1); }
.shop .shop-paybox__label { margin: 0 0 6px; font-weight: bold; }
.shop .shop-paybox .shop-pay { max-width: 420px; }

/* questions */
.shop .shop-faq { display: grid; gap: 6px; margin: 10px 0 0; }
.shop .shop-faq details { border: 1px solid rgba(43, 33, 21, .2); border-radius: var(--lx-radius, 6px); background: var(--lx-paper-3, #e7d6b8); }
.shop .shop-faq summary { display: flex; align-items: center; gap: 8px; padding: 8px 10px; font-weight: bold; list-style: none; cursor: pointer; }
.shop .shop-faq summary::-webkit-details-marker { display: none; }
.shop .shop-faq summary::after { content: '+'; margin-left: auto; color: var(--lx-gold-dark, #a8822e); font-size: 15px; }
.shop .shop-faq details[open] summary::after { content: '\2212'; }
.shop .shop-faq details > div { padding: 0 10px 10px; line-height: 1.5; }

@media (max-width: 760px) {
	.shop .shop-packs { grid-template-columns: minmax(0, 1fr); gap: 16px; }
	.shop .shop-prices { grid-template-columns: repeat(2, minmax(0, 1fr)); }
	.shop .shop-pkgs { grid-template-columns: repeat(2, minmax(0, 1fr)); }
}
@media (max-width: 600px) {
	/* phones: the two paths one above the other */
	.shop .shop-paths { grid-template-columns: minmax(0, 1fr); }
	/* phones: the loyalty ladder's rows as small cards (the title and its bonus, then the points and the two times) */
	.shop .shop-ladder thead { display: none; }
	.shop .shop-ladder, .shop .shop-ladder tbody { display: block; }
	.shop .shop-ladder tr { display: flex; flex-wrap: wrap; align-items: baseline; gap: 0 12px; margin: 0 0 6px; padding: 6px 10px; border: 1px solid rgba(43, 33, 21, .2); border-radius: var(--lx-radius, 6px); background: var(--lx-paper-4, #f1e0c6); }
	.shop .shop-ladder tr.shop-ladder__mine { background: #f8ebc9; }
	.Content .BoxContent .shop .shop-ladder td, .shop .shop-ladder td { display: block; padding: 0; border: 0; background: none; font-size: 12.5px; text-align: left; }
	.Content .BoxContent .shop .shop-ladder td:first-child, .shop .shop-ladder td:first-child { flex: 1 1 calc(100% - 70px); font-size: 14px; }
	.Content .BoxContent .shop .shop-ladder td.shop-ladder__bonus, .shop .shop-ladder td.shop-ladder__bonus { order: 1; font-size: 14px; font-weight: bold; }
	.shop .shop-ladder td[data-label] { order: 2; }
	.shop .shop-ladder td[data-label]::before { content: attr(data-label) ": "; color: var(--lx-ink-soft, #5c4a33); }
	/* phones: each step one compact row (number, picture, words, button) */
	.shop .shop-steps .lx-step { display: grid; grid-template-columns: 28px 34px minmax(0, 1fr); grid-template-areas: "num pic title" "num pic line" "num pic button"; column-gap: 8px; align-items: center; padding: 8px 10px; text-align: left; }
	.shop .shop-steps .lx-step::before { grid-area: num; justify-self: center; margin: 0; text-align: center; }
	.shop .shop-steps .lx-step > img { grid-area: pic; margin: 0; }
	.shop .shop-step__title { grid-area: title; margin: 0; }
	.shop .shop-step__line { grid-area: line; }
	.shop .shop-step__button { grid-area: button; justify-self: start; padding-top: 6px; }
	/* "1,600 Lunari" stays on one line next to its coin in the two-column price cards */
	.shop .shop-price__cost { font-size: 15px; white-space: nowrap; }
}

/* the theme's components when its stylesheet is missing (zero specificity: lunaris.css always wins) */
:where(.shop) :where(.lx-btn) { display: inline-flex; align-items: center; justify-content: center; gap: 6px; box-sizing: border-box; min-height: 34px; padding: 6px 14px; border: 1px solid #8d98c4; border-radius: 4px; background: linear-gradient(180deg, #2e3a6b, #1b2340); color: #f3eedb; font: bold 12px/1.2 Verdana, Arial, sans-serif; text-decoration: none; white-space: nowrap; cursor: pointer; }
:where(.shop) :where(.lx-btn--gold) { border-color: #7a5d1c; background: linear-gradient(180deg, #f0d68a, #d9b45a 45%, #a8822e); color: #2b2115; }
:where(.shop) :where(.lx-btn--block) { display: flex; width: 100%; }
:where(.shop) :where(.lx-card) { box-sizing: border-box; min-width: 0; padding: 12px; border: 1px solid rgba(43, 33, 21, .2); border-radius: 6px; background: #e7d6b8; }
:where(.shop) :where(.lx-card--icon) { display: flex; align-items: flex-start; gap: 10px; }
:where(.shop) :where(.lx-badge) { display: inline-block; padding: 1px 8px; border-radius: 999px; background: #1b2340; color: #c9d3e3; font: bold 11px/1.6 Verdana, Arial, sans-serif; white-space: nowrap; }
:where(.shop) :where(.lx-badge--gold) { background: #d9b45a; color: #2b2115; }
:where(.shop) :where(.lx-badge--good) { background: #2e7d32; color: #fff; }
:where(.shop) :where(.lx-note) { position: relative; margin: 0 0 12px; padding: 10px 12px 10px 46px; border: 1px solid rgba(168, 130, 46, .55); border-left: 4px solid #d9b45a; border-radius: 6px; background: #f8ebc9; }
:where(.shop) :where(.lx-note)::before { content: '!'; position: absolute; left: 12px; top: 9px; width: 24px; height: 24px; border-radius: 50%; background: #d9b45a; font: bold 15px/24px Verdana, Arial, sans-serif; text-align: center; }
:where(.shop) :where(.lx-check) { margin: 0 0 10px; padding: 0; list-style: none; }
:where(.shop) :where(.lx-check li) { position: relative; margin: 3px 0; padding-left: 20px; }
:where(.shop) :where(.lx-check li)::before { content: '\2713'; position: absolute; left: 2px; color: #2e7d32; font-weight: bold; }
:where(.shop) :where(.lx-steps) { display: grid; grid-template-columns: repeat(auto-fit, minmax(min(160px, 100%), 1fr)); gap: 10px; padding: 0; list-style: none; counter-reset: lx-step; }
:where(.shop) :where(.lx-step) { position: relative; box-sizing: border-box; padding: 12px 10px; border: 1px solid rgba(43, 33, 21, .2); border-radius: 6px; background: #e7d6b8; text-align: center; counter-increment: lx-step; }
:where(.shop) :where(.lx-step)::before { content: counter(lx-step); display: block; width: 26px; height: 26px; margin: 0 auto 6px; border-radius: 50%; background: #1b2340; color: #f3eedb; font: bold 13px/26px Verdana, Arial, sans-serif; }
:where(.shop) :where(.lx-sprite) { display: inline-block; flex: none; width: 32px; height: 32px; object-fit: contain; image-rendering: pixelated; vertical-align: middle; }
:where(.shop) :where(.lx-sprite--lg) { width: 64px; height: 64px; }
:where(.shop) :where(.lx-jump) { display: flex; flex-wrap: wrap; gap: 6px; padding: 8px; border-radius: 6px; background: #d4c0a1; }
:where(.shop) :where(.lx-jump a) { display: inline-flex; align-items: center; min-height: 30px; padding: 3px 10px; border-radius: 999px; background: #f1e0c6; font-size: 12px; text-decoration: none; }
CSS;
}
