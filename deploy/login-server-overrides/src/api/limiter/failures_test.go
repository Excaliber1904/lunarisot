package limiter

import (
	"fmt"
	"testing"
	"time"

	"github.com/stretchr/testify/assert"
)

type fakeClock struct{ now time.Time }

func (c *fakeClock) Now() time.Time          { return c.now }
func (c *fakeClock) Add(d time.Duration)     { c.now = c.now.Add(d) }
func newTestLimiter() (*FailureLimiter, *fakeClock) {
	clock := &fakeClock{now: time.Unix(1_800_000_000, 0)}
	f := NewFailureLimiter()
	f.Now = clock.Now
	return f, clock
}

func TestAccountWaitStartsAtTheFifthFailureAndDoubles(t *testing.T) {
	f, clock := newTestLimiter()
	ip := "203.0.113.7"

	for i := 1; i <= 4; i++ {
		wait, scope := f.Failed(ip, "Hero@Example.com")
		assert.Zero(t, wait, "failure %d", i)
		assert.Equal(t, ScopeNone, scope)
	}
	wait, scope := f.Failed(ip, "hero@example.com ")
	assert.Equal(t, time.Minute, wait, "the 5th failure (e-mail case and spaces do not matter)")
	assert.Equal(t, ScopeAccount, scope)

	blocked, scope := f.Blocked(ip, "HERO@example.com")
	assert.Equal(t, time.Minute, blocked)
	assert.Equal(t, ScopeAccount, scope)

	want := []time.Duration{2 * time.Minute, 4 * time.Minute, 8 * time.Minute, 16 * time.Minute, 30 * time.Minute, 30 * time.Minute}
	for i, w := range want {
		clock.Add(31 * time.Minute) // past any wait, but within the forget time of the last wait's end
		wait, scope = f.Failed(ip, "hero@example.com")
		assert.Equal(t, w, wait, "failure %d", i+6)
		assert.Equal(t, ScopeAccount, scope)
	}
}

func TestAccountIsPerAddressAndClearedBySuccess(t *testing.T) {
	f, _ := newTestLimiter()
	for i := 0; i < 5; i++ {
		f.Failed("203.0.113.7", "hero@example.com")
	}
	wait, _ := f.Blocked("203.0.113.7", "hero@example.com")
	assert.Equal(t, time.Minute, wait)

	other, _ := f.Blocked("198.51.100.4", "hero@example.com")
	assert.Zero(t, other, "the same account from another address is not held up")

	f.Succeeded("203.0.113.7", "hero@example.com")
	wait, _ = f.Blocked("203.0.113.7", "hero@example.com")
	assert.Zero(t, wait)
	wait, _ = f.Failed("203.0.113.7", "hero@example.com")
	assert.Zero(t, wait, "counting starts again after a success")
}

func TestAccountFailuresAreForgotten(t *testing.T) {
	f, clock := newTestLimiter()
	for i := 0; i < 4; i++ {
		f.Failed("203.0.113.7", "hero@example.com")
	}
	clock.Add(AccountForget + time.Second)
	wait, _ := f.Failed("203.0.113.7", "hero@example.com")
	assert.Zero(t, wait, "four old failures are forgotten after 30 minutes")
}

func TestAddressBlockAfterTenFailuresInTenMinutes(t *testing.T) {
	f, clock := newTestLimiter()
	ip := "203.0.113.9"
	for i := 1; i <= 9; i++ {
		wait, scope := f.Failed(ip, fmt.Sprintf("guess%d@example.com", i))
		assert.Zero(t, wait)
		assert.Equal(t, ScopeNone, scope)
		clock.Add(time.Minute)
	}
	wait, scope := f.Failed(ip, "guess10@example.com")
	assert.Equal(t, AddressBlock, wait)
	assert.Equal(t, ScopeAddress, scope)

	blocked, scope := f.Blocked(ip, "anyone@example.com")
	assert.Equal(t, AddressBlock, blocked, "every account from that address waits")
	assert.Equal(t, ScopeAddress, scope)

	clock.Add(AddressBlock)
	blocked, _ = f.Blocked(ip, "anyone@example.com")
	assert.Zero(t, blocked)
}

func TestAddressWindowSlides(t *testing.T) {
	f, clock := newTestLimiter()
	ip := "203.0.113.10"
	for i := 0; i < 9; i++ {
		f.Failed(ip, fmt.Sprintf("a%d@example.com", i))
	}
	clock.Add(AddressWindow)
	wait, _ := f.Failed(ip, "late@example.com")
	assert.Zero(t, wait, "failures older than 10 minutes no longer count")
}

func TestLoopbackHasNoAddressBlock(t *testing.T) {
	f, _ := newTestLimiter()
	for i := 0; i < 20; i++ {
		f.Failed("127.0.0.1", fmt.Sprintf("bot%d@example.com", i))
	}
	wait, _ := f.Blocked("127.0.0.1", "bot99@example.com")
	assert.Zero(t, wait)
	for i := 0; i < 5; i++ {
		f.Failed("::1", "same@example.com")
	}
	wait, scope := f.Blocked("::1", "same@example.com")
	assert.Equal(t, time.Minute, wait, "the account wait still holds on the computer itself")
	assert.Equal(t, ScopeAccount, scope)
}

func TestCleanupDropsWhatNoLongerCounts(t *testing.T) {
	f, clock := newTestLimiter()
	f.Failed("203.0.113.11", "x@example.com")
	clock.Add(AccountForget + AddressWindow + time.Second)
	f.Cleanup()
	assert.Empty(t, f.addresses)
	assert.Empty(t, f.accounts)
}

func TestNilLimiterLetsEverythingThrough(t *testing.T) {
	var f *FailureLimiter
	wait, scope := f.Failed("203.0.113.12", "x@example.com")
	assert.Zero(t, wait)
	assert.Equal(t, ScopeNone, scope)
	wait, _ = f.Blocked("203.0.113.12", "x@example.com")
	assert.Zero(t, wait)
	f.Succeeded("203.0.113.12", "x@example.com")
	f.Cleanup()
}

func TestWaitMessage(t *testing.T) {
	assert.Equal(t, "Too many failed logins for this account. Please wait 1 minute, then try again.", WaitMessage(30*time.Second, ScopeAccount))
	assert.Equal(t, "Too many failed logins for this account. Please wait 2 minutes, then try again.", WaitMessage(time.Minute+time.Second, ScopeAccount))
	assert.Equal(t, "Too many failed logins from your connection. Please wait 15 minutes, then try again.", WaitMessage(AddressBlock, ScopeAddress))
}
