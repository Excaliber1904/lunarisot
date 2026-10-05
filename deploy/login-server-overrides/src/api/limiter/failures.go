package limiter

import (
	"fmt"
	"net"
	"strings"
	"sync"
	"time"
)

// LunarisOT (client launch chat, 2026-10-04; brief Security 12, owner D74): failed logins, counted in memory.
//   - per address: 10 failures within 10 minutes block the address for 15 minutes;
//   - per account and address: from the 5th failure on, a wait of 1 minute that doubles with each further failure up to
//     30 minutes, forgotten 30 minutes after the last failure or wait;
//   - per account from every address together: 20 failures within an hour make password logins for it wait 30 minutes,
//     except from an address that logged in to it before (and Remember Me tokens: login.go), so guessing from many
//     addresses is slowed while the player's own devices still get in (security review, 2026-10-04);
//   - a login that succeeds clears its account and address, and marks the address as one that logged in to the account;
//   - an IPv6 address counts by its /64 (a home line or a server has a whole /64: counting single addresses gave
//     unlimited tries, security review 2026-10-04);
//   - the computer itself (127.0.0.1, ::1: local tools, tests, the health check) gets no address-wide block and no
//     account-wide one. On the VPS nginx hands over each player's own address (X-Real-IP), so a player is never seen as
//     the computer itself.
// The account is the e-mail as typed (lower case), whether or not an account has it, so a refusal tells nothing about
// which accounts exist. Under a flood the tables stay bounded: what no longer counts goes first, then entries that
// block nothing (never by refusing to count).

type Scope int

const (
	ScopeNone Scope = iota
	ScopeAddress
	ScopeAccount
	ScopeAccountWide
)

const (
	AddressWindow       = 10 * time.Minute
	AddressMaxFailures  = 10
	AddressBlock        = 15 * time.Minute
	AccountFreeFailures = 4 // the 5th failure starts the first wait
	AccountFirstWait    = time.Minute
	AccountMaxWait      = 30 * time.Minute
	AccountForget       = 30 * time.Minute
	WideWindow          = time.Hour
	WideMaxFailures     = 20
	WideBlock           = 30 * time.Minute
	KnownKeep           = 30 * 24 * time.Hour
	maxKnownPerAccount  = 8
	// each table's size (memory stays bounded under a flood from many addresses)
	maxTracked = 100000
)

const CodeTooManyFailures = 31

type addressFailures struct {
	times        []time.Time
	blockedUntil time.Time
}

type accountFailures struct {
	count        int
	last         time.Time
	blockedUntil time.Time
}

type wideFailures struct {
	times        []time.Time
	blockedUntil time.Time
}

type FailureLimiter struct {
	mu        sync.Mutex
	Now       func() time.Time
	addresses map[string]*addressFailures
	accounts  map[string]*accountFailures
	wide      map[string]*wideFailures
	known     map[string]map[string]time.Time // account -> address key -> its last successful login
}

func NewFailureLimiter() *FailureLimiter {
	return &FailureLimiter{
		Now:       time.Now,
		addresses: map[string]*addressFailures{},
		accounts:  map[string]*accountFailures{},
		wide:      map[string]*wideFailures{},
		known:     map[string]map[string]time.Time{},
	}
}

// AddressKey: what a limit counts an address by. IPv4 as it is, IPv6 by its /64 (the computer itself as it is); text
// that is no address stays as it is.
func AddressKey(ip string) string {
	parsed := net.ParseIP(strings.TrimSpace(ip))
	if parsed == nil {
		return ip
	}
	if v4 := parsed.To4(); v4 != nil {
		return v4.String()
	}
	if parsed.IsLoopback() {
		return parsed.String()
	}
	return parsed.Mask(net.CIDRMask(64, 128)).String() + "/64"
}

func normAccount(account string) string {
	return strings.ToLower(strings.TrimSpace(account))
}

func accountKey(ip, account string) string {
	return normAccount(account) + "\x00" + AddressKey(ip)
}

// IsLoopback: the computer itself (127.0.0.0/8, ::1)
func IsLoopback(ip string) bool {
	parsed := net.ParseIP(ip)
	return parsed != nil && parsed.IsLoopback()
}

func laterOf(a, b time.Time) time.Time {
	if a.After(b) {
		return a
	}
	return b
}

func recentOnly(times []time.Time, now time.Time, window time.Duration) []time.Time {
	kept := times[:0]
	for _, t := range times {
		if now.Sub(t) < window {
			kept = append(kept, t)
		}
	}
	return kept
}

// isKnown: this address logged in to this account within KnownKeep (the computer itself always counts as known)
func (f *FailureLimiter) isKnown(ip, account string, now time.Time) bool {
	if IsLoopback(ip) {
		return true
	}
	seen, ok := f.known[normAccount(account)][AddressKey(ip)]
	return ok && now.Sub(seen) < KnownKeep
}

// Blocked says how long this address, this account from this address, or this account from addresses that never
// logged in to it must still wait (0: go ahead).
func (f *FailureLimiter) Blocked(ip, account string) (time.Duration, Scope) {
	if f == nil {
		return 0, ScopeNone
	}
	f.mu.Lock()
	defer f.mu.Unlock()

	now := f.Now()
	if a := f.addresses[AddressKey(ip)]; a != nil && now.Before(a.blockedUntil) {
		return a.blockedUntil.Sub(now), ScopeAddress
	}
	if k := f.accounts[accountKey(ip, account)]; k != nil && now.Before(k.blockedUntil) {
		return k.blockedUntil.Sub(now), ScopeAccount
	}
	if w := f.wide[normAccount(account)]; w != nil && now.Before(w.blockedUntil) && !f.isKnown(ip, account, now) {
		return w.blockedUntil.Sub(now), ScopeAccountWide
	}
	return 0, ScopeNone
}

// Failed records a failed login and returns the wait it starts for this address, if any (the longest).
func (f *FailureLimiter) Failed(ip, account string) (time.Duration, Scope) {
	if f == nil {
		return 0, ScopeNone
	}
	f.mu.Lock()
	defer f.mu.Unlock()

	now := f.Now()
	var wait time.Duration
	scope := ScopeNone

	key := accountKey(ip, account)
	k := f.accounts[key]
	if k != nil && now.After(laterOf(k.last, k.blockedUntil).Add(AccountForget)) {
		delete(f.accounts, key)
		k = nil
	}
	if k == nil {
		f.roomForAccount(now)
		k = &accountFailures{}
		f.accounts[key] = k
	}
	k.count++
	k.last = now
	if k.count > AccountFreeFailures {
		step := k.count - AccountFreeFailures - 1
		d := AccountMaxWait
		if step < 5 {
			d = AccountFirstWait << uint(step)
			if d > AccountMaxWait {
				d = AccountMaxWait
			}
		}
		k.blockedUntil = now.Add(d)
		wait, scope = d, ScopeAccount
	}

	if !IsLoopback(ip) {
		addr := AddressKey(ip)
		a := f.addresses[addr]
		if a == nil {
			f.roomForAddress(now)
			a = &addressFailures{}
			f.addresses[addr] = a
		}
		a.times = append(recentOnly(a.times, now, AddressWindow), now)
		if len(a.times) >= AddressMaxFailures {
			a.blockedUntil = now.Add(AddressBlock)
			a.times = a.times[:0]
			if AddressBlock > wait {
				wait, scope = AddressBlock, ScopeAddress
			}
		}

		acct := normAccount(account)
		w := f.wide[acct]
		if w == nil {
			f.roomForWide(now)
			w = &wideFailures{}
			f.wide[acct] = w
		}
		w.times = append(recentOnly(w.times, now, WideWindow), now)
		if len(w.times) >= WideMaxFailures {
			w.blockedUntil = now.Add(WideBlock)
		}
		if now.Before(w.blockedUntil) && !f.isKnown(ip, account, now) {
			if left := w.blockedUntil.Sub(now); left > wait {
				wait, scope = left, ScopeAccountWide
			}
		}
	}
	return wait, scope
}

// Succeeded forgets the failures of this account from this address (the address-wide count stays) and remembers the
// address as one that logged in to the account.
func (f *FailureLimiter) Succeeded(ip, account string) {
	if f == nil {
		return
	}
	f.mu.Lock()
	defer f.mu.Unlock()
	delete(f.accounts, accountKey(ip, account))
	if IsLoopback(ip) {
		return
	}
	now := f.Now()
	acct := normAccount(account)
	seen := f.known[acct]
	if seen == nil {
		f.roomForKnown(now)
		seen = map[string]time.Time{}
		f.known[acct] = seen
	}
	seen[AddressKey(ip)] = now
	for len(seen) > maxKnownPerAccount {
		oldest, oldestAt := "", now
		for addr, at := range seen {
			if at.Before(oldestAt) || oldest == "" {
				oldest, oldestAt = addr, at
			}
		}
		delete(seen, oldest)
	}
}

// the room-makers: under a flood, what no longer counts goes first, then a tenth of the entries that block nothing now
// (map order is random, so nobody can keep an entry by timing)
func (f *FailureLimiter) roomForAccount(now time.Time) {
	if len(f.accounts) < maxTracked {
		return
	}
	f.cleanupLocked(now)
	for key, k := range f.accounts {
		if len(f.accounts) < maxTracked*9/10 {
			break
		}
		if !now.Before(k.blockedUntil) {
			delete(f.accounts, key)
		}
	}
}

func (f *FailureLimiter) roomForAddress(now time.Time) {
	if len(f.addresses) < maxTracked {
		return
	}
	f.cleanupLocked(now)
	for key, a := range f.addresses {
		if len(f.addresses) < maxTracked*9/10 {
			break
		}
		if !now.Before(a.blockedUntil) {
			delete(f.addresses, key)
		}
	}
}

func (f *FailureLimiter) roomForWide(now time.Time) {
	if len(f.wide) < maxTracked {
		return
	}
	f.cleanupLocked(now)
	for key, w := range f.wide {
		if len(f.wide) < maxTracked*9/10 {
			break
		}
		if !now.Before(w.blockedUntil) {
			delete(f.wide, key)
		}
	}
}

func (f *FailureLimiter) roomForKnown(now time.Time) {
	if len(f.known) < maxTracked {
		return
	}
	f.cleanupLocked(now)
	for key := range f.known {
		if len(f.known) < maxTracked*9/10 {
			break
		}
		delete(f.known, key)
	}
}

// Cleanup drops what no longer counts.
func (f *FailureLimiter) Cleanup() {
	if f == nil {
		return
	}
	f.mu.Lock()
	defer f.mu.Unlock()
	f.cleanupLocked(f.Now())
}

func (f *FailureLimiter) cleanupLocked(now time.Time) {
	for ip, a := range f.addresses {
		a.times = recentOnly(a.times, now, AddressWindow)
		if len(a.times) == 0 && !now.Before(a.blockedUntil) {
			delete(f.addresses, ip)
		}
	}
	for key, k := range f.accounts {
		if now.After(laterOf(k.last, k.blockedUntil).Add(AccountForget)) {
			delete(f.accounts, key)
		}
	}
	for key, w := range f.wide {
		w.times = recentOnly(w.times, now, WideWindow)
		if len(w.times) == 0 && !now.Before(w.blockedUntil) {
			delete(f.wide, key)
		}
	}
	for acct, seen := range f.known {
		for addr, at := range seen {
			if now.Sub(at) >= KnownKeep {
				delete(seen, addr)
			}
		}
		if len(seen) == 0 {
			delete(f.known, acct)
		}
	}
}

// Run cleans up every minute (a goroutine for the server's lifetime).
func (f *FailureLimiter) Run() {
	for {
		time.Sleep(time.Minute)
		f.Cleanup()
	}
}

// WaitMessage is the player's line for a wait: "Too many failed logins ... Please wait 2 minutes, then try again."
func WaitMessage(wait time.Duration, scope Scope) string {
	minutes := int((wait + time.Minute - 1) / time.Minute)
	if minutes < 1 {
		minutes = 1
	}
	unit := "minutes"
	if minutes == 1 {
		unit = "minute"
	}
	if scope == ScopeAddress {
		return fmt.Sprintf("Too many failed logins from your connection. Please wait %d %s, then try again.", minutes, unit)
	}
	return fmt.Sprintf("Too many failed logins for this account. Please wait %d %s, then try again.", minutes, unit)
}
