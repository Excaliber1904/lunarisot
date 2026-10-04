<?php
/**
 * Character name ideas for players who can't think of one (owner, 2026-10-04: "creative and in the Tibia theme";
 * mixed fantasy names, one per click, on the sign-up and on Create Character). GET /suggest-name (hooks/suggest-name.php)
 * answers {"name": "Kaelor Moonwhisper"}; the link beside the name field (js/suggest-name.js) puts it in the field.
 *
 * Every idea is made from the hand-written lists below and passes the same checks as the forms before it is shown:
 * MyAAC's Validator (letters, lengths, capitals, no monster, spell or NPC name, the blocked words, the vulgar-name
 * filter of lib/NameFilter.php through its hook) and no character has it yet. So a suggested name is never refused when
 * the player sends the form (unless someone takes it in between). Every word starts with a capital letter, because
 * Create Character writes names that way.
 *
 * The mix (owner: "a good number of single word names, get creative"): a first name and a family name (40%), a title
 * and a first name (14%), and single words (46%): a first name alone (12%), a nickname (18%: NICKNAMES, words like
 * Gloomweaver or Trollbane) and an invented name (16%: built from SYLLABLES, like Corilith or Selanwen). First names and
 * titles follow the Sex the player picked (male or female lists), else either; nicknames and invented names suit both.
 * Names of famous characters from other games, books and films are left out (FAMOUS), and so are words that are an
 * NPC's name in the game (Halvar, Isolde: the name check refuses them). Each session gets 40 ideas per 10 minutes
 * (nginx also limits the address).
 */

namespace LunarisSite;

defined('MYAAC') or die('Direct access not allowed!');

final class NameIdeas
{
	public const MALE = [
		'Aldric', 'Alvar', 'Arvel', 'Asgren', 'Belrand', 'Borin', 'Brannoc', 'Brennar', 'Cadoc', 'Caelor', 'Calder',
		'Corvin', 'Daerin', 'Dagren', 'Darvel', 'Doran', 'Dravan', 'Eamon', 'Eldwin', 'Eoran', 'Ewald', 'Faelan', 'Fargus',
		'Fennick', 'Galvar', 'Garvin', 'Gorvan', 'Hadric', 'Harlan', 'Ingram', 'Isembard', 'Jaskar', 'Joram',
		'Jorund', 'Kaelor', 'Kelvar', 'Kestrin', 'Korvan', 'Lorcan', 'Lucan', 'Maelor', 'Marek', 'Mathor', 'Merrin',
		'Morven', 'Nevan', 'Nordan', 'Noric', 'Orrin', 'Orvald', 'Osric', 'Oswin', 'Pellam', 'Perrik', 'Radek', 'Rhydian',
		'Roderan', 'Sevrin', 'Stellan', 'Taldor', 'Tavin', 'Torvin', 'Ulfgar', 'Ulmar', 'Ulric', 'Valdor', 'Varek',
		'Varyn', 'Vornak', 'Wilmar', 'Wystan', 'Yorin', 'Zarek',
	];

	public const FEMALE = [
		'Aelira', 'Alira', 'Amara', 'Aurelle', 'Belisa', 'Briallen', 'Brisa', 'Brynja', 'Caelia', 'Calyra', 'Celandine',
		'Corisande', 'Dalia', 'Dariel', 'Delphine', 'Eirlys', 'Elara', 'Elowen', 'Elsira', 'Faelyn', 'Fiora', 'Freya',
		'Galena', 'Gwenna', 'Halia', 'Helka', 'Ilsa', 'Ivena', 'Jessamy', 'Jorna', 'Kaela', 'Kestra', 'Kirsa',
		'Liora', 'Lunet', 'Lyriel', 'Maelis', 'Maren', 'Merya', 'Mira', 'Neris', 'Nerissa', 'Nimra', 'Nyra', 'Odelia',
		'Ondine', 'Orla', 'Quenna', 'Rhosyn', 'Riona', 'Rowena', 'Sabine', 'Saphra', 'Selira', 'Seraphine', 'Sylvara',
		'Talia', 'Tamsin', 'Thalyndra', 'Tirsa', 'Velis', 'Vessa', 'Veyra', 'Wrenna', 'Yara', 'Ysolde', 'Zelie', 'Zephyra',
	];

	/** Family names: the land's words (moon and stars for LunarisOT, storm, frost, thorn, iron ...), each read aloud once. */
	public const FAMILY = [
		'Moonwhisper', 'Moonvale', 'Moonsong', 'Moonshield', 'Moonbrook', 'Moonward', 'Moonhollow', 'Moonstride',
		'Moonveil', 'Moonfall', 'Moonmantle', 'Starfall', 'Starwatch', 'Starbloom', 'Starsong', 'Starveil', 'Starcrest',
		'Starforge', 'Stormvale', 'Stormhelm', 'Stormrider', 'Stormcrest', 'Stormward', 'Stormbane', 'Frostmane',
		'Frostward', 'Frostvale', 'Frostbloom', 'Frosthelm', 'Embervale', 'Emberheart', 'Emberforge', 'Embershade',
		'Shadowveil', 'Shadowstride', 'Shadowbane', 'Shadowmantle', 'Shadowbrook', 'Thornwood', 'Thornveil', 'Thornfield',
		'Thornhelm', 'Ravensong', 'Ravenwood', 'Ravencrest', 'Ravenwing', 'Ravenmark', 'Dawnstride', 'Dawnshield',
		'Dawnbloom', 'Dawnwatch', 'Dawnhollow', 'Duskthorn', 'Duskvale', 'Duskwalker', 'Duskmantle', 'Duskbloom',
		'Ironfang', 'Ironwood', 'Ironhelm', 'Ironshield', 'Ironridge', 'Stonehelm', 'Stonebrook', 'Stoneward',
		'Stoneheart', 'Stonefield', 'Ashvale', 'Ashgrove', 'Ashbloom', 'Ashwalker', 'Mistvale', 'Mistwalker', 'Mistbrook',
		'Mistveil', 'Mistgrove', 'Silverbrook', 'Silvermane', 'Silverthorn', 'Silverwing', 'Wolfbane', 'Wolfcrest',
		'Wolfheart', 'Oakheart', 'Oakshield', 'Oakvale', 'Nightbloom', 'Nightwhisper', 'Nightshade', 'Nightwatch',
		'Nightsong', 'Sunfield', 'Sunbloom', 'Sunridge', 'Sunhollow', 'Windwalker', 'Windsong', 'Windcrest', 'Windvale',
		'Runeforge', 'Runemark', 'Runeheart', 'Brightwood', 'Brightvale', 'Brightshield', 'Swiftstride', 'Thunderhorn',
		'Thunderhelm', 'Thunderfall', 'Winterbloom', 'Wintervale', 'Winterhelm', 'Winterthorn', 'Ambervale', 'Amberglen',
		'Amberwood', 'Briarwood', 'Briarvale', 'Briarheart', 'Cindervale', 'Cinderheart', 'Cinderfall', 'Elderwood',
		'Eldergrove', 'Elderglen', 'Fernbrook', 'Ferngrove', 'Fernvale', 'Goldcrest', 'Goldhorn', 'Goldbrook', 'Hawkwing',
		'Hawkridge', 'Hawkcrest', 'Rainbrook', 'Rainveil', 'Raincrest', 'Skyward', 'Skyhelm', 'Skyrider', 'Steelfang',
		'Steelward', 'Wildgrove', 'Wildheart', 'Wildbloom', 'Blackthorn', 'Blackwood', 'Blackmantle',
	];

	public const TITLES_MALE = ['Sir', 'Lord'];
	public const TITLES_FEMALE = ['Lady', 'Dame'];

	/** One-word nicknames: the land, its magic and a few of its monsters (trolls, wyrms, ghouls, demons). */
	public const NICKNAMES = [
		'Ashenveil', 'Bonewhistle', 'Bramblethorn', 'Candlewick', 'Cinderwisp', 'Coalheart', 'Cragborn', 'Demonbane',
		'Dewdrop', 'Driftwood', 'Duskwhisper', 'Emberquill', 'Emberwake', 'Fenwraith', 'Fogwalker', 'Frostpetal',
		'Frostwhisper', 'Ghoulbane', 'Glimmerwing', 'Gloomweaver', 'Gravelbeard', 'Grimshard', 'Hearthguard', 'Hexweaver',
		'Hollowmoor', 'Icevein', 'Ironquill', 'Kettlebrook', 'Lanternwick', 'Lichbane', 'Lumenfall', 'Lumenveil',
		'Mapleheart', 'Mirefang', 'Mistcaller', 'Moonpetal', 'Moonshard', 'Mossbeard', 'Mosswhisper', 'Mournwood',
		'Nightbinder', 'Nightquill', 'Owlfeather', 'Pebblefoot', 'Pinewhisper', 'Pyrewhisper', 'Quartzheart',
		'Quillfeather', 'Ravenshade', 'Rimefang', 'Rootwarden', 'Runeseeker', 'Runeweaver', 'Rustbeard', 'Sablewing',
		'Sagewind', 'Saltwind', 'Scalebreaker', 'Shadewalker', 'Shardheart', 'Shroudwalker', 'Silverquill', 'Skyseeker',
		'Slatebrook', 'Snowfeather', 'Soulbinder', 'Sparkwhistle', 'Spellthorn', 'Spiritwarden', 'Starlance',
		'Starseeker', 'Starweaver', 'Steelquill', 'Stonewhisper', 'Stormcaller', 'Sunpetal', 'Sunweaver', 'Thistledown',
		'Thornbeard', 'Thornquill', 'Thornwhistle', 'Tidecaller', 'Tinderbox', 'Trollbane', 'Umberfall', 'Umbravale',
		'Vesperwind', 'Voidwarden', 'Wanderlight', 'Wildspark', 'Willowisp', 'Windchaser', 'Wispwood', 'Wolfsong',
		'Wraithbane', 'Wrenfeather', 'Wyrmbane', 'Yewhollow',
	];

	/** Invented names: a beginning, sometimes a middle, an ending ("Cor" "il" "ith": Corilith); see invented(). */
	public const SYLLABLES = [
		'start' => ['Ae', 'Al', 'Ar', 'Bal', 'Bel', 'Bra', 'Cae', 'Cor', 'Da', 'Dor', 'Dra', 'El', 'Er', 'Fae', 'Fen', 'Gal',
			'Gor', 'Hal', 'Il', 'Is', 'Ka', 'Kae', 'Kor', 'La', 'Lor', 'Ma', 'Mor', 'Na', 'Nor', 'Or', 'Quel', 'Ra', 'Rho',
			'Sa', 'Sel', 'Syl', 'Ta', 'Tha', 'Thal', 'Ul', 'Va', 'Vae', 'Vel', 'Xa', 'Ya', 'Za', 'Zel'],
		'middle' => ['', '', '', 'a', 'e', 'i', 'o', 'an', 'ar', 'en', 'el', 'il', 'or', 'ad', 'eth', 'ith'],
		'end' => ['dor', 'drin', 'dris', 'gar', 'ion', 'ira', 'is', 'ith', 'las', 'lin', 'mar', 'mir', 'nor', 'ra', 'reth',
			'ric', 'rin', 'ros', 'thas', 'thor', 'vane', 'wen', 'wyn', 'xis', 'zar', 'iel', 'ius', 'orn', 'ara', 'ax', 'eon',
			'ian'],
	];

	/** Names other games, books and films made famous (and our own VIP mount's): never suggested. */
	public const FAMOUS = ['Stormwind', 'Ironforge', 'Silvermoon', 'Shadowfang', 'Dawnbringer', 'Moonglade', 'Moonglow',
		'Winterfell', 'Ravenholm', 'Starfire', 'Frostmourne', 'Ashbringer', 'Shadowmere', 'Stormcloak', 'Steelheart',
		'Ironheart', 'Silverhand', 'Goldshire', 'Sunstrider', 'Shadowmoon', 'Stormrage', 'Ironhide', 'Ironfist',
		'Skywalker', 'Moonwalker', 'Oakenshield', 'Hearthstone', 'Ravenclaw', 'Dreamweaver', 'Oathkeeper', 'Dragonheart',
		'Arwen', 'Arthas', 'Aldrin', 'Elrond', 'Legolas', 'Sauron', 'Gandalf', 'Galadriel', 'Isildur', 'Aragorn'];

	public const PER_WINDOW = 40;
	public const WINDOW = 600;
	private const TRIES = 30;
	private const RECENT = 20;
	private const SESSION_TIMES = 'lunaris_name_idea_times';
	private const SESSION_RECENT = 'lunaris_name_ideas';

	/** 'male', 'female' or '' (either) for the Sex radio's value (the index into MyAAC's genders setting). */
	public static function pool(string $sex): string
	{
		if ($sex === '' || !ctype_digit($sex)) {
			return '';
		}
		$label = strtolower(trim((string)(config('genders')[(int)$sex] ?? '')));
		return in_array($label, ['male', 'female'], true) ? $label : '';
	}

	/** One name from the lists, not yet checked. */
	public static function candidate(string $pool = ''): string
	{
		$pool = $pool !== '' ? $pool : (random_int(0, 1) === 1 ? 'male' : 'female');
		$first = self::pick($pool === 'male' ? self::MALE : self::FEMALE);
		$roll = random_int(1, 100);
		if ($roll <= 40) {
			return $first . ' ' . self::pick(self::FAMILY);
		}
		if ($roll <= 54) {
			return self::pick($pool === 'male' ? self::TITLES_MALE : self::TITLES_FEMALE) . ' ' . $first;
		}
		if ($roll <= 66) {
			return $first;
		}
		if ($roll <= 84) {
			return self::pick(self::NICKNAMES);
		}
		return self::invented();
	}

	/**
	 * An invented name from SYLLABLES, easy to say: no two vowels where the parts meet (a middle is left out, or the
	 * ending starts with a consonant), and two consonants that meet get a vowel between them half of the time.
	 */
	public static function invented(): string
	{
		$vowel = static fn(string $c): bool => str_contains('aeiou', strtolower($c));
		$start = self::pick(self::SYLLABLES['start']);
		$middle = self::pick(self::SYLLABLES['middle']);
		if ($middle !== '' && $vowel(substr($start, -1)) && $vowel($middle[0])) {
			$middle = '';
		}
		$stem = $start . $middle;
		$ends = self::SYLLABLES['end'];
		if ($vowel(substr($stem, -1))) {
			$ends = array_values(array_filter($ends, static fn(string $e): bool => !$vowel($e[0])));
		}
		$end = self::pick($ends);
		if ($middle === '' && !$vowel(substr($stem, -1)) && !$vowel($end[0]) && random_int(0, 1) === 1) {
			$stem .= self::pick(['a', 'e', 'i', 'o']);
		}
		return $stem . $end;
	}

	/** A name that passes every check the forms make, not one of $skip; null if none was found (rare). */
	public static function suggest(string $pool = '', array $skip = []): ?string
	{
		$min = max(1, (int)setting('core.create_character_name_min_length'));
		$max = max($min, (int)setting('core.create_character_name_max_length'));
		$skip = array_map('strtolower', array_merge($skip, self::FAMOUS));
		for ($try = 0; $try < self::TRIES; $try++) {
			$name = self::candidate($pool);
			if (strlen($name) < $min || strlen($name) > $max || in_array(strtolower($name), $skip, true)) {
				continue;
			}
			// the forms' own checks (an admin's form skips newCharacterName; an idea never does)
			if (!\Validator::characterName($name) || !\Validator::newCharacterName($name)) {
				continue;
			}
			if (\MyAAC\Models\Player::where('name', '=', $name)->exists()) {
				continue;
			}
			return $name;
		}
		return null;
	}

	/** GET /suggest-name[?sex=<the Sex radio's value>]: {"name": ...} or {"error": ...}, never cached. */
	public static function serve(): never
	{
		header('Content-Type: application/json; charset=utf-8');
		header('Cache-Control: no-store');
		if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'GET') {
			http_response_code(405);
			header('Allow: GET');
			echo json_encode(['error' => 'Only GET.']);
			exit;
		}
		$now = time();
		$times = getSession(self::SESSION_TIMES);
		$times = array_values(array_filter(is_array($times) ? $times : [], static fn($t) => is_int($t) && $t > $now - self::WINDOW));
		if (count($times) >= self::PER_WINDOW) {
			echo json_encode(['error' => 'That is a lot of names! Please wait a few minutes, or type your own.']);
			exit;
		}
		$times[] = $now;
		setSession(self::SESSION_TIMES, $times);

		$recent = getSession(self::SESSION_RECENT);
		$recent = is_array($recent) ? $recent : [];
		$name = self::suggest(self::pool(is_string($_GET['sex'] ?? null) ? $_GET['sex'] : ''), $recent);
		if ($name === null) {
			echo json_encode(['error' => 'No name idea right now. Please try again, or type your own.']);
			exit;
		}
		setSession(self::SESSION_RECENT, array_slice(array_merge($recent, [$name]), -self::RECENT));
		echo json_encode(['name' => $name]);
		exit;
	}

	private static function pick(array $list): string
	{
		return $list[random_int(0, count($list) - 1)];
	}
}
