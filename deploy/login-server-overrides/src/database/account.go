package database

import (
	"context"
	"crypto/rand"
	"crypto/sha1"
	"crypto/sha256"
	"database/sql"
	"database/sql/driver"
	"encoding/hex"
	"errors"
	"fmt"
	"strings"
	"time"

	mysqlDriver "github.com/go-sql-driver/mysql"
	"github.com/opentibiabr/login-server/src/grpc/login_proto_messages"
	"github.com/opentibiabr/login-server/src/serviceerrors"
)

type Account struct {
	ID        uint32 `json:"id"`
	Email     string `json:"email"`
	Password  string `json:"password"`
	Type      uint32 `json:"type"`
	PremDays  uint32 `json:"premdays"`
	LastDay   uint32 `json:"lastday"`
	LastLogin uint32
	// LunarisOT (security review, 2026-10-04): the password hash this login was checked against. The game session (and
	// a Remember Me token) is made only while the account still has it, so a password changed during the login can't
	// leave one behind ("" for a login checked another way: no check). A Remember Me login makes its session in its
	// token's transaction instead (UseRememberToken, Astra 04 A-11)
	AuthHash string `json:"-"`
}

// ErrPasswordChangedDuringLogin: the password changed between the login's check and its game session or token
var ErrPasswordChangedDuringLogin = errors.New("the password changed during the login")

// PasswordHash is the hash the accounts table keeps for a password (Canary's SHA-1, lower-case hex)
func PasswordHash(password string) string {
	sum := sha1.Sum([]byte(password))
	return hex.EncodeToString(sum[:])
}

const accountTypeGameMaster = 4
const secondsInADay = 24 * 60 * 60
const sessionDuration = 24 * time.Hour
const sessionPersistenceTimeout = 3 * time.Second

var ErrAccountSessionStorageUnavailable = errors.New("account session persistence unavailable")

// LunarisOT (Astra review 04, A-05): ctx is the login's (its deadline and its client's going away end the read; upstream
// read without one, so a stalled database held logins and connections past the login's 10 seconds)
func (acc *Account) Authenticate(ctx context.Context, db *sql.DB) error {
	if db == nil {
		return serviceerrors.LoginService(
			serviceerrors.CodeDatabaseUnavailable,
			"DATABASE_UNAVAILABLE",
			errors.New("database connection is nil"),
		)
	}

	passwordHash := PasswordHash(acc.Password)

	statement :="SELECT id, type, premdays, lastday FROM accounts WHERE (email = ? OR name = ?) AND password = ?"

	err := db.QueryRowContext(ctx, statement, acc.Email, acc.Email, passwordHash).Scan(&acc.ID, &acc.Type, &acc.PremDays, &acc.LastDay)
	if err != nil {
		return err
	}
	acc.AuthHash = passwordHash

	return nil
}

func (acc *Account) GetGrpcSession(sessionKey string) *login_proto_messages.Session {
	return &login_proto_messages.Session{
		IsPremium:    acc.PremDays > 0,
		PremiumUntil: acc.GetPremiumTime(),
		SessionKey:   sessionKey,
		LastLogin:    acc.LastLogin,
	}
}

func (acc *Account) IsAdmin() bool {
	return acc != nil && acc.Type >= accountTypeGameMaster
}

func (acc *Account) CreateSession(ctx context.Context, db *sql.DB) (string, error) {
	if acc == nil {
		return "", serviceerrors.LoginService(
			serviceerrors.CodeSessionCreateFailed,
			"SESSION_CREATE_FAILED",
			errors.New("account is nil"),
		)
	}
	if db == nil {
		return "", serviceerrors.LoginService(
			serviceerrors.CodeDatabaseUnavailable,
			"DATABASE_UNAVAILABLE",
			errors.New("database connection is nil"),
		)
	}

	sessionKey, id, expires, err := newSessionKey(time.Now())
	if err != nil {
		return "", err
	}

	if ctx == nil {
		ctx = context.Background()
	}

	writeCtx, cancel := context.WithTimeout(ctx, sessionPersistenceTimeout)
	defer cancel()

	if err := insertSession(writeCtx, db, acc, id, expires); err != nil {
		// (a password changed during the login: answered as a wrong password)
		if errors.Is(err, ErrPasswordChangedDuringLogin) {
			return "", serviceerrors.InvalidCredentials()
		}
		return "", sessionError(err)
	}

	return sessionKey, nil
}

// insertSessionStatement stores a game session: the SHA-256 of its key, its account and when it ends
const insertSessionStatement = "INSERT INTO `account_sessions` (`id`, `account_id`, `expires`) VALUES (?, ?, ?)"

// newSessionKey: a new game session's key (handed to the client), the id the table keeps (its SHA-256) and when it ends.
// LunarisOT: split from CreateSession, which a Remember Me login no longer calls (UseRememberToken, Astra 04 A-11)
func newSessionKey(now time.Time) (key, id string, expires int64, err error) {
	raw := make([]byte, 32)
	if _, err := rand.Read(raw); err != nil {
		return "", "", 0, serviceerrors.LoginService(
			serviceerrors.CodeSessionCreateFailed,
			"SESSION_CREATE_FAILED",
			err,
		)
	}
	key = hex.EncodeToString(raw)
	hash := sha256.Sum256([]byte(key))
	return key, fmt.Sprintf("%x", hash), now.Add(sessionDuration).Unix(), nil
}

// sessionError: the answer for a game session that could not be stored (CreateSession, UseRememberToken)
func sessionError(err error) *serviceerrors.PublicError {
	if isMissingAccountSessionsTable(err) {
		return serviceerrors.LoginService(
			serviceerrors.CodeSessionStorageUnavailable,
			"SESSION_STORAGE_UNAVAILABLE",
			fmt.Errorf("%w: %v", ErrAccountSessionStorageUnavailable, err),
		)
	}
	return serviceerrors.LoginService(
		serviceerrors.CodeSessionCreateFailed,
		"SESSION_CREATE_FAILED",
		err,
	)
}

// insertSession stores a game session. With acc.AuthHash it does so in one transaction that holds the account row, and
// makes none when the password is no longer the one the login was checked against: the website saves a new password,
// then deletes the account's sessions, so a session made in between would have survived the change (security review,
// 2026-10-04).
func insertSession(ctx context.Context, db *sql.DB, acc *Account, id string, expires int64) error {
	if acc.AuthHash == "" {
		_, err := db.ExecContext(ctx, insertSessionStatement, id, acc.ID, expires)
		return err
	}
	tx, err := db.BeginTx(ctx, nil)
	if err != nil {
		return err
	}
	defer tx.Rollback()
	var current string
	if err := tx.QueryRowContext(ctx, "SELECT `password` FROM `accounts` WHERE `id` = ? FOR UPDATE", acc.ID).Scan(&current); err != nil {
		return err
	}
	if !strings.EqualFold(current, acc.AuthHash) {
		return ErrPasswordChangedDuringLogin
	}
	if _, err := tx.ExecContext(ctx, insertSessionStatement, id, acc.ID, expires); err != nil {
		return err
	}
	return tx.Commit()
}

// FreePremiumDays is how far ahead the premium end is reported when everyone is premium (Canary freePremium): far
// enough that the client never warns that premium runs out. Bought days (VIP) stay on the account; with free premium
// they are not shown to the client as premium time. (LunarisOT)
const FreePremiumDays = 365

// ApplyFreePremium marks a login session as premium for a server with freePremium = true.
func ApplyFreePremium(session *login_proto_messages.Session, now time.Time) {
	if session == nil {
		return
	}
	session.IsPremium = true
	session.PremiumUntil = uint64(now.Unix()) + uint64(FreePremiumDays*secondsInADay)
}

func (acc *Account) GetPremiumTime() uint64 {
	if acc.PremDays > 0 {
		return uint64(time.Now().Unix()) + uint64(acc.PremDays*secondsInADay)
	}
	return 0
}

// LoadAccount (LunarisOT: ctx is the login's, Astra 04 A-05)
func LoadAccount(ctx context.Context, email string, password string, DB *sql.DB) (*Account, error) {
	acc := Account{Email: email, Password: password}
	if err := acc.Authenticate(ctx, DB); err != nil {
		return nil, classifyAuthenticationError(err)
	}

	return &acc, nil
}

func classifyAuthenticationError(err error) error {
	if _, ok := serviceerrors.FromError(err); ok {
		return err
	}

	if errors.Is(err, sql.ErrNoRows) {
		return serviceerrors.InvalidCredentials()
	}

	if isDatabaseUnavailableError(err) {
		return serviceerrors.LoginService(
			serviceerrors.CodeDatabaseUnavailable,
			"DATABASE_UNAVAILABLE",
			err,
		)
	}

	return serviceerrors.LoginService(
		serviceerrors.CodeAccountDataUnavailable,
		"ACCOUNT_DATA_UNAVAILABLE",
		err,
	)
}

func isMissingAccountSessionsTable(err error) bool {
	return isMissingTableError(err, "account_sessions")
}

func isMissingTableError(err error, tableName string) bool {
	var mysqlErr *mysqlDriver.MySQLError
	if errors.As(err, &mysqlErr) {
		return mysqlErr.Number == 1146
	}

	lowered := strings.ToLower(err.Error())
	return strings.Contains(lowered, strings.ToLower(tableName)) && strings.Contains(lowered, "doesn't exist")
}

func isDatabaseUnavailableError(err error) bool {
	// (LunarisOT, Astra 04 A-05: a read the login's context ended counts as the database's, whichever way it ended)
	if errors.Is(err, driver.ErrBadConn) || errors.Is(err, context.DeadlineExceeded) || errors.Is(err, context.Canceled) {
		return true
	}

	var mysqlErr *mysqlDriver.MySQLError
	if errors.As(err, &mysqlErr) {
		switch mysqlErr.Number {
		case 1045, 1049, 2002, 2003, 2006, 2013:
			return true
		}
	}

	lowered := strings.ToLower(err.Error())
	return strings.Contains(lowered, "connection refused") ||
		strings.Contains(lowered, "can't connect") ||
		strings.Contains(lowered, "no such host")
}
