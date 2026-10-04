<?php
/**
 * How players reach us, each input read from its one place (deploy/OWNER-INPUTS.md; D-W14, D-W15):
 * - the support e-mail: config.lua `ownerEmail` (deploy/config-settings.lua; apply-config.ps1 on this PC, install.sh
 *   on the VPS). The game and the server lists read the same value.
 * - the Discord invite: the template's config.ini `social_discord` (a never-expiring invite, deploy/DISCORD.md Step 9).
 * - the reply-time promise, the support days and the team's languages: Admin > Settings > LunarisOT Support
 *   (plugins/lunaris-site/settings.php).
 * While the e-mail is empty every page says FALLBACK in its place, never a mailto: link (owner, D-W14). Discord and its
 * channels (#help, #bug-reports, a private ticket in #open-a-ticket) are named only while the invite is set.
 * Twig (hooks/twig.php): lunaris_email(), lunaris_contact(), lunaris_discord(). Checked with the inputs empty and filled
 * in (in memory only) by deploy/tests/p5_contact_info.php.
 */

namespace LunarisSite;

defined('MYAAC') or die('Direct access not allowed!');

final class Contact
{
	/** D-W14 (owner, 2026-10-03): in a sentence, in place of the address until it is set */
	public const FALLBACK = 'our support e-mail (coming before the launch)';
	/** ... and where the address would stand on its own (the Support page's channel list) */
	public const PENDING = 'Coming before the launch.';
	/** only a real Discord invite counts, as on the status bar, the home page and the social box */
	public const INVITE_PATTERN = '~^https://(discord\.gg|(www\.)?discord\.com/invite)/[A-Za-z0-9-]{2,64}/?$~';
	/** the settings' key (plugins/lunaris-site/settings.php) */
	public const SETTINGS = 'lunaris_support';

	/** The support e-mail (config.lua ownerEmail), or '' while it is empty or not an e-mail address. */
	public static function email(): string
	{
		$email = trim((string)(config('lua')['ownerEmail'] ?? ''));
		return filter_var($email, FILTER_VALIDATE_EMAIL) ? $email : '';
	}

	/** The e-mail as a mailto: link, or FALLBACK while it is not set. */
	public static function emailHtml(): string
	{
		$email = self::email();
		return $email !== '' ? '<a href="mailto:' . Site::e($email) . '">' . Site::e($email) . '</a>' : Site::e(self::FALLBACK);
	}

	/** The Discord invite (config.ini social_discord), or '' while it is empty or not an invite. */
	public static function discord(): string
	{
		$url = trim((string)(config('social_discord') ?? ''));
		return preg_match(self::INVITE_PATTERN, $url) ? $url : '';
	}

	/** One of our support settings, its default from settings.php while it is not saved in Admin. */
	private static function setting(string $key, string $default): string
	{
		try {
			$value = setting(self::SETTINGS . '.' . $key);
		} catch (\Throwable) {
			$value = null;
		}
		return is_scalar($value) ? trim((string)$value) : $default;
	}

	/** The reply-time promise in hours (0 = no promise; D-W15: 24). */
	public static function replyHours(): int
	{
		return max(0, min(168, (int)self::setting('reply_hours', '24')));
	}

	/**
	 * "We answer every e-mail and ticket within 24 hours.", with $days "We answer every e-mail and ticket within 24
	 * hours, every day." (one sentence: wording review W-39), or '' without a promise.
	 */
	public static function replyLine(string $days = ''): string
	{
		$hours = self::replyHours();
		if ($hours === 0) {
			return '';
		}
		$span = $hours % 24 === 0 && $hours > 24 ? ($hours / 24) . ' days' : $hours . ($hours === 1 ? ' hour' : ' hours');
		return 'We answer every e-mail and ticket within ' . $span . ($days !== '' ? ', ' . $days : '') . '.';
	}

	/** When we answer (D-W15: "every day", no set hours). */
	public static function days(): string
	{
		$days = self::setting('support_days', 'every day');
		return $days !== '' ? $days : 'every day';
	}

	/**
	 * The team's languages (Admin > Settings > LunarisOT Support, one line per character: "Name = English, Spanish"),
	 * keyed by the lower-case character name.
	 */
	public static function languages(): array
	{
		$list = [];
		foreach (preg_split('/\R/', self::setting('team_languages', '')) ?: [] as $line) {
			if (!str_contains($line, '=')) {
				continue;
			}
			[$name, $languages] = array_map('trim', explode('=', $line, 2));
			$languages = array_values(array_filter(array_map(static fn($l) => tibiaot_title(trim($l)), explode(',', $languages)), static fn($l) => $l !== ''));
			if ($name !== '' && $languages) {
				$list[mb_strtolower($name)] = array_slice($languages, 0, 6);
			}
		}
		return $list;
	}
}
