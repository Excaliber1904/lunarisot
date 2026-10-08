package database

import (
	"context"
	"crypto/rand"
	"crypto/sha256"
	"crypto/subtle"
	"database/sql"
	"encoding/hex"
	"errors"
	"fmt"
	"regexp"
	"strings"
	"time"

	mysqlDriver "github.com/go-sql-driver/mysql"
	"github.com/opentibiabr/login-server/src/logger"
)

// LunarisOT (client launch chat, 2026-10-04; brief Security 11, owner D74): "Remember Me on This Device" for the Lunaris
// Client. A token is 64 hex digits, handed to the client once and kept here only as its SHA-256: its device's chain (32
// hex digits, the same for every token of the device, kept here in plain) and 32 random ones (see the copies below).
//   - It logs in to the game only: the website never reads this table, and a token cannot change a password or an
//     e-mail.
//   - It lasts 30 days from its last use, and never more than 180 days from the login with the password that made it.
//   - Every use replaces it. The token it replaced still works for 2 minutes from the same address (a reply lost on a
//     bad connection must not lock the player out); used later or from elsewhere it looks copied, and that device's
//     tokens end, and so do the account's game sessions (the copier's too; the player logs in with the password again).
//   - A token is its device's chain (32 hex digits, the same for every token of the device) and 32 random hex digits,
//     so ANY older token of a device that still exists counts as a copy, not only the one just replaced (Astra review 04,
//     A-01: a thief who used a copied token twice left no trace of it, and the owner's next use found nothing). A copy
//     ends the device only when offered for its own e-mail (the clients always send it; a chain alone ends nothing),
//     and the device's last address and time go to the log first (the evidence). A restored database empties both
//     tables (deploy/linux/restore.sh), so a token newer than the backup is never taken for a copy.
//   - A password change ends every token: each row keeps SHA-256(its salt + the account's password hash), checked at use.
//     A token (and a game session) is made only while the account still has the password the login was checked against,
//     so a change during the login can't leave one behind (security review, 2026-10-04).
//   - A device that ends (Forget This Device, its expiry, a password change seen at its use) keeps its row for 24 hours as
//     a hidden mark, its `expires` set to the moment it ended (owner D94, Astra 04 A-08: a thief who forgot the stolen
//     device left no trace, and kept the game session the stolen token had made). An older token of it presented later,
//     at a login or as a forget, is still a copy, so every game session of the account ends; a game session lasts 24
//     hours, so none made by the device outlives its mark. A copy found deletes the row at once (the account's sessions
//     end with it).
//   - At most 10 working devices an account: a password login with Remember Me ends the least recently used past them,
//     and each keeps its mark like any device that ends. Marks never count (owner D94, refined 2026-10-08, Astra 04 B-10:
//     the cap deleted the oldest rows, marks first, so the owner's own password login could take a thief's mark before
//     the client sent its old token as a forget, and the thief kept the game session). An account keeps at most 20 marks:
//     past them that login deletes the oldest (B-10's review: a bound on the rows one password can add).
//   - The token a device replaced, forgotten while the device still works, also ends the game session that replacement
//     made (`previous_session`; owner D94, refined 2026-10-08, Astra 04 B-10). Our client forgets such a token only once
//     no window can still get that sign-in's answer (a sign-in whose answer never came; Astra 04 A-14), so that session is
//     a thief's who used a copied token once, or, rarely, a window's that could not write its new token down; a player's
//     own Forget This Device (the device's current token) still ends no game session. A lost reply's grace, which
//     replaces that token again, ends the session the replacement before it made.
// "Log Out Everywhere" on the website deletes the account's rows here and in account_sessions.

const (
	RememberTokenLifetime = 30 * 24 * time.Hour
	RememberTokenMaxAge   = 180 * 24 * time.Hour
	RememberTokenGrace    = 2 * time.Minute
	RememberTokenDevices  = 10
	// the marks an account keeps (B-10's review): past them, a password login with Remember Me deletes the oldest
	RememberTokenMarks = 20
	// an ended device's mark (owner D94): a game session's 24 hours, since every session the device made ends within 24
	// hours of the device's end; the minute covers its end being written a second early (endDevice). The hourly prune
	// only ever deletes it later
	RememberTokenMark = 24*time.Hour + time.Minute
)

var (
	ErrRememberTokenInvalid = errors.New("remember token unknown, expired or no longer valid")
	ErrRememberTokenReused  = errors.New("remember token used again after it was replaced: the device's tokens end")
)

var rememberTokenFormat = regexp.MustCompile(`^[0-9a-f]{64}$`)

// a token's first 32 hex digits: its device's chain
const rememberTokenChainLength = 32

var rememberTokenChainFormat = regexp.MustCompile(`^[0-9a-f]{32}$`)

// newTokenFor makes a device's next token: its chain and 32 random hex digits (a chain that is no 32 hex digits, which
// only a hand-made row could have, gets a token of 64 random digits)
func newTokenFor(chain string) (string, error) {
	if !rememberTokenChainFormat.MatchString(chain) {
		return randomHex(32)
	}
	secret, err := randomHex(16)
	if err != nil {
		return "", err
	}
	return chain + secret, nil
}

const createRememberTokensTable = "CREATE TABLE IF NOT EXISTS `lunaris_login_tokens` (" +
	"`id` CHAR(64) NOT NULL," + // SHA-256 of the current token
	"`account_id` INT UNSIGNED NOT NULL," +
	"`chain` CHAR(32) NOT NULL," + // one device: stays the same from token to token
	"`previous_id` CHAR(64) NULL DEFAULT NULL," + // SHA-256 of the token this one replaced
	"`previous_until` INT UNSIGNED NOT NULL DEFAULT 0," +
	"`previous_ip` VARCHAR(45) NOT NULL DEFAULT ''," +
	"`salt` CHAR(32) NOT NULL," +
	"`password_check` CHAR(64) NOT NULL," + // SHA-256(salt + accounts.password)
	"`created` INT UNSIGNED NOT NULL," +
	"`last_used` INT UNSIGNED NOT NULL," +
	"`expires` INT UNSIGNED NOT NULL," +
	"`last_ip` VARCHAR(45) NOT NULL DEFAULT ''," +
	"`previous_session` CHAR(64) NULL DEFAULT NULL," + // the game session the token in previous_id was replaced for (B-10)
	"PRIMARY KEY (`id`)," +
	"KEY `lunaris_login_tokens_account` (`account_id`)," +
	"KEY `lunaris_login_tokens_previous` (`previous_id`)," +
	"KEY `lunaris_login_tokens_chain` (`chain`)," +
	"CONSTRAINT `lunaris_login_tokens_account_fk` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`) ON DELETE CASCADE" +
	") ENGINE=InnoDB DEFAULT CHARSET=utf8"

// EnsureRememberTokens makes the table when it is missing, and its column previous_session on a table made before it
// (the login server's start, before its HTTP side listens: Astra 04 B-10). Each statement waits at most 2 seconds for
// the table (the start must never hang behind a held table), and the column is added in place or not at all (INSTANT: a
// nullable last column, no copy of the table); a table that is busy is tried again by the housekeeping.
func EnsureRememberTokens(ctx context.Context, db *sql.DB) error {
	if db == nil {
		return errors.New("database connection is nil")
	}
	if _, err := db.ExecContext(ctx, "SET STATEMENT lock_wait_timeout = 2 FOR "+createRememberTokensTable); err != nil {
		return err
	}
	var found int
	err := db.QueryRowContext(ctx, "SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() "+
		"AND TABLE_NAME = 'lunaris_login_tokens' AND COLUMN_NAME = 'previous_session'").Scan(&found)
	if err != nil || found > 0 {
		return err
	}
	_, err = db.ExecContext(ctx, "SET STATEMENT lock_wait_timeout = 2 FOR "+
		"ALTER TABLE `lunaris_login_tokens` ADD COLUMN IF NOT EXISTS `previous_session` CHAR(64) NULL DEFAULT NULL, ALGORITHM = INSTANT")
	return err
}

// EnsureSessionIndex (Astra review 04, X-03): Canary's account_sessions has no index on account_id, so every DELETE by
// account (a copied token, Log Out Everywhere, a password change) scanned the whole table and locked every row, holding
// up every other login's session insert until it committed. Made when missing (the login server's start), waiting at
// most 2 seconds for the table's lock (a statement queued for it holds up the session inserts behind it).
func EnsureSessionIndex(ctx context.Context, db *sql.DB) error {
	if db == nil {
		return errors.New("database connection is nil")
	}
	// (any index that starts with account_id will do: one Canary's schema may add some day too)
	var found int
	err := db.QueryRowContext(ctx, "SELECT COUNT(*) FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE() "+
		"AND TABLE_NAME = 'account_sessions' AND COLUMN_NAME = 'account_id' AND SEQ_IN_INDEX = 1").Scan(&found)
	if err != nil || found > 0 {
		return err
	}
	// (built online, or not at all: never a copy of the table that would stop every login while it runs)
	_, err = db.ExecContext(ctx, "SET STATEMENT lock_wait_timeout = 2 FOR "+
		"CREATE INDEX IF NOT EXISTS `account_sessions_account` ON `account_sessions` (`account_id`) ALGORITHM = INPLACE LOCK = NONE")
	return err
}

// HashToken is the hex SHA-256 the tables keep for a token or session key.
func HashToken(token string) string {
	sum := sha256.Sum256([]byte(token))
	return hex.EncodeToString(sum[:])
}

func randomHex(bytes int) (string, error) {
	raw := make([]byte, bytes)
	if _, err := rand.Read(raw); err != nil {
		return "", err
	}
	return hex.EncodeToString(raw), nil
}

func passwordCheck(salt, passwordHash string) string {
	return HashToken(salt + passwordHash)
}

func tokenExpiry(created, now time.Time) int64 {
	expires := now.Add(RememberTokenLifetime)
	if limit := created.Add(RememberTokenMaxAge); expires.After(limit) {
		expires = limit
	}
	return expires.Unix()
}

// AccountIDBySession finds the account a game session was just made for (the login answer carries only the key).
func AccountIDBySession(ctx context.Context, db *sql.DB, sessionKey string) (uint32, error) {
	var id uint32
	err := db.QueryRowContext(ctx, "SELECT `account_id` FROM `account_sessions` WHERE `id` = ?", HashToken(sessionKey)).Scan(&id)
	return id, err
}

// CreateRememberToken starts a device for an account that just logged in with its password, and returns its token.
// authHash: the password hash the login was checked against (ErrPasswordChangedDuringLogin when the account no longer
// has it; "" checks nothing). clock gives the time, read once the account's row is locked (the cap judges the devices
// by it: Astra 04 A-12's review).
func CreateRememberToken(ctx context.Context, db *sql.DB, accountID uint32, ip string, clock func() time.Time, authHash string) (string, error) {
	chain, err := randomHex(16)
	if err != nil {
		return "", err
	}
	token, err := newTokenFor(chain)
	if err != nil {
		return "", err
	}
	salt, err := randomHex(16)
	if err != nil {
		return "", err
	}
	if err := retryDeadlock(ctx, func() error {
		return storeRememberToken(ctx, db, accountID, ip, clock, authHash, chain, token, salt)
	}); err != nil {
		return "", err
	}
	return token, nil
}

// storeRememberToken: CreateRememberToken's transaction
func storeRememberToken(ctx context.Context, db *sql.DB, accountID uint32, ip string, clock func() time.Time, authHash, chain, token, salt string) error {
	tx, err := db.BeginTx(ctx, nil)
	if err != nil {
		return err
	}
	defer tx.Rollback()

	var passwordHash string
	if err := tx.QueryRowContext(ctx, "SELECT `password` FROM `accounts` WHERE `id` = ? FOR UPDATE", accountID).Scan(&passwordHash); err != nil {
		return err
	}
	if authHash != "" && !strings.EqualFold(passwordHash, authHash) {
		return ErrPasswordChangedDuringLogin
	}
	// (the time, now that the account's row is locked: a device that ended while this login waited is no working one)
	now := clock()

	// at most RememberTokenDevices working devices: the least recently used past them end, each keeping its mark for a
	// day like any device that ends; marks never count (owner D94, refined 2026-10-08, Astra 04 B-10)
	rows, err := tx.QueryContext(ctx, "SELECT `id` FROM `lunaris_login_tokens` WHERE `account_id` = ? AND `expires` >= ? ORDER BY `last_used` DESC, `created` DESC",
		accountID, now.Unix())
	if err != nil {
		return err
	}
	var ids []string
	for rows.Next() {
		var id string
		if err := rows.Scan(&id); err != nil {
			rows.Close()
			return err
		}
		ids = append(ids, id)
	}
	rows.Close()
	if err := rows.Err(); err != nil {
		return err
	}
	for i := RememberTokenDevices - 1; i < len(ids); i++ {
		// (endDevice's end, by the row: a second before now)
		if _, err := tx.ExecContext(ctx, "UPDATE `lunaris_login_tokens` SET `expires` = LEAST(`expires`, ?) WHERE `id` = ?", now.Unix()-1, ids[i]); err != nil {
			return err
		}
	}
	// ... and at most RememberTokenMarks marks: past them the oldest go (B-10's review: with marks out of the cap, a script
	// with the account's password could add one a login, each kept a day; a player ends a few devices a day, and a thief
	// who holds only a token can end one)
	marks, err := tx.QueryContext(ctx, "SELECT `id` FROM `lunaris_login_tokens` WHERE `account_id` = ? AND `expires` < ? ORDER BY `expires` DESC, `id`",
		accountID, now.Unix())
	if err != nil {
		return err
	}
	var markIDs []string
	for marks.Next() {
		var id string
		if err := marks.Scan(&id); err != nil {
			marks.Close()
			return err
		}
		markIDs = append(markIDs, id)
	}
	marks.Close()
	if err := marks.Err(); err != nil {
		return err
	}
	for i := RememberTokenMarks; i < len(markIDs); i++ {
		if _, err := tx.ExecContext(ctx, "DELETE FROM `lunaris_login_tokens` WHERE `id` = ?", markIDs[i]); err != nil {
			return err
		}
	}

	if _, err := tx.ExecContext(ctx,
		"INSERT INTO `lunaris_login_tokens` (`id`, `account_id`, `chain`, `salt`, `password_check`, `created`, `last_used`, `expires`, `last_ip`) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
		HashToken(token), accountID, chain, salt, passwordCheck(salt, passwordHash), now.Unix(), now.Unix(), tokenExpiry(now, now), ip,
	); err != nil {
		return err
	}
	return tx.Commit()
}

// deadlockRetries: how many more times a token transaction runs after MariaDB ended it as a deadlock (Astra 04 B-09)
const deadlockRetries = 2

// isDeadlock: MariaDB ended the transaction as a deadlock (1213), and that rolls the whole transaction back
func isDeadlock(err error) bool {
	var mysqlErr *mysqlDriver.MySQLError
	return errors.As(err, &mysqlErr) && mysqlErr.Number == 1213
}

// retryDeadlock runs a token transaction, and again when MariaDB ended it as a deadlock: at most deadlockRetries more
// times, a moment apart, while ctx lasts (Astra 04 B-09: a device and the account are locked in either order, by a token
// login and by a password login making the 11th device, and the hourly prune scans the table; the login that lost
// answered an error, and the client then forgot its device). Nothing else is tried again: only a deadlock leaves nothing
// of the transaction behind
func retryDeadlock(ctx context.Context, run func() error) error {
	for try := 0; ; try++ {
		err := run()
		if try >= deadlockRetries || !isDeadlock(err) || ctx.Err() != nil {
			return err
		}
		select {
		case <-ctx.Done():
			return err
		case <-time.After(time.Duration(try+1) * 20 * time.Millisecond):
		}
	}
}

type tokenRow struct {
	id            string
	accountID     uint32
	chain         string
	previousUntil int64
	previousIP    string
	salt          string
	passwordCheck string
	created       int64
	lastUsed      int64
	expires       int64
	lastIP        string
	account       Account
	accountName   string
	passwordHash  string
}

const tokenRowQuery = "SELECT t.`id`, t.`account_id`, t.`chain`, t.`previous_until`, t.`previous_ip`, t.`salt`, " +
	"t.`password_check`, t.`created`, t.`last_used`, t.`expires`, t.`last_ip`, a.`email`, a.`name`, a.`password`, a.`type`, " +
	"a.`premdays`, a.`lastday` " +
	"FROM `lunaris_login_tokens` t INNER JOIN `accounts` a ON a.`id` = t.`account_id` WHERE t.`%s` = ? FOR UPDATE"

func scanTokenRow(row *sql.Row) (*tokenRow, error) {
	var r tokenRow
	err := row.Scan(&r.id, &r.accountID, &r.chain, &r.previousUntil, &r.previousIP, &r.salt, &r.passwordCheck,
		&r.created, &r.lastUsed, &r.expires, &r.lastIP, &r.account.Email, &r.accountName, &r.passwordHash, &r.account.Type,
		&r.account.PremDays, &r.account.LastDay)
	if err != nil {
		return nil, err
	}
	r.account.ID = r.accountID
	return &r, nil
}

// sameAccount: the e-mail (or account name: the login takes either) the player typed is the token's account's
func sameAccount(row *tokenRow, email string) bool {
	email = strings.ToLower(strings.TrimSpace(email))
	return email != "" && (strings.ToLower(row.account.Email) == email || strings.ToLower(row.accountName) == email)
}

// UseRememberToken checks a token for the e-mail it was made for, replaces it and makes the login's game session: the
// account, the new token and the session's key. ErrRememberTokenInvalid / ErrRememberTokenReused mean "log in with the
// password". beforeReplacing (may be nil) runs for a good token inside this transaction, before the new token is
// written: its error ends the login with the token as it was (Astra 04: a login that failed after the replacement left
// the client the old token, a copy two minutes on). The game session is stored in this transaction too (Astra 04 A-11:
// it was made after the commit, so a session that failed left the client a token already replaced): one commit makes
// both, and a failure before it leaves the device as it was. A session that can't be stored is a
// *serviceerrors.PublicError; when its insert fails, it comes with the account (an admin's answer carries a hint). A
// deadlock is tried again (retryDeadlock), beforeReplacing with it. clock gives the time (time.Now; a test's own): read
// once the device's row is locked, on every try (Astra 04 A-12)
func UseRememberToken(ctx context.Context, db *sql.DB, email, token, ip string, clock func() time.Time,
	beforeReplacing func(tx *sql.Tx, acc *Account) error) (acc *Account, next string, sessionKey string, err error) {
	err = retryDeadlock(ctx, func() error {
		var tryErr error
		acc, next, sessionKey, tryErr = useRememberToken(ctx, db, email, token, ip, clock, beforeReplacing)
		return tryErr
	})
	return acc, next, sessionKey, err
}

// useRememberToken: UseRememberToken's transaction
func useRememberToken(ctx context.Context, db *sql.DB, email, token, ip string, clock func() time.Time,
	beforeReplacing func(tx *sql.Tx, acc *Account) error) (*Account, string, string, error) {
	if !rememberTokenFormat.MatchString(token) {
		return nil, "", "", ErrRememberTokenInvalid
	}
	hash := HashToken(token)

	tx, err := db.BeginTx(ctx, nil)
	if err != nil {
		return nil, "", "", err
	}
	defer tx.Rollback()

	row, err := scanTokenRow(tx.QueryRowContext(ctx, fmt.Sprintf(tokenRowQuery, "id"), hash))
	replaced := false
	if errors.Is(err, sql.ErrNoRows) {
		// the token this device had before? within the grace from the same address, else a copy
		row, err = scanTokenRow(tx.QueryRowContext(ctx, fmt.Sprintf(tokenRowQuery, "previous_id"), hash))
		if errors.Is(err, sql.ErrNoRows) {
			// an older token of a device that still exists (Astra 04 A-01): a copy
			row, err = scanTokenRow(tx.QueryRowContext(ctx, fmt.Sprintf(tokenRowQuery, "chain"), token[:rememberTokenChainLength]))
			if errors.Is(err, sql.ErrNoRows) {
				return nil, "", "", ErrRememberTokenInvalid
			}
			if err != nil {
				return nil, "", "", err
			}
			return endCopiedDevice(ctx, tx, row, email, "an older token of the device")
		}
		replaced = true
	}
	if err != nil {
		return nil, "", "", err
	}
	// (Astra 04 A-12) the time, now that the device's row is locked: a forget that committed while this login waited for
	// it (or for a connection, or between two tries) is judged by a time after it, never by the login's start, which made
	// the forgotten device work again
	now := clock()
	grace := false
	if replaced {
		if now.Unix() > row.previousUntil || row.previousIP != ip {
			return endCopiedDevice(ctx, tx, row, email, "the token it replaced, after its 2 minutes or from another address")
		}
		// (D94, the owner 2026-10-07: a device that has ended takes no lost reply's grace; our client never sends a token
		// twice, so this is the thief's address, a shared one, after the thief forgot the device)
		if now.Unix() > row.expires {
			return endCopiedDevice(ctx, tx, row, email, "the token it replaced, sent again after the device ended")
		}
		grace = true
	}

	valid := sameAccount(row, email) && now.Unix() <= row.expires &&
		subtle.ConstantTimeCompare([]byte(row.passwordCheck), []byte(passwordCheck(row.salt, row.passwordHash))) == 1
	if !valid {
		if !sameAccount(row, email) {
			// a token offered for another e-mail: nothing changes for the real device
			return nil, "", "", ErrRememberTokenInvalid
		}
		// expired, or the password changed: this device ends, and keeps its mark (D94: presenting its last token again
		// can't wipe the mark that catches an older one)
		if err := endDevice(ctx, tx, row.chain, now); err != nil {
			return nil, "", "", err
		}
		if err := tx.Commit(); err != nil {
			return nil, "", "", err
		}
		return nil, "", "", ErrRememberTokenInvalid
	}

	if beforeReplacing != nil {
		if err := beforeReplacing(tx, &row.account); err != nil {
			return nil, "", "", err
		}
	}

	next, err := newTokenFor(row.chain)
	if err != nil {
		return nil, "", "", err
	}
	sessionKey, sessionID, sessionExpires, err := newSessionKey(now)
	if err != nil {
		return nil, "", "", err
	}
	created := time.Unix(row.created, 0)
	// (the device keeps the id of the game session this replacement makes, previous_session: a forget of the token it
	// replaced, while the device still works, ends that session; owner D94, refined 2026-10-08, Astra 04 B-10)
	if grace {
		// the reply with the newest token was lost: a new one replaces it; the token presented keeps its grace. The game
		// session the lost reply carried goes, as nobody got it (our client never sends a token again, so this is
		// another client's, a thief's from the same address)
		if _, err := tx.ExecContext(ctx, "SET STATEMENT innodb_lock_wait_timeout = 3 FOR "+
			"DELETE FROM `account_sessions` WHERE `id` = (SELECT `previous_session` FROM `lunaris_login_tokens` WHERE `id` = ?)", row.id); err != nil {
			return nil, "", "", err
		}
		_, err = tx.ExecContext(ctx,
			"UPDATE `lunaris_login_tokens` SET `id` = ?, `last_used` = ?, `expires` = ?, `last_ip` = ?, `previous_session` = ? WHERE `id` = ?",
			HashToken(next), now.Unix(), tokenExpiry(created, now), ip, sessionID, row.id)
	} else {
		_, err = tx.ExecContext(ctx,
			"UPDATE `lunaris_login_tokens` SET `id` = ?, `previous_id` = ?, `previous_until` = ?, `previous_ip` = ?, `last_used` = ?, `expires` = ?, `last_ip` = ?, `previous_session` = ? WHERE `id` = ?",
			HashToken(next), hash, now.Add(RememberTokenGrace).Unix(), ip, now.Unix(), tokenExpiry(created, now), ip, sessionID, row.id)
	}
	if err != nil {
		return nil, "", "", err
	}
	// (the device's row and the account's row are locked since the lookup: no copy check, Log Out Everywhere or
	// password change can end the device between the new token and this session. Its own lock wait of 3 seconds, a
	// session's time before A-11: a held account_sessions never keeps both rows locked for the whole login)
	if _, err := tx.ExecContext(ctx, "SET STATEMENT innodb_lock_wait_timeout = 3 FOR "+insertSessionStatement, sessionID, row.accountID, sessionExpires); err != nil {
		return &row.account, "", "", sessionError(err)
	}
	if err := tx.Commit(); err != nil {
		return nil, "", "", err
	}
	return &row.account, next, sessionKey, nil
}

// endCopiedDevice: a token used again after it was replaced looks copied (endCopy). Only for its own e-mail (the clients
// always send it with the token): a token or chain offered for another changes nothing.
func endCopiedDevice(ctx context.Context, tx *sql.Tx, row *tokenRow, email, which string) (*Account, string, string, error) {
	if !sameAccount(row, email) {
		return nil, "", "", ErrRememberTokenInvalid
	}
	if err := endCopy(ctx, tx, row, which); err != nil {
		return nil, "", "", err
	}
	return &row.account, "", "", ErrRememberTokenReused
}

// endCopy: a copied token was found. The device's tokens end, and so does every game session of the account (whoever
// used the copy may hold one; the player logs in with the password again). The device's last address and time go to the
// log (the evidence: the row that held them is gone after this; Astra 04)
func endCopy(ctx context.Context, tx *sql.Tx, row *tokenRow, which string) error {
	if _, err := tx.ExecContext(ctx, "DELETE FROM `lunaris_login_tokens` WHERE `chain` = ?", row.chain); err != nil {
		return err
	}
	if _, err := tx.ExecContext(ctx, "DELETE FROM `account_sessions` WHERE `account_id` = ?", row.accountID); err != nil {
		return err
	}
	if err := tx.Commit(); err != nil {
		return err
	}
	logger.Warn(fmt.Sprintf("Remember Me: account %d's device was ended as copied (%s); it was last used from [%s] at %s",
		row.accountID, which, row.lastIP, time.Unix(row.lastUsed, 0).UTC().Format("2006-01-02 15:04:05 UTC")))
	return nil
}

// endDevice: a device ends now, if it hasn't yet, and its row stays as its mark until the prune (owner D94). Its expiry
// only ever moves back, so a second forget can't stretch the mark
func endDevice(ctx context.Context, tx *sql.Tx, chain string, now time.Time) error {
	// (a second before now: the website lists a device while `expires` >= the time, D94 shows it gone at once)
	_, err := tx.ExecContext(ctx, "UPDATE `lunaris_login_tokens` SET `expires` = LEAST(`expires`, ?) WHERE `chain` = ?", now.Unix()-1, chain)
	return err
}

// ForgetRememberToken ends the device a token belongs to (the client's "Forget This Device"; any token of the chain, an
// older one too since every token starts with its chain: Astra 04). The device keeps its mark for a day (owner D94,
// Astra 04 A-08: deleting its row let a thief who forgot the stolen device keep the game session its token had made).
// A deadlock is tried again (retryDeadlock). clock gives the time, read once the device's row is locked (Astra 04 A-12).
func ForgetRememberToken(ctx context.Context, db *sql.DB, token string, clock func() time.Time) error {
	if !rememberTokenFormat.MatchString(token) {
		return nil
	}
	err := retryDeadlock(ctx, func() error {
		return forgetRememberToken(ctx, db, token, clock, true)
	})
	var busy previousSessionBusy
	if errors.As(err, &busy) {
		// (B-10's review) the device still ends, without that session: the client sends a forget once, and a held session
		// row (the hourly prune, Canary's start) must never cost the owner's forget of a stolen token. The session then
		// lasts out its 24 hours, as before B-10
		logger.Warn(fmt.Sprintf("Remember Me: account %d's device was forgotten by the token it replaced, but the game session that replacement made was held and stays (at most 24 hours)", busy.accountID))
		return retryDeadlock(ctx, func() error {
			return forgetRememberToken(ctx, db, token, clock, false)
		})
	}
	return err
}

// previousSessionBusy: the delete of the game session a device's last replacement made waited out its 3 seconds
type previousSessionBusy struct{ accountID uint32 }

func (e previousSessionBusy) Error() string {
	return fmt.Sprintf("account %d: the game session of the device's last replacement is held", e.accountID)
}

// isLockWaitTimeout: a statement waited longer than its lock wait (1205; by default only that statement is undone)
func isLockWaitTimeout(err error) bool {
	var mysqlErr *mysqlDriver.MySQLError
	return errors.As(err, &mysqlErr) && mysqlErr.Number == 1205
}

// forgetRememberToken: ForgetRememberToken's transaction, with a token login's locks (its device's row, then the
// account's). A token older than the device's current one is a copy, as at a login (the owner, 2026-10-07, D94: the
// client sends its old token as a forget whenever the player types the password, unticks Remember Me or forgets the
// device, so a thief who forgot the stolen device was never caught there): the token it replaced once the device has
// ended, or any older one. The token it replaced while the device still works ends the device and the game session that
// replacement made (previous_session; owner D94, refined 2026-10-08, Astra 04 B-10), no sign of a copy: a sign-in whose
// answer never came is forgotten that way (the client never sends such a token again), and a thief who used a copied
// token once and left the device working loses that session. A forget carries no e-mail, so
// the own-e-mail rule of a login's copy check can't apply. endSession false: that session is left (ForgetRememberToken's
// second try, after its delete waited out its 3 seconds).
func forgetRememberToken(ctx context.Context, db *sql.DB, token string, clock func() time.Time, endSession bool) error {
	hash := HashToken(token)
	tx, err := db.BeginTx(ctx, nil)
	if err != nil {
		return err
	}
	defer tx.Rollback()

	copied := ""
	replaced := false
	row, err := scanTokenRow(tx.QueryRowContext(ctx, fmt.Sprintf(tokenRowQuery, "id"), hash))
	if errors.Is(err, sql.ErrNoRows) {
		row, err = scanTokenRow(tx.QueryRowContext(ctx, fmt.Sprintf(tokenRowQuery, "previous_id"), hash))
		replaced = true
		if errors.Is(err, sql.ErrNoRows) {
			row, err = scanTokenRow(tx.QueryRowContext(ctx, fmt.Sprintf(tokenRowQuery, "chain"), token[:rememberTokenChainLength]))
			if errors.Is(err, sql.ErrNoRows) {
				return nil
			}
			copied = "an older token of the device, sent to forget it"
			replaced = false
		}
	}
	if err != nil {
		return err
	}
	// (Astra 04 A-12) the time, now that the device's row is locked: a forget that ended the device while this one waited
	// came first, so this one, when it sent the token the device replaced, is a copy (D94)
	now := clock()
	if replaced && now.Unix() > row.expires {
		copied = "the token it replaced, sent to forget it after the device ended"
	}
	if copied != "" {
		return endCopy(ctx, tx, row, copied)
	}
	if err := endDevice(ctx, tx, row.chain, now); err != nil {
		return err
	}
	if replaced && endSession {
		// (B-10) the game session the replacement of this token made (none for a row from before previous_session)
		if _, err := tx.ExecContext(ctx, "SET STATEMENT innodb_lock_wait_timeout = 3 FOR "+
			"DELETE FROM `account_sessions` WHERE `id` = (SELECT `previous_session` FROM `lunaris_login_tokens` WHERE `id` = ?)", row.id); err != nil {
			if isLockWaitTimeout(err) {
				return previousSessionBusy{row.accountID}
			}
			return err
		}
	}
	return tx.Commit()
}

// PruneLoginRows deletes game sessions that ended, and devices a day after they ended (their marks, D94: the login
// server, once an hour).
func PruneLoginRows(ctx context.Context, db *sql.DB, now time.Time) error {
	if _, err := db.ExecContext(ctx, "DELETE FROM `account_sessions` WHERE `expires` < ?", now.Unix()); err != nil {
		return err
	}
	_, err := db.ExecContext(ctx, "DELETE FROM `lunaris_login_tokens` WHERE `expires` < ?", now.Add(-RememberTokenMark).Unix())
	return err
}
