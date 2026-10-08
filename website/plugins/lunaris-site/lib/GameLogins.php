<?php
/**
 * Game logins on Account Management (client launch chat's request, 2026-10-04, after 4273bf89): the game now logs in
 * with real sessions (`authType = "session"`) and the Lunaris Client's "Remember Me on This Device" keeps a device
 * token instead of a password. The box "Game Logins" shows the remembered devices (last use, the address shown in part)
 * and the open game login sessions, with a button "Log Out Everywhere" (pages/game-logins.php). Every password change
 * ends them too (endAll(): MyAAC's change password, both lost-account resets and the admin panel's password field).
 *
 * The tables belong to others: `account_sessions` is Canary's (id = SHA-256 of the session key, 24 hours), and
 * `lunaris_login_tokens` the login server's (made at its start; one row per device: at most 10 working an account, and
 * up to 20 ended ones kept a day as marks, D94). Only the times and the address are read here: never the ids, `chain`,
 * `previous_*`, `salt` or `password_check`. A missing table (an old database, the login server not started yet) counts
 * as nothing to show and nothing to end.
 */

namespace LunarisSite;

defined('MYAAC') or die('Direct access not allowed!');

final class GameLogins
{
	public const SESSIONS = 'account_sessions';
	public const DEVICES = 'lunaris_login_tokens';
	/** The session key for the "done" note after Log Out Everywhere (shown once on Account Management). */
	public const DONE = 'lunaris_game_logins_done';

	/**
	 * The account's remembered devices that still work, most recently used first: each ['created', 'last_used',
	 * 'expires' (unix times), 'address' (shown in part)]. [] when the table is missing.
	 */
	public static function devices(int $accountId): array
	{
		global $db;
		if ($accountId <= 0) {
			return [];
		}
		try {
			$rows = $db->query('SELECT `created`, `last_used`, `expires`, `last_ip` FROM `' . self::DEVICES . '` WHERE `account_id` = ' . $accountId
				. ' AND `expires` >= ' . time() . ' ORDER BY `last_used` DESC, `created` DESC')->fetchAll(\PDO::FETCH_ASSOC);
		} catch (\PDOException) {
			return [];
		}
		$devices = [];
		foreach ($rows as $row) {
			$devices[] = ['created' => (int)$row['created'], 'last_used' => (int)$row['last_used'], 'expires' => (int)$row['expires'],
				'address' => self::maskAddress((string)$row['last_ip'])];
		}
		return $devices;
	}

	/** The account's game login sessions still open (each lasts up to 24 hours); 0 when the table is missing. */
	public static function sessions(int $accountId): int
	{
		global $db;
		if ($accountId <= 0) {
			return 0;
		}
		try {
			return (int)$db->query('SELECT COUNT(*) FROM `' . self::SESSIONS . '` WHERE `account_id` = ' . $accountId . ' AND `expires` >= ' . time())->fetchColumn();
		} catch (\PDOException) {
			return 0;
		}
	}

	/**
	 * Ends every remembered device and every game login session of the account (expired rows too). Characters already
	 * in the game stay until they log out. Returns how many of each were still working; a missing table counts 0, and
	 * 'failed' => true is added when either could not be ended (the page then says to try again).
	 * The order matters (Astra review 04, A-02): the devices first, then the sessions. A Remember Me login stores its new
	 * session in the same transaction as its device's new token, holding the device's row (round 2, A-11), so the devices'
	 * delete either comes first and the login finds no device, or waits for that commit and the sessions' delete then
	 * ends the new session too.
	 *
	 * @return array{devices: int, sessions: int, failed?: bool}
	 */
	public static function endAll(int $accountId): array
	{
		$ended = ['devices' => 0, 'sessions' => 0];
		if ($accountId <= 0) {
			return $ended;
		}
		$ended['devices'] = count(self::devices($accountId));
		$ended['sessions'] = self::sessions($accountId);
		$devicesEnded = self::delete(self::DEVICES, $accountId);
		$sessionsEnded = self::delete(self::SESSIONS, $accountId);
		if (!$devicesEnded || !$sessionsEnded) {
			$ended['failed'] = true;
		}
		return $ended;
	}

	/**
	 * endAll() for a password change: never stops the change itself (a failure is logged). True when every device and
	 * game login ended; false tells the page to say so (Astra review 04, round 2, A-09: a failed delete was dropped here,
	 * and the pages said everything was logged out while a 24-hour game login could still enter the game).
	 */
	public static function endAfterPasswordChange(int $accountId, string $where): bool
	{
		try {
			return empty(self::endAll($accountId)['failed']);
		} catch (\Throwable $error) {
			log_append('lunaris-site.log', 'game logins after a password change (' . $where . '): ' . $error->getMessage());
			return false;
		}
	}

	/**
	 * What a password page says when the game logins could not all be ended: where to finish it. $loggedIn: the player is
	 * logged in on the website now (Change Password), else after a reset.
	 */
	public static function notEndedText(bool $loggedIn): string
	{
		// (MyAAC's own escapeHtml: this runs on pages where the plugin's Site class may not be loaded)
		return 'We could not log out every remembered device and game login just now. ' . ($loggedIn ? 'Please' : 'After you log in, please')
			. ' use Log Out Everywhere in Game Logins on <a href="' . escapeHtml(getLink('account/manage')) . '#Game+Logins">Account Management</a>.';
	}

	/**
	 * Deletes the account's rows of one table: true when they are gone (or the table is missing). A deadlock or a lock
	 * wait is tried again, twice (Astra review 04: a game login replacing its device's token at that moment holds the row,
	 * and the delete was the one rolled back, so the device and a new session survived "Log Out Everywhere"). Each try
	 * waits at most 3 seconds for a lock (the server's default is 50: three tries would outlast the page).
	 */
	private static function delete(string $table, int $accountId): bool
	{
		global $db;
		for ($try = 1; ; $try++) {
			try {
				$db->exec('SET STATEMENT innodb_lock_wait_timeout = 3 FOR DELETE FROM `' . $table . '` WHERE `account_id` = ' . $accountId);
				return true;
			} catch (\PDOException $error) {
				$code = (int)($error->errorInfo[1] ?? 0);
				if (($code === 1213 || $code === 1205) && $try < 3) {
					usleep(100000);
					continue;
				}
				// a missing table has nothing to end; anything else is worth a line in the log
				if (str_contains($error->getMessage(), "doesn't exist") || str_contains($error->getMessage(), '1146')) {
					return true;
				}
				log_append('lunaris-site.log', 'game logins: ' . $table . ': ' . $error->getMessage());
				return false;
			}
		}
	}

	/** An address shown in part: 203.0.113.x for IPv4, the first three groups for IPv6 (2001:db8:85a3:x), else "unknown". */
	public static function maskAddress(string $address): string
	{
		$address = trim($address);
		if (filter_var($address, FILTER_VALIDATE_IP, FILTER_FLAG_IPV4)) {
			return implode('.', array_slice(explode('.', $address), 0, 3)) . '.x';
		}
		if (filter_var($address, FILTER_VALIDATE_IP, FILTER_FLAG_IPV6)) {
			$packed = inet_pton($address);
			if ($packed !== false) {
				$groups = array_slice(str_split(bin2hex($packed), 4), 0, 3);
				return implode(':', array_map(static fn(string $g): string => ltrim($g, '0') ?: '0', $groups)) . ':x';
			}
		}
		return 'unknown';
	}

	/** The box's content (Account Management and /game-logins). */
	public static function content(int $accountId): string
	{
		$devices = self::devices($accountId);
		$sessions = self::sessions($accountId);
		$html = '';
		$done = getSession(self::DONE);
		if (is_array($done)) {
			unsetSession(self::DONE);
			$html .= empty($done['failed'])
				? '<div class="lx-alert lx-alert--success" role="status">' . Site::e(self::doneText($done)) . '</div>'
				: '<div class="lx-alert lx-alert--error" role="alert">' . Site::e(self::doneText($done)) . '</div>';
		}
		// wording review W-17: "session" is a technical word; the meaning is unchanged
		$html .= '<p class="lx-gamelogins__lead">These can enter the game without your password.</p>'
			. '<h3 class="lx-gamelogins__head">Remembered Devices: ' . count($devices) . '</h3>';
		if ($devices) {
			$html .= '<ul class="lx-gamelogins__list">';
			foreach ($devices as $device) {
				$html .= '<li>Last used <b>' . Site::e(date('j M Y', $device['last_used'] ?: $device['created'])) . '</b> from '
					. Site::e($device['address']) . '<small class="lx-muted"> · remembered until ' . Site::e(date('j M Y', $device['expires'])) . '</small></li>';
			}
			$html .= '</ul>';
		} else {
			$html .= '<p class="lx-muted">None. A device is remembered when you tick "Remember Me on This Device" in the Lunaris Client.</p>';
		}
		$html .= '<h3 class="lx-gamelogins__head">Recent Game Logins: ' . $sessions . '</h3>'
			. '<p class="lx-muted">Each game login stays valid for up to 24 hours.</p>';
		if ($devices || $sessions > 0) {
			$html .= '<form class="lx-gamelogins__form" action="' . Site::e(getLink('game-logins')) . '" method="post">' . csrf(true)
				. '<button type="submit" class="lx-btn lx-btn--gold">Log Out Everywhere</button>'
				. '<p class="lx-gamelogins__note">Forgets every remembered device and ends every recent game login. Characters already in the game stay until they log out. Changing your password does this too.</p>'
				. '</form>';
		}
		return '<div class="lx-gamelogins">' . $html . '</div>';
	}

	/** The box with its title and jump target. */
	public static function box(int $accountId): string
	{
		return Site::box(Site::picture('item', 2972, 24) . 'Game Logins', self::content($accountId), 'game-logins');
	}

	/** @param array{devices?: int, sessions?: int, failed?: bool} $ended */
	public static function doneText(array $ended): string
	{
		if (!empty($ended['failed'])) {
			return 'Log Out Everywhere could not finish just now. Please try again.';
		}
		$devices = (int)($ended['devices'] ?? 0);
		$sessions = (int)($ended['sessions'] ?? 0);
		return 'Logged out everywhere: ' . $devices . ' remembered ' . ($devices === 1 ? 'device' : 'devices') . ' forgotten and '
			. $sessions . ' game ' . ($sessions === 1 ? 'login' : 'logins') . ' ended.';
	}
}
