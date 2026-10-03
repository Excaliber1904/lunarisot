<?php
/**
 * What a character owns and rides, read the way Canary 3.6.1 keeps it (polish chat, the character page; nothing is
 * written):
 *   outfits   player_storage keys 10001001-10001500 (PSTRG_OUTFITS_RANGE_START + n), value = look type << 16 | addons;
 *             Canary never deletes the old last keys when the list shrinks (a removed outfit comes back at the next
 *             login), so what is stored is what the character has in the game. Only the character's sex's outfits
 *             count (the client's outfit window shows only those); the same look stored twice is one outfit with both
 *             addon sets. The free outfits (outfits.xml unlocked="yes") are not stored: every character has them.
 *   mounts    keys 10002001-10002010 (PSTRG_MOUNTS_RANGE_START), mount id n is bit (n - 1) % 31 of key start + (n - 1) / 31
 *   riding    key 10002011 (PSTRG_MOUNTS_CURRENTMOUNT) = the mount id the character rides when mounted, else kv_store
 *             player.<id>.last-mount (Player::getLastMount); only a mount the character owns (Canary resets it otherwise)
 * Names and looks: the server's data/XML/outfits.xml and mounts.xml (config server_path).
 */

namespace LunarisSite;

defined('MYAAC') or die('Direct access not allowed!');

final class Wardrobe
{
	private const OUTFITS_START = 10001000;
	private const OUTFITS_END = 10001500;
	private const MOUNTS_START = 10002001;
	private const MOUNTS_KEYS = 10;
	private const CURRENT_MOUNT = 10002011;

	/** @var array<int, array{type: int, name: string, premium: bool, unlocked: bool, enabled: bool}>|null */
	private static ?array $outfits = null;
	/** @var array<int, array{id: int, look: int, name: string, premium: bool}>|null */
	private static ?array $mounts = null;

	/** outfits.xml by look type. */
	public static function outfits(): array
	{
		if (self::$outfits === null) {
			self::$outfits = [];
			foreach (self::xml('outfits.xml', 'outfit') as $a) {
				$look = (int)($a['looktype'] ?? 0);
				if ($look > 0) {
					self::$outfits[$look] = [
						'type' => (int)($a['type'] ?? 0),
						'name' => (string)($a['name'] ?? ''),
						'premium' => ($a['premium'] ?? 'no') === 'yes',
						'unlocked' => ($a['unlocked'] ?? 'no') === 'yes',
						'enabled' => ($a['enabled'] ?? 'yes') !== 'no',
					];
				}
			}
		}
		return self::$outfits;
	}

	/** mounts.xml by mount id. */
	public static function mounts(): array
	{
		if (self::$mounts === null) {
			self::$mounts = [];
			foreach (self::xml('mounts.xml', 'mount') as $a) {
				$id = (int)($a['id'] ?? 0);
				if ($id > 0) {
					self::$mounts[$id] = ['id' => $id, 'look' => (int)($a['clientid'] ?? 0), 'name' => (string)($a['name'] ?? ''), 'premium' => ($a['premium'] ?? 'no') === 'yes'];
				}
			}
		}
		return self::$mounts;
	}

	/** The free outfits of one sex (0 female, 1 male): every character has them. */
	public static function freeOutfits(int $sex): array
	{
		return array_filter(self::outfits(), static fn($o) => $o['type'] === $sex && $o['unlocked'] && $o['enabled']);
	}

	/**
	 * A character's outfits (earned or bought, plus free ones with addons), mounts and the mount it rides.
	 * @return array{outfits: list<array{look: int, name: string, addons: int, free: bool}>, mounts: list<array{id: int, look: int, name: string}>, riding: ?array{id: int, look: int, name: string}, random: bool, freeCount: int}
	 */
	public static function ofPlayer(int $playerId, int $sex): array
	{
		global $db;
		$rows = $db->query('SELECT `key`, `value` FROM `player_storage` WHERE `player_id` = ' . $playerId
			. ' AND (`key` BETWEEN ' . (self::OUTFITS_START + 1) . ' AND ' . self::OUTFITS_END
			. ' OR `key` BETWEEN ' . self::MOUNTS_START . ' AND ' . self::CURRENT_MOUNT . ')')->fetchAll(\PDO::FETCH_KEY_PAIR);
		$catalog = self::outfits();
		$owned = [];
		foreach ($rows as $key => $value) {
			$key = (int)$key;
			$value = (int)$value;
			if ($key > self::OUTFITS_START && $key <= self::OUTFITS_END) {
				$look = ($value >> 16) & 0xFFFF;
				$addons = $value & 0xFF;
				$outfit = $catalog[$look] ?? null;
				if ($outfit === null || $outfit['type'] !== $sex || !$outfit['enabled']) {
					continue;
				}
				$owned[$look] = ($owned[$look] ?? 0) | ($addons & 3);
			}
		}
		$outfits = [];
		foreach ($owned as $look => $addons) {
			$free = $catalog[$look]['unlocked'];
			if ($free && $addons === 0) {
				continue; // a free outfit without addons: already counted among the free ones
			}
			$outfits[] = ['look' => $look, 'name' => $catalog[$look]['name'], 'addons' => $addons, 'free' => $free];
		}
		usort($outfits, static fn($a, $b) => strcasecmp($a['name'], $b['name']));

		$mounts = [];
		$catalogMounts = self::mounts();
		for ($k = 0; $k < self::MOUNTS_KEYS; $k++) {
			$bits = (int)($rows[self::MOUNTS_START + $k] ?? 0);
			for ($b = 0; $b < 31 && $bits > 0; $b++) {
				if ($bits & (1 << $b)) {
					$id = $k * 31 + $b + 1;
					if (isset($catalogMounts[$id])) {
						$mounts[$id] = ['id' => $id, 'look' => $catalogMounts[$id]['look'], 'name' => $catalogMounts[$id]['name']];
					}
				}
			}
		}
		$current = (int)($rows[self::CURRENT_MOUNT] ?? 0);
		if ($current <= 0) {
			$kv = $db->query('SELECT `value` FROM `kv_store` WHERE `key_name` = ' . $db->quote('player.' . $playerId . '.last-mount'))->fetchColumn();
			$current = $kv !== false ? self::kvNumber((string)$kv) : 0;
		}
		$riding = isset($mounts[$current]) ? $mounts[$current] : null;
		$mounts = array_values($mounts);
		usort($mounts, static fn($a, $b) => strcasecmp($a['name'], $b['name']));
		$random = (int)$db->query('SELECT `randomize_mount` FROM `players` WHERE `id` = ' . $playerId)->fetchColumn() === 1;

		return ['outfits' => $outfits, 'mounts' => $mounts, 'riding' => $riding, 'random' => $random && count($mounts) > 1,
			'freeCount' => count(self::freeOutfits($sex))];
	}

	/** A number from a kv_store value (a protobuf ValueWrapper: an int32 from C++, a double from Lua). */
	public static function kvNumber(string $value): int
	{
		if ($value === '') {
			return 0;
		}
		$tag = ord($value[0]);
		if ($tag === 0x10) { // int32 varint
			$result = 0;
			$shift = 0;
			for ($i = 1, $n = strlen($value); $i < $n && $shift < 64; $i++) {
				$byte = ord($value[$i]);
				$result |= ($byte & 0x7F) << $shift;
				$shift += 7;
				if (($byte & 0x80) === 0) {
					break;
				}
			}
			return $result > 0x7FFFFFFF ? 0 : (int)$result;
		}
		if ($tag === 0x19 && strlen($value) >= 9) { // double (Lua numbers)
			return (int)round(unpack('e', substr($value, 1, 8))[1]);
		}
		return 0;
	}

	/** @return list<array<string, string>> the attributes of every <$tag> in the server's data/XML/<$file> */
	private static function xml(string $file, string $tag): array
	{
		$path = rtrim((string)(config('server_path') ?? ''), '/\\') . '/data/XML/' . $file;
		if (!is_file($path)) {
			return [];
		}
		$doc = new \DOMDocument();
		if (!@$doc->load($path, LIBXML_NONET)) {
			return [];
		}
		$list = [];
		foreach ($doc->getElementsByTagName($tag) as $node) {
			$attrs = [];
			foreach ($node->attributes as $attr) {
				$attrs[strtolower($attr->name)] = $attr->value;
			}
			$list[] = $attrs;
		}
		return $list;
	}
}
