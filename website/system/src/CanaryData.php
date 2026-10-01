<?php
/**
 * TibiaOT: reads Canary's server data for MyAAC.
 *
 * MyAAC imports spells, NPCs and weapons from TFS-style XML files (spells.xml, npc/*.xml, weapons.xml).
 * Canary has none of these: spells and NPCs are Lua scripts that follow fixed patterns, and weapon
 * requirements are in items.xml. Used by Admin > Server Data (DataLoader) and setup/myaac-bootstrap.php.
 * Depends only on PDO and file paths, so the setup scripts can load it on their own.
 */

namespace MyAAC;

class CanaryData
{
	/** Canary's root folder (the one with config.lua), with a trailing slash. */
	public static function serverPath(): string
	{
		return rtrim(str_replace('\\', '/', config('server_path')), '/') . '/';
	}

	/** The active datapack folder (dataPackDirectory in config.lua), e.g. ".../data-otservbr-global/". */
	public static function dataPackPath(string $serverPath): string
	{
		$serverPath = rtrim($serverPath, '/\\') . '/';
		$dataPack = 'data-otservbr-global';
		$config = @file_get_contents($serverPath . 'config.lua');
		if ($config && preg_match('/^dataPackDirectory\s*=\s*"([^"]+)"/m', $config, $m)) {
			$dataPack = $m[1];
		}
		return $serverPath . $dataPack . '/';
	}

	/** Lower-case vocation name => id, from data/XML/vocations.xml. */
	public static function vocationIds(string $serverPath): array
	{
		$ids = [];
		$xml = @simplexml_load_file(rtrim($serverPath, '/\\') . '/data/XML/vocations.xml');
		if ($xml) {
			foreach ($xml->vocation as $v) {
				$ids[strtolower((string)$v['name'])] = (int)$v['id'];
			}
		}
		return $ids;
	}

	private static function luaFiles(array $dirs, ?callable $skip = null): \Generator
	{
		foreach ($dirs as $dir) {
			if (!is_dir($dir)) {
				continue;
			}
			$it = new \RecursiveIteratorIterator(new \RecursiveDirectoryIterator($dir, \FilesystemIterator::SKIP_DOTS));
			foreach ($it as $file) {
				$path = str_replace('\\', '/', $file->getPathname());
				if ($file->getExtension() === 'lua' && !($skip && $skip($path))) {
					yield $path;
				}
			}
		}
	}

	// ---------------------------------------------------------------- NPCs

	/**
	 * Names of all NPCs (lower-case, unique). Canary NPC scripts start with
	 * `local internalNpcName = "Name"` / `Game.createNpcType("Name")` and may set `npcConfig.name = "Name"`.
	 */
	public static function npcNames(string $serverPath): array
	{
		$names = [];
		$dirs = [self::dataPackPath($serverPath) . 'npc', rtrim($serverPath, '/\\') . '/data/npc'];
		foreach (self::luaFiles($dirs) as $file) {
			$src = (string)file_get_contents($file);
			if (!str_contains($src, 'createNpcType')) {
				continue;
			}
			$found = [];
			if (preg_match('/^\s*npcConfig\.name\s*=\s*"([^"]+)"/m', $src, $m)) {
				$found[] = $m[1];
			}
			if (preg_match('/^\s*local\s+internalNpcName\s*=\s*"([^"]+)"/m', $src, $m)) {
				$found[] = $m[1];
			}
			if (preg_match('/Game\.createNpcType\(\s*"([^"]+)"\s*\)/', $src, $m)) {
				$found[] = $m[1];
			}
			foreach ($found as $name) {
				$name = strtolower(trim($name));
				// skip templates ("...") and anything that couldn't be a character name anyway
				if (preg_match('/[a-z]/', $name) && !str_contains($name, '...')) {
					$names[$name] = true;
				}
			}
		}
		$names = array_keys($names);
		sort($names);
		return $names;
	}

	// ---------------------------------------------------------------- Weapons

	/**
	 * Weapon requirements from items.xml: `<attribute key="script" value="moveevent;weapon">` holds the
	 * level, magic level and vocations ("Sorcerer;true, Master Sorcerer": `;true` = shown in the description).
	 * Returns rows for myaac_weapons: id, level, maglevel, vocations (JSON {vocationId: showInDescription}).
	 */
	public static function weapons(string $serverPath): array
	{
		$file = rtrim($serverPath, '/\\') . '/data/items/items.xml';
		$xml = new \DOMDocument();
		if (!is_file($file) || !@$xml->load($file)) {
			return [];
		}
		$vocationIds = self::vocationIds($serverPath);

		$weapons = [];
		foreach ($xml->getElementsByTagName('item') as $item) {
			$script = null;
			foreach ($item->childNodes as $child) {
				if ($child instanceof \DOMElement && $child->tagName === 'attribute'
					&& strtolower($child->getAttribute('key')) === 'script'
					&& in_array('weapon', array_map('trim', explode(';', strtolower($child->getAttribute('value')))), true)) {
					$script = $child;
					break;
				}
			}
			if (!$script) {
				continue;
			}

			$level = $maglevel = 0;
			$vocations = [];
			foreach ($script->childNodes as $attr) {
				if (!$attr instanceof \DOMElement || $attr->tagName !== 'attribute') {
					continue;
				}
				$value = $attr->getAttribute('value');
				switch (strtolower($attr->getAttribute('key'))) {
					case 'level':
						$level = (int)$value;
						break;
					case 'magiclevel':
					case 'maglevel':
						$maglevel = (int)$value;
						break;
					case 'vocation':
						foreach (explode(',', $value) as $entry) {
							$parts = array_map('trim', explode(';', $entry));
							$id = $vocationIds[strtolower($parts[0])] ?? null;
							if ($id !== null) {
								$vocations[$id] = isset($parts[1]) && strtolower($parts[1]) === 'true';
							}
						}
						break;
				}
			}

			if ($item->getAttribute('fromid') !== '') {
				$ids = range((int)$item->getAttribute('fromid'), (int)$item->getAttribute('toid'));
			} else {
				$ids = [(int)$item->getAttribute('id')];
			}
			foreach ($ids as $id) {
				$weapons[$id] ??= ['id' => $id, 'level' => $level, 'maglevel' => $maglevel, 'vocations' => json_encode((object)$vocations)];
			}
		}
		return array_values($weapons);
	}

	// ---------------------------------------------------------------- Spells

	private static function evalNumber(string $expr): ?int
	{
		$expr = trim($expr);
		if (!preg_match('/^[\d\s\.\*\+\-\/\(\)]+$/', $expr)) {
			return null; // only plain arithmetic like 2 * 1000
		}
		try {
			return (int)round((float)eval('return ' . $expr . ';'));
		} catch (\Throwable) {
			return null;
		}
	}

	/** Parses every `local x = Spell("instant"|"rune")` block in one script. */
	private static function parseSpellFile(string $file, array $vocationIds): array
	{
		$src = (string)file_get_contents($file);
		$spells = [];
		if (!preg_match_all('/local\s+(\w+)\s*=\s*Spell\(\s*"?(instant|rune|SPELL_INSTANT|SPELL_RUNE)"?\s*\)/i', $src, $decls, PREG_SET_ORDER | PREG_OFFSET_CAPTURE)) {
			return [];
		}
		foreach ($decls as $n => $decl) {
			$var = $decl[1][0];
			$isRune = stripos($decl[2][0], 'rune') !== false;
			$start = $decl[0][1];
			$end = isset($decls[$n + 1]) ? $decls[$n + 1][0][1] : strlen($src);
			$block = substr($src, $start, $end - $start);

			$call = function (string $method) use ($block, $var): ?string {
				return preg_match('/\b' . preg_quote($var, '/') . ':' . $method . '\(\s*(.*?)\s*\)\s*$/mi', $block, $m) ? $m[1] : null;
			};
			$str = function (?string $arg): ?string {
				return ($arg !== null && preg_match('/^"(.*)"$/s', $arg, $m)) ? stripcslashes($m[1]) : null;
			};

			$name = $str($call('name'));
			if ($name === null || $name === '') {
				continue;
			}
			$words = $str($call('words')) ?? '';

			$vocations = [];
			if (($vocArgs = $call('vocation')) !== null && preg_match_all('/"([^";]+)(?:;[^"]*)?"/', $vocArgs, $vm)) {
				foreach ($vm[1] as $vocName) {
					if (isset($vocationIds[strtolower($vocName)])) {
						$vocations[] = $vocationIds[strtolower($vocName)];
					}
				}
			}

			$conjureId = $conjureCount = $reagent = 0;
			// conjureItem(reagentId, itemId, count[, effect])
			if (preg_match('/conjureItem\(\s*(\d+)\s*,\s*(\d+)\s*(?:,\s*(\d+))?\s*(?:,[^)]*)?\)/', $block, $cm)) {
				$reagent = (int)$cm[1];
				$conjureId = (int)$cm[2];
				$conjureCount = isset($cm[3]) ? (int)$cm[3] : 1;
			}

			$group = strtolower((string)$str($call('group')));
			$category = ['attack' => 1, 'healing' => 2, 'summon' => 3, 'supply' => 4, 'support' => 5][$group] ?? 5;
			if ($conjureId > 0) {
				$category = 4; // supply
			}

			$premium = $call('isPremium');
			$spells[] = [
				'name' => $isRune ? ucwords($name) : $name,
				'words' => $words,
				'category' => $category,
				'type' => $isRune ? 3 : ($conjureId > 0 ? 2 : 1), // 1 instant, 2 conjure, 3 rune
				'level' => self::evalNumber((string)$call('level')) ?? 0,
				'maglevel' => self::evalNumber((string)$call('magicLevel')) ?? 0,
				'mana' => self::evalNumber((string)$call('mana')) ?? 0,
				'soul' => self::evalNumber((string)$call('soul')) ?? 0,
				'conjure_id' => $conjureId,
				'conjure_count' => min($conjureCount, 255),
				'reagent' => $reagent,
				'item_id' => $isRune ? (self::evalNumber((string)$call('runeId')) ?? 0) : 0,
				'premium' => ($premium !== null && strtolower(trim($premium)) === 'true') ? 1 : 0,
				'vocations' => json_encode(array_values(array_unique($vocations))),
				// Runes can be used by anyone; instant spells without words are internal (e.g. scripted), hide those, and
				// those whose words start with "#" (monster-only spells kept outside spells/monster, e.g. "Heal Malice",
				// words "#####462"; LunarisOT A4)
				'hide' => (!$isRune && ($words === '' || str_starts_with($words, '#'))) ? 1 : 0,
			];
		}
		return $spells;
	}

	/** Player spells and runes from Canary's Lua scripts (monster spells are skipped). */
	public static function spells(string $serverPath): array
	{
		$serverPath = rtrim($serverPath, '/\\') . '/';
		$dataPack = self::dataPackPath($serverPath);
		$vocationIds = self::vocationIds($serverPath);
		$dirs = [
			$serverPath . 'data/scripts/spells',
			$serverPath . 'data/scripts/runes',
			$dataPack . 'scripts/spells',
			$dataPack . 'scripts/runes',
		];
		$spells = [];
		foreach (self::luaFiles($dirs, fn($path) => str_contains($path, '/spells/monster/')) as $file) {
			foreach (self::parseSpellFile($file, $vocationIds) as $spell) {
				$spells[] = $spell;
			}
		}

		// `name` is UNIQUE in myaac_spells, but a rune-making spell and its rune share a name
		// (e.g. the spell "Sudden Death Rune" and the rune itself). Keep both; label the rune entry.
		$byName = [];
		foreach ($spells as $spell) {
			$key = strtolower($spell['name']);
			if (isset($byName[$key])) {
				if ($spell['type'] === 3) {
					$spell['name'] .= ' (rune)';
				} elseif ($byName[$key]['type'] === 3) {
					$byName[$key . ' (rune)'] = $byName[$key];
					$byName[$key . ' (rune)']['name'] .= ' (rune)';
				} else {
					continue; // true duplicate
				}
				$key = strtolower($spell['name']);
			}
			$byName[$key] = $spell;
		}
		return array_values($byName);
	}

	/** Replaces myaac_spells with the server's spells. Returns how many were imported (0 = nothing found, table kept). */
	public static function importSpells(\PDO $pdo, string $serverPath): int
	{
		$spells = self::spells($serverPath);
		if (count($spells) === 0) {
			return 0; // wrong path or unreadable scripts: keep what is there
		}

		$pdo->beginTransaction();
		try {
			$pdo->exec('DELETE FROM myaac_spells');
			$insert = $pdo->prepare('INSERT INTO myaac_spells (`spell`, `name`, `words`, `category`, `type`, `level`, `maglevel`, `mana`, `soul`, '
				. '`conjure_id`, `conjure_count`, `reagent`, `item_id`, `premium`, `vocations`, `hide`) '
				. 'VALUES (\'\', :name, :words, :category, :type, :level, :maglevel, :mana, :soul, :conjure_id, :conjure_count, :reagent, :item_id, :premium, :vocations, :hide)');
			foreach ($spells as $spell) {
				$insert->execute($spell);
			}
			$pdo->commit();
		} catch (\Throwable $e) {
			$pdo->rollBack();
			throw $e;
		}
		return count($spells);
	}
}
