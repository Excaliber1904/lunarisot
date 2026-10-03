<?php
/**
 * The FAQ (website chat 2, Part 2): MyAAC's FAQ entries (myaac_faq, edited on /faq by an admin), shown on /faq and inside
 * the Support page (templates/tibiacom/faq.html.twig). Our entries come from setup/faq-entries.php (added once each by
 * the bootstrap). An answer is plain text with a few marks:
 *   <b> <strong> <i> <u> <code> <br> <p>, links to our own pages (<a href="/refunds">...</a> or this site's address);
 *   {contact}  the support e-mail (lib/Contact.php: a link, or the D-W14 fallback);
 *   {discord}  a link to our Discord; [discord]...[/discord] only while the invite is set, [nodiscord]...[/nodiscord]
 *              only while it is not;
 *   {launch}   the launch moment (config.ini launch_utc) in US Eastern and UTC, with the reader's own time after it.
 *              An entry with {launch} is shown until the launch only (it answers "When do you open?").
 * Everything else is shown as typed (never as HTML).
 */

namespace LunarisSite;

defined('MYAAC') or die('Direct access not allowed!');

final class Faq
{
	/** The launch moment (the template's config.ini launch_utc; the status bar and the landing count to it). */
	public static function launchAt(): int
	{
		return (int)strtotime((string)(config('launch_utc') ?? '')) ?: (int)strtotime('2026-12-12T05:00:00Z');
	}

	/** The entries players see: not hidden, in their order; the {launch} entry only before the launch. */
	public static function entries(): array
	{
		$rows = \MyAAC\Models\FAQ::select('id', 'question', 'answer')->where('hide', '!=', 1)->orderBy('ordering')->get()->toArray();
		$now = function_exists('tibiaot_now') ? tibiaot_now() : time();
		return array_values(array_filter($rows, static fn($r) => !str_contains((string)$r['answer'], '{launch}') || $now < self::launchAt()));
	}

	/** One answer as HTML (see the class comment). */
	public static function answer(string $text): string
	{
		$text = str_replace(["\r\n", "\r", '&nbsp;'], ["\n", "\n", ' '], $text);
		$html = htmlspecialchars($text, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
		$html = preg_replace('#&lt;(/?)(b|strong|i|u|code|p)&gt;#i', '<$1$2>', $html);
		$html = preg_replace('#&lt;br\s*/?&gt;#i', '<br/>', $html);
		$html = preg_replace_callback('#&lt;a href=&quot;([^&\s]+)&quot;&gt;(.*?)&lt;/a&gt;#is', static function (array $m): string {
			$url = html_entity_decode($m[1], ENT_QUOTES, 'UTF-8');
			if (!preg_match('#^/(?![/\\\\])#', $url) && !(defined('BASE_URL') && str_starts_with($url, BASE_URL))) {
				return $m[0];
			}
			return '<a href="' . Site::e($url) . '">' . $m[2] . '</a>';
		}, $html);
		$discord = Contact::discord();
		$html = preg_replace('#\[discord\](.*?)\[/discord\]#s', $discord !== '' ? '$1' : '', $html);
		$html = preg_replace('#\[nodiscord\](.*?)\[/nodiscord\]#s', $discord === '' ? '$1' : '', $html);
		return strtr($html, [
			'{contact}' => Contact::emailHtml(),
			'{discord}' => $discord !== '' ? '<a href="' . Site::e($discord) . '" target="_blank" rel="noopener">Discord</a>' : 'Discord',
			'{launch}' => self::launch(),
			"\n" => '<br/>',
		]);
	}

	/** "Saturday, 12 December 2026, 00:00 US Eastern (05:00 UTC)" and a place for the reader's own time. */
	public static function launch(): string
	{
		$at = new \DateTimeImmutable('@' . self::launchAt());
		$east = $at->setTimezone(new \DateTimeZone('America/New_York'));
		return Site::e($east->format('l, j F Y, H:i') . ' US Eastern (' . $at->format('H:i') . ' UTC)')
			. '<span class="lx-localtime" data-utc="' . Site::e($at->format('c')) . '"></span>';
	}
}
