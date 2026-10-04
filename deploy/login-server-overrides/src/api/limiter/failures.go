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
//   - a login that succeeds clears its account and address;
//   - the computer itself (127.0.0.1, ::1: local tools, tests, the health check) gets no address-wide block. On the VPS
//     nginx hands over each player's own address (X-Real-IP), so a player is never seen as the computer itself.
// The account is the e-mail as typed (lower case), whether or not an account has it, so a refusal tells nothing about
// which accounts exist.

type Scope int

const (
	ScopeNone Scope = iota
	ScopeAddress
	ScopeAccount
)

const (
	AddressWindow       = 10 * time.Minute
	AddressMaxFailures  = 10
	AddressBlock        = 15 * time.Minute
	AccountFreeFailures = 4 // the 5th failure starts the first wait
	AccountFirstWait    = time.Minute
	AccountMaxWait      = 30 * time.Minute
	AccountForget       = 30 * time.Minute
	// past this many entries new ones are not tracked (memory stays bounded under a flood from many addresses; the
	// request limiter still holds each address)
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

type FailureLimiter struct {
	mu        sync.Mutex
	Now       func() time.Time
	addresses map[string]*addressFailures
	accounts  map[string]*accountFailures
}

func NewFailureLimiter() *FailureLimiter {
	return &FailureLimiter{
		Now:       time.Now,
		addresses: map[string]*addressFailures{},
		accounts:  map[string]*accountFailures{},
	}
}

func accountKey(ip, account string) string {
	return strings.ToLower(strings.TrimSpace(account)) + "\x00" + ip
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

// Blocked says how long this address, or this account from this address, must still wait (0: go ahead).
func (f *FailureLimiter) Blocked(ip, account string) (time.Duration, Scope) {
	if f == nil {
		return 0, ScopeNone
	}
	f.mu.Lock()
	defer f.mu.Unlock()

	now := f.Now()
	if a := f.addresses[ip]; a != nil && now.Before(a.blockedUntil) {
		return a.blockedUntil.Sub(now), ScopeAddress
	}
	if k := f.accounts[accountKey(ip, account)]; k != nil && now.Before(k.blockedUntil) {
		return k.blockedUntil.Sub(now), ScopeAccount
	}
	return 0, ScopeNone
}

// Failed records a failed login and returns the wait it starts, if any (the longer of the two).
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
	if k == nil && len(f.accounts) < maxTracked {
		k = &accountFailures{}
		f.accounts[key] = k
	}
	if k != nil {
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
	}

	if !IsLoopback(ip) {
		a := f.addresses[ip]
		if a == nil && len(f.addresses) < maxTracked {
			a = &addressFailures{}
			f.addresses[ip] = a
		}
		if a != nil {
			kept := a.times[:0]
			for _, t := range a.times {
				if now.Sub(t) < AddressWindow {
					kept = append(kept, t)
				}
			}
			a.times = append(kept, now)
			if len(a.times) >= AddressMaxFailures {
				a.blockedUntil = now.Add(AddressBlock)
				a.times = a.times[:0]
				if AddressBlock > wait {
					wait, scope = AddressBlock, ScopeAddress
				}
			}
		}
	}
	return wait, scope
}

// Succeeded forgets the failures of this account from this address (the address-wide count stays).
func (f *FailureLimiter) Succeeded(ip, account string) {
	if f == nil {
		return
	}
	f.mu.Lock()
	defer f.mu.Unlock()
	delete(f.accounts, accountKey(ip, account))
}

// Cleanup drops what no longer counts.
func (f *FailureLimiter) Cleanup() {
	if f == nil {
		return
	}
	f.mu.Lock()
	defer f.mu.Unlock()

	now := f.Now()
	for ip, a := range f.addresses {
		recent := false
		for _, t := range a.times {
			if now.Sub(t) < AddressWindow {
				recent = true
				break
			}
		}
		if !recent && !now.Before(a.blockedUntil) {
			delete(f.addresses, ip)
		}
	}
	for key, k := range f.accounts {
		if now.After(laterOf(k.last, k.blockedUntil).Add(AccountForget)) {
			delete(f.accounts, key)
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
