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
	f.Succeeded("203.0.113.12", "y@example.com")
	clock.Add(AccountForget + WideWindow + time.Second)
	f.Cleanup()
	assert.Empty(t, f.addresses)
	assert.Empty(t, f.accounts)
	assert.Empty(t, f.wide)
	assert.NotEmpty(t, f.known, "a login is remembered for 30 days")
	clock.Add(KnownKeep)
	f.Cleanup()
	assert.Empty(t, f.known)
}

// security review 2026-10-04: one IPv6 /64 is one address for every limit
func TestIPv6CountsByItsSlash64(t *testing.T) {
	f, _ := newTestLimiter()
	for i := 1; i <= 5; i++ {
		f.Failed(fmt.Sprintf("2001:db8:1:2::%x", i), "hero@example.com")
	}
	wait, scope := f.Blocked("2001:db8:1:2:aaaa:bbbb:cccc:dddd", "hero@example.com")
	assert.Equal(t, time.Minute, wait, "five failures from five addresses of one /64: the account waits there")
	assert.Equal(t, ScopeAccount, scope)
	other, _ := f.Blocked("2001:db8:1:3::1", "hero@example.com")
	assert.Zero(t, other, "the next /64 is another address")

	for i := 6; i <= 10; i++ {
		f.Failed(fmt.Sprintf("2001:db8:1:2::%x", i), fmt.Sprintf("guess%d@example.com", i))
	}
	blocked, scope := f.Blocked("2001:db8:1:2::ffff", "anyone@example.com")
	assert.Equal(t, AddressBlock, blocked, "ten failures from one /64: the whole /64 waits")
	assert.Equal(t, ScopeAddress, scope)

	assert.Equal(t, "2001:db8:1:2::/64", AddressKey("2001:DB8:1:2:0:0:0:9"))
	assert.Equal(t, "203.0.113.7", AddressKey("203.0.113.7"))
	assert.Equal(t, "203.0.113.7", AddressKey("::ffff:203.0.113.7"), "an IPv4 address written as IPv6 is the IPv4 address")
	assert.Equal(t, "not an address", AddressKey("not an address"))
}

// security review 2026-10-04: guesses from many addresses at one account slow down; the player's own devices get in
func TestAccountWideBudgetAcrossAddresses(t *testing.T) {
	f, clock := newTestLimiter()
	f.Succeeded("198.51.100.200", "hero@example.com") // the player's own connection logged in before
	for i := 1; i < WideMaxFailures; i++ {
		wait, _ := f.Failed(fmt.Sprintf("203.0.113.%d", i), "hero@example.com")
		assert.Zero(t, wait, "failure %d from its own address", i)
		clock.Add(time.Minute)
	}
	wait, scope := f.Failed("203.0.113.250", "hero@example.com")
	assert.Equal(t, WideBlock, wait, "the 20th failure within an hour, from any addresses")
	assert.Equal(t, ScopeAccountWide, scope)

	blocked, scope := f.Blocked("192.0.2.77", "HERO@example.com")
	assert.Equal(t, WideBlock, blocked, "a new address waits for this account")
	assert.Equal(t, ScopeAccountWide, scope)
	blocked, _ = f.Blocked("192.0.2.77", "someone.else@example.com")
	assert.Zero(t, blocked, "other accounts are not held up")
	blocked, _ = f.Blocked("198.51.100.200", "hero@example.com")
	assert.Zero(t, blocked, "an address that logged in to the account before still gets in")
	blocked, _ = f.Blocked("127.0.0.1", "hero@example.com")
	assert.Zero(t, blocked, "the computer itself is never held up by it")

	clock.Add(WideBlock)
	blocked, _ = f.Blocked("192.0.2.77", "hero@example.com")
	assert.Zero(t, blocked, "after 30 minutes")
}

// a flood from very many addresses: the tables stay bounded and keep counting (they never stop counting new ones)
func TestFloodKeepsCounting(t *testing.T) {
	f, clock := newTestLimiter()
	for i := 0; i < maxTracked; i++ {
		f.Failed(fmt.Sprintf("10.%d.%d.%d", i>>16, (i>>8)&255, i&255), fmt.Sprintf("spray%d@example.com", i))
	}
	assert.Equal(t, maxTracked, len(f.addresses))
	clock.Add(time.Minute)
	for i := 0; i < 5; i++ {
		f.Failed("203.0.113.99", "hero@example.com")
	}
	wait, scope := f.Blocked("203.0.113.99", "hero@example.com")
	assert.Equal(t, time.Minute, wait, "a new address is still counted with the tables full")
	assert.Equal(t, ScopeAccount, scope)
	assert.LessOrEqual(t, len(f.addresses), maxTracked)
	assert.LessOrEqual(t, len(f.accounts), maxTracked)
	assert.LessOrEqual(t, len(f.wide), maxTracked)
}

func TestKnownAddressesPerAccountStayFew(t *testing.T) {
	f, clock := newTestLimiter()
	for i := 1; i <= maxKnownPerAccount+3; i++ {
		f.Succeeded(fmt.Sprintf("198.51.100.%d", i), "hero@example.com")
		clock.Add(time.Minute)
	}
	assert.Len(t, f.known["hero@example.com"], maxKnownPerAccount)
	_, oldest := f.known["hero@example.com"]["198.51.100.1"]
	assert.False(t, oldest, "the oldest goes first")
	_, newest := f.known["hero@example.com"][fmt.Sprintf("198.51.100.%d", maxKnownPerAccount+3)]
	assert.True(t, newest)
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
