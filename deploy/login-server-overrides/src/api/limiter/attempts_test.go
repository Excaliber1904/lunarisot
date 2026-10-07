package limiter

// LunarisOT (Astra review 04, A-03): attempts still running hold room in their budgets, so overlapping attempts can't
// all pass the check before the first failure is counted.

import (
	"fmt"
	"testing"
	"time"

	"github.com/stretchr/testify/assert"
)

func TestBeginHoldsRoomForAttemptsStillRunning(t *testing.T) {
	f := NewFailureLimiter()
	now := time.Unix(1_800_000_000, 0)
	f.Now = func() time.Time { return now }

	// one account from many new addresses: as many at once as the account-wide budget has room for
	var running []*Attempt
	for i := 1; i <= WideMaxFailures+5; i++ {
		attempt, wait, scope := f.Begin(fmt.Sprintf("203.0.113.%d", i), "hero@example.com", false)
		if i <= WideMaxFailures {
			assert.Zero(t, wait, "attempt %d", i)
			running = append(running, attempt)
		} else {
			assert.Nil(t, attempt, "attempt %d", i)
			assert.Equal(t, ScopeBusy, scope, "attempt %d: 20 are running, 20 is the budget", i)
			assert.Equal(t, BusyMessage, WaitMessage(wait, scope))
		}
	}
	// a Remember Me token holds no room in the account-wide budget (its wait spares tokens), the computer itself none
	attempt, wait, _ := f.Begin("192.0.2.50", "hero@example.com", true)
	assert.Zero(t, wait, "a token is still checked")
	f.End(attempt)
	attempt, wait, _ = f.Begin("127.0.0.1", "hero@example.com", false)
	assert.Zero(t, wait, "the computer itself is still checked")
	f.End(attempt)

	// each ended attempt gives its room back; a failure keeps it used
	for i, attempt := range running {
		if i < 5 {
			f.Failed(fmt.Sprintf("203.0.113.%d", i+1), "hero@example.com")
		}
		f.End(attempt)
		f.End(attempt) // twice changes nothing
	}
	admitted := 0
	for i := 100; i < 130; i++ {
		if attempt, wait, _ := f.Begin(fmt.Sprintf("198.51.100.%d", i), "hero@example.com", false); wait == 0 {
			admitted++
			defer f.End(attempt)
		}
	}
	assert.Equal(t, WideMaxFailures-5, admitted, "5 failures used 5 of the 20")
}

func TestBeginPerAddressAndPerAccount(t *testing.T) {
	f := NewFailureLimiter()
	now := time.Unix(1_800_000_000, 0)
	f.Now = func() time.Time { return now }

	// one address, many accounts: the address budget (10)
	admitted := 0
	for i := 0; i < AddressMaxFailures+3; i++ {
		if _, wait, _ := f.Begin("203.0.113.7", fmt.Sprintf("player%d@example.com", i), false); wait == 0 {
			admitted++
		}
	}
	assert.Equal(t, AddressMaxFailures, admitted)

	// one account from one address: its free failures (4) and the attempt that may start the first wait
	admitted = 0
	for i := 0; i < 8; i++ {
		if _, wait, _ := f.Begin("198.51.100.4", "hero@example.com", false); wait == 0 {
			admitted++
		}
	}
	assert.Equal(t, AccountFreeFailures+1, admitted)

	// once the free failures are used, one at a time (each failure after them starts a wait, as before)
	g := NewFailureLimiter()
	g.Now = func() time.Time { return now }
	for i := 0; i < AccountFreeFailures; i++ {
		g.Failed("198.51.100.4", "hero@example.com")
	}
	first, wait, _ := g.Begin("198.51.100.4", "hero@example.com", false)
	assert.Zero(t, wait)
	_, wait, scope := g.Begin("198.51.100.4", "hero@example.com", false)
	assert.Equal(t, ScopeBusy, scope, "a second one waits for the first")
	assert.NotZero(t, wait)
	g.End(first)

	// the computer itself has no address budget (local tools and tests), only the account's
	h := NewFailureLimiter()
	h.Now = func() time.Time { return now }
	for i := 0; i < 30; i++ {
		_, wait, _ := h.Begin("127.0.0.1", fmt.Sprintf("player%d@example.com", i), false)
		assert.Zero(t, wait)
	}
}

// an empty e-mail's room is given back too (it was kept for good: its key is empty), and an address that logged in to
// the account before holds no room in the address's budget (players behind one shared address)
func TestBeginEmptyKeysAndKnownAddresses(t *testing.T) {
	f := NewFailureLimiter()
	now := time.Unix(1_800_000_000, 0)
	f.Now = func() time.Time { return now }
	for i := 0; i < 30; i++ {
		attempt, wait, _ := f.Begin("203.0.113.7", "", false)
		assert.Zero(t, wait, "attempt %d", i+1)
		f.End(attempt)
	}
	assert.Empty(t, f.runningAccount)
	assert.Empty(t, f.runningAddress)
	assert.Empty(t, f.runningWide, "nothing kept for the empty e-mail")

	f.Succeeded("198.51.100.4", "hero@example.com")
	for i := 0; i < AddressMaxFailures; i++ {
		attempt, wait, _ := f.Begin("198.51.100.4", fmt.Sprintf("player%d@example.com", i), false)
		assert.Zero(t, wait)
		defer f.End(attempt)
	}
	_, _, scope := f.Begin("198.51.100.4", "stranger@example.com", false)
	assert.Equal(t, ScopeBusy, scope, "the address's budget is full")
	attempt, wait, _ := f.Begin("198.51.100.4", "hero@example.com", false)
	assert.Zero(t, wait, "the player who logged in from here before still gets in")
	f.End(attempt)
}

func TestBeginKeepsTheWaitsAlreadyRunning(t *testing.T) {
	f := NewFailureLimiter()
	now := time.Unix(1_800_000_000, 0)
	f.Now = func() time.Time { return now }
	for i := 1; i <= WideMaxFailures; i++ {
		f.Failed(fmt.Sprintf("203.0.113.%d", i), "hero@example.com")
	}
	attempt, wait, scope := f.Begin("192.0.2.9", "hero@example.com", false)
	assert.Nil(t, attempt)
	assert.Equal(t, ScopeAccountWide, scope)
	assert.Equal(t, WideBlock, wait)
	attempt, wait, _ = f.Begin("192.0.2.9", "hero@example.com", true)
	assert.Zero(t, wait, "a token passes the account-wide wait, as before")
	assert.NotNil(t, attempt)
	f.End(attempt)
	assert.Empty(t, f.runningAccount, "nothing is left held")
	assert.Empty(t, f.runningAddress)
	assert.Empty(t, f.runningWide)
}
