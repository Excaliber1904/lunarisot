<?php
/**
 * The character page's privacy (owner, 2026-10-02, D49: "Add a setting to hide"): an account can hide its characters'
 * equipment, outfits and mounts on the website. Others then see the outfit worn and nothing more; the account's owner,
 * logged in, still sees everything. Set on Account Management (hooks/account-privacy.php, pages/character-privacy.php),
 * read by the character page (system/pages/characters.php).
 *
 * A website table of our own, made on first use: myaac_lunaris_privacy (account id, hide_looks, changed at).
 */

namespace LunarisSite;

defined('MYAAC') or die('Direct access not allowed!');

final class Privacy
{
	public const TABLE = 'myaac_lunaris_privacy';

	public static function ensureSchema(): void
	{
		global $db;
		static $done = false;
		if (!$done) {
			$db->exec('CREATE TABLE IF NOT EXISTS `' . self::TABLE . '` (`account_id` INT UNSIGNED NOT NULL PRIMARY KEY,'
				. ' `hide_looks` TINYINT(1) NOT NULL DEFAULT 0, `updated_at` INT UNSIGNED NOT NULL DEFAULT 0) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4');
			$done = true;
		}
	}

	/** True when the account hides its characters' equipment, outfits and mounts. */
	public static function hidesLooks(int $accountId): bool
	{
		global $db;
		if ($accountId <= 0) {
			return false;
		}
		self::ensureSchema();
		return (bool)$db->query('SELECT `hide_looks` FROM `' . self::TABLE . '` WHERE `account_id` = ' . $accountId)->fetchColumn();
	}

	public static function setHidesLooks(int $accountId, bool $hide): void
	{
		global $db;
		if ($accountId <= 0) {
			return;
		}
		self::ensureSchema();
		$db->exec('INSERT INTO `' . self::TABLE . '` (`account_id`, `hide_looks`, `updated_at`) VALUES (' . $accountId . ', ' . (int)$hide . ', ' . time() . ')'
			. ' ON DUPLICATE KEY UPDATE `hide_looks` = VALUES(`hide_looks`), `updated_at` = VALUES(`updated_at`)');
	}

	/** The setting's form (Account Management and the page itself). */
	public static function form(int $accountId): string
	{
		$hidden = self::hidesLooks($accountId);
		return '<form class="lx-privacy" action="' . Site::e(getLink('character-privacy')) . '" method="post">' . csrf(true)
			. '<p class="lx-privacy__state">Your characters\' equipment, outfits and mounts are <b>' . ($hidden ? 'hidden from others' : 'shown to everyone') . '</b> on the website.</p>'
			. '<label class="lx-privacy__choice"><input type="checkbox" name="hide_looks" value="1"' . ($hidden ? ' checked="checked"' : '') . '/>'
			. '<span>Hide the equipment, outfits and mounts of my characters</span></label>'
			. '<p class="lx-privacy__note">Others then see only the outfit each character wears. You still see everything while you are logged in.</p>'
			. '<button type="submit" class="lx-btn lx-btn--gold">Save</button></form>';
	}
}
