<?php
/**
 * Names players choose: staff-like names and vulgar names are refused (owner, 2026-10-04: "no public player can make a
 * name that starts with GM, CM, GOD or any variation of that or other staff names. Those are things only I and you
 * should be able to do"; "a properly functioning system to detect names that are vulgar ... many variations as players
 * can be creative ... not too restrictive ... mainly the most offensive or perceived offensive words").
 *
 * Where: every new character name (MyAAC's Validator::newCharacterName: the sign-up, Create Character, the live check
 * while typing, a rename, the name ideas of NameIdeas.php), a new guild's name (system/pages/guilds/create.php), guild
 * ranks and nicknames (Validator::rankName, guildNick); all through tibiaot_name_filter() in system/functions_custom.php.
 * Admin accounts skip it, as they skip MyAAC's other name rules: staff names are made by the owner and the team only.
 *
 * How: character names hold only letters and spaces (guild names also digits and "-"), so the tricks left are letters
 * that sound or look alike, digits for letters, doubled letters and a word split by a space. Each name is compared in
 * a few forms: lower case, digits read as letters (0 o, 1 i, 3 e, 4 a, 5 s, 7 t, 8 b, 9 g), a doubled letter counted
 * once ("Fuuck", "Staaff"), and once more with l read as i ("Shlt", "Admln"). For the vulgar words also: ph = f;
 * ck, c, q = k (q also = g: "Faqqot"); x = ks; y = i; v = u ("Phuk", "Fvck", "Cvnt", "Shyt").
 *  - Staff: a word that is a staff word (STAFF: "GM Bob", "Bob the Admin", "Lunaris Support", "G0d"), a word that
 *    starts with gm or cm ("Gmbob"), or a staff title with the spaces left out ("Game Master", "Community Manager").
 *  - Vulgar, by how often the word hides inside innocent ones. ANY: anywhere, even across the spaces ("Fuc King", "Pen
 *    Island"): the worst words, which innocent names almost never hold. WORD: a whole word, also with s, es, er, ers, ed
 *    or ing ("Dick" is refused, "Dickens" is not; "Cock", not "Peacock" or "Cockatrice"). START and END: a word that
 *    starts or ends with it ("Shithead", "Bullshit"). RAW_ANY and RAW_WORD are compared before the sound-alike letters
 *    (the n-word; "Kys"). ALLOWED words never count ("Scunthorpe", "Nigeria", "Shiitake").
 *    English, and the game's big communities: Portuguese, Spanish, Polish, German and Swedish.
 * deploy/tests/p5_name_rules.php checks the tricks it must catch and the innocent names it must let through.
 */

namespace LunarisSite;

defined('MYAAC') or die('Direct access not allowed!');

final class NameFilter
{
	public const STAFF_MESSAGE = 'This name looks like a staff name (GM, CM, God, Admin, Support ...). Please pick another one.';
	public const VULGAR_MESSAGE = "This name isn't allowed. Please pick another one.";

	public const STAFF = ['gm', 'gms', 'cm', 'cms', 'god', 'gods', 'godmode', 'admin', 'admins', 'adm', 'administrator',
		'administrators', 'mod', 'mods', 'moderator', 'moderators', 'staff', 'support', 'tutor', 'tutors', 'gamemaster',
		'gamemasters', 'owner', 'official', 'developer', 'developers', 'devteam', 'helpdesk', 'lunaris', 'lunarisot',
		'cipsoft'];
	public const STAFF_START = ['gm', 'cm'];
	public const STAFF_JOINED = ['gamemaster', 'communitymanager', 'customersupport', 'seniortutor', 'administrator',
		'moderator', 'lunarisot', 'lunarisstaff', 'lunaristeam', 'lunarissupport', 'cipsoft'];

	public const ANY = [
		// English: the worst (slurs, sexual violence, hate) and the strongest sexual words
		'fuck', 'cunt', 'faggot', 'whore', 'slut', 'bitch', 'biatch', 'dildo', 'porn', 'orgasm', 'penis', 'vagina', 'hitler',
		'holocaust', 'auschwitz', 'binladen', 'killyourself', 'pedophile', 'paedophile', 'molest', 'cocksuck', 'dickhead',
		'dicksuck', 'cumdump', 'wetback', 'raghead', 'towelhead', 'jigaboo',
		// Portuguese, Spanish, Polish, German
		'caralho', 'buceta', 'boceta', 'piroca', 'arrombado', 'pendejo', 'maricon', 'kurwa', 'pizda', 'pierdol', 'jebac',
		'jebany', 'skurwysyn', 'fotze', 'wichser', 'hurensohn', 'schwuchtel', 'arschloch',
	];
	// "viado" as a whole word only: read with l as i and v as u, names like "Uladdor" would start with it
	public const WORD = ['fag', 'dick', 'cock', 'cum', 'anal', 'anus', 'tits', 'titties', 'twat', 'jizz', 'schlong', 'pussy',
		'kike', 'chink', 'beaner', 'tranny', 'dyke', 'nazi', 'nazism', 'raping', 'nibba', 'puto', 'joto', 'culero', 'cojones',
		'boquete', 'fitta', 'kuk', 'viado'];
	public const START = ['shit', 'retard', 'rape', 'rapist', 'wank', 'pedo', 'niger', 'niga', 'puta', 'foda', 'chinga',
		'cabron', 'chuj', 'neger'];
	public const END = ['shit'];
	public const RAW_ANY = ['nigg', 'niqq'];
	public const RAW_WORD = ['kys', 'spic', 'spics', 'spick', 'spicks', 'gook', 'gooks'];
	public const ALLOWED = ['scunthorpe', 'penistone', 'shiitake', 'nigeria', 'nigerian', 'nigerien'];
	/** A root that is fine when this letter follows it ("Fukuda", "Fukuoka"). */
	private const NOT_BEFORE = ['fuck' => 'u'];
	private const DIGITS = ['0' => 'o', '1' => 'i', '3' => 'e', '4' => 'a', '5' => 's', '7' => 't', '8' => 'b', '9' => 'g', '@' => 'a', '$' => 's'];
	private const ENDINGS = '(?:s|es|er|ers|ed|ing)?';

	/** The message for a refused name, or null when the name may be used. */
	public static function check(string $name): ?string
	{
		if (self::staff($name)) {
			return self::STAFF_MESSAGE;
		}
		return self::vulgar($name) ? self::VULGAR_MESSAGE : null;
	}

	public static function staff(string $name): bool
	{
		$staff = array_map(static fn(string $w): string => self::merge($w), self::STAFF);
		foreach ([false, true] as $l) {
			$words = self::words(self::merge(self::plain($name, $l)));
			foreach ($words as $word) {
				if (in_array($word, $staff, true)) {
					return true;
				}
				foreach (self::STAFF_START as $start) {
					if (str_starts_with($word, $start)) {
						return true;
					}
				}
			}
			$joined = self::merge(implode('', $words));
			foreach (self::STAFF_JOINED as $title) {
				if (str_contains($joined, self::merge($title))) {
					return true;
				}
			}
		}
		return false;
	}

	public static function vulgar(string $name): bool
	{
		$rules = self::rules();
		foreach ([false, true] as $l) {
			$words = self::words(self::plain($name, $l));
			if (array_intersect($words, self::RAW_WORD)) {
				return true;
			}
			$raw = implode('', $words);
			foreach (self::RAW_ANY as $root) {
				if (str_contains($raw, $root)) {
					return true;
				}
			}
		}
		foreach ([['k', false], ['g', false], ['k', true]] as [$q, $l]) {
			$words = array_values(array_filter(self::words(self::fold($name, $q, $l)), static fn(string $w): bool => !isset($rules['allowed'][$w])));
			if (!$words) {
				continue;
			}
			$joined = self::merge(implode('', $words));
			if (preg_match($rules['any'], $joined)) {
				return true;
			}
			foreach (count($words) > 1 ? array_merge($words, [$joined]) : $words as $word) {
				if (preg_match($rules['word'], $word) || preg_match($rules['start'], $word) || preg_match($rules['end'], $word)) {
					return true;
				}
			}
		}
		return false;
	}

	/** Lower case, digits read as letters, every other sign a space; $l: l read as i. */
	private static function plain(string $text, bool $l): string
	{
		$text = strtr(strtolower($text), self::DIGITS);
		if ($l) {
			$text = str_replace('l', 'i', $text);
		}
		return trim((string)preg_replace('/[^a-z]+/', ' ', $text));
	}

	/** plain(), then the letters that sound alike as one, and a doubled letter once. */
	private static function fold(string $text, string $q, bool $l): string
	{
		$text = strtr(self::plain($text, $l), ['ph' => 'f', 'ck' => 'k']);
		return self::merge(strtr($text, ['q' => $q, 'c' => 'k', 'x' => 'ks', 'y' => 'i', 'v' => 'u']));
	}

	private static function merge(string $text): string
	{
		return (string)preg_replace('/([a-z])\1+/', '$1', $text);
	}

	private static function words(string $text): array
	{
		return $text === '' ? [] : explode(' ', $text);
	}

	/** The patterns, made once from the lists (each root folded like the names). */
	private static function rules(): array
	{
		static $rules = null;
		if ($rules === null) {
			$alternatives = static function (array $roots): string {
				return implode('|', array_map(static fn(string $root): string => preg_quote(self::fold($root, 'k', false), '/')
					. (isset(self::NOT_BEFORE[$root]) ? '(?!' . self::NOT_BEFORE[$root] . ')' : ''), $roots));
			};
			$rules = [
				'any' => '/' . $alternatives(self::ANY) . '/',
				'word' => '/^(?:' . $alternatives(self::WORD) . ')' . self::ENDINGS . '$/',
				'start' => '/^(?:' . $alternatives(self::START) . ')/',
				'end' => '/(?:' . $alternatives(self::END) . ')$/',
				'allowed' => array_flip(array_map(static fn(string $w): string => self::fold($w, 'k', false), self::ALLOWED)),
			];
		}
		return $rules;
	}
}
