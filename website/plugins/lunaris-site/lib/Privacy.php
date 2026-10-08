<?php
/**
 * The character page's privacy (owner, 2026-10-02, D50: "Add a setting to hide"; split in three 2026-10-03: "some people
 * may want to hide one and not all 3"): an account can hide its characters' equipment, outfits and mounts on the
 * website, each on its own, and since 2026-10-07 their skills (owner D96: "option to hide skills in my account
 * management"; the skills and magic level on the character page; the highscores and the Hall of Fame still list the
 * character, as in the real game, and the admin panel still shows them). Others then see "Private" where a hidden part
 * would be (the outfit worn always shows); the account's owner, logged in, still sees everything. Set on Account
 * Management (hooks/account-privacy.php, pages/character-privacy.php), read by the character page
 * (system/pages/characters.php).
 *
 * A website table of our own: myaac_lunaris_privacy (account id, hide_equipment, hide_outfits, hide_mounts, hide_skills,
 * changed at), made and upgraded by the installer (migrate(): setup/myaac-bootstrap.php, which install.sh runs on every
 * install). A table made before the split had one switch for all three looks (hide_looks): it becomes the three
 * switches, set as it was. A page view only reads and writes rows (it made the table on every character page view until
 * 2026-10-04; Phase 5 chat 1 finding (8), as the payment tables): while the table is missing nothing reads as hidden
 * (nobody can have saved anything yet) and a save says the setting is being updated; a switch whose column the
 * installer has not added yet reads as shown, and the others still work.
 *
 * A save writes only the switches the player changed on the form they saw (the form carries what it showed), so two tabs
 * or two quick saves never undo each other's switch (L02; 2026-10-07).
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
		'skills' => ['Skills', 'Their skills and magic level (the highscores still list them)', 3264],
	];
	/** The parts the one switch of the first table (hide_looks) stood for. */
	private const LOOKS = ['equipment', 'outfits', 'mounts'];

	/** The installer's step (setup/myaac-bootstrap.php): makes the table and upgrades an old one. Safe to repeat. */
	public static function migrate(): void
	{
		global $db;
		$db->exec('CREATE TABLE IF NOT EXISTS `' . self::TABLE . '` (`account_id` INT UNSIGNED NOT NULL PRIMARY KEY,'
			. ' `hide_equipment` TINYINT(1) NOT NULL DEFAULT 0, `hide_outfits` TINYINT(1) NOT NULL DEFAULT 0, `hide_mounts` TINYINT(1) NOT NULL DEFAULT 0,'
			. ' `hide_skills` TINYINT(1) NOT NULL DEFAULT 0, `updated_at` INT UNSIGNED NOT NULL DEFAULT 0) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4');
		// asked directly, not through $db->hasColumn(): MyAAC keeps that answer between requests
		$columns = array_column($db->query('SHOW COLUMNS FROM `' . self::TABLE . '`')->fetchAll(\PDO::FETCH_ASSOC), 'Field');
		if (in_array('hide_looks', $columns, true)) {
			foreach (array_reverse(self::LOOKS) as $part) { // each AFTER `account_id`: last first
				if (!in_array('hide_' . $part, $columns, true)) {
					$db->exec('ALTER TABLE `' . self::TABLE . '` ADD COLUMN `hide_' . $part . '` TINYINT(1) NOT NULL DEFAULT 0 AFTER `account_id`');
				}
			}
			$db->exec('UPDATE `' . self::TABLE . '` SET `hide_equipment` = `hide_looks`, `hide_outfits` = `hide_looks`, `hide_mounts` = `hide_looks`');
			$db->exec('ALTER TABLE `' . self::TABLE . '` DROP COLUMN `hide_looks`');
		}
		// D96 (2026-10-07): the skills switch, shown for everyone until a player hides them
		$db->exec('ALTER TABLE `' . self::TABLE . '` ADD COLUMN IF NOT EXISTS `hide_skills` TINYINT(1) NOT NULL DEFAULT 0 AFTER `hide_mounts`');
	}

	/** What the account hides from others: ['equipment' => bool, 'outfits' => bool, 'mounts' => bool, 'skills' => bool]. */
	public static function hidden(int $accountId): array
	{
		global $db;
		$hidden = array_fill_keys(array_keys(self::PARTS), false);
		if ($accountId <= 0) {
			return $hidden;
		}
		try {
			// every column there is: a switch the installer has not added yet reads as shown, the others still count
			$row = $db->query('SELECT * FROM `' . self::TABLE . '` WHERE `account_id` = ' . $accountId)->fetch(\PDO::FETCH_ASSOC);
		} catch (\PDOException) {
			return $hidden; // the installer has not made the table yet: nobody can have hidden anything
		}
		foreach ($hidden as $part => $_) {
			$hidden[$part] = !empty($row['hide_' . $part]);
		}
		return $hidden;
	}

	/**
	 * Writes only the switches given (part => hide), so a save never puts back a switch the player did not touch (two
	 * tabs, two quick saves: L02). An account without a row gets one, every other switch shown.
	 * @param array<string, bool> $changes the parts to set (unknown parts are ignored)
	 * @return bool false when the table or a column is not there yet (the installer makes them)
	 */
	public static function setHidden(int $accountId, array $changes): bool
	{
		global $db;
		$changes = array_intersect_key($changes, self::PARTS);
		if ($accountId <= 0) {
			return false;
		}
		if (!$changes) {
			return true;
		}
		$columns = $values = $updates = [];
		foreach ($changes as $part => $hide) {
			$columns[] = '`hide_' . $part . '`';
			$values[] = $hide ? 1 : 0;
			$updates[] = '`hide_' . $part . '` = VALUES(`hide_' . $part . '`)';
		}
		try {
			$db->exec('INSERT INTO `' . self::TABLE . '` (`account_id`, ' . implode(', ', $columns) . ', `updated_at`) VALUES ('
				. $accountId . ', ' . implode(', ', $values) . ', ' . time() . ') ON DUPLICATE KEY UPDATE ' . implode(', ', $updates)
				. ', `updated_at` = VALUES(`updated_at`)');
		} catch (\PDOException) {
			return false;
		}
		return true;
	}

	/**
	 * The switches a posted form changed: for each part the form showed (its "shown_<part>" field, "0" or "1"), the box
	 * ticked or not, when that differs from what it showed. A part the form did not show is left as it is.
	 * @return array<string, bool> part => hide
	 */
	public static function changesFrom(array $post): array
	{
		$changes = [];
		foreach (array_keys(self::PARTS) as $part) {
			$shown = $post['shown_' . $part] ?? null;
			if (!is_string($shown) || ($shown !== '0' && $shown !== '1')) {
				continue;
			}
			$ticked = $post['hide_' . $part] ?? '';
			$hide = is_string($ticked) && $ticked === '1';
			if ($hide !== ($shown === '1')) {
				$changes[$part] = $hide;
			}
		}
		return $changes;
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

	/**
	 * The setting's form (Account Management and the page itself). Each switch carries what the form showed
	 * ("shown_<part>"), so a save changes only what the player changed (changesFrom()).
	 */
	public static function form(int $accountId): string
	{
		$hidden = self::hidden($accountId);
		$list = self::listOf($hidden);
		$html = '<form class="lx-privacy" action="' . Site::e(getLink('character-privacy')) . '" method="post">' . csrf(true)
			. '<p class="lx-privacy__lead">Choose what others can see on your characters\' pages. The outfit a character wears always shows, and you see everything while you are logged in.</p>'
			. '<p class="lx-privacy__state">' . ($list === '' ? 'Right now everyone can see everything.' : 'Hidden from others right now: <b>' . Site::e($list) . '</b>.') . '</p>'
			. '<div class="lx-privacy__options" role="group" aria-label="Hide on your characters\' pages">';
		foreach (self::PARTS as $part => [$label, $covers, $icon]) {
			$html .= '<label class="lx-privacy__choice"><input type="hidden" name="shown_' . $part . '" value="' . ($hidden[$part] ? '1' : '0') . '"/>'
				. '<input type="checkbox" name="hide_' . $part . '" value="1"' . ($hidden[$part] ? ' checked="checked"' : '') . '/>'
				. Site::picture('item', $icon, 32)
				. '<span><b>Hide ' . Site::e($label) . '</b><small>' . Site::e($covers) . '</small></span></label>';
		}
		return $html . '</div><button type="submit" class="lx-btn lx-btn--gold">Save</button></form>';
	}
}
