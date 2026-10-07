package api

// LunarisOT (Astra review 04, X-02): an e-mail with a character no account has (an accent, an invisible character)
// never reaches the password check. MariaDB's utf8mb3_general_ci matches "h\u00e9ro@example.com" to "hero@example.com",
// while the limits count the e-mail as typed, so each such variant used to be a new account to the limits and the same
// account to the check.

import (
	"fmt"
	"strings"
	"testing"

	"github.com/opentibiabr/login-server/src/api/limiter"
	"github.com/opentibiabr/login-server/src/grpc/login_proto_messages"
	"github.com/opentibiabr/login-server/src/serviceerrors"
	"github.com/stretchr/testify/assert"
)

func TestLoginNamesOutsideASCIINeverReachTheAccountCheck(t *testing.T) {
	svc := &countingLoginService{byEmail: map[string]*login_proto_messages.LoginResponse{"hero@example.com": okResponse("s1")}}
	api := &Api{GrpcConnection: newCountingClient(t, svc), Failures: limiter.NewFailureLimiter()}
	router := newTestRouter(api)

	variants := []string{"h\u00e9ro@example.com", "he\u0301ro@example.com", "he\u200bro@example.com", "hero@ex\u00e4mple.com",
		"h\u00c9ro@example.com", "her o@example.com", "hero\u00a0@example.com"}
	for i, variant := range variants {
		out := post(router, loginBody(variant, "right-password"), fmt.Sprintf("203.0.113.%d:5000", i+1))
		assert.Equal(t, float64(serviceerrors.CodeInvalidCredentials), out["errorCode"], "%q is answered as a wrong e-mail or password", variant)
	}
	assert.Equal(t, 0, svc.count(), "none reached the account check, where the database would have matched hero@example.com")

	// spaces around it are trimmed, and the account check gets the e-mail the limits count (the same key)
	out := post(router, loginBody(" hero@example.com\u00a0", "right-password"), "198.51.100.4:5000")
	assert.Nil(t, out["errorCode"], "spaces around the e-mail: it logs in as hero@example.com")
	out = post(router, loginBody("HERO@example.com", "right-password"), "198.51.100.4:5000")
	assert.Equal(t, 2, svc.count(), "plain ASCII reaches the check (the database ignores case, as the limits do)")
	assert.Equal(t, float64(serviceerrors.CodeInvalidCredentials), out["errorCode"], "(this test's service knows the lower-case e-mail only)")

	// counted like any failure: the 5th from one address waits
	for i := 1; i <= 4; i++ {
		post(router, loginBody("h\u00e9ro@example.com", "x"), "192.0.2.9:5000")
	}
	out = post(router, loginBody("h\u00e9ro@example.com", "x"), "192.0.2.9:5000")
	assert.Equal(t, float64(limiter.CodeTooManyFailures), out["errorCode"])

	// an empty e-mail never reaches the check either (the database would look for an account without one)
	calls := svc.count()
	out = post(router, loginBody("", "right-password"), "192.0.2.10:5000")
	assert.Equal(t, float64(serviceerrors.CodeInvalidCredentials), out["errorCode"])
	// nor one longer than any account's: refused, and not counted (the limits never keep a key that long)
	long := strings.Repeat("a", 300) + "@example.com"
	for i := 0; i < 12; i++ {
		out = post(router, loginBody(long, "x"), "192.0.2.11:5000")
		assert.Equal(t, float64(serviceerrors.CodeInvalidCredentials), out["errorCode"], "try %d", i+1)
	}
	assert.Equal(t, calls, svc.count())
}

func TestIsLoginName(t *testing.T) {
	for _, ok := range []string{"hero@example.com", "Hero.Name+tag@example.co.uk", "accountname1", "!#$%&'*+-/=?^_`{|}~@x",
		strings.Repeat("a", 243) + "@example.com"} {
		assert.True(t, isLoginName(ok), "%q", ok)
	}
	for _, bad := range []string{"", "h\u00e9ro@example.com", "a b@example.com", "tab\t@example.com", "nul\x00@example.com", "del\x7f@x",
		"\u00ff", strings.Repeat("a", 244) + "@example.com"} {
		assert.False(t, isLoginName(bad), "%q", bad)
	}
}
