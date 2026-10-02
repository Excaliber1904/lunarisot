<?php
/**
 * Text that goes to Discord: valid UTF-8 without control characters, no personal data (IP addresses, e-mail
 * addresses, order numbers), Discord markdown escaped so names and news show as typed, no mention can form, and every
 * part within Discord's limits (with a margin).
 */
declare(strict_types=1);

namespace LunarisDiscord;

if (!defined('LUNARIS_DISCORD')) {
	http_response_code(404);
	exit(1);
}

final class Text
{
	public const VOCATIONS = [0 => 'no vocation', 1 => 'sorcerer', 2 => 'druid', 3 => 'paladin', 4 => 'knight', 5 => 'master sorcerer', 6 => 'elder druid', 7 => 'royal paladin', 8 => 'elite knight', 9 => 'monk', 10 => 'exalted monk'];

	// Discord: content 2,000, embed title 256, description 4,096, field name 256 / value 1,024, footer 2,048,
	// all embeds together 6,000 (docs.discord.com/developers/resources/message). We stay below with a margin.
	public const CONTENT = 1900;
	public const TITLE = 250;
	public const DESCRIPTION = 4000;
	public const FIELD_NAME = 250;
	public const FIELD_VALUE = 1000;
	public const FOOTER = 2000;
	public const EMBEDS_TOTAL = 5500;

	private const IPV4 = '/(?<![\d.])(?:25[0-5]|2[0-4]\d|1?\d?\d)(?:\.(?:25[0-5]|2[0-4]\d|1?\d?\d)){3}(?![\d.]*\d)/';
	private const EMAIL = '/[A-Za-z0-9._%+-]+@([A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+)/';
	private const ORDER = '/\bLN-[A-Za-z0-9]{4,}(?:-[A-Za-z0-9]+)*/i';

	/** The site's own domain: e-mail addresses there (support@...) may be shown, every other one is hidden. */
	public static string $siteHost = '';

	/** Valid UTF-8, no control or direction-changing characters (newlines kept), tabs as spaces, trimmed. */
	public static function clean(string $text): string
	{
		$text = mb_convert_encoding($text, 'UTF-8', 'UTF-8');
		$text = str_replace(["\r\n", "\r", "\t"], ["\n", "\n", ' '], $text);
		$text = preg_replace('/[\x{0000}-\x{0009}\x{000B}-\x{001F}\x{007F}-\x{009F}\x{200B}-\x{200F}\x{202A}-\x{202E}\x{2060}-\x{2069}\x{FEFF}]/u', '', $text) ?? '';
		return trim($text);
	}

	/** Plain text from news HTML: tags out, entities decoded, paragraphs kept as line breaks, spaces collapsed. */
	public static function plain(string $html): string
	{
		$html = preg_replace('#<(script|style)\b[^>]*>.*?</\1\s*>#is', ' ', $html) ?? '';
		$html = preg_replace('#<br\s*/?>|</(p|div|li|ul|ol|h[1-6]|tr|table|blockquote)\s*>#i', "\n", $html) ?? '';
		$text = html_entity_decode(strip_tags($html), ENT_QUOTES | ENT_HTML5, 'UTF-8');
		$text = self::clean(str_replace("\u{00A0}", ' ', $text));
		$text = preg_replace('/ {2,}/', ' ', $text) ?? '';
		$text = preg_replace('/ *\n */', "\n", $text) ?? '';
		$text = preg_replace("/\n{3,}/", "\n\n", $text) ?? '';
		return trim($text);
	}

	/** At most $max characters: cut after a whole word when one is near, with "…" when cut. */
	public static function cut(string $text, int $max): string
	{
		if (mb_strlen($text) <= $max) {
			return $text;
		}
		$cut = mb_substr($text, 0, max(1, $max - 1));
		$space = mb_strrpos($cut, ' ');
		if ($space !== false && $space > $max * 0.6) {
			$cut = mb_substr($cut, 0, $space);
		}
		return rtrim($cut, " \n\\.,;:-") . '…';
	}

	/** IP addresses, e-mail addresses (except the site's own) and order numbers replaced by "[hidden]". */
	public static function scrub(string $text): string
	{
		$text = preg_replace(self::IPV4, '[hidden]', $text) ?? '';
		$text = preg_replace_callback(self::EMAIL, static fn(array $m): string => self::ownDomain($m[1]) ? $m[0] : '[hidden]', $text) ?? '';
		return preg_replace(self::ORDER, '[hidden]', $text) ?? '';
	}

	/** Does the text still hold an IP address, a foreign e-mail address or an order number? (Escapes ignored.) */
	public static function leaks(string $text): bool
	{
		$probe = str_replace(["\u{200B}", '\\'], '', $text);
		return $probe !== self::scrub($probe);
	}

	private static function ownDomain(string $domain): bool
	{
		$domain = strtolower($domain);
		$site = strtolower(self::$siteHost);
		return $site !== '' && !filter_var($site, FILTER_VALIDATE_IP) && ($domain === $site || str_ends_with($domain, '.' . $site) || str_ends_with($site, '.' . $domain));
	}

	/** Shown exactly as typed: markdown characters escaped and no mention can form. */
	public static function md(string $text): string
	{
		$text = preg_replace('/([\\\\*_~`|\[\]()<>#])/', '\\\\$1', $text) ?? '';
		// a "-", "+" or "1." at the start of a line would become a list
		$text = preg_replace('/^(\s*)([-+]|\d+\.)(?=\s)/m', '$1\\\\$2', $text) ?? '';
		return self::defuse($text);
	}

	/** "@everyone", "@here" and "<@...>" can never ping or show as a mention: a zero-width space after every "@". */
	public static function defuse(string $text): string
	{
		return str_replace('@', "@\u{200B}", $text);
	}

	/** Text from the game or the website, ready for a message: cleaned, personal data hidden, cut, escaped. */
	public static function safe(string $raw, int $max = 0): string
	{
		$text = self::scrub(self::clean($raw));
		if ($max > 0) {
			$text = self::cut($text, $max);
		}
		return self::md($text);
	}

	public static function vocation(int $id): string
	{
		return self::VOCATIONS[$id] ?? 'no vocation';
	}

	public static function number(int|float $n): string
	{
		return number_format((float)$n);
	}

	/** "+1,234" / "-56" / "0" */
	public static function signed(int $n): string
	{
		return ($n > 0 ? '+' : '') . number_format($n);
	}

	/**
	 * The last safety step before a message leaves: every text part within Discord's limits (with a margin) and no
	 * personal data (a part that still holds some is replaced by "[hidden]"). Returns the payload and what it fixed.
	 * @return array{0: array, 1: list<string>}
	 */
	public static function fit(array $payload): array
	{
		$fixed = [];
		$limit = static function (string $text, int $max, string $what) use (&$fixed): string {
			if (self::leaks($text)) {
				$fixed[] = $what . ' held personal data';
				return '[hidden]';
			}
			if (mb_strlen($text) > $max) {
				$fixed[] = $what . ' cut to ' . $max;
				return self::cut($text, $max);
			}
			return $text;
		};
		if (isset($payload['content'])) {
			$payload['content'] = $limit((string)$payload['content'], self::CONTENT, 'content');
		}
		if (isset($payload['embeds'])) {
			$payload['embeds'] = array_slice(array_values($payload['embeds']), 0, 10);
			foreach ($payload['embeds'] as $i => &$embed) {
				foreach (['title' => self::TITLE, 'description' => self::DESCRIPTION] as $key => $max) {
					if (isset($embed[$key])) {
						$embed[$key] = $limit((string)$embed[$key], $max, "embed $i $key");
					}
				}
				if (isset($embed['footer']['text'])) {
					$embed['footer']['text'] = $limit((string)$embed['footer']['text'], self::FOOTER, "embed $i footer");
				}
				if (isset($embed['author']['name'])) {
					$embed['author']['name'] = $limit((string)$embed['author']['name'], self::TITLE, "embed $i author");
				}
				if (isset($embed['fields'])) {
					$embed['fields'] = array_slice(array_values($embed['fields']), 0, 25);
					foreach ($embed['fields'] as $j => &$field) {
						$field['name'] = $limit((string)($field['name'] ?? ''), self::FIELD_NAME, "embed $i field $j name");
						$field['value'] = $limit((string)($field['value'] ?? ''), self::FIELD_VALUE, "embed $i field $j value");
					}
					unset($field);
				}
			}
			unset($embed);
			// all embeds together: shorten descriptions, the last embed first
			for ($i = count($payload['embeds']) - 1; $i >= 0 && self::embedsLength($payload['embeds']) > self::EMBEDS_TOTAL; $i--) {
				$over = self::embedsLength($payload['embeds']) - self::EMBEDS_TOTAL;
				$description = (string)($payload['embeds'][$i]['description'] ?? '');
				if ($description !== '') {
					$payload['embeds'][$i]['description'] = self::cut($description, max(20, mb_strlen($description) - $over - 1));
					$fixed[] = "embed $i description shortened (all embeds over " . self::EMBEDS_TOTAL . ')';
				}
			}
		}
		return [$payload, $fixed];
	}

	/** What Discord counts towards the 6,000 characters of all embeds. */
	public static function embedsLength(array $embeds): int
	{
		$n = 0;
		foreach ($embeds as $embed) {
			$n += mb_strlen((string)($embed['title'] ?? '')) + mb_strlen((string)($embed['description'] ?? ''))
				+ mb_strlen((string)($embed['footer']['text'] ?? '')) + mb_strlen((string)($embed['author']['name'] ?? ''));
			foreach ($embed['fields'] ?? [] as $field) {
				$n += mb_strlen((string)($field['name'] ?? '')) + mb_strlen((string)($field['value'] ?? ''));
			}
		}
		return $n;
	}
}
