<?php
// LunarisOT (C4, 2026-10-07): the Phase Regalia's 26 items.xml entries (deploy/quests/phase-regalia.md 6, step 4 of
// deploy/quest-chats/C4-PHASE-REGALIA.md). Each entry is copied in form from its level-300 reference in our items.xml
// (primarytype, weaponType, slotType, ammotype, the imbuement slot's list of imbuements, the script block's level,
// slot, vocation and unproperly) with the numbers of the research file's section 5.1 and the perk's text as its
// description (our lines). The ids are S2's objects. Run with tools\php\php.exe:
//   regalia-items.php <ids.json>            prints the 26 entries in id order (ids.json: {"zenith helm": 64000, ...})
//   regalia-items.php <ids.json> --check    compares the entries in both copies of items.xml with this spec
//   regalia-items.php <ids.json> --write    writes them into both copies (C4b, 2026-10-07): one block between the
//                                           two LunarisOT marker comments, replaced as a whole when it is there,
//                                           else put before </items>; then checks both copies
// ids.json may also give "proficiency": {"zenith blade": <proficiency id>, ...} (the reference's tree: step 4).
declare(strict_types=1);

$root = dirname(__DIR__, 3);
$itemsXml = "$root/server/data/items/items.xml";
const COPIES = ['server/data/items/items.xml', 'deploy/server-overrides/data/items/items.xml'];
// (no double hyphen inside an XML comment: it would make the file unreadable)
const BEGIN_MARK = "\t<!-- LunarisOT (C4): the Phase Regalia's 26 pieces, written by deploy/content-research/phase-regalia/regalia-items.php (its write mode) from S2's ids (deploy/quests/phase-regalia.md 6) -->";
const END_MARK = "\t<!-- LunarisOT (C4): the end of the Phase Regalia's pieces -->";

// name => [article, reference, numbers (items.xml keys), imbuement slots, perk text]; script/vocation from the reference
const PIECES = [
	// knight
	'zenith helm' => ['a', 'maliceforged helmet', ['armor' => 11, 'absorbpercentphysical' => 5, 'absorbpercentice' => 6, 'skillsword' => 2, 'skillaxe' => 2, 'skillclub' => 2], 2,
		'Moonfall: your hits on creatures have a 10% chance to strike again with 40% of their damage as holy damage (15% under the full moon).'],
	'zenith plate' => ['a', 'falcon plate', ['armor' => 19, 'absorbpercentphysical' => 10, 'absorbpercentice' => 3, 'skillsword' => 3, 'skillaxe' => 3, 'skillclub' => 3], 2,
		'Last Light: when a creature leaves you below 25% health, you heal 12% of your health, once every 2 minutes (18%, every 90 seconds under the full moon).'],
	'zenith greaves' => ['', 'falcon greaves', ['armor' => 11, 'absorbpercentphysical' => 8, 'absorbpercentdeath' => 6, 'skillsword' => 3, 'skillaxe' => 3, 'skillclub' => 3], 0,
		'Moonward: 1% less damage from creatures for each creature beside you, up to 5% (1.5% each, up to 7.5% under the full moon).'],
	'zenith blade' => ['a', 'inferniarch blade', ['attack' => 8, 'elementice' => 44, 'defense' => 32, 'extradef' => 3, 'skillsword' => 3], 2, 'RHYTHM'],
	'zenith longsword' => ['a', 'inferniarch slayer', ['attack' => 10, 'elementholy' => 47, 'defense' => 34, 'skillsword' => 4], 2, 'RHYTHM'],
	'zenith hatchet' => ['a', 'inferniarch battleaxe', ['attack' => 8, 'elementdeath' => 44, 'defense' => 32, 'extradef' => 3, 'skillaxe' => 3], 2, 'RHYTHM'],
	'zenith greataxe' => ['a', 'inferniarch greataxe', ['attack' => 10, 'elementice' => 47, 'defense' => 34, 'skillaxe' => 4], 2, 'RHYTHM'],
	'zenith mace' => ['a', 'inferniarch flail', ['attack' => 8, 'elementholy' => 44, 'defense' => 33, 'extradef' => 3, 'skillclub' => 3], 2, 'RHYTHM'],
	'zenith warhammer' => ['a', 'inferniarch warhammer', ['attack' => 10, 'elementdeath' => 47, 'defense' => 34, 'skillclub' => 4], 2, 'RHYTHM'],
	// paladin
	'ascendant coif' => ['an', 'hellstalker visor', ['armor' => 10, 'absorbpercentphysical' => 4, 'absorbpercentdeath' => 6, 'skilldist' => 2], 2,
		'Rising Focus: each hit on your target adds 1% damage against it, up to 6%; a new target or 5 seconds without a hit starts over (1.5%, up to 9% under the full moon).'],
	'ascendant mail' => ['an', 'unerring dragon scale armor', ['armor' => 18, 'absorbpercentphysical' => 3, 'absorbpercentice' => 8, 'skilldist' => 4], 2,
		'Hunter\'s Calm: the first hit a creature lands after 3 seconds without being hit is 30% weaker (45% under the full moon).'],
	'ascendant leggings' => ['', 'falcon greaves', ['armor' => 11, 'absorbpercentphysical' => 7, 'absorbpercentdeath' => 7, 'skilldist' => 3], 0,
		'Endless Quiver: a shot that hits a creature has a 10% chance to cost no ammunition (15% under the full moon).'],
	'ascendant bow' => ['an', 'inferniarch bow', ['attack' => 8, 'hitchance' => 5, 'range' => 6, 'skilldist' => 2, 'absorbpercentice' => 6], 3, 'LONGLIGHT'],
	'ascendant crossbow' => ['an', 'naga crossbow', ['attack' => 9, 'hitchance' => 6, 'range' => 6, 'skilldist' => 2, 'absorbpercentdeath' => 5], 3, 'LONGLIGHT'],
	// sorcerer
	'moonless cowl' => ['a', 'dreadfire headpiece', ['armor' => 8, 'absorbpercentphysical' => 3, 'absorbpercentdeath' => 6, 'magiclevelpoints' => 2], 2,
		'Final Dark: your attack spells deal 10% more damage to creatures below 30% health (15% under the full moon).'],
	'moonless robe' => ['a', 'arcane dragon robe', ['armor' => 16, 'absorbpercentphysical' => 3, 'absorbpercentice' => 6, 'magiclevelpoints' => 3, 'deathmagiclevelpoints' => 1], 2,
		'Starless Veil: when a creature leaves you below 30% health, you take 20% less damage from creatures for 4 seconds, once every 2 minutes (30%, every 90 seconds under the full moon).'],
	'moonless leggings' => ['', 'dawnfire pantaloons', ['armor' => 9, 'absorbpercentphysical' => 2, 'absorbpercentdeath' => 6, 'magiclevelpoints' => 2, 'deathmagiclevelpoints' => 1], 0,
		'Deep Reserve: when a creature breaks your magic shield, a new one of 10% of your mana rises, once every 2 minutes (15%, every 90 seconds under the full moon).'],
	'moonless wand' => ['a', 'inferniarch wand', ['magiclevelpoints' => 3, 'deathmagiclevelpoints' => 1, 'absorbpercentdeath' => 8, 'range' => 6, 'WAND' => ['death', 100, 118, 22]], 2,
		'Shadowmark: your wand\'s hits mark a creature for 4 seconds; your attack spells deal 4% more damage to it (6% under the full moon).'],
	// druid
	'waning circlet' => ['a', 'demonfang mask', ['armor' => 8, 'absorbpercentphysical' => 2, 'absorbpercentice' => 6, 'magiclevelpoints' => 2, 'healingmagiclevelpoints' => 1], 2,
		'Ebb Tide: your healing spells heal 10% more on targets below half health (15% under the full moon).'],
	'waning mantle' => ['a', 'mystical dragon robe', ['armor' => 16, 'absorbpercentphysical' => 3, 'absorbpercentdeath' => 6, 'magiclevelpoints' => 4], 2,
		'Receding Wounds: damage over time from creatures hurts you 30% less (45% under the full moon).'],
	'waning sarong' => ['a', 'mutant bone kilt', ['armor' => 9, 'absorbpercentphysical' => 2, 'absorbpercentice' => 6, 'magiclevelpoints' => 2, 'icemagiclevelpoints' => 1], 0,
		'Low Tide: when a creature leaves you below 30% health, your next healing spell within 4 seconds heals double, once every 2 minutes (every 90 seconds under the full moon).'],
	'waning rod' => ['a', 'inferniarch rod', ['magiclevelpoints' => 3, 'icemagiclevelpoints' => 1, 'absorbpercentice' => 8, 'range' => 6, 'WAND' => ['ice', 96, 116, 21]], 2,
		'Undertow: a creature your rod hits deals 5% less damage to you for 3 seconds (7.5% under the full moon).'],
	// monk
	'meridian mengu' => ['a', 'demon mengu', ['armor' => 6, 'mantra' => 11, 'skillfist' => 2, 'magiclevelpoints' => 1, 'absorbpercentphysical' => 3, 'absorbpercentice' => 6], 2,
		'Balance of Light: spells you cast with full harmony deal 8% more damage to creatures (12% under the full moon).'],
	'meridian tanko' => ['a', 'merudri battle mail', ['armor' => 10, 'mantra' => 17, 'skillfist' => 4, 'magiclevelpoints' => 1, 'absorbpercentphysical' => 3, 'absorbpercentdeath' => 7], 2,
		'Still Water: after 2 seconds without moving, you take 5% less damage from creatures (7.5% under the full moon).'],
	'meridian hakama' => ['a', 'mutant hide trousers', ['armor' => 6, 'mantra' => 9, 'skillfist' => 3, 'magiclevelpoints' => 1, 'absorbpercentphysical' => 3, 'absorbpercentice' => 5], 0,
		'Tidal Step: every 3 squares you walk charge your next attack on a creature with 12% more damage (18% under the full moon).'],
	// (C4b, 2026-10-07: every 15.11 fist weapon has an elemental bond, the element of the monk's spells; Canary reads
	// physical, energy and earth, and the plan's rule keeps energy and earth off these pieces: physical, as the falcon sai)
	'meridian claws' => ['', 'inferniarch claws', ['attack' => 46, 'defense' => 21, 'skillfist' => 4, 'elementalbond' => 'physical'], 2,
		'Twin Moons: every 5th attack on the same creature strikes twice; the second hit deals 40% of the first (60% under the full moon).'],
];
const SHARED_TEXT = [
	'RHYTHM' => 'Moon\'s Rhythm: every 5th weapon attack on the same creature deals 20% more damage (30% under the full moon).',
	'LONGLIGHT' => 'Long Light: your shots at creatures 5 or more squares away deal 5% more damage (7.5% under the full moon).',
];
const COPIED = ['primarytype', 'weaponType', 'slotType', 'ammotype', 'shootType'];
// the set's vocation (a reference may serve two: the falcon greaves are a knight's and a paladin's)
const VOCATIONS = ['zenith' => 'Knight;true, Elite Knight', 'ascendant' => 'Paladin;true, Royal Paladin', 'moonless' => 'Sorcerer;true, Master Sorcerer', 'waning' => 'Druid;true, Elder Druid', 'meridian' => 'Monk;true, Exalted Monk'];

/** The reference's <item> block in items.xml (the first entry with that name). */
function referenceBlock(string $xml, string $name): string
{
	if (!preg_match('/^\t<item id="\d+"[^>]* name="' . preg_quote($name, '/') . '">.*?^\t<\/item>/ms', $xml, $m)) {
		throw new RuntimeException("reference not found in items.xml: $name");
	}
	return $m[0];
}

/** One of the item's own attributes (not one inside its script or imbuement block); keys in any case, as Canary reads
 * them (C4b, 2026-10-07: the inferniarch claws write "slottype", so a case-sensitive look lost the claws' two hands). */
function attr(string $block, string $key): ?string
{
	return preg_match('/^\t\t<attribute key="' . preg_quote($key, '/') . '" value="([^"]*)"/mi', $block, $m) ? $m[1] : null;
}

function entry(string $xml, string $name, int $id, ?int $proficiency): string
{
	[$article, $refName, $numbers, $slots, $text] = PIECES[$name];
	$text = SHARED_TEXT[$text] ?? $text;
	$ref = referenceBlock($xml, $refName);
	$out = ["\t<item id=\"$id\"" . ($article !== '' ? " article=\"$article\"" : '') . " name=\"$name\">"];
	$add = static function (string $key, $value) use (&$out): void {
		$out[] = "\t\t<attribute key=\"$key\" value=\"" . htmlspecialchars((string)$value, ENT_QUOTES | ENT_XML1) . "\"/>";
	};
	foreach (COPIED as $key) {
		if ($key === 'shootType' && !isset($numbers['WAND'])) {
			continue;
		}
		$v = attr($ref, $key);
		if ($key === 'shootType' && isset($numbers['WAND'])) {
			$v = ['death' => 'death', 'ice' => 'smallice'][$numbers['WAND'][0]];
		}
		if ($v !== null) {
			$add($key, $v);
		}
	}
	foreach ($numbers as $key => $v) {
		if ($key !== 'WAND') {
			$add($key, $v);
		}
	}
	$add('weight', attr($ref, 'weight'));
	if ($proficiency !== null) {
		$add('proficiency', $proficiency);
	}
	$add('description', $text);
	// the reference's imbuement list, with our number of slots (legs: none)
	if ($slots > 0) {
		if (!preg_match('/\t\t<attribute key="imbuementslot" value="\d+">(.*?)\n\t\t<\/attribute>/s', $ref, $m)) {
			throw new RuntimeException("$refName has no imbuement list");
		}
		$out[] = "\t\t<attribute key=\"imbuementslot\" value=\"$slots\">" . $m[1];
		$out[] = "\t\t</attribute>";
	}
	// the reference's script block: level, vocation, slot, unproperly, weapon type; a wand's damage and mana ours
	if (!preg_match('/\t\t<attribute key="script" value="([^"]+)">(.*?)\n\t\t<\/attribute>/s', $ref, $m)) {
		throw new RuntimeException("$refName has no script block");
	}
	$script = $m[2];
	if (isset($numbers['WAND'])) {
		[$element, $from, $to, $mana] = $numbers['WAND'];
		$script = preg_replace('/key="fromDamage" value="\d+"/', "key=\"fromDamage\" value=\"$from\"", $script);
		$script = preg_replace('/key="toDamage" value="\d+"/', "key=\"toDamage\" value=\"$to\"", $script);
		$script = preg_replace('/key="wandType" value="[a-z]+"/', "key=\"wandType\" value=\"$element\"", $script);
		$script = preg_match('/key="mana"/', $script) ? preg_replace('/key="mana" value="\d+"/', "key=\"mana\" value=\"$mana\"", $script) : $script;
	}
	// a weapon for both hands keeps no "slot" in its script block (C4b, 2026-10-07): Canary's weapon parser turns a
	// slot "hand" there into one hand (item_parse.cpp createAndRegisterScript), over the top-level slotType, so a
	// shield could be worn beside it; the inferniarch slayer has none (40 of our stock weapons carry the bug:
	// the tracker's item data audit)
	if (preg_match('/^(two-handed|dualwielding)$/i', (string)attr($ref, 'slotType'))) {
		$script = preg_replace('/\n\t\t\t<attribute key="slot" value="hand"\/>/', '', $script);
	}
	$vocation = VOCATIONS[strtok($name, ' ')];
	$script = preg_replace('/key="vocation" value="[^"]*"/', 'key="vocation" value="' . $vocation . '"', $script, 1, $replaced);
	if ($replaced !== 1) {
		throw new RuntimeException("$refName's script block names no vocation");
	}
	if (!preg_match('/key="level" value="300"/', $script)) {
		throw new RuntimeException("$refName's script block is not level 300");
	}
	$out[] = "\t\t<attribute key=\"script\" value=\"{$m[1]}\">" . $script;
	$out[] = "\t\t</attribute>";
	$out[] = "\t</item>";
	return implode("\n", $out);
}

$args = array_slice($argv, 1);
$check = in_array('--check', $args, true);
$write = in_array('--write', $args, true);
$args = array_values(array_filter($args, static fn(string $a): bool => $a !== '--check' && $a !== '--write'));
if (!$args || ($check && $write)) {
	fwrite(STDERR, "usage: regalia-items.php <ids.json> [--check | --write]\n");
	exit(2);
}
$ids = json_decode((string)file_get_contents($args[0]), true);
if (!is_array($ids)) {
	fwrite(STDERR, "bad ids.json\n");
	exit(2);
}
$xml = str_replace("\r\n", "\n", (string)file_get_contents($itemsXml));
// the 26 entries, in id order (the order of the file)
$entries = [];
foreach (array_keys(PIECES) as $name) {
	$id = $ids[$name] ?? null;
	if (!is_int($id) || $id < 1 || $id > 65535) {
		fwrite(STDERR, "no id for $name\n");
		exit(2);
	}
	if (isset($entries[$id])) {
		fwrite(STDERR, "id $id given twice\n");
		exit(2);
	}
	$entries[$id] = [$name, entry($xml, $name, $id, isset($ids['proficiency'][$name]) ? (int)$ids['proficiency'][$name] : null)];
}
ksort($entries);

if ($write) {
	$block = BEGIN_MARK . "\n" . implode("\n", array_column($entries, 1)) . "\n" . END_MARK . "\n";
	$new = [];
	foreach (COPIES as $rel) {
		$text = (string)file_get_contents("$root/$rel");
		if (str_contains($text, "\r\n")) {
			fwrite(STDERR, "$rel has CRLF line endings: nothing written\n");
			exit(1);
		}
		$begin = strpos($text, BEGIN_MARK . "\n");
		$end = strpos($text, END_MARK . "\n");
		if ($begin !== false && $end !== false && $end > $begin) {
			$text = substr($text, 0, $begin) . $block . substr($text, $end + strlen(END_MARK) + 1);
		} elseif ($begin === false && $end === false) {
			// a first write: none of the ids may be taken, and the block goes right before the closing tag
			foreach (array_keys($entries) as $id) {
				if (preg_match('/^\t<item id="' . $id . '"/m', $text)) {
					fwrite(STDERR, "$rel already has an item $id: nothing written\n");
					exit(1);
				}
			}
			$close = strrpos($text, "</items>\n");
			if ($close === false) {
				fwrite(STDERR, "$rel has no closing </items>: nothing written\n");
				exit(1);
			}
			$text = substr($text, 0, $close) . $block . substr($text, $close);
		} else {
			fwrite(STDERR, "$rel has only one of the two markers: nothing written\n");
			exit(1);
		}
		$new[$rel] = $text;
	}
	// both copies written only once both were built
	foreach ($new as $rel => $text) {
		file_put_contents("$root/$rel", $text);
		echo "written: $rel\n";
	}
	$check = true;
}

if (!$check) {
	foreach ($entries as [$name, $want]) {
		echo $want, "\n";
	}
	exit(0);
}
$failed = 0;
$texts = [];
foreach (COPIES as $rel) {
	$texts[$rel] = str_replace("\r\n", "\n", (string)file_get_contents("$root/$rel"));
}
foreach ($entries as $id => [$name, $want]) {
	foreach ($texts as $rel => $text) {
		$found = preg_match_all('/^\t<item id="' . $id . '"[^>]*>.*?^\t<\/item>/ms', $text, $m);
		$ok = $found === 1 && $m[0][0] === $want;
		$failed += $ok ? 0 : 1;
		echo ($ok ? 'PASS ' : 'FAIL ') . "$name ($id) in $rel" . ($found > 1 ? " ($found entries)" : '') . "\n";
	}
}
$xmlOk = true;
foreach ($texts as $rel => $text) {
	libxml_use_internal_errors(true);
	if (simplexml_load_string($text) === false) {
		$xmlOk = false;
		echo "FAIL $rel is not well-formed XML\n";
	}
}
echo $failed === 0 && $xmlOk ? "all 26 entries as specified in both copies\n" : "$failed entries differ\n";
exit($failed === 0 && $xmlOk ? 0 : 1);
