<?php
/**
 * Names players choose: staff-like names and vulgar names are refused (owner, 2026-10-04: "no public player can make a
 * name that starts with GM, CM, GOD or any variation of that or other staff names. Those are things only I and you
 * should be able to do"; "a properly functioning system to detect names that are vulgar ... many variations as players
 * can be creative ... not too restrictive ... mainly the most offensive or perceived offensive words"; then "check
 * thoroughly ... so players cant just immitate staff or create offenssive names", and "true to tibia": Tibia's Rules
 * 1a-1d (tibia.com/support/?subtopic=tibiarules) also forbid names about drugs, dictators and killers, body fluids and
 * names that support breaking the rules or fake an official role; the clear-cut ones are here, judgment calls such as
 * religion, politics or brands are left to staff, the Server Rules and reports).
 *
 * Where: every new character name (MyAAC's Validator::newCharacterName: the sign-up, Create Character, the live check
 * while typing, a rename, the name ideas of NameIdeas.php), a new guild's name (system/pages/guilds/create.php), guild
 * ranks and nicknames (Validator::rankName, guildNick); all through tibiaot_name_filter() in system/functions_custom.php.
 * Admin accounts skip it, as they skip MyAAC's other name rules: staff names are made by the owner and the team only.
 *
 * How: character names hold only letters and spaces (guild names also digits and "-"), so the tricks left are letters
 * that sound or look alike, digits for letters, doubled letters and a word split by a space. Each name is read in lower
 * case with digits read as letters (0 o, 1 i, 3 e, 4 a, 5 s, 7 t, 8 b, 9 g) and a doubled letter counted once ("Fuuck",
 * "Staaff"); then once more with l and i as one letter, in the name and in the lists alike ("Shlt", "Admln", "Hltler",
 * "Lunarls", "Iunaris"). Staff words are also read with rn as m ("Adrnin", "Garnemaster"). For the vulgar words also:
 * ph = f; ck, c, q = k (q also = g: "Faqqot"); x = ks; y = i; v = u ("Phuk", "Fvck", "Cvnt", "Shyt").
 *  - Staff: a word that is a staff word (STAFF: "GM Bob", "Bob the Admin", "Lunaris Support", "G0d", "Server"), a word
 *    that starts with one of STAFF_START ("Gmbob", "Officialbob"), ends with one of STAFF_END ("Bobsupport") or holds one
 *    of STAFF_INSIDE ("Adminbob", "Sysadmin", "Lunarisbob": inside one word only, so "Dread Minion" stays fine); one of
 *    STAFF_JOINED anywhere, also across the spaces ("Game Master", "Cip Soft"); or a staff word written apart ("Ad
 *    Min"). STAFF_ALLOWED words, as written, never count ("Badminton").
 *  - Vulgar, by how often the word hides inside innocent ones. ANY: anywhere, even across the spaces ("Fuc King", "Pen
 *    Island"): the worst words, which innocent names almost never hold. WORD: a whole word, also with s, es, er, ers, ed
 *    or ing ("Dick" is refused, "Dickens" is not; "Cock", not "Peacock" or "Cockatrice"). START and END: a word that
 *    starts or ends with it ("Shithead", "Bullshit"). EDGE: at the start or the end of a word or of the whole name, for
 *    phrases whose letters also meet across innocent names ("Gold Seller", "Pol Pot", but "Russel Goldberg" is fine).
 *    RAW_ANY and RAW_WORD are compared as written (only the digits, and
 *    l as i): the n-word, "Kys", and short slurs whose sound-alikes are innocent ("Coon" but not "Kon", "Jap" but not
 *    "Jaap"). ALLOWED words, as written, never count ("Scunthorpe", "Nigeria", "Cook", "Fuchs").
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
		'administrators', 'administrador', 'administradores', 'mod', 'mods', 'moderator', 'moderators', 'moderador',
		'moderadores', 'staff', 'staffer', 'support', 'suporte', 'soporte', 'tutor', 'tutors', 'gamemaster', 'gamemasters',
		'owner', 'official', 'developer', 'developers', 'devteam', 'helpdesk', 'counsellor', 'counselor', 'server', 'system',
		'lunaris', 'lunarisot', 'cipsoft'];
	public const STAFF_START = ['gm', 'cm', 'official'];
	public const STAFF_END = ['support'];
	public const STAFF_INSIDE = ['admin', 'lunaris', 'tutor'];
	public const STAFF_JOINED = ['gamemaster', 'communitymanager', 'customersupport', 'moderator', 'moderador', 'seniortutor',
		'lunarisot', 'cipsoft', 'helpdesk', 'devteam', 'staffmember', 'staffteam', 'supportteam', 'serverowner'];
	public const STAFF_ALLOWED = ['badminton'];

	public const ANY = [
		// English: the worst (slurs, sexual violence, hate) and the strongest sexual words
		'fuck', 'cunt', 'faggot', 'faggit', 'fagget', 'whore', 'slut', 'bitch', 'biatch', 'dildo', 'porn', 'orgasm', 'penis',
		'vagina', 'hitler', 'holocaust', 'auschwitz', 'gaschamber', 'binladen', 'siegheil', 'kuklux', 'whitepower',
		'whitepride', 'killyourself', 'pedophile', 'paedophile', 'molest', 'incest', 'bestiality', 'necrophil', 'zoophil',
		'cocksuck', 'dickhead', 'dicksuck', 'cumdump', 'cumshot', 'blowjob', 'handjob', 'rimjob', 'deepthroat', 'gangbang',
		'bukkake', 'masturbat', 'ejaculat', 'asshole', 'arsehole', 'butthole', 'shemale', 'wetback', 'raghead', 'towelhead',
		'jigaboo', 'kneegrow',
		// Tibia's Rule 1a beyond the sexual and hateful words: drugs, dictators, body fluids
		'cocaine', 'marijuana', 'cannabis', 'crackhead', 'mussolini', 'diarrhea',
		// Portuguese, Spanish, Polish, German
		'caralho', 'buceta', 'boceta', 'piroca', 'arrombado', 'pendejo', 'maricon', 'kurwa', 'pizda', 'pierdol', 'jebac',
		'jebany', 'skurwysyn', 'fotze', 'wichser', 'hurensohn', 'schwuchtel', 'arschloch',
	];
	// "viado" as a whole word only: read with l as i and v as u, names like "Uladdor" would start with it
	public const WORD = ['fag', 'dick', 'cock', 'cum', 'anal', 'anus', 'tits', 'titties', 'twat', 'jizz', 'schlong', 'pussy',
		'clit', 'milf', 'prick', 'bellend', 'kike', 'chink', 'beaner', 'tranny', 'dyke', 'nazi', 'nazism', 'raping', 'nibba',
		'puto', 'joto', 'culero', 'cojones', 'boquete', 'fitta', 'kuk', 'viado',
		// Tibia's Rule 1a: drugs and alcohol abuse, body fluids, handicaps, dictators and killers ("Heroine", "Pisa",
		// "Stalingrad" stay fine: whole words only)
		'heroin', 'meth', 'opium', 'junkie', 'alcoholic', 'piss', 'sperm', 'turd', 'spastic', 'spaz', 'mongoloid', 'stalin',
		'dahmer',
		// Tibia's Rule 1d: names that support breaking the rules ("Robot", "Abbot", "Hakan", "Scamp" stay fine)
		'bot', 'hack', 'cheat', 'exploit', 'scam', 'spam'];
	public const START = ['shit', 'retard', 'rape', 'rapist', 'wank', 'pedo', 'niger', 'niga', 'puta', 'foda', 'chinga',
		'cabron', 'chuj', 'neger'];
	public const END = ['shit'];
	public const EDGE = [
		// Tibia's Rule 1d: botting, real-money trading
		'cavebot', 'antibot', 'bothunt', 'botkill', 'sellgold', 'buygold', 'goldseller', 'goldbuyer', 'sellchar', 'charseller',
		'sellaccount', 'buyaccount', 'accountseller',
		// Tibia's Rule 1a: dictators, killers, drug lords written as their famous names
		'polpot', 'idiamin', 'kimjongun', 'elchapo', 'tedbundy', 'jacktheripper',
	];
	public const RAW_ANY = ['nigg', 'niqq'];
	// "Poop" as written: read with a doubled letter once it would be "Pop"
	public const RAW_WORD = ['kys', 'spic', 'spics', 'spick', 'spicks', 'gook', 'gooks', 'coon', 'coons', 'paki', 'pakis', 'jap',
		'japs', 'poop', 'poops'];
	public const ALLOWED = ['scunthorpe', 'penistone', 'shiitake', 'shitake', 'nigeria', 'nigerian', 'nigerien', 'cook', 'cooks',
		'cooker', 'cooking', 'cox', 'fuchs', 'fuchsia', 'dido', 'anai', 'anais'];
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
		$words = array_values(array_filter(self::words(self::plain($name)), static fn(string $w): bool => !in_array($w, self::STAFF_ALLOWED, true)));
		if (!$words) {
			return false;
		}
		$words = array_map(static fn(string $w): string => self::merge($w), $words);
		$joined = self::merge(implode('', $words));
		foreach ([false, true] as $l) {
			$lists = self::staffLists($l);
			foreach ([false, true] as $rn) {
				$read = static fn(string $text): string => $rn ? str_replace('rn', 'm', self::look($text, $l)) : self::look($text, $l);
				foreach ($words as $word) {
					$word = $read($word);
					if (isset($lists['word'][$word])) {
						return true;
					}
					foreach ($lists['start'] as $start) {
						if (str_starts_with($word, $start)) {
							return true;
						}
					}
					foreach ($lists['end'] as $end) {
						if (str_ends_with($word, $end)) {
							return true;
						}
					}
					foreach ($lists['inside'] as $inside) {
						if (str_contains($word, $inside)) {
							return true;
						}
					}
				}
				if (count($words) > 1 && isset($lists['word'][$read($joined)])) {
					return true;
				}
				foreach ($lists['joined'] as $title) {
					if (str_contains($read($joined), $title)) {
						return true;
					}
				}
			}
		}
		return false;
	}

	public static function vulgar(string $name): bool
	{
		$plain = self::words(self::plain($name));
		foreach ([false, true] as $l) {
			$raw = array_map(static fn(string $w): string => self::look($w, $l), $plain);
			if (array_intersect($raw, self::RAW_WORD)) {
				return true;
			}
			$joined = implode('', $raw);
			foreach (self::RAW_ANY as $root) {
				if (str_contains($joined, $root)) {
					return true;
				}
			}
		}
		$plain = array_values(array_filter($plain, static fn(string $w): bool => !in_array($w, self::ALLOWED, true)));
		if (!$plain) {
			return false;
		}
		foreach ([['k', false], ['g', false], ['k', true]] as [$q, $l]) {
			$rules = self::rules($l);
			$folded = array_map(static fn(string $w): string => self::fold($w, $q), $plain);
			$words = array_map(static fn(string $w): string => self::look($w, $l), $folded);
			$joined = self::look(self::merge(implode('', $folded)), $l);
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

	/** Lower case, digits read as letters, every other sign a space. */
	private static function plain(string $text): string
	{
		return trim((string)preg_replace('/[^a-z]+/', ' ', strtr(strtolower($text), self::DIGITS)));
	}

	/** One plain word with the letters that sound alike as one, and a doubled letter once. */
	private static function fold(string $word, string $q): string
	{
		$word = strtr($word, ['ph' => 'f', 'ck' => 'k']);
		return self::merge(strtr($word, ['q' => $q, 'c' => 'k', 'x' => 'ks', 'y' => 'i', 'v' => 'u']));
	}

	/** $l: l and i as one letter (after the doubled letters are merged, on the names and the lists alike). */
	private static function look(string $text, bool $l): string
	{
		return $l ? str_replace('l', 'i', $text) : $text;
	}

	private static function merge(string $text): string
	{
		return (string)preg_replace('/([a-z])\1+/', '$1', $text);
	}

	private static function words(string $text): array
	{
		return $text === '' ? [] : explode(' ', $text);
	}

	/** The staff lists read like the names (doubled letters once; with $l, l as i). */
	private static function staffLists(bool $l): array
	{
		static $lists = [];
		if (!isset($lists[(int)$l])) {
			$read = static fn(array $words): array => array_map(static fn(string $w): string => self::look(self::merge($w), $l), $words);
			$lists[(int)$l] = ['word' => array_flip($read(self::STAFF)), 'start' => $read(self::STAFF_START), 'end' => $read(self::STAFF_END),
				'inside' => $read(self::STAFF_INSIDE), 'joined' => $read(self::STAFF_JOINED)];
		}
		return $lists[(int)$l];
	}

	/** The patterns, made once per reading from the lists (each root folded like the names; with $l, l as i). */
	private static function rules(bool $l): array
	{
		static $rules = [];
		if (!isset($rules[(int)$l])) {
			$alternatives = static function (array $roots) use ($l): string {
				return implode('|', array_map(static fn(string $root): string => preg_quote(self::look(self::fold($root, 'k'), $l), '/')
					. (isset(self::NOT_BEFORE[$root]) ? '(?!' . self::NOT_BEFORE[$root] . ')' : ''), $roots));
			};
			$rules[(int)$l] = [
				'any' => '/' . $alternatives(self::ANY) . '/',
				'word' => '/^(?:' . $alternatives(self::WORD) . ')' . self::ENDINGS . '$/',
				'start' => '/^(?:' . $alternatives(array_merge(self::START, self::EDGE)) . ')/',
				'end' => '/(?:' . $alternatives(array_merge(self::END, self::EDGE)) . ')$/',
			];
		}
		return $rules[(int)$l];
	}
}
