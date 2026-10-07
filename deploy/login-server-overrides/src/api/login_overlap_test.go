package api

// LunarisOT (Astra review 04, A-03): overlapping attempts. The check used to see finished failures only, so attempts
// that overlap (a burst, or a slow database) all passed it before the first failure was counted.

import (
	"encoding/json"
	"fmt"
	"strings"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	"github.com/opentibiabr/login-server/src/api/limiter"
	"github.com/opentibiabr/login-server/src/api/models"
	"github.com/opentibiabr/login-server/src/grpc/login_proto_messages"
	"github.com/opentibiabr/login-server/src/serviceerrors"
	"github.com/stretchr/testify/assert"
)

func TestOverlappingAttemptsStayWithinTheBudgets(t *testing.T) {
	for _, tc := range []struct {
		name     string
		attempts int
		budget   int
		email    func(i int) string
		address  func(i int) string
	}{
		{"one account from many new addresses", limiter.WideMaxFailures + 5, limiter.WideMaxFailures,
			func(int) string { return "hero@example.com" }, func(i int) string { return fmt.Sprintf("203.0.113.%d:5000", i+1) }},
		{"many accounts from one address", limiter.AddressMaxFailures + 5, limiter.AddressMaxFailures,
			func(i int) string { return fmt.Sprintf("player%d@example.com", i) }, func(int) string { return "198.51.100.4:5000" }},
		{"one account from one address", 9, limiter.AccountFreeFailures + 1,
			func(int) string { return "hero@example.com" }, func(int) string { return "192.0.2.9:5000" }},
	} {
		t.Run(tc.name, func(t *testing.T) {
			svc := &gatedLoginService{gate: make(chan struct{})}
			api := &Api{GrpcConnection: newGatedClient(t, svc), Failures: limiter.NewFailureLimiter()}
			router := newTestRouter(api)

			var wg sync.WaitGroup
			var busy atomic.Int32
			for i := 0; i < tc.attempts; i++ {
				wg.Add(1)
				go func(i int) {
					defer wg.Done()
					out := post(router, loginBody(tc.email(i), "guess"), tc.address(i))
					if out["errorCode"] == float64(limiter.CodeTooManyRequests) {
						busy.Add(1)
					}
				}(i)
			}
			// until every attempt has reached the check or been turned away
			deadline := time.After(10 * time.Second)
			for settled := false; !settled; {
				select {
				case <-deadline:
					close(svc.gate)
					wg.Wait()
					t.Fatalf("not settled after 10 seconds: %d reached the check, %d were turned away", svc.reached.Load(), busy.Load())
				case <-time.After(10 * time.Millisecond):
					settled = int(svc.reached.Load()+busy.Load()) >= tc.attempts
				}
			}
			reached := int(svc.reached.Load())
			close(svc.gate)
			wg.Wait()
			assert.LessOrEqual(t, reached, tc.budget, "%d attempts at once: at most the budget may reach the password check", tc.attempts)
			assert.Equal(t, tc.attempts-reached, int(busy.Load()), "the others were told to wait a moment")
		})
	}
}

// every way out of a login gives its room back: afterwards the same address and account have their whole room again
func TestEveryLoginGivesItsRoomBack(t *testing.T) {
	svc := &countingLoginService{byEmail: map[string]*login_proto_messages.LoginResponse{"hero@example.com": okResponse("s1")}}
	api := &Api{GrpcConnection: newCountingClient(t, svc), Failures: limiter.NewFailureLimiter()}
	router := newTestRouter(api)
	address := "203.0.113.20:5000"

	post(router, loginBody("hero@example.com", "right-password"), address)         // a success
	post(router, loginBody("hero@example.com", "wrong"), address)                  // a wrong password
	post(router, loginBody("h\u00e9ro@example.com", "x"), address)                      // the X-02 gate
	post(router, loginBody("", "x"), address)                                      // an empty e-mail
	post(router, loginBody(strings.Repeat("a", 300)+"@example.com", "x"), address) // too long
	b, _ := json.Marshal(models.RequestPayload{Type: "login", Email: "hero@example.com", Token: strings.Repeat("ab", 32)})
	post(router, string(b), address) // a token (no database: refused)
	noGrpc := newTestRouter(&Api{Failures: api.Failures})
	post(noGrpc, loginBody("hero@example.com", "x"), address) // no login service
	out := post(router, loginBody("hero@example.com", "wrong"), address)
	assert.Equal(t, float64(serviceerrors.CodeInvalidCredentials), out["errorCode"])

	// all room is back: 4 failures were counted at this address (two wrong passwords, the accented and the empty
	// e-mail), so exactly 6 more may run at once; a room still held by any way out above would leave fewer
	for i := 0; i < limiter.AddressMaxFailures-4; i++ {
		attempt, wait, scope := api.Failures.Begin("203.0.113.20", fmt.Sprintf("other%d@example.com", i), false)
		assert.Zero(t, wait, "attempt %d (%v)", i+1, scope)
		defer api.Failures.End(attempt)
	}
	_, _, scope := api.Failures.Begin("203.0.113.20", "one-more@example.com", false)
	assert.Equal(t, limiter.ScopeBusy, scope, "the 7th waits")
}
