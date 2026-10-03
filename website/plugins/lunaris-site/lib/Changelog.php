<?php
/**
 * The player changelog's areas (website chat 2, Part 3; D51: the Changelog in the menu from the launch). A row of MyAAC's
 * changelog (Admin > Changelog) is filed under an area by a tag at the start of its text, "[Quests] ...": the page
 * (system/pages/change-log.php, templates/tibiacom/changelog.html.twig) shows the area's icon and a chip to filter by
 * it, and leaves the tag out of the text. A row without a known tag is listed under All only. Our own entries:
 * setup/changelog-entries.php.
 */

namespace LunarisSite;

defined('MYAAC') or die('Direct access not allowed!');

final class Changelog
{
	/** area => item sprite (website/images/items), in the chips' order */
	public const AREAS = [
		'Quests' => 2815, 'NPCs' => 6579, 'Monsters and Loot' => 3420, 'Spells' => 3059, 'Houses' => 2972, 'Events' => 6578,
		'Client' => 9604, 'Website' => 3507, 'Store and VIP' => 22721, 'Rankings' => 24390, 'Fair Play' => 2821, 'World' => 2822,
	];

	/** "monsters-and-loot" for an area (the address of its chip). */
	public static function key(string $area): string
	{
		return trim((string)preg_replace('/[^a-z0-9]+/', '-', strtolower($area)), '-');
	}

	/** The area of a key from the address, or null. */
	public static function area(?string $key): ?string
	{
		foreach (array_keys(self::AREAS) as $area) {
			if ($key !== null && self::key($area) === $key) {
				return $area;
			}
		}
		return null;
	}

	/** [area or null, the text without its tag]. */
	public static function split(string $body): array
	{
		if (preg_match('/^\[([^\]]{2,40})\]\s*(.*)$/s', $body, $m) && isset(self::AREAS[$m[1]])) {
			return [$m[1], $m[2]];
		}
		return [null, $body];
	}
}
