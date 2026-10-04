<?php
/**
 * The character page's privacy (owner, 2026-10-02, D50: "Add a setting to hide"; split in three 2026-10-03: "some people
 * may want to hide one and not all 3"): an account can hide its characters' equipment, outfits and mounts on the
 * website, each on its own. Others then see "Private" where a hidden part would be (the outfit worn always shows); the
 * account's owner, logged in, still sees everything. Set on Account Management (hooks/account-privacy.php,
 * pages/character-privacy.php), read by the character page (system/pages/characters.php).
 *
 * A website table of our own: myaac_lunaris_privacy (account id, hide_equipment, hide_outfits, hide_mounts, changed at),
 * made and upgraded by the installer (migrate(): setup/myaac-bootstrap.php, which install.sh runs on every install). A
 * table made before the split had one switch for all three (hide_looks): it becomes the three switches, set as it was.
 * A page view only reads and writes rows (it made the table on every character page view until 2026-10-04; Phase 5
 * chat 1 finding (8), as the payment tables): while the table is missing nothing reads as hidden (nobody can have saved
 * anything yet) and a save says the setting is being updated.
 */

namespace LunarisSite;

defined('MYAAC') or die('Direct access not allowed!');

final class Privacy
{
	public const TABLE = 'myaac_lunaris_privacy';
	/** The parts an account can hide: key => [label, what it covers, icon item id]. */
	public const PARTS = [
		'equipment' => ['Equipment', 'What your characters wear and hold', 3357],
		'outfits' => ['Outfits', 'The outfits they earned or bought', 3566],
		'mounts' => ['Mounts', 'The mounts they own, and the one they ride', 30319],
	];

	/** The installer's step (setup/myaac-bootstrap.php): makes the table and upgrades an old one. Safe to repeat. */
	public static function migrate(): void
	{
		global $db;
		$db->exec('CREATE TABLE IF NOT EXISTS `' . self::TABLE . '` (`account_id` INT UNSIGNED NOT NULL PRIMARY KEY,'
			. ' `hide_equipment` TINYINT(1) NOT NULL DEFAULT 0, `hide_outfits` TINYINT(1) NOT NULL DEFAULT 0, `hide_mounts` TINYINT(1) NOT NULL DEFAULT 0,'
			. ' `updated_at` INT UNSIGNED NOT NULL DEFAULT 0) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4');
		// asked directly, not through $db->hasColumn(): MyAAC keeps that answer between requests
		$columns = array_column($db->query('SHOW COLUMNS FROM `' . self::TABLE . '`')->fetchAll(\PDO::FETCH_ASSOC), 'Field');
		if (in_array('hide_looks', $columns, true)) {
			foreach (array_reverse(array_keys(self::PARTS)) as $part) { // each AFTER `account_id`: last first
				if (!in_array('hide_' . $part, $columns, true)) {
					$db->exec('ALTER TABLE `' . self::TABLE . '` ADD COLUMN `hide_' . $part . '` TINYINT(1) NOT NULL DEFAULT 0 AFTER `account_id`');
				}
			}
			$db->exec('UPDATE `' . self::TABLE . '` SET `hide_equipment` = `hide_looks`, `hide_outfits` = `hide_looks`, `hide_mounts` = `hide_looks`');
			$db->exec('ALTER TABLE `' . self::TABLE . '` DROP COLUMN `hide_looks`');
		}
	}

	/** What the account hides from others: ['equipment' => bool, 'outfits' => bool, 'mounts' => bool]. */
	public static function hidden(int $accountId): array
	{
		global $db;
		$hidden = array_fill_keys(array_keys(self::PARTS), false);
		if ($accountId <= 0) {
			return $hidden;
		}
		try {
			$row = $db->query('SELECT `hide_equipment`, `hide_outfits`, `hide_mounts` FROM `' . self::TABLE . '` WHERE `account_id` = ' . $accountId)->fetch(\PDO::FETCH_ASSOC);
		} catch (\PDOException) {
			return $hidden; // the installer has not made the table yet: nobody can have hidden anything
		}
		foreach ($hidden as $part => $_) {
			$hidden[$part] = !empty($row['hide_' . $part]);
		}
		return $hidden;
	}

	/**
	 * @param array<string, bool> $hide the parts to hide (missing parts are shown)
	 * @return bool false when the table is not there yet (the installer makes it)
	 */
	public static function setHidden(int $accountId, array $hide): bool
	{
		global $db;
		if ($accountId <= 0) {
			return false;
		}
		$values = [];
		foreach (array_keys(self::PARTS) as $part) {
			$values[$part] = !empty($hide[$part]) ? 1 : 0;
		}
		try {
			$db->exec('INSERT INTO `' . self::TABLE . '` (`account_id`, `hide_equipment`, `hide_outfits`, `hide_mounts`, `updated_at`) VALUES ('
				. $accountId . ', ' . $values['equipment'] . ', ' . $values['outfits'] . ', ' . $values['mounts'] . ', ' . time() . ')'
				. ' ON DUPLICATE KEY UPDATE `hide_equipment` = VALUES(`hide_equipment`), `hide_outfits` = VALUES(`hide_outfits`),'
				. ' `hide_mounts` = VALUES(`hide_mounts`), `updated_at` = VALUES(`updated_at`)');
		} catch (\PDOException) {
			return false;
		}
		return true;
	}

	/** The hidden parts in plain words: "equipment", "equipment and mounts", "equipment, outfits and mounts" ('' for none). */
	public static function listOf(array $hidden): string
	{
		$names = [];
		foreach (self::PARTS as $part => [$label]) {
			if (!empty($hidden[$part])) {
				$names[] = strtolower($label);
			}
		}
		$last = array_pop($names);
		return $names ? implode(', ', $names) . ' and ' . $last : (string)$last;
	}

	/** The setting's form (Account Management and the page itself). */
	public static function form(int $accountId): string
	{
		$hidden = self::hidden($accountId);
		$list = self::listOf($hidden);
		$html = '<form class="lx-privacy" action="' . Site::e(getLink('character-privacy')) . '" method="post">' . csrf(true)
			. '<p class="lx-privacy__lead">Choose what others can see on your characters\' pages. The outfit a character wears always shows, and you see everything while you are logged in.</p>'
			. '<p class="lx-privacy__state">' . ($list === '' ? 'Right now everyone can see all three.' : 'Hidden from others right now: <b>' . Site::e($list) . '</b>.') . '</p>'
			. '<div class="lx-privacy__options" role="group" aria-label="Hide on your characters\' pages">';
		foreach (self::PARTS as $part => [$label, $covers, $icon]) {
			$html .= '<label class="lx-privacy__choice"><input type="checkbox" name="hide_' . $part . '" value="1"' . ($hidden[$part] ? ' checked="checked"' : '') . '/>'
				. Site::picture('item', $icon, 32)
				. '<span><b>Hide ' . Site::e($label) . '</b><small>' . Site::e($covers) . '</small></span></label>';
		}
		return $html . '</div><button type="submit" class="lx-btn lx-btn--gold">Save</button></form>';
	}
}
