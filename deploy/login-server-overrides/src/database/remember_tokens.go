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
//   - At most 10 devices an account: the least recently used goes first.
// "Log Out Everywhere" on the website deletes the account's rows here and in account_sessions.

const (
	RememberTokenLifetime = 30 * 24 * time.Hour
	RememberTokenMaxAge   = 180 * 24 * time.Hour
	RememberTokenGrace    = 2 * time.Minute
	RememberTokenDevices  = 10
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
	"PRIMARY KEY (`id`)," +
	"KEY `lunaris_login_tokens_account` (`account_id`)," +
	"KEY `lunaris_login_tokens_previous` (`previous_id`)," +
	"KEY `lunaris_login_tokens_chain` (`chain`)," +
	"CONSTRAINT `lunaris_login_tokens_account_fk` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`) ON DELETE CASCADE" +
	") ENGINE=InnoDB DEFAULT CHARSET=utf8"

// EnsureRememberTokens makes the table when it is missing (the login server's start).
func EnsureRememberTokens(db *sql.DB) error {
	if db == nil {
		return errors.New("database connection is nil")
	}
	_, err := db.Exec(createRememberTokensTable)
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
// has it; "" checks nothing).
func CreateRememberToken(ctx context.Context, db *sql.DB, accountID uint32, ip string, now time.Time, authHash string) (string, error) {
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

	tx, err := db.BeginTx(ctx, nil)
	if err != nil {
		return "", err
	}
	defer tx.Rollback()

	var passwordHash string
	if err := tx.QueryRowContext(ctx, "SELECT `password` FROM `accounts` WHERE `id` = ? FOR UPDATE", accountID).Scan(&passwordHash); err != nil {
		return "", err
	}
	if authHash != "" && !strings.EqualFold(passwordHash, authHash) {
		return "", ErrPasswordChangedDuringLogin
	}

	// at most RememberTokenDevices: the least recently used devices go first
	rows, err := tx.QueryContext(ctx, "SELECT `id` FROM `lunaris_login_tokens` WHERE `account_id` = ? ORDER BY `last_used` DESC, `created` DESC", accountID)
	if err != nil {
		return "", err
	}
	var ids []string
	for rows.Next() {
		var id string
		if err := rows.Scan(&id); err != nil {
			rows.Close()
			return "", err
		}
		ids = append(ids, id)
	}
	rows.Close()
	if err := rows.Err(); err != nil {
		return "", err
	}
	for i := RememberTokenDevices - 1; i < len(ids); i++ {
		if _, err := tx.ExecContext(ctx, "DELETE FROM `lunaris_login_tokens` WHERE `id` = ?", ids[i]); err != nil {
			return "", err
		}
	}

	if _, err := tx.ExecContext(ctx,
		"INSERT INTO `lunaris_login_tokens` (`id`, `account_id`, `chain`, `salt`, `password_check`, `created`, `last_used`, `expires`, `last_ip`) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
		HashToken(token), accountID, chain, salt, passwordCheck(salt, passwordHash), now.Unix(), now.Unix(), tokenExpiry(now, now), ip,
	); err != nil {
		return "", err
	}
	if err := tx.Commit(); err != nil {
		return "", err
	}
	return token, nil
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
// *serviceerrors.PublicError; when its insert fails, it comes with the account (an admin's answer carries a hint).
func UseRememberToken(ctx context.Context, db *sql.DB, email, token, ip string, now time.Time,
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
	grace := false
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
		if err != nil {
			return nil, "", "", err
		}
		if now.Unix() > row.previousUntil || row.previousIP != ip {
			return endCopiedDevice(ctx, tx, row, email, "the token it replaced, after its 2 minutes or from another address")
		}
		grace = true
	} else if err != nil {
		return nil, "", "", err
	}

	valid := sameAccount(row, email) && now.Unix() <= row.expires &&
		subtle.ConstantTimeCompare([]byte(row.passwordCheck), []byte(passwordCheck(row.salt, row.passwordHash))) == 1
	if !valid {
		if !sameAccount(row, email) {
			// a token offered for another e-mail: nothing changes for the real device
			return nil, "", "", ErrRememberTokenInvalid
		}
		// expired, or the password changed: this device's token ends
		if _, err := tx.ExecContext(ctx, "DELETE FROM `lunaris_login_tokens` WHERE `chain` = ?", row.chain); err != nil {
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
	if grace {
		// the reply with the newest token was lost: a new one replaces it; the token presented keeps its grace
		_, err = tx.ExecContext(ctx,
			"UPDATE `lunaris_login_tokens` SET `id` = ?, `last_used` = ?, `expires` = ?, `last_ip` = ? WHERE `id` = ?",
			HashToken(next), now.Unix(), tokenExpiry(created, now), ip, row.id)
	} else {
		_, err = tx.ExecContext(ctx,
			"UPDATE `lunaris_login_tokens` SET `id` = ?, `previous_id` = ?, `previous_until` = ?, `previous_ip` = ?, `last_used` = ?, `expires` = ?, `last_ip` = ? WHERE `id` = ?",
			HashToken(next), hash, now.Add(RememberTokenGrace).Unix(), ip, now.Unix(), tokenExpiry(created, now), ip, row.id)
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

// endCopiedDevice: a token used again after it was replaced looks copied. The device's tokens end, and so does every game
// session of the account (whoever used the copy may hold one; the player logs in with the password again). Only for its
// own e-mail (the clients always send it with the token): a token or chain offered for another changes nothing. The
// device's last address and time go to the log (the evidence: the row that held them is gone after this; Astra 04).
func endCopiedDevice(ctx context.Context, tx *sql.Tx, row *tokenRow, email, which string) (*Account, string, string, error) {
	if !sameAccount(row, email) {
		return nil, "", "", ErrRememberTokenInvalid
	}
	if _, err := tx.ExecContext(ctx, "DELETE FROM `lunaris_login_tokens` WHERE `chain` = ?", row.chain); err != nil {
		return nil, "", "", err
	}
	if _, err := tx.ExecContext(ctx, "DELETE FROM `account_sessions` WHERE `account_id` = ?", row.accountID); err != nil {
		return nil, "", "", err
	}
	if err := tx.Commit(); err != nil {
		return nil, "", "", err
	}
	logger.Warn(fmt.Sprintf("Remember Me: account %d's device was ended as copied (%s); it was last used from [%s] at %s",
		row.accountID, which, row.lastIP, time.Unix(row.lastUsed, 0).UTC().Format("2006-01-02 15:04:05 UTC")))
	return &row.account, "", "", ErrRememberTokenReused
}

// ForgetRememberToken ends the device a token belongs to (the client's "Forget This Device"; any token of the chain, an
// older one too since every token starts with its chain: Astra 04).
func ForgetRememberToken(ctx context.Context, db *sql.DB, token string) error {
	if !rememberTokenFormat.MatchString(token) {
		return nil
	}
	hash := HashToken(token)
	var chain string
	err := db.QueryRowContext(ctx, "SELECT `chain` FROM `lunaris_login_tokens` WHERE `id` = ? OR `previous_id` = ? OR `chain` = ? LIMIT 1",
		hash, hash, token[:rememberTokenChainLength]).Scan(&chain)
	if errors.Is(err, sql.ErrNoRows) {
		return nil
	}
	if err != nil {
		return err
	}
	_, err = db.ExecContext(ctx, "DELETE FROM `lunaris_login_tokens` WHERE `chain` = ?", chain)
	return err
}

// PruneLoginRows deletes game sessions and tokens that ended (the login server, once an hour).
func PruneLoginRows(ctx context.Context, db *sql.DB, now time.Time) error {
	if _, err := db.ExecContext(ctx, "DELETE FROM `account_sessions` WHERE `expires` < ?", now.Unix()); err != nil {
		return err
	}
	_, err := db.ExecContext(ctx, "DELETE FROM `lunaris_login_tokens` WHERE `expires` < ?", now.Unix())
	return err
}
