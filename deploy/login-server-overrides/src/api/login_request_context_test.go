package api

// LunarisOT (Astra review 04, A-05): a login's work ends with its request (a client that leaves), not only at the
// 10-second deadline; before, both handlers ran on their own background context.

import (
	"context"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/opentibiabr/login-server/src/api/limiter"
	"github.com/stretchr/testify/assert"
)

func TestALeavingClientEndsItsLogin(t *testing.T) {
	svc := &gatedLoginService{gate: make(chan struct{})} // never opened: the password check waits for its context
	defer close(svc.gate)
	api := &Api{GrpcConnection: newGatedClient(t, svc), Failures: limiter.NewFailureLimiter()}
	router := newTestRouter(api)

	ctx, cancel := context.WithCancel(context.Background())
	request := httptest.NewRequest(http.MethodPost, "/login", strings.NewReader(loginBody("hero@example.com", "guess"))).WithContext(ctx)
	request.RemoteAddr = "203.0.113.7:5000"
	time.AfterFunc(200*time.Millisecond, cancel) // the client leaves
	done := make(chan struct{})
	go func() {
		router.ServeHTTP(httptest.NewRecorder(), request)
		close(done)
	}()
	select {
	case <-done:
	case <-time.After(3 * time.Second):
		t.Fatal("the login still ran 3 seconds after its client left (it waited for the 10-second deadline)")
	}
	assert.Equal(t, int32(1), svc.reached.Load(), "it had reached the password check")
	wait, _ := api.Failures.Blocked("203.0.113.7", "hero@example.com")
	assert.Zero(t, wait, "a login its client left is not a failed login")
}
